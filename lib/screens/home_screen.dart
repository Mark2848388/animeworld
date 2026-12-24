import 'package:flutter/material.dart';
import '../data/anilist_service.dart';
import '../models/anime.dart';
import '../widgets/anime_card.dart';
import '../widgets/anime_cover.dart';
import 'detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final api = AniListService();
  late Future<List<Anime>> trending = api.trending();
  late Future<List<Anime>> popular = api.popular();
  void open(Anime anime) => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(anime: anime)));

  Future<void> refresh() async {
    setState(() { trending = api.trending(); popular = api.popular(); });
    await trending;
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: RefreshIndicator(
      color: const Color(0xFFB58BFF),
      onRefresh: refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Row(children: [
              Container(width: 39, height: 39, decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: const LinearGradient(colors: [Color(0xFF9B5CFF), Color(0xFFFF4FA3)]),
              ), child: const Icon(Icons.nightlight_round, color: Colors.white, size: 22)),
              const SizedBox(width: 11),
              const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('ANIMEWORLD', style: TextStyle(fontSize: 14, letterSpacing: 2.1, fontWeight: FontWeight.w900)),
                Text('ТВОЯ ВСЕЛЕННАЯ АНИМЕ', style: TextStyle(fontSize: 8, letterSpacing: 1.5, color: Color(0xFF9B8FB4))),
              ]),
              const Spacer(),
              _roundAction(Icons.notifications_none_rounded),
              const SizedBox(width: 8),
              _roundAction(Icons.tune_rounded),
            ]),
          )),
          SliverToBoxAdapter(child: _featured()),
          SliverToBoxAdapter(child: _section('СЕЙЧАС В ТРЕНДЕ', 'Обсуждают прямо сейчас', trending)),
          SliverToBoxAdapter(child: _section('ПОПУЛЯРНОЕ', 'Тайтлы, которые стоит посмотреть', popular)),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    ),
  );

  Widget _featured() => Padding(
    padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
    child: FutureBuilder<List<Anime>>(
      future: trending,
      builder: (context, snapshot) {
        final anime = snapshot.data?.isNotEmpty == true ? snapshot.data!.first : null;
        return ClipRRect(
          borderRadius: BorderRadius.circular(25),
          child: SizedBox(height: 255, child: Stack(fit: StackFit.expand, children: [
            if (anime != null && anime.banner.isNotEmpty) AnimeCover(url: anime.banner)
            else if (anime != null) AnimeCover(url: anime.cover)
            else const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF39215F), Color(0xFF151323), Color(0xFF10101A)],
            ))),
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Colors.transparent, Color(0xF5080812)], stops: [0.18, 1],
            ))),
            Positioned(left: 18, right: 18, bottom: 18, child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: const Color(0xFF9B5CFF), borderRadius: BorderRadius.circular(30)),
                  child: const Text('ВЫБОР ANIMEWORLD', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1))),
                const SizedBox(height: 9),
                Text(anime?.title ?? 'Открой свой следующий мир', maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 25, height: 1.05, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                Text(anime == null ? 'Находи новые истории каждый день' : anime.genres.take(3).join('  ·  '),
                  style: const TextStyle(fontSize: 11, color: Color(0xFFD4CDE2))),
                const SizedBox(height: 13),
                FilledButton.icon(
                  onPressed: anime == null ? null : () => open(anime),
                  icon: const Icon(Icons.play_arrow_rounded, size: 20),
                  label: const Text('Подробнее'),
                  style: FilledButton.styleFrom(minimumSize: const Size(145, 42), padding: const EdgeInsets.symmetric(horizontal: 16)),
                ),
              ],
            )),
            if (snapshot.connectionState == ConnectionState.waiting && anime == null)
              const Center(child: CircularProgressIndicator()),
          ])),
        );
      },
    ),
  );

  Widget _section(String title, String subtitle, Future<List<Anime>> future) => Padding(
    padding: const EdgeInsets.only(bottom: 25),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 13), child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 12, letterSpacing: 1.5, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(fontSize: 10, color: Color(0xFF858197))),
        ])),
        const Icon(Icons.arrow_forward_rounded, size: 18, color: Color(0xFFB58BFF)),
      ])),
      SizedBox(height: 236, child: FutureBuilder<List<Anime>>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text('Каталог временно недоступен'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          return ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            scrollDirection: Axis.horizontal,
            itemCount: snapshot.data!.length,
            separatorBuilder: (_, __) => const SizedBox(width: 13),
            itemBuilder: (_, i) => AnimeCard(anime: snapshot.data![i], onTap: () => open(snapshot.data![i])),
          );
        },
      )),
    ]),
  );

  Widget _roundAction(IconData icon) => Container(
    width: 40, height: 40,
    decoration: BoxDecoration(color: const Color(0xFF191827), borderRadius: BorderRadius.circular(14)),
    child: Icon(icon, size: 19, color: const Color(0xFFD9CFF0)),
  );
}
import 'package:flutter/material.dart';
import '../data/anilist_service.dart';
import '../models/anime.dart';
import '../widgets/anime_card.dart';
import 'detail_screen.dart';

class HomeScreen extends StatefulWidget { const HomeScreen({super.key}); @override State<HomeScreen> createState() => _HomeScreenState(); }
class _HomeScreenState extends State<HomeScreen> {
  final api = AniListService(); late Future<List<Anime>> trending = api.trending(); late Future<List<Anime>> popular = api.popular();
  void open(Anime a) => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(anime: a)));
  @override Widget build(BuildContext context) => SafeArea(child: RefreshIndicator(onRefresh: () async { setState(() { trending = api.trending(); popular = api.popular(); }); await trending; }, child: CustomScrollView(slivers: [
    SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 8), child: Row(children: [const Text('ANIME', style: TextStyle(letterSpacing: 3, fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFFFF70AA))), const Text('WORLD', style: TextStyle(letterSpacing: 3, fontSize: 12, fontWeight: FontWeight.w800)), const Spacer(), Container(width: 38, height: 38, decoration: BoxDecoration(color: const Color(0xFF1C1B2A), borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.notifications_none_rounded))]))),
    SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('ТВОЙ МИР АНИМЕ', style: TextStyle(color: Color(0xFFFF70AA), fontSize: 10, letterSpacing: 2.4, fontWeight: FontWeight.bold)), const SizedBox(height: 7), const Text('Истории, в которые\nхочется вернуться.', style: TextStyle(fontSize: 29, height: 1.13, fontWeight: FontWeight.w900)), const SizedBox(height: 10), Text('Открывай новые миры и собирай свою коллекцию.', style: TextStyle(color: Colors.white.withOpacity(.58), fontSize: 13))]))),
    SliverToBoxAdapter(child: _section('СЕЙЧАС В ТРЕНДЕ', trending, open)),
    SliverToBoxAdapter(child: _section('ПОПУЛЯРНОЕ', popular, open)),
    const SliverToBoxAdapter(child: SizedBox(height: 18)),
  ])));
}

Widget _section(String title, Future<List<Anime>> future, ValueChanged<Anime> onTap) => Padding(padding: const EdgeInsets.only(bottom: 24), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 13), child: Row(children: [Text(title, style: const TextStyle(fontSize: 12, letterSpacing: 1.5, fontWeight: FontWeight.w800)), const Spacer(), const Icon(Icons.arrow_forward_ios_rounded, size: 13, color: Color(0xFFFF70AA))])), SizedBox(height: 235, child: FutureBuilder<List<Anime>>(future: future, builder: (context, snap) { if (snap.hasError) return Center(child: Text('Не удалось загрузить каталог', style: TextStyle(color: Colors.white.withOpacity(.55)))); if (!snap.hasData) return const Center(child: CircularProgressIndicator()); return ListView.separated(padding: const EdgeInsets.symmetric(horizontal: 20), scrollDirection: Axis.horizontal, itemCount: snap.data!.length, separatorBuilder: (_, __) => const SizedBox(width: 12), itemBuilder: (_, i) => AnimeCard(anime: snap.data![i], onTap: () => onTap(snap.data![i]))); }))]));

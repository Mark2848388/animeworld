import 'package:flutter/material.dart';
import '../data/library_store.dart';
import '../models/anime.dart';
import 'player_screen.dart';
import '../widgets/anime_cover.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key, required this.anime});
  final Anime anime;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  final store = LibraryStore();
  bool saved = false;

  @override
  void initState() {
    super.initState();
    store.ids().then((v) {
      if (mounted) setState(() => saved = v.contains(widget.anime.id));
    });
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.anime;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: const Color(0xFF090A12),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(fit: StackFit.expand, children: [
                AnimeCover(url: a.banner.isNotEmpty ? a.banner : a.cover),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.black.withOpacity(.05), const Color(0xFF090A12)],
                    ),
                  ),
                ),
              ]),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 9),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    if (a.score > 0) _chip('★ ${a.score.toStringAsFixed(1)}'),
                    if (a.year.isNotEmpty) _chip(a.year),
                    if (a.episodes > 0) _chip('${a.episodes} серий'),
                    ...a.genres.take(4).map(_chip),
                  ]),
                  const SizedBox(height: 18),
                  Row(children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => PlayerScreen(animeTitle: a.title, altTitles: a.altTitles)),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Смотреть'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton.filledTonal(
                      onPressed: () async {
                        await store.toggle(a);
                        setState(() => saved = !saved);
                      },
                      icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
                    ),
                  ]),
                  const SizedBox(height: 22),
                  const Text('ОБ АНИМЕ', style: TextStyle(letterSpacing: 1.5, fontWeight: FontWeight.w800, fontSize: 12)),
                  const SizedBox(height: 9),
                  Text(
                    a.description.isEmpty ? 'Описание на русском пока недоступно.' : a.description,
                    style: TextStyle(color: Colors.white.withOpacity(.72), height: 1.55, fontSize: 14),
                  ),
                  const SizedBox(height: 24),
                  const Text('ПРОСМОТР', style: TextStyle(letterSpacing: 1.5, fontWeight: FontWeight.w800, fontSize: 12)),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: const Color(0xFF17131F), borderRadius: BorderRadius.circular(14)),
                    child: const Row(children: [
                      Icon(Icons.info_outline, color: Color(0xFFFF70AA)),
                      SizedBox(width: 10),
                      Expanded(child: Text('AnimeWorld сначала ищет видео в Internet Archive, затем проверяет открытые медиатеки. Воспроизведение идёт во встроенном плеере только для доступных прямых видеофайлов.')),
                    ]),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _chip(String text) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
  decoration: BoxDecoration(color: const Color(0xFF211B2C), borderRadius: BorderRadius.circular(20)),
  child: Text(text, style: const TextStyle(fontSize: 11, color: Color(0xFFFFA0C5))),
);

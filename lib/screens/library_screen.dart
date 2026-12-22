import 'package:flutter/material.dart';
import '../data/library_store.dart';
import '../models/anime.dart';
import '../widgets/anime_card.dart';
import 'detail_screen.dart';

class LibraryScreen extends StatefulWidget { const LibraryScreen({super.key}); @override State<LibraryScreen> createState() => _LibraryScreenState(); }
class _LibraryScreenState extends State<LibraryScreen> { final store = LibraryStore(); late Future<List<Anime>> items = store.favorites(); void refresh() => setState(() => items = store.favorites());
 @override Widget build(BuildContext context) => SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(18, 22, 18, 0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Моя коллекция', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900)), const SizedBox(height: 5), Text('Аниме, к которым хочется вернуться', style: TextStyle(color: Colors.white.withOpacity(.5))), const SizedBox(height: 18), Expanded(child: FutureBuilder<List<Anime>>(future: items, builder: (_, snap) { if (!snap.hasData) return const Center(child: CircularProgressIndicator()); final list = snap.data!; if (list.isEmpty) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.bookmark_border, size: 55, color: Colors.white.withOpacity(.25)), const SizedBox(height: 12), const Text('Здесь пока пусто'), const SizedBox(height: 5), Text('Добавляй любимые тайтлы в коллекцию', style: TextStyle(color: Colors.white.withOpacity(.45), fontSize: 12))])); return GridView.builder(itemCount: list.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: .52, crossAxisSpacing: 12, mainAxisSpacing: 10), itemBuilder: (_, i) => AnimeCard(anime: list[i], width: double.infinity, onTap: () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(anime: list[i]))); refresh(); })); }))])));
}

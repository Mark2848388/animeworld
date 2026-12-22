import 'package:flutter/material.dart';
import '../data/anilist_service.dart';
import '../data/animego_service.dart';
import '../models/anime.dart';
import '../widgets/anime_card.dart';
import 'detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final controller = TextEditingController();
  final aniList = AniListService();
  final animeGo = AnimeGoService();
  Future<List<Anime>>? result;
  bool loading = false;
  bool fromAnimeGo = true;

  Future<void> search(String value) async {
    if (value.trim().isEmpty) {
      setState(() => result = null);
      return;
    }
    setState(() {
      loading = true;
      fromAnimeGo = true;
      result = _searchSources(value.trim());
    });
    try {
      await result;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<List<Anime>> _searchSources(String query) async {
    try {
      final animeGoResults = await animeGo.search(query);
      if (animeGoResults.isNotEmpty) {
        // AnimeGO remains the primary result source. AniList supplies missing
        // cover art where a search card has no usable poster URL.
        try {
          final catalogue = await aniList.search(query);
          final byTitle = {for (final item in catalogue) _key(item.title): item};
          return animeGoResults.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            if (item.cover.isNotEmpty) return item;
            final match = byTitle[_key(item.title)] ?? (index < catalogue.length ? catalogue[index] : null);
            if (match == null) return item;
            return Anime(
              id: item.id,
              title: item.title,
              cover: match.cover,
              banner: match.banner.isNotEmpty ? match.banner : match.cover,
              score: item.score > 0 ? item.score : match.score,
              description: match.description,
              year: match.year,
              episodes: match.episodes,
              genres: match.genres,
              animeGoUrl: item.animeGoUrl,
            );
          }).toList();
        } catch (_) {
          return animeGoResults;
        }
      }
    } catch (_) {
      // AnimeGO can temporarily rate-limit or change its search markup.
    }
    fromAnimeGo = false;
    return aniList.search(query);
  }

  String _key(String value) => value.toLowerCase().replaceAll(RegExp(r'[^a-zа-яё0-9]'), '');

  @override
  void dispose() {
    controller.dispose();
    animeGo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Найди свою\nследующую историю', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900, height: 1.15)),
              const SizedBox(height: 18),
              TextField(
                controller: controller,
                onSubmitted: search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Название аниме...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: const Color(0xFF171725),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  suffixIcon: IconButton(onPressed: () => search(controller.text), icon: const Icon(Icons.arrow_forward_rounded, color: Color(0xFFFF70AA))),
                ),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: result == null
                    ? Center(child: Text('Например: «Магическая битва»', style: TextStyle(color: Colors.white.withOpacity(.45))))
                    : FutureBuilder<List<Anime>>(
                        future: result,
                        builder: (context, snap) {
                          if (loading || snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                          if (snap.hasError) return const Center(child: Text('Не удалось выполнить поиск. Попробуй ещё раз.'));
                          final items = snap.data ?? [];
                          if (items.isEmpty) return const Center(child: Text('Ничего не найдено'));
                          return Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(fromAnimeGo ? 'Источник: AnimeGO' : 'Источник: AniList · резервный каталог', style: TextStyle(color: Colors.white.withOpacity(.48), fontSize: 11)),
                                ),
                              ),
                              Expanded(
                                child: GridView.builder(
                                  itemCount: items.length,
                                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: .52, crossAxisSpacing: 12, mainAxisSpacing: 10),
                                  itemBuilder: (_, i) => AnimeCard(
                                    anime: items[i],
                                    width: double.infinity,
                                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(anime: items[i]))),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      );
}

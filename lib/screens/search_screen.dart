import 'package:flutter/material.dart';
import '../data/anilist_service.dart';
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
  final api = AniListService();
  Future<List<Anime>>? result;
  bool loading = false;

  Future<void> search(String value) async {
    final query = value.trim();
    if (query.isEmpty) {
      setState(() => result = null);
      return;
    }
    setState(() {
      loading = true;
      result = api.search(query);
    });
    try {
      await result;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Найди свою\nследующую историю',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, height: 1.12)),
          const SizedBox(height: 8),
          Text('Поиск по Shikimori · резервный каталог AniList',
            style: TextStyle(color: Colors.white.withOpacity(.48), fontSize: 12)),
          const SizedBox(height: 18),
          TextField(
            controller: controller,
            onSubmitted: search,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Название аниме...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: IconButton(
                onPressed: () => search(controller.text),
                icon: const Icon(Icons.arrow_forward_rounded, color: Color(0xFFFF70AA)),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: result == null
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.travel_explore_rounded, size: 52, color: Colors.white.withOpacity(.18)),
                  const SizedBox(height: 12),
                  Text('Например: «Магическая битва»',
                    style: TextStyle(color: Colors.white.withOpacity(.45))),
                ]))
              : FutureBuilder<List<Anime>>(
                  future: result,
                  builder: (context, snap) {
                    if (loading || snap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: Color(0xFFFF70AA)));
                    }
                    if (snap.hasError) {
                      return const Center(child: Text('Каталог временно недоступен. Попробуй ещё раз.'));
                    }
                    final items = snap.data ?? [];
                    if (items.isEmpty) return const Center(child: Text('Ничего не найдено'));
                    return Column(children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text('${items.length} результатов · AniList',
                            style: TextStyle(color: Colors.white.withOpacity(.45), fontSize: 11)),
                        ),
                      ),
                      Expanded(
                        child: GridView.builder(
                          itemCount: items.length,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3, childAspectRatio: .52,
                            crossAxisSpacing: 12, mainAxisSpacing: 10),
                          itemBuilder: (_, i) => AnimeCard(
                            anime: items[i],
                            width: double.infinity,
                            onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => DetailScreen(anime: items[i]))),
                          ),
                        ),
                      ),
                    ]);
                  },
                ),
          ),
        ],
      ),
    ),
  );
}

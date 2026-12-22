import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/anime.dart';

class LibraryStore {
  static const _key = 'animeworld_favorites_v1';

  Future<Set<int>> ids() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_key) ?? []).map(int.parse).toSet();
  }

  Future<void> toggle(Anime anime) async {
    final prefs = await SharedPreferences.getInstance();
    final values = (prefs.getStringList(_key) ?? []).toSet();
    final id = anime.id.toString();
    if (!values.add(id)) values.remove(id);
    await prefs.setStringList(_key, values.toList());
    final metadata = prefs.getString('animeworld_metadata') ?? '{}';
    final map = jsonDecode(metadata) as Map<String, dynamic>;
    if (values.contains(id)) {
      map[id] = {'title': anime.title, 'cover': anime.cover, 'description': anime.description, 'score': anime.score, 'year': anime.year, 'episodes': anime.episodes, 'genres': anime.genres, 'animeGoUrl': anime.animeGoUrl, 'altTitles': anime.altTitles};
    } else {
      map.remove(id);
    }
    await prefs.setString('animeworld_metadata', jsonEncode(map));
  }

  Future<List<Anime>> favorites() async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_key) ?? [];
    final map = jsonDecode(prefs.getString('animeworld_metadata') ?? '{}') as Map<String, dynamic>;
    return ids.map((id) {
      final m = map[id] as Map<String, dynamic>?;
      if (m == null) return null;
      return Anime(id: int.parse(id), title: m['title'] ?? '', cover: m['cover'] ?? '', description: m['description'] ?? '', score: (m['score'] as num? ?? 0).toDouble(), year: m['year'] ?? '', episodes: m['episodes'] ?? 0, genres: (m['genres'] as List? ?? []).cast<String>(), animeGoUrl: m['animeGoUrl'] ?? '', altTitles: (m['altTitles'] as List? ?? []).cast<String>());
    }).whereType<Anime>().toList();
  }
}

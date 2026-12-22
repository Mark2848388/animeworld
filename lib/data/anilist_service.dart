import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/anime.dart';

class AniListService {
  static const _endpoint = 'https://graphql.anilist.co';
  static const _fields = '''
    id title { userPreferred english romaji } coverImage { large extraLarge }
    bannerImage description averageScore seasonYear episodes genres status
  ''';

  Future<List<Anime>> trending({int page = 1}) => _query('''
    query { Page(page: $page, perPage: 18) { media(type: ANIME, sort: TRENDING_DESC, isAdult: false) { $_fields } } }
  ''');

  Future<List<Anime>> popular({int page = 1}) => _query('''
    query { Page(page: $page, perPage: 18) { media(type: ANIME, sort: POPULARITY_DESC, isAdult: false) { $_fields } } }
  ''');

  Future<List<Anime>> search(String text) => _query('''
    query { Page(page: 1, perPage: 24) { media(type: ANIME, search: ${jsonEncode(text)}, sort: SEARCH_MATCH, isAdult: false) { $_fields } } }
  ''');

  Future<List<Anime>> _query(String query) async {
    final response = await http.post(
      Uri.parse(_endpoint),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode({'query': query}),
    ).timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw Exception('AniList вернул ошибку: ${response.statusCode}');
    }
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (decoded['errors'] != null) throw Exception('Не удалось загрузить каталог AniList');
    final items = decoded['data']['Page']['media'] as List? ?? [];
    return items.map((e) => Anime.fromAniList(e as Map<String, dynamic>)).toList();
  }
}

import 'dart:convert';
import 'package:http/http.dart' as http;

class WatchEpisode {
  const WatchEpisode({
    required this.number,
    this.title = '',
    this.subUrl,
    this.dubUrl,
    this.subAvailable = true,
    this.dubAvailable = false,
  });

  final int number;
  final String title;
  final String? subUrl;
  final String? dubUrl;
  final bool subAvailable;
  final bool dubAvailable;
}

class ExternalPlayerService {
  final http.Client _client;
  ExternalPlayerService({http.Client? client}) : _client = client ?? http.Client();

  Future<int> resolveId({required String title, List<String> alternatives = const []}) async {
    for (final q in <String>{title, ...alternatives}.where((e) => e.trim().length >= 2).take(5)) {
      final query = 'query { Media(search: ${jsonEncode(q)}, type: ANIME, isAdult: false) { id } }';
      final response = await _client.post(
        Uri.parse('https://graphql.anilist.co'),
        headers: const {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: jsonEncode({'query': query}),
      ).timeout(const Duration(seconds: 18));
      if (response.statusCode != 200) continue;
      final root = jsonDecode(response.body);
      final data = root is Map ? root['data'] : null;
      final media = data is Map ? data['Media'] : null;
      final id = media is Map ? media['id'] : null;
      if (id is int && id > 0) return id;
    }
    throw Exception('Не удалось найти точное соответствие в AniList. Попробуй альтернативное название.');
  }

  Future<List<WatchEpisode>> episodes({
    required String title,
    List<String> alternatives = const [],
  }) async {
    final id = await resolveId(title: title, alternatives: alternatives);
    return episodesById(id);
  }

  Future<List<WatchEpisode>> episodesById(int id) async {
    Object? aniPmError;
    try {
      final response = await _client.get(
        Uri.https('ani.pm', '/api/partner/v1/series/$id'),
      ).timeout(const Duration(seconds: 18));
      if (response.statusCode != 200) {
        throw Exception('ani.pm вернул HTTP ${response.statusCode}');
      }
      final root = jsonDecode(response.body);
      final data = root is Map ? (root['data'] ?? root) : null;
      final rows = data is Map ? data['episodeList'] : null;
      if (rows is! List) throw Exception('ani.pm вернул неизвестный формат списка серий');
      final episodes = <WatchEpisode>[];
      for (final row in rows) {
        if (row is! Map) continue;
        final number = _asInt(row['number']);
        if (number == null || number < 1) continue;
        final embeds = row['embed'] is Map ? row['embed'] as Map : const {};
        final available = row['available'] is Map ? row['available'] as Map : const {};
        final sub = _safe(embeds['sub']?.toString());
        final dub = _safe(embeds['dub']?.toString());
        episodes.add(WatchEpisode(
          number: number,
          title: (row['title'] ?? '').toString(),
          subUrl: sub,
          dubUrl: dub,
          subAvailable: sub != null || available['sub'] == true,
          dubAvailable: dub != null || available['dub'] == true,
        ));
      }
      if (episodes.isEmpty) throw Exception('ani.pm пока не вернул доступных серий');
      episodes.sort((a, b) => a.number.compareTo(b.number));
      return episodes;
    } catch (e) {
      aniPmError = e;
    }

    try {
      final response = await _client.get(
        Uri.https('api.aniweeb.net', '/episodes/$id'),
      ).timeout(const Duration(seconds: 18));
      if (response.statusCode != 200) {
        throw Exception('Aniweeb вернул HTTP ${response.statusCode}');
      }
      final root = jsonDecode(response.body);
      final rows = root is Map ? root['episodes'] : null;
      if (rows is! List) throw Exception('Aniweeb вернул неизвестный формат списка серий');
      final episodes = <WatchEpisode>[];
      for (final row in rows) {
        if (row is! Map) continue;
        final number = _asInt(row['number']);
        if (number == null || number < 1) continue;
        episodes.add(WatchEpisode(
          number: number,
          title: (row['title'] ?? '').toString(),
          subAvailable: row['sub'] == true,
          dubAvailable: row['dub'] == true,
        ));
      }
      if (episodes.isEmpty) throw Exception('Aniweeb пока не вернул доступных серий');
      episodes.sort((a, b) => a.number.compareTo(b.number));
      return episodes;
    } catch (e) {
      throw Exception('Не удалось загрузить серии ни из одного каталога. ani.pm: $aniPmError; Aniweeb: $e');
    }
  }

  Future<List<String>> aniweebServers(int aniListId, int episode, String track) async {
    final uri = Uri.https(
      'api.aniweeb.net',
      '/servers/ani/$aniListId/$episode',
      {'track': track},
    );
    final response = await _client.get(uri).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) return [];
    final root = jsonDecode(response.body);
    final rows = root is Map ? root['servers'] : null;
    if (rows is! List) return [];
    return rows.whereType<Map>().map((row) {
      final raw = (row['embed'] ?? '').toString();
      if (raw.startsWith('/')) return 'https://api.aniweeb.net$raw';
      return _safe(raw) ?? '';
    }).where((url) => url.isNotEmpty).toList();
  }

  String aniweebEmbed(int id, int episode, String track, {int? server}) =>
      Uri.https('api.aniweeb.net', '/embed/ani/$id/$episode', {
        'track': track,
        if (server != null) 'server': '$server',
      }).toString();

  String kurokoEmbed(int id, int episode, String track, {int server = 1}) =>
      Uri.https('kuroko.cc', '/embed/ani/$id/$episode/$track', {
        'server': '$server',
      }).toString();

  String aniPmEmbed(int id, int episode, String track) =>
      Uri.https('ani.pm', '/embed/ani/$id/$episode/$track').toString();

  int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  String? _safe(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    const hosts = {'ani.pm', 'api.aniweeb.net'};
    if (!hosts.any((host) => uri.host == host || uri.host.endsWith('.$host'))) return null;
    return uri.toString();
  }

  void dispose() => _client.close();
}

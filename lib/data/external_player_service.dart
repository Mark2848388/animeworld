import 'dart:convert';
import 'package:http/http.dart' as http;

class WatchEpisode {
  const WatchEpisode({required this.number, this.title = '', this.subUrl, this.dubUrl});
  final int number;
  final String title;
  final String? subUrl, dubUrl;
}
class ExternalPlayerService {
  final http.Client _client;
  ExternalPlayerService({http.Client? client}) : _client = client ?? http.Client();

  Future<int> _aniListId(String title, List<String> alternatives) async {
    for (final q in <String>{title, ...alternatives}.where((e) => e.trim().length >= 2).take(5)) {
      final query = 'query { Media(search: ${jsonEncode(q)}, type: ANIME, isAdult: false) { id title { romaji english native } } }';
      final r = await _client.post(Uri.parse('https://graphql.anilist.co'),
        headers: const {'Content-Type':'application/json','Accept':'application/json'},
        body: jsonEncode({'query':query})).timeout(const Duration(seconds:18));
      if (r.statusCode != 200) continue;
      final root = jsonDecode(r.body);
      final media = root is Map ? root['data']?['Media'] : null;
      final id = media is Map ? media['id'] : null;
      if (id is int && id > 0) return id;
    }
    throw Exception('Не удалось сопоставить аниме с AniList. Попробуй альтернативное название.');
  }

  Future<int> resolveId({required String title, List<String> alternatives = const []}) => _aniListId(title, alternatives);

  Future<List<WatchEpisode>> episodes({required String title, List<String> alternatives = const []}) async {
    final id = await _aniListId(title, alternatives);
    final r = await _client.get(Uri.https('ani.pm','/api/partner/v1/series/$id'))
      .timeout(const Duration(seconds:18));
    if (r.statusCode != 200) throw Exception('ani.pm: HTTP ${r.statusCode}');
    final root = jsonDecode(r.body);
    final data = root is Map ? (root['data'] ?? root) : null;
    final rows = data is Map ? data['episodeList'] : null;
    if (rows is! List) throw Exception('ani.pm вернул неизвестный формат списка серий');
    final result = <WatchEpisode>[];
    for (final row in rows) {
      if (row is! Map) continue;
      final n = row['number'];
      if (n is! int || n < 1) continue;
      final embeds = row['embed'] is Map ? row['embed'] as Map : const {};
      final sub = _safe(embeds['sub']?.toString());
      final dub = _safe(embeds['dub']?.toString());
      result.add(WatchEpisode(number:n,title:(row['title'] ?? '').toString(),subUrl:sub,dubUrl:dub));
    }
    result.sort((a,b)=>a.number.compareTo(b.number));
    if (result.isEmpty) throw Exception('У ani.pm пока нет доступных серий для этого аниме.');
    return result;
  }

  Future<List<String>> aniweebServers(int aniListId, int episode, String track) async {
    final uri = Uri.https('api.aniweeb.net','/servers/ani/$aniListId/$episode',{'track':track});
    final r = await _client.get(uri).timeout(const Duration(seconds:15));
    if (r.statusCode != 200) return [];
    final root = jsonDecode(r.body);
    final rows = root is Map ? root['servers'] : null;
    if (rows is! List) return [];
    return rows.whereType<Map>().map((e) {
      final raw = (e['embed'] ?? '').toString();
      if (raw.startsWith('/')) return 'https://api.aniweeb.net$raw';
      return _safe(raw) ?? '';
    }).where((e)=>e.isNotEmpty).toList();
  }

  String aniweebEmbed(int id, int episode, String track, {int? server}) =>
    Uri.https('api.aniweeb.net','/embed/ani/$id/$episode',{'track':track, if(server!=null)'server':'$server'}).toString();
  String kurokoEmbed(int id, int episode, String track) =>
    'https://kuroko.cc/embed/ani/$id/$episode/$track';
  String aniPmEmbed(int id, int episode, String track) =>
    'https://ani.pm/embed/ani/$id/$episode/$track';

  String? _safe(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final u = Uri.tryParse(raw);
    if (u == null || u.scheme != 'https' || u.host.isEmpty) return null;
    return u.toString();
  }
  void dispose() => _client.close();
}
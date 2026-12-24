import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class KodikEpisode {
  const KodikEpisode({required this.number, required this.url, this.title = ''});
  final int number; final String url; final String title;
}
class KodikRelease {
  const KodikRelease({required this.id, required this.title, required this.translation, required this.translationType, required this.quality, required this.url, required this.episodes});
  final String id,title,translation,translationType,quality,url;
  final List<KodikEpisode> episodes;
  factory KodikRelease.fromJson(Map<String,dynamic> j) {
    final t=j['translation'] is Map ? j['translation'] as Map : const {};
    final seasons=j['seasons'] is Map ? j['seasons'] as Map : const {};
    final eps=<KodikEpisode>[];
    for(final s in seasons.values) {
      if(s is! Map || s['episodes'] is! Map) continue;
      for(final e in (s['episodes'] as Map).entries) {
        if(e.value is! Map) continue;
        final raw=(e.value['link'] ?? '').toString();
        final url=_https(raw), number=int.tryParse(e.key.toString());
        if(url.isNotEmpty && number!=null) eps.add(KodikEpisode(number:number,url:url,title:(e.value['title'] ?? '').toString()));
      }
    }
    eps.sort((a,b)=>a.number.compareTo(b.number));
    return KodikRelease(id:(j['id'] ?? '').toString(),title:(j['title'] ?? 'Без названия').toString(),
      translation:(t['title'] ?? 'Неизвестная озвучка').toString(),translationType:(t['type'] ?? 'voice').toString(),
      quality:(j['quality'] ?? '').toString(),url:_https((j['link'] ?? '').toString()),episodes:eps);
  }
}
String _https(String v) {
  final s=v.trim(); if(s.isEmpty)return '';
  final normalized=s.startsWith('//')?'https:$s':(s.startsWith('http')?s:'https://$s');
  final u=Uri.tryParse(normalized);
  return u!=null && u.scheme=='https' && u.host.isNotEmpty ? u.toString() : '';
}
class KodikService {
  static const _key='animeworld_kodik_api_token';
  final http.Client _client;
  KodikService({http.Client? client}):_client=client ?? http.Client();
  Future<String> getToken() async => (await SharedPreferences.getInstance()).getString(_key) ?? '';
  Future<void> saveToken(String token) async {
    final p=await SharedPreferences.getInstance();
    if(token.trim().isEmpty) { await p.remove(_key); } else { await p.setString(_key,token.trim()); }
  }
  Future<List<KodikRelease>> search({required String title,List<String> altTitles=const []}) async {
    final token=await getToken();
    if(token.isEmpty) throw Exception('Для поиска Kodik нужен API-токен. Добавь его ниже.');
    final queries=<String>{title.trim(),...altTitles.map((x)=>x.trim())}.where((x)=>x.isNotEmpty).take(6);
    final found=<String,KodikRelease>{}; Object? lastError;
    for(final q in queries) {
      try {
        final uri=Uri.https('kodik-api.com','/search',{'token':token,'title':q,'types':'anime-serial,anime','limit':'40','with_episodes_data':'true','with_material_data':'true'});
        final r=await _client.get(uri).timeout(const Duration(seconds:20));
        if(r.statusCode!=200) throw Exception('Kodik API: HTTP \${r.statusCode}');
        final data=jsonDecode(utf8.decode(r.bodyBytes));
        if(data is! Map || data['results'] is! List) throw Exception('Некорректный ответ Kodik API');
        for(final item in data['results'] as List) {
          if(item is! Map)continue;
          final release=KodikRelease.fromJson(Map<String,dynamic>.from(item));
          if(release.url.isNotEmpty) found.putIfAbsent('\${release.id}|\${release.translation}',()=>release);
        }
      } catch(e) { lastError=e; }
    }
    if(found.isEmpty && lastError!=null) throw Exception(lastError.toString());
    final list=found.values.toList()..sort((a,b)=>b.episodes.length.compareTo(a.episodes.length));
    return list;
  }
  void dispose()=>_client.close();
}
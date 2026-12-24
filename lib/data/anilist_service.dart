import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/anime.dart';

/// Shikimori is the Russian-first metadata API. AniList is a catalogue fallback;
/// neither service supplies video streams.
class AniListService {
  static const _shiki='https://shikimori.one/api/animes';
  static const _ani='https://graphql.anilist.co';
  static const _fields='id title { userPreferred english romaji native } synonyms coverImage { large extraLarge } bannerImage description averageScore seasonYear episodes genres status';
  final http.Client _client;
  AniListService({http.Client? client}):_client=client ?? http.Client();
  Future<List<Anime>> trending({int page=1}) async {
    try{return await _shikiList({'limit':'18','page':'$page','order':'ranked','censored':'true'});}
    catch(_){return _aniList('query { Page(page: $page, perPage: 18) { media(type: ANIME, sort: TRENDING_DESC, isAdult: false) { $_fields } } }');}
  }
  Future<List<Anime>> popular({int page=1}) async {
    try{return await _shikiList({'limit':'18','page':'$page','order':'popularity','censored':'true'});}
    catch(_){return _aniList('query { Page(page: $page, perPage: 18) { media(type: ANIME, sort: POPULARITY_DESC, isAdult: false) { $_fields } } }');}
  }
  Future<List<Anime>> search(String text) async {
    final q=text.trim();
    if(q.isEmpty)return [];
    List<Anime> shiki=[];
    try { shiki=await _shikiList({'limit':'24','search':q,'censored':'true'}); } catch (_) {}
    List<Anime> ani=[];
    try { ani=await _aniList('query { Page(page: 1, perPage: 24) { media(type: ANIME, search: ${jsonEncode(q)}, sort: SEARCH_MATCH, isAdult: false) { $_fields } } }'); } catch (_) {}
    if(shiki.isEmpty) return ani;
    if(ani.isEmpty) return shiki;
    return shiki.map((item) {
      final itemNames=<String>{item.title,...item.altTitles}.map((v)=>v.toLowerCase().trim()).toSet();
      Anime? match;
      for(final candidate in ani) {
        final candidateNames=<String>{candidate.title,...candidate.altTitles}.map((v)=>v.toLowerCase().trim()).toSet();
        if(itemNames.intersection(candidateNames).isNotEmpty) { match=candidate; break; }
      }
      if(match==null) return item;
      return Anime(id:item.id,title:item.title,cover:item.cover,banner:item.banner,description:item.description,
        score:item.score,year:item.year,episodes:item.episodes,genres:item.genres,status:item.status,
        altTitles:<String>{...item.altTitles,...match.altTitles}.where((v)=>v!=item.title).toList());
    }).toList();
  }
  Future<List<Anime>> _shikiList(Map<String,String> params) async {
    final r=await _client.get(Uri.parse(_shiki).replace(queryParameters:params),headers:const {'Accept':'application/json','User-Agent':'AnimeWorld/1.2 (Android anime catalogue)'}).timeout(const Duration(seconds:15));
    if(r.statusCode!=200)throw Exception('Shikimori HTTP ${r.statusCode}');
    final data=jsonDecode(r.body) as List<dynamic>;
    return data.whereType<Map<String,dynamic>>().map(Anime.fromShikimori).toList();
  }
  Future<List<Anime>> _aniList(String query) async {
    final r=await _client.post(Uri.parse(_ani),headers:const {'Content-Type':'application/json','Accept':'application/json'},body:jsonEncode({'query':query})).timeout(const Duration(seconds:20));
    if(r.statusCode!=200)throw Exception('AniList HTTP ${r.statusCode}');
    final d=jsonDecode(r.body) as Map<String,dynamic>;if(d['errors']!=null)throw Exception('AniList unavailable');
    final items=d['data']['Page']['media'] as List? ?? [];
    return items.map((x)=>Anime.fromAniList(x as Map<String,dynamic>)).toList();
  }
  void dispose()=>_client.close();
}
import 'package:html/parser.dart' as html_parser;
class Anime {
  const Anime({required this.id,required this.title,required this.cover,this.banner='',this.description='',this.score=0,this.year='',this.episodes=0,this.genres=const [],this.status='',this.animeGoUrl='',this.altTitles=const []});
  final int id; final String title,cover,banner,description,year,status,animeGoUrl; final double score; final int episodes; final List<String> genres,altTitles;
  factory Anime.fromShikimori(Map<String,dynamic> j) {
    final image=j['image'] as Map<String,dynamic>? ?? {};
    final p=(image['original'] ?? image['preview'] ?? '').toString();
    final cover=p.isEmpty?'':(p.startsWith('http')?p:'https://shikimori.one$p');
    final ru=(j['russian'] ?? '').toString().trim(), name=(j['name'] ?? '').toString().trim();
    final title=ru.isNotEmpty?ru:(name.isNotEmpty?name:'Без названия');
    final desc=(html_parser.parseFragment((j['description'] ?? '').toString()).text ?? '').trim();
    final genres=(j['genres'] as List? ?? const []).map((g)=>g is Map?(g['russian'] ?? g['name'] ?? '').toString():g.toString()).where((g)=>g.isNotEmpty).toList();
    final aired=(j['aired_on'] ?? '').toString();
    return Anime(id:j['id'] as int? ?? 0,title:title,cover:cover,banner:cover,description:desc,score:double.tryParse((j['score'] ?? '0').toString()) ?? 0,year:aired.length>=4?aired.substring(0,4):'',episodes:j['episodes'] as int? ?? 0,genres:genres,status:(j['status'] ?? '').toString(),animeGoUrl:'https://animego.me/search/all?q=${Uri.encodeQueryComponent(title)}',altTitles:[name].where((x)=>x.isNotEmpty&&x!=title).toList());
  }
  factory Anime.fromAniList(Map<String,dynamic> j) {
    final t=j['title'] as Map<String,dynamic>? ?? {}, c=j['coverImage'] as Map<String,dynamic>? ?? {};
    final en=(t['english'] ?? '').toString(), ro=(t['romaji'] ?? '').toString(), pref=(t['userPreferred'] ?? '').toString();
    final title=pref.isNotEmpty?pref:(en.isNotEmpty?en:ro);
    return Anime(id:j['id'] as int? ?? 0,title:title.isEmpty?'Без названия':title,cover:(c['extraLarge'] ?? c['large'] ?? '').toString(),banner:(j['bannerImage'] ?? '').toString(),description:(html_parser.parseFragment((j['description'] ?? '').toString()).text ?? '').trim(),score:((j['averageScore'] ?? 0) as num).toDouble()/10,year:j['seasonYear']?.toString() ?? '',episodes:j['episodes'] as int? ?? 0,genres:(j['genres'] as List? ?? []).map((x)=>x.toString()).toList(),status:(j['status'] ?? '').toString(),animeGoUrl:'https://animego.me/search/all?q=${Uri.encodeQueryComponent(title)}',altTitles:[ro,en].where((x)=>x.isNotEmpty&&x!=title).toList());
  }
}
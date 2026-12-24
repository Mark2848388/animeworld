import 'package:flutter/material.dart';
import '../data/external_player_service.dart';
import 'embed_player_screen.dart';

class ProviderSearchScreen extends StatefulWidget {
  const ProviderSearchScreen({super.key,required this.animeTitle,this.altTitles=const []});
  final String animeTitle; final List<String> altTitles;
  @override State<ProviderSearchScreen> createState()=>_ProviderSearchScreenState();
}
class _ProviderSearchScreenState extends State<ProviderSearchScreen> {
  final _api=ExternalPlayerService();
  List<WatchEpisode> _episodes=[];
  bool _loading=true;
  String? _error;
  String _track='sub';
  @override void initState(){super.initState();_load();}
  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final episodes=await _api.episodes(title:widget.animeTitle,alternatives:widget.altTitles);
      if(mounted)setState(()=>_episodes=episodes);
    } catch(e) { if(mounted)setState(()=>_error=e.toString().replaceFirst('Exception: ','')); }
    finally { if(mounted)setState(()=>_loading=false); }
  }
  void _open(String provider,String url,int episode) {
    Navigator.push(context,MaterialPageRoute(builder:(_)=>EmbedPlayerScreen(
      title:'${widget.animeTitle} · ${episode} серия',provider:provider,url:url)));
  }
  @override void dispose(){_api.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Источники просмотра',style:TextStyle(fontWeight:FontWeight.w800))),
    body:ListView(padding:const EdgeInsets.fromLTRB(18,8,18,28),children:[
      Text(widget.animeTitle,style:const TextStyle(fontSize:24,fontWeight:FontWeight.w900)),
      const SizedBox(height:6),
      Text('Выбери серию, озвучку и видеоплеер. Источники открываются внутри AnimeWorld.',style:TextStyle(color:Colors.white.withOpacity(.58),fontSize:12)),
      const SizedBox(height:18),
      SegmentedButton<String>(segments:const [
        ButtonSegment(value:'sub',label:Text('Субтитры')),
        ButtonSegment(value:'dub',label:Text('Дубляж')),
      ],selected:{_track},onSelectionChanged:(v)=>setState(()=>_track=v.first)),
      const SizedBox(height:16),
      if(_loading) const Center(child:Padding(padding:EdgeInsets.all(24),child:CircularProgressIndicator())),
      if(_error!=null) Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:const Color(0x22FF5252),borderRadius:BorderRadius.circular(14)),child:Column(children:[
        Text(_error!,style:const TextStyle(color:Color(0xFFFFB4B4))),
        const SizedBox(height:8),OutlinedButton.icon(onPressed:_load,icon:const Icon(Icons.refresh),label:const Text('Повторить')),
      ])),
      if(!_loading && _error==null && _episodes.isNotEmpty) ...[
        Text('${_episodes.length} доступных серий',style:const TextStyle(fontWeight:FontWeight.w800)),
        const SizedBox(height:10),
        ..._episodes.map(_episodeCard),
      ],
      const SizedBox(height:14),
      Text('Доступность серий и языков определяется каждым провайдером отдельно.',style:TextStyle(color:Colors.white.withOpacity(.38),fontSize:10,height:1.4)),
    ]),
  );
  Widget _episodeCard(WatchEpisode ep) => Container(
    margin:const EdgeInsets.only(bottom:10),padding:const EdgeInsets.all(13),
    decoration:BoxDecoration(color:const Color(0xFF171725),borderRadius:BorderRadius.circular(15)),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('Серия ${ep.number}${ep.title.isNotEmpty?' · ${ep.title}':''}',style:const TextStyle(fontWeight:FontWeight.w800)),
      const SizedBox(height:9),
      Wrap(spacing:7,runSpacing:7,children:[
        if((_track=='sub'?ep.subUrl:ep.dubUrl)!=null)
          ActionChip(avatar:const Icon(Icons.play_arrow,size:16),label:const Text('ani.pm'),onPressed:()=>_open('ani.pm',_track=='sub'?ep.subUrl!:ep.dubUrl!,ep.number)),
        if((_track=='sub'?ep.dubUrl:ep.subUrl)!=null)
          ActionChip(avatar:const Icon(Icons.play_arrow,size:16),label:Text('ani.pm · ${_track=='sub'?'дубляж':'субтитры'}'),onPressed:()=>_open('ani.pm',_track=='sub'?ep.dubUrl!:ep.subUrl!,ep.number)),
        ActionChip(label:const Text('Kuroko'),onPressed:()=>_resolveAndOpen(ep.number,'Kuroko')),
        ActionChip(label:const Text('Aniweeb'),onPressed:()=>_resolveAndOpen(ep.number,'Aniweeb')),
      ]),
    ]),
  );
  Future<void> _resolveAndOpen(int episode,String provider) async {
    try {
      final id=await _api.resolveId(title:widget.animeTitle,alternatives:widget.altTitles);
      final url=provider=='Kuroko'?_api.kurokoEmbed(id,episode,_track):_api.aniweebEmbed(id,episode,_track);
      if(mounted)_open(provider,url,episode);
    } catch(e) { if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString()))); }
  }
}
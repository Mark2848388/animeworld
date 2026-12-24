import 'package:flutter/material.dart';
import '../data/kodik_service.dart';
import 'embed_player_screen.dart';

class ProviderSearchScreen extends StatefulWidget {
  const ProviderSearchScreen({super.key,required this.animeTitle,this.altTitles=const []});
  final String animeTitle; final List<String> altTitles;
  @override State<ProviderSearchScreen> createState()=>_ProviderSearchScreenState();
}
class _ProviderSearchScreenState extends State<ProviderSearchScreen> {
  final _api=KodikService(), _token=TextEditingController(), _sibnet=TextEditingController();
  List<KodikRelease> _items=[]; bool _hasToken=false,_loading=false; String? _error;
  @override void initState(){super.initState();_init();}
  Future<void> _init() async {
    final token=await _api.getToken(); if(!mounted)return;
    setState(()=>_hasToken=token.isNotEmpty); _token.text=token;
    if(_hasToken)_search();
  }
  Future<void> _save() async {
    await _api.saveToken(_token.text); if(!mounted)return;
    setState(()=>_hasToken=_token.text.trim().isNotEmpty);
    if(_hasToken)_search();
  }
  Future<void> _search() async {
    setState(()=>{_loading=true;_error=null;}); 
    try { final result=await _api.search(title:widget.animeTitle,altTitles:widget.altTitles); if(mounted)setState(()=>_items=result); }
    catch(e){if(mounted)setState(()=>_error=e.toString().replaceFirst('Exception: ',''));}
    finally{if(mounted)setState(()=>_loading=false);}
  }
  void _open(String provider,String url,String label) {
    Navigator.push(context,MaterialPageRoute(builder:(_)=>EmbedPlayerScreen(title:label,provider:provider,url:url)));
  }
  void _openSibnet() {
    final uri=Uri.tryParse(_sibnet.text.trim());
    if(uri==null || uri.scheme!='https' || uri.host!='video.sibnet.ru') {
      setState(()=>_error='Нужна HTTPS-ссылка на video.sibnet.ru'); return;
    }
    _open('Sibnet',uri.toString(),widget.animeTitle);
  }
  @override void dispose(){_api.dispose();_token.dispose();_sibnet.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Выбор источника',style:TextStyle(fontWeight:FontWeight.w800))),
    body:ListView(padding:const EdgeInsets.fromLTRB(18,8,18,28),children:[
      Text(widget.animeTitle,style:const TextStyle(fontSize:25,fontWeight:FontWeight.w900)),
      const SizedBox(height:6),
      Text('Выбери озвучку и серию — плеер откроется внутри приложения.',style:TextStyle(color:Colors.white.withOpacity(.55),fontSize:12)),
      const SizedBox(height:22),
      const Text('KODIK · ОЗВУЧКИ И СЕРИИ',style:TextStyle(fontWeight:FontWeight.w900,letterSpacing:1.2,fontSize:12)),
      const SizedBox(height:10),
      if(!_hasToken) Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:const Color(0xFF171725),borderRadius:BorderRadius.circular(16)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('Нужен API-токен Kodik',style:TextStyle(fontWeight:FontWeight.w800)),
        const SizedBox(height:6),
        Text('Kodik требует токен для поиска каталога. Вставь свой ключ; он сохраняется локально на телефоне.',style:TextStyle(color:Colors.white.withOpacity(.55),fontSize:12)),
        const SizedBox(height:10),
        TextField(controller:_token,obscureText:true,decoration:const InputDecoration(hintText:'API-токен Kodik',prefixIcon:Icon(Icons.key))),
        const SizedBox(height:10),
        SizedBox(width:double.infinity,child:FilledButton(onPressed:_save,child:const Text('Сохранить и искать'))),
      ])) else ...[
        Row(children:[const Icon(Icons.verified,color:Color(0xFF9BDBA7),size:18),const SizedBox(width:8),const Expanded(child:Text('Токен сохранён',style:TextStyle(fontSize:12))),TextButton(onPressed:()async{await _api.saveToken('');if(mounted)setState(()=>_hasToken=false);},child:const Text('Удалить'))]),
        if(_loading)const LinearProgressIndicator(),
        if(_error!=null) _notice(_error!,true),
        if(!_loading && _items.isEmpty && _error==null)_notice('Нет результатов. Проверь название или повтори поиск.',false),
        ..._items.map(_release),
        OutlinedButton.icon(onPressed:_search,icon:const Icon(Icons.refresh),label:const Text('Повторить поиск')),
      ],
      const SizedBox(height:24),
      const Text('SIBNET · ВСТРОЕННЫЙ ПЛЕЕР',style:TextStyle(fontWeight:FontWeight.w900,letterSpacing:1.2,fontSize:12)),
      const SizedBox(height:10),
      Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:const Color(0xFF171725),borderRadius:BorderRadius.circular(16)),child:Column(children:[
        Text('Автоматического каталога Sibnet в этой интеграции пока нет. Если у тебя есть embed-ссылка на серию, её можно открыть здесь внутри AnimeWorld.',style:TextStyle(color:Colors.white.withOpacity(.58),fontSize:12,height:1.4)),
        const SizedBox(height:10),
        TextField(controller:_sibnet,keyboardType:TextInputType.url,decoration:const InputDecoration(hintText:'https://video.sibnet.ru/...',prefixIcon:Icon(Icons.link))),
        const SizedBox(height:10),
        SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:_openSibnet,icon:const Icon(Icons.play_arrow),label:const Text('Открыть Sibnet'))),
      ])),
      const SizedBox(height:18),
      Text('Видео, доступность и права на него контролируются провайдером и правообладателями. Приложение загружает официальный embed-плеер, не извлекая защищённый поток.',style:TextStyle(color:Colors.white.withOpacity(.35),fontSize:10,height:1.4)),
    ]),
  );
  Widget _release(KodikRelease item)=>Container(margin:const EdgeInsets.only(bottom:10),padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:const Color(0xFF171725),borderRadius:BorderRadius.circular(15)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[const Icon(Icons.record_voice_over,color:Color(0xFFB58BFF)),const SizedBox(width:8),Expanded(child:Text(item.translation,style:const TextStyle(fontWeight:FontWeight.w800))),Text(item.quality,style:TextStyle(color:Colors.white.withOpacity(.45),fontSize:10))]),
    const SizedBox(height:6),Text(item.title,style:TextStyle(color:Colors.white.withOpacity(.65),fontSize:12)),
    const SizedBox(height:10),
    if(item.episodes.isNotEmpty)Wrap(spacing:6,runSpacing:6,children:item.episodes.map((ep)=>ActionChip(label:Text('${ep.number} серия'),onPressed:()=>_open('Kodik',ep.url,'${widget.animeTitle} · ${item.translation}'))).toList())
    else SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:()=>_open('Kodik',item.url,'${widget.animeTitle} · ${item.translation}'),icon:const Icon(Icons.play_arrow),label:const Text('Открыть плеер'))),
  ]));
  Widget _notice(String value,bool error)=>Container(margin:const EdgeInsets.only(bottom:10),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:error?const Color(0x22FF5252):const Color(0xFF171725),borderRadius:BorderRadius.circular(13)),child:Text(value,style:TextStyle(color:error?const Color(0xFFFFB4B4):Colors.white60,fontSize:12)));
}
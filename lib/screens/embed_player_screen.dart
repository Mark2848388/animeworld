import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

class EmbedPlayerScreen extends StatefulWidget {
  const EmbedPlayerScreen({super.key,required this.title,required this.provider,required this.url});
  final String title,provider,url;
  @override State<EmbedPlayerScreen> createState()=>_EmbedPlayerScreenState();
}
class _EmbedPlayerScreenState extends State<EmbedPlayerScreen> {
  WebViewController? _controller; int _progress=0; String? _error;
  bool _valid() {
    final u=Uri.tryParse(widget.url); if(u==null || u.scheme!='https')return false;
    final h=u.host.toLowerCase();
    const hosts=['video.sibnet.ru','ani.pm','api.aniweeb.net','kuroko.cc','kodik.info','kodik.biz','kodikplayer.com','kodik.cc'];
    return hosts.any((d)=>h==d || h.endsWith('.$d'));
  }
  @override void initState(){
    super.initState();
    if(!_valid()){_error='Ссылка не относится к поддерживаемому embed-провайдеру.';return;}
    final c=WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF080812))
      ..setNavigationDelegate(NavigationDelegate(
        onProgress:(v){if(mounted)setState(()=>_progress=v);},
        onPageStarted:(_){if(mounted)setState(()=>_error=null);},
        onWebResourceError:(e){if(e.isForMainFrame==true && mounted)setState(()=>_error='Плеер не загрузился: ${e.description}');},
        onNavigationRequest:(r){
          final u=Uri.tryParse(r.url);
          if(u==null || (u.scheme!='https' && u.scheme!='http'))return NavigationDecision.prevent;
          return NavigationDecision.navigate;
        },
      ))
      ..loadRequest(Uri.parse(widget.url));
    _controller=c;
    if(c.platform is AndroidWebViewController)(c.platform as AndroidWebViewController).setMediaPlaybackRequiresUserGesture(false);
  }
  @override Widget build(BuildContext context)=>Scaffold(
    backgroundColor:const Color(0xFF080812),
    appBar:AppBar(title:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(widget.title,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:14,fontWeight:FontWeight.w800)),
      Text(widget.provider,style:TextStyle(fontSize:10,color:Colors.white.withOpacity(.48))),
    ]),actions:[IconButton(onPressed:_controller==null?null:()=>_controller!.reload(),icon:const Icon(Icons.refresh))]),
    body:Column(children:[
      if(_progress<100 && _error==null)LinearProgressIndicator(value:_progress==0?null:_progress/100,minHeight:2,color:const Color(0xFFB58BFF)),
      Expanded(child:_error!=null?Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[
        const Icon(Icons.wifi_off,size:42,color:Color(0xFFFF80A8)),const SizedBox(height:12),
        Text(_error!,textAlign:TextAlign.center,style:const TextStyle(color:Colors.white70)),const SizedBox(height:12),
        OutlinedButton(onPressed:()=>setState(()=>_error=null),child:const Text('Закрыть сообщение')),
      ]))):_controller==null?const SizedBox():WebViewWidget(controller:_controller!)),
    ]),
  );
}
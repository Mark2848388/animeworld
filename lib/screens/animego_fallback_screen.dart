import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
class AnimeGoFallbackScreen extends StatefulWidget {
 const AnimeGoFallbackScreen({super.key,required this.url,required this.animeTitle});
 final String url,animeTitle;
 @override State<AnimeGoFallbackScreen> createState()=>_AnimeGoFallbackScreenState();
}
class _AnimeGoFallbackScreenState extends State<AnimeGoFallbackScreen>{
 late final WebViewController controller;bool loading=true;String? error;
 static const blocked={'doubleclick.net','googlesyndication.com','googleadservices.com','adservice.google.com','popads.net','popcash.net','richads.com'};
 @override void initState(){super.initState();controller=WebViewController()..setJavaScriptMode(JavaScriptMode.unrestricted)..setNavigationDelegate(NavigationDelegate(
  onPageStarted:(_){if(mounted)setState(()=>loading=true);},
  onPageFinished:(_)async{if(!mounted)return;setState(()=>loading=false);await controller.runJavaScript("document.querySelectorAll('[class*=ads],[id*=ads],[class*=banner-ad],[class*=advert]').forEach(e=>e.style.display='none')");},
  onWebResourceError:(e){if(e.isForMainFrame==true&&mounted)setState(()=>error='Не удалось загрузить AnimeGO.');},
  onNavigationRequest:(r){final host=Uri.tryParse(r.url)?.host.toLowerCase()??'';return blocked.any((h)=>host==h||host.endsWith('.$h'))?NavigationDecision.prevent:NavigationDecision.navigate;}
 ))..loadRequest(Uri.parse(widget.url));}
 @override Widget build(BuildContext context)=>Scaffold(backgroundColor:const Color(0xFF09080F),appBar:AppBar(title:Text(widget.animeTitle.isEmpty?'Резервный просмотр':widget.animeTitle,maxLines:1,overflow:TextOverflow.ellipsis),actions:[IconButton(onPressed:()=>controller.reload(),icon:const Icon(Icons.refresh_rounded))]),body:Stack(children:[WebViewWidget(controller:controller),if(loading)const Align(alignment:Alignment.topCenter,child:LinearProgressIndicator(minHeight:2,color:Color(0xFFFF70AA))),if(error!=null)Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Text(error!),FilledButton(onPressed:()=>controller.reload(),child:const Text('Повторить'))]))]));
}
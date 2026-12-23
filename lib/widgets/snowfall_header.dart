import 'dart:math' as math;
import 'package:flutter/material.dart';
class SnowfallHeader extends StatefulWidget {const SnowfallHeader({super.key});@override State<SnowfallHeader> createState()=>_SnowfallHeaderState();}
class _SnowfallHeaderState extends State<SnowfallHeader> with SingleTickerProviderStateMixin{
 late final AnimationController c=AnimationController(vsync:this,duration:const Duration(seconds:9))..repeat();
 @override void dispose(){c.dispose();super.dispose();}
 @override Widget build(BuildContext context)=>SizedBox(height:19,width:double.infinity,child:AnimatedBuilder(animation:c,builder:(_,__)=>CustomPaint(painter:_SnowPainter(c.value))));
}
class _SnowPainter extends CustomPainter{
 const _SnowPainter(this.p);final double p;
 @override void paint(Canvas canvas,Size s){final paint=Paint()..color=const Color(0xBFEAF4FF);for(var i=0;i<30;i++){final seed=i*37.17;final x=(seed*13.7)%s.width;final speed=.45+(i%5)*.13;final y=((p*s.height*speed*2.8+seed)%(s.height+5))-2;final dx=math.sin(p*math.pi*2+seed)*2.4;canvas.drawCircle(Offset(x+dx,y),.65+(i%3)*.32,paint);}}
 @override bool shouldRepaint(covariant _SnowPainter old)=>old.p!=p;
}
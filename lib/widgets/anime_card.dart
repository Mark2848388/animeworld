import 'package:flutter/material.dart';
import '../models/anime.dart';
import 'anime_cover.dart';

class AnimeCard extends StatelessWidget {
  const AnimeCard({super.key, required this.anime, required this.onTap, this.width = 132});
  final Anime anime;
  final VoidCallback onTap;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: InkWell(
      borderRadius: BorderRadius.circular(16), onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(borderRadius: BorderRadius.circular(16), child: AspectRatio(aspectRatio: 0.69, child: Stack(fit: StackFit.expand, children: [
          AnimeCover(url: anime.cover),
          if (anime.score > 0) Positioned(left: 7, top: 7, child: Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4), decoration: BoxDecoration(color: Colors.black.withOpacity(.72), borderRadius: BorderRadius.circular(20)), child: Row(children: [const Icon(Icons.star, color: Color(0xFFFFC857), size: 13), const SizedBox(width: 3), Text(anime.score.toStringAsFixed(1), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700))]))),
        ]))),
        const SizedBox(height: 8), Text(anime.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, height: 1.25)),
        const SizedBox(height: 3), Text(anime.year.isEmpty ? 'Аниме' : anime.year, style: TextStyle(color: Colors.white.withOpacity(.48), fontSize: 11)),
      ]),
    ),
  );
}

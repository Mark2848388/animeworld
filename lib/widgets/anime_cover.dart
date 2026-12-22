import 'package:flutter/material.dart';

class AnimeCover extends StatelessWidget {
  const AnimeCover({super.key, required this.url, this.fit = BoxFit.cover});
  final String url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (url.trim().isEmpty) return _fallback();
    return Image.network(
      url,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      filterQuality: FilterQuality.medium,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          color: const Color(0xFF211B30),
          alignment: Alignment.center,
          child: const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFFF70AA))),
        );
      },
      errorBuilder: (_, __, ___) => _fallback(),
    );
  }

  Widget _fallback() => Container(
    color: const Color(0xFF211B30),
    alignment: Alignment.center,
    child: const Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.movie_creation_outlined, size: 38, color: Color(0xFFFF70AA)),
      SizedBox(height: 6),
      Text('AnimeWorld', style: TextStyle(fontSize: 10, letterSpacing: 1.2, color: Colors.white54)),
    ]),
  );
}

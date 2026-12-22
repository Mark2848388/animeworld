import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

/// Native Android playback via ExoPlayer (through video_player).
/// Only direct media URLs explicitly authorized for third-party playback are accepted.
class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key, this.authorizedStreamUrl, this.animeGoPageUrl = ''});
  final String? authorizedStreamUrl;
  final String animeGoPageUrl;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  VideoPlayerController? controller;
  String? error;

  @override
  void initState() {
    super.initState();
    final raw = widget.authorizedStreamUrl;
    if (raw != null && (raw.startsWith('https://') || raw.startsWith('http://'))) {
      controller = VideoPlayerController.networkUrl(Uri.parse(raw))
        ..initialize().then((_) {
          if (mounted) setState(() {});
        }).catchError((e) {
          if (mounted) setState(() => error = 'Не удалось запустить видео: $e');
        });
    }
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  Future<void> _openAnimeGo() async {
    final uri = Uri.tryParse(widget.animeGoPageUrl);
    if (uri != null && uri.scheme == 'https' && uri.host.endsWith('animego.me')) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Плеер AnimeWorld')),
        backgroundColor: Colors.black,
        body: Center(
          child: controller == null
              ? Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.play_circle_outline_rounded, size: 64, color: Color(0xFFFF70AA)),
                      const SizedBox(height: 18),
                      const Text('Нативный плеер AnimeWorld', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 9),
                      Text(
                        error ?? 'Для нативного воспроизведения нужен прямой HLS, DASH или MP4-поток, который AnimeGO или правообладатель разрешает использовать во внешнем приложении. Ссылка на страницу или iframe не является таким потоком.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white.withOpacity(.65), height: 1.5),
                      ),
                      if (widget.animeGoPageUrl.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        FilledButton.icon(onPressed: _openAnimeGo, icon: const Icon(Icons.open_in_new), label: const Text('Смотреть на AnimeGO')),
                      ],
                      const SizedBox(height: 8),
                      OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Назад')),
                    ],
                  ),
                )
              : controller!.value.isInitialized
                  ? AspectRatio(
                      aspectRatio: controller!.value.aspectRatio,
                      child: Stack(
                        alignment: Alignment.bottomCenter,
                        children: [
                          VideoPlayer(controller!),
                          VideoProgressIndicator(controller!, allowScrubbing: true),
                          Positioned(
                            bottom: 24,
                            child: IconButton.filled(
                              onPressed: () => setState(() => controller!.value.isPlaying ? controller!.pause() : controller!.play()),
                              icon: Icon(controller!.value.isPlaying ? Icons.pause : Icons.play_arrow),
                            ),
                          ),
                        ],
                      ),
                    )
                  : const CircularProgressIndicator(),
        ),
      );
}

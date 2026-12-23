import 'dart:async';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Controls an already initialized, provider-authorized direct video stream.
class NativeVideoSurface extends StatefulWidget {
  const NativeVideoSurface({super.key, required this.controller});
  final VideoPlayerController controller;

  @override
  State<NativeVideoSurface> createState() => _NativeVideoSurfaceState();
}

class _NativeVideoSurfaceState extends State<NativeVideoSurface> {
  bool _controlsVisible = true;
  Timer? _hideTimer;
  double _speed = 1;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_refresh);
    _scheduleHide();
  }

  @override
  void didUpdateWidget(covariant NativeVideoSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_refresh);
      widget.controller.addListener(_refresh);
    }
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && widget.controller.value.isPlaying) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  void _showControls() {
    setState(() => _controlsVisible = true);
    _scheduleHide();
  }

  Future<void> _seek(Duration offset) async {
    final value = widget.controller.value;
    final target = value.position + offset;
    final max = value.duration;
    await widget.controller.seekTo(
      target < Duration.zero ? Duration.zero : (target > max ? max : target),
    );
    _showControls();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    widget.controller.removeListener(_refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final value = controller.value;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _showControls,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Center(
            child: AspectRatio(
              aspectRatio: value.aspectRatio > 0 ? value.aspectRatio : 16 / 9,
              child: VideoPlayer(controller),
            ),
          ),
          if (_controlsVisible)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: .48),
                      Colors.transparent,
                      Colors.black.withValues(alpha: .72),
                    ],
                    stops: const [0, .48, 1],
                  ),
                ),
                child: Column(
                  children: [
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          tooltip: 'Назад на 10 секунд',
                          onPressed: () => _seek(const Duration(seconds: -10)),
                          icon: const Icon(Icons.replay_10, size: 34),
                          color: Colors.white,
                        ),
                        const SizedBox(width: 22),
                        IconButton.filled(
                          onPressed: () {
                            if (value.isPlaying) {
                              controller.pause();
                            } else {
                              controller.play();
                              _scheduleHide();
                            }
                            _showControls();
                          },
                          iconSize: 34,
                          icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow),
                        ),
                        const SizedBox(width: 22),
                        IconButton(
                          tooltip: 'Вперёд на 10 секунд',
                          onPressed: () => _seek(const Duration(seconds: 10)),
                          icon: const Icon(Icons.forward_10, size: 34),
                          color: Colors.white,
                        ),
                      ],
                    ),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                      child: Row(
                        children: [
                          Text(_format(value.position), style: const TextStyle(color: Colors.white, fontSize: 12)),
                          Expanded(
                            child: VideoProgressIndicator(
                              controller,
                              allowScrubbing: true,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                              colors: const VideoProgressColors(
                                playedColor: Color(0xFFFF70AA),
                                bufferedColor: Colors.white38,
                                backgroundColor: Colors.white24,
                              ),
                            ),
                          ),
                          Text(_format(value.duration), style: const TextStyle(color: Colors.white, fontSize: 12)),
                          const SizedBox(width: 8),
                          PopupMenuButton<double>(
                            tooltip: 'Скорость',
                            initialValue: _speed,
                            onSelected: (speed) {
                              setState(() => _speed = speed);
                              controller.setPlaybackSpeed(speed);
                              _showControls();
                            },
                            itemBuilder: (_) => <double>[0.75, 1.0, 1.25, 1.5, 2.0]
                                .map((speed) => PopupMenuItem(
                                      value: speed,
                                      child: Text('${speed}x'),
                                    ))
                                .toList(),
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text('${_speed}x', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _format(Duration duration) {
    final seconds = duration.inSeconds;
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final rest = seconds % 60;
    String two(int value) => value.toString().padLeft(2, '0');
    return hours > 0 ? '${hours}:${two(minutes)}:${two(rest)}' : '${two(minutes)}:${two(rest)}';
  }
}

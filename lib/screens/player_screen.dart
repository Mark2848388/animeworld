import 'dart:async';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import '../data/video_source_service.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({
    super.key,
    this.authorizedStreamUrl,
    this.animeTitle = '',
    this.altTitles = const [],
  });

  final String? authorizedStreamUrl;
  final String animeTitle;
  final List<String> altTitles;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late final Player _player;
  late final VideoController _videoController;
  final TextEditingController _urlController = TextEditingController();
  StreamSubscription<String>? _errorSubscription;
  String? _error;
  String? _sourceLabel;
  final VideoSourceService _sourceService = VideoSourceService();
  List<VideoSource> _sources = [];
  bool _searchingSources = false;
  bool _loading = false;
  bool _fullscreen = false;
  double _rate = 1.0;

  @override
  void initState() {
    super.initState();
    _player = Player(configuration: const PlayerConfiguration(title: 'AnimeWorld Player'));
    _videoController = VideoController(_player);
    _errorSubscription = _player.stream.error.listen((message) {
      if (mounted) setState(() => _error = message);
    });
    final initial = widget.authorizedStreamUrl?.trim() ?? '';
    if (initial.isNotEmpty) {
      _urlController.text = initial;
      WidgetsBinding.instance.addPostFrameCallback((_) => _playUrl(initial));
    } else if (widget.animeTitle.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _discoverSources());
    }
  }

  Future<void> _discoverSources() async {
    if (!mounted) return;
    setState(() { _searchingSources = true; _error = null; });
    try {
      final results = await _sourceService.search(widget.animeTitle, widget.altTitles);
      if (mounted) setState(() => _sources = results);
    } catch (_) {
      if (mounted) setState(() => _error = 'Не удалось найти открытые видеоисточники. Проверь интернет и повтори поиск.');
    } finally {
      if (mounted) setState(() => _searchingSources = false);
    }
  }

  Future<void> _playUrl(String value) async {
    final uri = Uri.tryParse(value.trim());
    if (uri == null || !{'http', 'https'}.contains(uri.scheme) || uri.host.isEmpty) {
      setState(() => _error = 'Введи корректную HTTP/HTTPS-ссылку на видео или HLS-плейлист (.m3u8).');
      return;
    }
    await _openSource(value.trim(), label: uri.host);
  }

  Future<void> _pickVideo() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.video, allowMultiple: false, withData: false,
      );
      if (result == null || result.files.isEmpty) return;
      final path = result.files.single.path;
      if (path == null || path.isEmpty) {
        setState(() => _error = 'Не удалось получить доступ к выбранному файлу.');
        return;
      }
      await _openSource(path, label: result.files.single.name);
    } catch (e) {
      if (mounted) setState(() => _error = 'Не удалось открыть файл: $e');
    }
  }

  Future<void> _openSource(String source, {required String label, bool tryNext = false}) async {
    setState(() { _loading = true; _error = null; _sourceLabel = label; });
    var opened = false;
    try {
      await _player.open(Media(source), play: true);
      opened = true;
    } catch (error) {
      if (tryNext) {
        final index = _sources.indexWhere((item) => item.url == source);
        for (var i = index + 1; i < _sources.length; i++) {
          try {
            await _player.open(Media(_sources[i].url), play: true);
            if (mounted) setState(() { _sourceLabel = _sources[i].provider; _error = null; });
            opened = true;
            break;
          } catch (_) {}
        }
      }
      if (!opened && mounted) setState(() => _error = 'Не удалось открыть источник. ' + error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleFullscreen() async {
    setState(() => _fullscreen = !_fullscreen);
    if (_fullscreen) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      await SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight,
      ]);
    } else {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    }
  }

  Future<void> _showTracks({required bool subtitles}) async {
    if (!mounted) return;
    if (subtitles) {
      final tracks = _player.state.tracks.subtitle;
      await showModalBottomSheet<void>(context: context, backgroundColor: const Color(0xFF17131F), showDragHandle: true,
        builder: (sheetContext) => SafeArea(child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(18), children: [
          const Text('Субтитры', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          ListTile(title: const Text('Выключить'), onTap: () async { await _player.setSubtitleTrack(SubtitleTrack.no()); if(sheetContext.mounted) Navigator.pop(sheetContext); }),
          ...tracks.map((track) => ListTile(title: Text((track.title ?? '').isEmpty ? (track.language ?? 'Субтитры') : track.title!), subtitle: (track.language ?? '').isEmpty ? null : Text(track.language!), onTap: () async { await _player.setSubtitleTrack(track); if(sheetContext.mounted) Navigator.pop(sheetContext); })),
          if(tracks.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('Субтитры не обнаружены.')),
        ])));
    } else {
      final tracks = _player.state.tracks.audio;
      await showModalBottomSheet<void>(context: context, backgroundColor: const Color(0xFF17131F), showDragHandle: true,
        builder: (sheetContext) => SafeArea(child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(18), children: [
          const Text('Аудиодорожка', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          ListTile(title: const Text('Автоматически'), onTap: () async { await _player.setAudioTrack(AudioTrack.auto()); if(sheetContext.mounted) Navigator.pop(sheetContext); }),
          ...tracks.map((track) => ListTile(title: Text((track.title ?? '').isEmpty ? (track.language ?? 'Аудио') : track.title!), subtitle: (track.language ?? '').isEmpty ? null : Text(track.language!), onTap: () async { await _player.setAudioTrack(track); if(sheetContext.mounted) Navigator.pop(sheetContext); })),
          if(tracks.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('Аудиодорожки не обнаружены.')),
        ])));
    }
  }

  Future<void> _pickSubtitle() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['srt', 'ass', 'ssa', 'vtt'],
      withData: false,
    );
    if (result == null || result.files.isEmpty) return;
    final path = result.files.single.path;
    if (path == null) return;
    await _player.setSubtitleTrack(SubtitleTrack.uri(path, title: result.files.single.name));
  }

  @override
  void dispose() {
    _errorSubscription?.cancel();
    _urlController.dispose();
    _sourceService.dispose();
    _player.dispose();
    if (_fullscreen) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final playing = _player.stream.playing;
    final position = _player.stream.position;
    final duration = _player.stream.duration;
    return PopScope(
      canPop: !_fullscreen,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _fullscreen) _toggleFullscreen();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF08080D),
        appBar: _fullscreen ? null : AppBar(
          title: const Text('AnimeWorld Player', style: TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            IconButton(tooltip: 'Аудиодорожки', onPressed: () => _showTracks(subtitles: false),
              icon: const Icon(Icons.audiotrack_rounded)),
            IconButton(tooltip: 'Субтитры', onPressed: () => _showTracks(subtitles: true),
              icon: const Icon(Icons.subtitles_rounded)),
          ],
        ),
        body: SafeArea(
          top: !_fullscreen,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                width: double.infinity,
                color: Colors.black,
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(fit: StackFit.expand, children: [
                    Video(controller: _videoController, controls: NoVideoControls, fit: BoxFit.contain),
                    if (_loading) const Center(child: CircularProgressIndicator(color: Color(0xFFFF70AA))),
                    if (_sourceLabel == null && !_loading)
                      Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Container(
                          width: 66, height: 66,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFFFF4F9A).withOpacity(.14),
                            border: Border.all(color: const Color(0x66FF70AA)),
                          ),
                          child: const Icon(Icons.play_arrow_rounded, size: 38, color: Color(0xFFFF70AA)),
                        ),
                        const SizedBox(height: 12),
                        Text(widget.animeTitle.isEmpty ? 'Твой экран просмотра' : widget.animeTitle,
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text('Выбери видеофайл или вставь ссылку',
                          style: TextStyle(color: Colors.white.withOpacity(.48), fontSize: 12)),
                      ])),
                    Positioned(
                      right: 10, top: 8,
                      child: IconButton.filledTonal(
                        tooltip: _fullscreen ? 'Выйти из полного экрана' : 'Полный экран',
                        onPressed: _toggleFullscreen,
                        icon: Icon(_fullscreen ? Icons.fullscreen_exit : Icons.fullscreen),
                      ),
                    ),
                  ]),
                ),
              ),
              if (!_fullscreen) Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
                  children: [
                    Text(widget.animeTitle.isEmpty ? 'Смотреть в AnimeWorld' : widget.animeTitle,
                      style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 7),
                    Text('Собственный плеер • открытые видеобиблиотеки',
                      style: TextStyle(color: Colors.white.withOpacity(.48), fontSize: 12)),
                    const SizedBox(height: 20),
                    if (_searchingSources) ...[
                      const SizedBox(height: 8),
                      const LinearProgressIndicator(minHeight: 2, color: Color(0xFFFF70AA)),
                      const SizedBox(height: 8),
                      Text('Ищем видео в Internet Archive и открытых медиатеках…',
                        style: TextStyle(color: Colors.white.withOpacity(.48), fontSize: 12)),
                    ],
                    if (!_searchingSources && _sources.isEmpty && widget.animeTitle.isNotEmpty) ...[
                      Card(
                        color: const Color(0xFF171725),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Row(children: [
                              Icon(Icons.travel_explore_rounded, color: Color(0xFFB58BFF)),
                              SizedBox(width: 8),
                              Text('Видео не найдено', style: TextStyle(fontWeight: FontWeight.w900)),
                            ]),
                            const SizedBox(height: 7),
                            Text('Каталог нашёл аниме, но открытые медиатеки не выдали подходящий видеофайл. Это не ошибка кнопки просмотра.',
                              style: TextStyle(color: Colors.white.withOpacity(.62), fontSize: 12, height: 1.4)),
                            const SizedBox(height: 10),
                            ..._sourceService.diagnostics.entries.where((entry) => entry.key != 'Проверенные названия').map((entry) =>
                              Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(entry.key + ': ' + entry.value,
                                style: TextStyle(color: Colors.white.withOpacity(.62), fontSize: 11)))),
                            if (_sourceService.diagnostics['Проверенные названия'] != null)
                              Text('Запросы: ' + _sourceService.diagnostics['Проверенные названия']!,
                                style: TextStyle(color: Colors.white.withOpacity(.42), fontSize: 10)),
                          ]),
                        ),
                      ),
                      OutlinedButton.icon(onPressed: _discoverSources, icon: const Icon(Icons.refresh_rounded), label: const Text('Повторить поиск')),
                    ],
                    if (_sources.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      const Text('НАЙДЕННЫЕ ВИДЕОИСТОЧНИКИ',
                        style: TextStyle(fontSize: 11, letterSpacing: 1.3, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Text('Internet Archive — основной источник; далее открытые медиатеки. Лицензия указана по данным загрузчика.',
                        style: TextStyle(color: Colors.white.withOpacity(.42), fontSize: 11, height: 1.4)),
                      const SizedBox(height: 8),
                      ..._sources.map((source) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(color: const Color(0xFF17131F), borderRadius: BorderRadius.circular(14)),
                        child: ListTile(
                          dense: true,
                          leading: const Icon(Icons.play_circle_outline_rounded, color: Color(0xFFFF70AA)),
                          title: Text(source.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          subtitle: Text('${source.provider} · ${source.licence}', maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Colors.white.withOpacity(.45), fontSize: 10)),
                          trailing: const Icon(Icons.play_arrow_rounded),
                          onTap: () => _openSource(source.url, label: source.provider, tryNext: true),
                        ),
                      )),
                    ],
                    TextField(
                      controller: _urlController,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.go,
                      onSubmitted: _playUrl,
                      decoration: InputDecoration(
                        hintText: 'https://example.com/video.m3u8',
                        prefixIcon: const Icon(Icons.link_rounded),
                        suffixIcon: IconButton(
                          tooltip: 'Запустить ссылку',
                          onPressed: () => _playUrl(_urlController.text),
                          icon: const Icon(Icons.play_circle_fill_rounded, color: Color(0xFFFF70AA), size: 28),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 54,
                      child: FilledButton.icon(
                        onPressed: _pickVideo,
                        icon: const Icon(Icons.video_library_rounded),
                        label: const Text('Выбрать видео на устройстве'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFF4F9A),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ),
                    if (_sourceLabel != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF17131F),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0x33FF70AA)),
                        ),
                        child: Row(children: [
                          const Icon(Icons.play_circle_outline, color: Color(0xFFFF70AA)),
                          const SizedBox(width: 10),
                          Expanded(child: Text(_sourceLabel!, maxLines: 1, overflow: TextOverflow.ellipsis)),
                          IconButton(onPressed: () => _showTracks(subtitles: false), icon: const Icon(Icons.audiotrack)),
                          IconButton(onPressed: () => _showTracks(subtitles: true), icon: const Icon(Icons.subtitles)),
                        ]),
                      ),
                    ],
                    const SizedBox(height: 18),
                    _playbackControls(playing, position, duration),
                    const SizedBox(height: 16),
                    Row(children: [
                      Expanded(child: OutlinedButton.icon(
                        onPressed: _pickSubtitle,
                        icon: const Icon(Icons.subtitles_outlined),
                        label: const Text('Добавить субтитры'),
                      )),
                      const SizedBox(width: 10),
                      PopupMenuButton<double>(
                        initialValue: _rate,
                        onSelected: (value) {
                          setState(() => _rate = value);
                          _player.setRate(value);
                        },
                        itemBuilder: (_) => [0.75, 1.0, 1.25, 1.5, 1.75, 2.0]
                          .map((value) => PopupMenuItem(value: value, child: Text('${value}×')))
                          .toList(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                          decoration: BoxDecoration(color: const Color(0xFF17131F), borderRadius: BorderRadius.circular(14)),
                          child: Text('${_rate}×', style: const TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ]),
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: const Color(0x33FF5252), borderRadius: BorderRadius.circular(14)),
                        child: Text(_error!, style: const TextStyle(color: Color(0xFFFFB4B4))),
                      ),
                    ],
                    const SizedBox(height: 22),
                    Text('Поддержка зависит от источника. Плеер открывает локальные видео и доступные прямые MP4/HLS-ссылки; защищённые сайты и их внутренние потоки не извлекаются.',
                      style: TextStyle(color: Colors.white.withOpacity(.38), height: 1.5, fontSize: 11)),
                  ],
                ),
              ),
              if (_fullscreen) Expanded(child: Center(child: _playbackControls(playing, position, duration))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _playbackControls(Stream<bool> playing, Stream<Duration> position, Stream<Duration> duration) {
    return StreamBuilder<Duration>(
      stream: duration,
      initialData: _player.state.duration,
      builder: (context, durationSnapshot) {
        final total = durationSnapshot.data ?? Duration.zero;
        return StreamBuilder<Duration>(
          stream: position,
          initialData: _player.state.position,
          builder: (context, positionSnapshot) {
            final current = positionSnapshot.data ?? Duration.zero;
            final max = total.inMilliseconds > 0 ? total.inMilliseconds.toDouble() : 1.0;
            final value = current.inMilliseconds.clamp(0, max.toInt()).toDouble();
            return Column(children: [
              Slider(
                value: value, max: max,
                activeColor: const Color(0xFFFF70AA),
                inactiveColor: Colors.white12,
                onChanged: total == Duration.zero ? null : (v) => _player.seek(Duration(milliseconds: v.round())),
              ),
              Row(children: [
                Text(_format(current), style: const TextStyle(fontSize: 11, color: Colors.white70)),
                const Spacer(),
                StreamBuilder<bool>(
                  stream: playing,
                  initialData: _player.state.playing,
                  builder: (context, snapshot) => IconButton.filled(
                    onPressed: () => _player.playOrPause(),
                    icon: Icon(snapshot.data == true ? Icons.pause_rounded : Icons.play_arrow_rounded),
                  ),
                ),
                const Spacer(),
                Text(_format(total), style: const TextStyle(fontSize: 11, color: Colors.white70)),
              ]),
            ]);
          },
        );
      },
    );
  }

  String _format(Duration value) {
    String two(int v) => v.toString().padLeft(2, '0');
    final h = value.inHours;
    final m = value.inMinutes.remainder(60);
    final s = value.inSeconds.remainder(60);
    return h > 0 ? '${two(h)}:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }
}

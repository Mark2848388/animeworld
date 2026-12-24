import 'package:flutter/material.dart';
import '../data/external_player_service.dart';
import 'embed_player_screen.dart';

class ProviderSearchScreen extends StatefulWidget {
  const ProviderSearchScreen({
    super.key,
    required this.animeTitle,
    this.altTitles = const [],
  });

  final String animeTitle;
  final List<String> altTitles;

  @override
  State<ProviderSearchScreen> createState() => _ProviderSearchScreenState();
}

class _ProviderSearchScreenState extends State<ProviderSearchScreen> {
  final _api = ExternalPlayerService();
  List<WatchEpisode> _episodes = [];
  int? _aniListId;
  bool _loading = true;
  String? _error;
  String _track = 'sub';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final id = await _api.resolveId(
        title: widget.animeTitle,
        alternatives: widget.altTitles,
      );
      final episodes = await _api.episodesById(id);
      if (!mounted) return;
      setState(() {
        _aniListId = id;
        _episodes = episodes;
      });
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _open(String provider, String url, int episode) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EmbedPlayerScreen(
          title: '${widget.animeTitle} · серия $episode',
          provider: provider,
          url: url,
        ),
      ),
    );
  }

  Future<void> _openProvider(int episode, String provider, {int server = 1}) async {
    final id = _aniListId;
    if (id == null) return;
    final url = switch (provider) {
      'Kuroko' => _api.kurokoEmbed(id, episode, _track, server: server),
      'Aniweeb' => _api.aniweebEmbed(id, episode, _track, server: server),
      _ => _api.aniPmEmbed(id, episode, _track),
    };
    _open(provider == 'Kuroko' ? 'Kuroko · сервер $server' : provider, url, episode);
  }

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text(
            'Источники просмотра',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          children: [
            Text(
              widget.animeTitle,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              'Выбери серию, язык и источник. Видео открывается внутри AnimeWorld.',
              style: TextStyle(color: Colors.white.withOpacity(.58), fontSize: 12),
            ),
            const SizedBox(height: 18),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'sub', label: Text('Субтитры')),
                ButtonSegment(value: 'dub', label: Text('Дубляж')),
              ],
              selected: {_track},
              onSelectionChanged: (value) => setState(() => _track = value.first),
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              ),
            if (_error != null)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0x22FF5252),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(_error!, style: const TextStyle(color: Color(0xFFFFB4B4))),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Повторить'),
                    ),
                  ],
                ),
              ),
            if (!_loading && _error == null && _episodes.isNotEmpty) ...[
              Text(
                '${_episodes.length} серий в доступных каталогах',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              ..._episodes.map(_episodeCard),
            ],
            const SizedBox(height: 14),
            Text(
              'Наличие серий и дорожек зависит от источника. Если один сервер не запустится, попробуй другой.',
              style: TextStyle(color: Colors.white.withOpacity(.38), fontSize: 10, height: 1.4),
            ),
          ],
        ),
      );

  Widget _episodeCard(WatchEpisode episode) {
    final available = _track == 'sub' ? episode.subAvailable : episode.dubAvailable;
    final aniPmUrl = _track == 'sub' ? episode.subUrl : episode.dubUrl;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFF171725),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Серия ${episode.number}${episode.title.isNotEmpty ? ' · ${episode.title}' : ''}',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 9),
          if (!available)
            const Text(
              'Выбранная дорожка не отмечена как доступная.',
              style: TextStyle(color: Colors.white54, fontSize: 11),
            )
          else
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                if (aniPmUrl != null)
                  ActionChip(
                    avatar: const Icon(Icons.play_arrow, size: 16),
                    label: const Text('ani.pm'),
                    onPressed: () => _open('ani.pm', aniPmUrl, episode.number),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.play_arrow, size: 16),
                  label: const Text('Kuroko · 1'),
                  onPressed: () => _openProvider(episode.number, 'Kuroko', server: 1),
                ),
                ActionChip(
                  avatar: const Icon(Icons.play_arrow, size: 16),
                  label: const Text('Kuroko · 2'),
                  onPressed: () => _openProvider(episode.number, 'Kuroko', server: 2),
                ),
                ActionChip(
                  avatar: const Icon(Icons.play_arrow, size: 16),
                  label: const Text('Aniweeb'),
                  onPressed: () => _openProvider(episode.number, 'Aniweeb'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

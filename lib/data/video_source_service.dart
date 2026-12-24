import 'dart:convert';
import 'package:http/http.dart' as http;

/// A directly playable public-media file. Licence information is the uploader's
/// declaration; users should still check the item page before redistributing it.
class VideoSource {
  const VideoSource({
    required this.provider,
    required this.title,
    required this.url,
    required this.licence,
    required this.pageUrl,
  });

  final String provider;
  final String title;
  final String url;
  final String licence;
  final String pageUrl;
}

class VideoSourceService {
  VideoSourceService({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;
  final Map<String, String> diagnostics = {};

  Future<List<VideoSource>> search(String title, List<String> altTitles) async {
    diagnostics.clear();
    final queries = <String>{title.trim(), ...altTitles.map((e) => e.trim())}
        .where((e) => e.length >= 2)
        .take(8)
        .toList();
    final found = <String, VideoSource>{};

    // Primary source: Internet Archive. Then open-media fallbacks.
    for (final query in queries) {
      try {
        for (final source in await _searchArchive(query)) {
          found.putIfAbsent(source.url, () => source);
        }
      } catch (error) { diagnostics['Internet Archive'] = 'Ошибка запроса: ' + error.toString(); }
    }
    diagnostics.putIfAbsent('Internet Archive', () => found.values.any((s) => s.provider == 'Internet Archive') ? 'Видео найдены' : 'Совпадений нет');
    if (found.length < 8) {
      for (final query in queries.take(2)) {
        try {
          for (final source in await _searchCommons(query)) {
            found.putIfAbsent(source.url, () => source);
          }
        } catch (error) { diagnostics['Wikimedia Commons'] = 'Ошибка запроса: ' + error.toString(); }
      }
    }
    diagnostics.putIfAbsent('Wikimedia Commons', () => found.values.any((s) => s.provider == 'Wikimedia Commons') ? 'Видео найдены' : 'Совпадений нет');
    if (found.length < 12) {
      for (final query in queries.take(2)) {
        try {
          for (final source in await _searchPeerTube(query)) {
            found.putIfAbsent(source.url, () => source);
          }
        } catch (error) { diagnostics['PeerTube'] = 'Ошибка запроса: ' + error.toString(); }
      }
    }
    diagnostics.putIfAbsent('PeerTube', () => found.values.any((s) => s.provider.startsWith('PeerTube')) ? 'Видео найдены' : 'Совпадений нет');
    diagnostics['Проверенные названия'] = queries.join(' · ');
    return found.values.take(24).toList();
  }

  Future<List<VideoSource>> _searchArchive(String query) async {
    final escaped = query.replaceAll('"', r'\"');
    final uri = Uri.https('archive.org', '/advancedsearch.php', {
      'q': 'title:"$escaped" AND mediatype:movies',
      'fl[]': 'identifier,title',
      'rows': '8',
      'page': '1',
      'output': 'json',
    });
    final response = await _get(uri);
    final docs = ((jsonDecode(response.body)['response']?['docs']) as List?) ?? [];
    final results = <VideoSource>[];
    for (final raw in docs.take(8)) {
      if (raw is! Map) continue;
      final id = (raw['identifier'] ?? '').toString();
      if (id.isEmpty) continue;
      try {
        final metadataResponse = await _get(Uri.https('archive.org', '/metadata/$id'));
        final data = jsonDecode(metadataResponse.body) as Map<String, dynamic>;
        final meta = (data['metadata'] as Map?) ?? {};
        final licence = _licenceText(meta);
        if (!_isOpenLicence(licence)) continue;
        final files = (data['files'] as List?) ?? [];
        final candidates = files.whereType<Map>().where((f) {
          final name = (f['name'] ?? '').toString().toLowerCase();
          final format = (f['format'] ?? '').toString().toLowerCase();
          final playable = RegExp(r'\.(mp4|m4v|webm|ogv)$').hasMatch(name) ||
              format.contains('mpeg4') || format.contains('webm') ||
              format.contains('ogg video') || format.contains('matroska');
          return playable && !name.contains('_thumb') &&
              (f['source'] == null || f['source'] == 'original');
        }).toList();
        if (candidates.isEmpty) continue;
        candidates.sort((a, b) {
          final aMp4 = (a['name'] ?? '').toString().toLowerCase().endsWith('.mp4') ? 0 : 1;
          final bMp4 = (b['name'] ?? '').toString().toLowerCase().endsWith('.mp4') ? 0 : 1;
          return aMp4.compareTo(bMp4);
        });
        final fileName = (candidates.first['name'] ?? '').toString();
        if (fileName.isEmpty) continue;
        results.add(VideoSource(
          provider: 'Internet Archive',
          title: (raw['title'] ?? id).toString(),
          url: 'https://archive.org/download/$id/${Uri.encodeComponent(fileName)}',
          licence: licence,
          pageUrl: 'https://archive.org/details/$id',
        ));
      } catch (_) {}
    }
    return results;
  }

  Future<List<VideoSource>> _searchCommons(String query) async {
    final uri = Uri.https('commons.wikimedia.org', '/w/api.php', {
      'action': 'query',
      'generator': 'search',
      'gsrsearch': 'filetype:video "$query"',
      'gsrnamespace': '6',
      'gsrlimit': '8',
      'prop': 'imageinfo',
      'iiprop': 'url|extmetadata',
      'format': 'json',
    });
    final response = await _get(uri);
    final pages = (jsonDecode(response.body)['query']?['pages'] as Map?) ?? {};
    final results = <VideoSource>[];
    for (final raw in pages.values) {
      if (raw is! Map) continue;
      final infoList = raw['imageinfo'] as List?;
      if (infoList == null || infoList.isEmpty || infoList.first is! Map) continue;
      final info = infoList.first as Map;
      final url = (info['url'] ?? '').toString();
      if (!RegExp(r'\.(mp4|webm|ogv)(?:$|\?)', caseSensitive: false).hasMatch(url)) continue;
      final ext = (info['extmetadata'] as Map?) ?? {};
      final licence = [
        ((ext['LicenseShortName'] as Map?)?['value'] ?? '').toString(),
        ((ext['LicenseUrl'] as Map?)?['value'] ?? '').toString(),
      ].where((e) => e.isNotEmpty).join(' · ');
      if (!_isOpenLicence(licence)) continue;
      final pageId = (raw['pageid'] ?? '').toString();
      results.add(VideoSource(
        provider: 'Wikimedia Commons',
        title: (raw['title'] ?? 'Видеофайл').toString().replaceFirst('File:', ''),
        url: url,
        licence: licence,
        pageUrl: 'https://commons.wikimedia.org/?curid=$pageId',
      ));
    }
    return results;
  }

  Future<List<VideoSource>> _searchPeerTube(String query) async {
    final instancesUri = Uri.https('instances.joinpeertube.org', '/api/v1/instances', {
      'count': '6',
      'sort': '-totalUsers',
    });
    final instancesResponse = await _get(instancesUri);
    final rows = (jsonDecode(instancesResponse.body)['data'] as List?) ?? [];
    final hosts = rows.take(6).map((e) => (e['host'] ?? '').toString())
        .where((h) => h.isNotEmpty && !h.contains('/')).toList();
    final results = <VideoSource>[];
    for (final host in hosts) {
      try {
        final uri = Uri.https(host, '/api/v1/search/videos', {
          'search': query,
          'count': '5',
          'sort': '-match',
        });
        final response = await _get(uri);
        final videos = (jsonDecode(response.body)['data'] as List?) ?? [];
        for (final video in videos) {
          if (video is! Map) continue;
          // PeerTube returns licence as an object: {"id": 2, "label": "..."}.
          // Older instances may still return a scalar, so support both shapes.
          final licenceRaw = video['licence'];
          final licenceId = licenceRaw is Map
              ? int.tryParse((licenceRaw['id'] ?? '').toString()) ?? 0
              : int.tryParse((licenceRaw ?? '').toString()) ?? 0;
          if (licenceId < 2 || licenceId > 8) continue;
          final licence = _peerTubeLicence(licenceId);
          final files = (video['files'] as List?) ?? [];
          String videoUrl = '';
          for (final file in files) {
            if (file is! Map) continue;
            final candidate = (file['fileUrl'] ?? file['fileDownloadUrl'] ?? '').toString();
            if (candidate.startsWith('https://')) { videoUrl = candidate; break; }
          }
          if (videoUrl.isEmpty) {
            final playlists = (video['streamingPlaylists'] as List?) ?? [];
            for (final playlist in playlists) {
              if (playlist is! Map) continue;
              final playlistUrl = (playlist['playlistUrl'] ?? '').toString();
              if (playlistUrl.startsWith('https://')) {
                videoUrl = playlistUrl;
                break;
              }
              final playlistFiles = (playlist['files'] as List?) ?? [];
              for (final file in playlistFiles) {
                if (file is! Map) continue;
                final candidate = (file['fileUrl'] ?? '').toString();
                if (candidate.startsWith('https://')) {
                  videoUrl = candidate;
                  break;
                }
              }
              if (videoUrl.isNotEmpty) break;
            }
          }
          if (!videoUrl.startsWith('https://')) continue;
          final uuid = (video['uuid'] ?? '').toString();
          results.add(VideoSource(
            provider: 'PeerTube · $host',
            title: (video['name'] ?? 'Видео').toString(),
            url: videoUrl,
            licence: licence,
            pageUrl: uuid.isEmpty ? 'https://$host' : 'https://$host/videos/watch/$uuid',
          ));
        }
      } catch (_) {}
      if (results.length >= 8) break;
    }
    return results;
  }

  Future<http.Response> _get(Uri uri) async {
    final response = await _client.get(uri, headers: const {
      'Accept': 'application/json',
      'User-Agent': 'AnimeWorld/1.2 (Android open-media search)',
    }).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw Exception('HTTP ${response.statusCode}');
    }
    return response;
  }

  String _licenceText(Map metadata) {
    final values = [
      metadata['licenseurl'],
      metadata['license'],
      metadata['rights'],
    ].where((e) => e != null && e.toString().trim().isNotEmpty);
    return values.map((e) => e.toString()).join(' · ');
  }

  bool _isOpenLicence(String value) {
    final v = value.toLowerCase();
    return v.contains('creativecommons.org/licenses') ||
        v.contains('creativecommons.org/publicdomain') ||
        v.contains('public domain') ||
        v.contains('cc0');
  }

  String _peerTubeLicence(int id) {
    const names = {
      2: 'CC BY', 3: 'CC BY-SA', 4: 'CC BY-ND',
      5: 'CC BY-NC', 6: 'CC BY-NC-SA',
      7: 'CC BY-NC-ND', 8: 'Public Domain',
    };
    return names[id] ?? 'Неизвестная лицензия';
  }

  void dispose() => _client.close();
}

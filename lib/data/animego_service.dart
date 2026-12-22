import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;
import '../models/anime.dart';

/// AnimeGO catalogue adapter. Reads public search-result pages and poster URLs;
/// it does not inspect or bypass protected video-player internals.
class AnimeGoService {
  static const _base = 'https://animego.me';
  final http.Client _client;

  AnimeGoService({http.Client? client}) : _client = client ?? http.Client();

  Future<List<Anime>> search(String query) async {
    final uri = Uri.parse('$_base/search/all').replace(queryParameters: {'q': query});
    final response = await _client.get(uri, headers: const {
      'User-Agent': 'Mozilla/5.0 (Linux; Android 15) AppleWebKit/537.36 Chrome/131.0 Mobile Safari/537.36',
      'Accept': 'text/html,application/xhtml+xml',
      'Accept-Language': 'ru-RU,ru;q=0.9,en;q=0.7',
    }).timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw Exception('AnimeGO недоступен (${response.statusCode}). Попробуй позже.');
    }

    final document = html_parser.parse(response.body);
    final found = <String, Anime>{};
    for (final anchor in document.querySelectorAll('a[href*="/anime/"]')) {
      final href = anchor.attributes['href'];
      if (href == null || href.isEmpty) continue;
      final link = Uri.parse(_base).resolve(href).toString();
      if (!link.startsWith(_base) || link.contains('/player/')) continue;
      if (!RegExp(r'/anime/[^/]*-\d+/?$').hasMatch(Uri.parse(link).path)) continue;

      final image = anchor.querySelector('img') ??
          anchor.parent?.querySelector('img') ??
          anchor.parent?.parent?.querySelector('img');
      final imageUrl = _imageUrl(image);
      final title = _clean(anchor.attributes['title'] ??
          image?.attributes['alt'] ?? anchor.text);
      if (title.isEmpty || title.length < 2) continue;

      final idMatch = RegExp(r'-(\d+)(?:[/?#]|$)').firstMatch(Uri.parse(link).path);
      final id = idMatch == null ? link.hashCode.abs() : int.parse(idMatch.group(1)!);
      final ratingText = _clean(anchor.parent?.text ?? '');
      final ratingMatch = RegExp(r'([0-9][,.][0-9])').firstMatch(ratingText);
      final score = ratingMatch == null
          ? 0.0
          : (double.tryParse(ratingMatch.group(1)!.replaceAll(',', '.')) ?? 0.0);
      found[link] = Anime(
        id: id,
        title: title,
        cover: imageUrl,
        banner: imageUrl,
        score: score,
        animeGoUrl: link,
      );
    }
    return found.values.take(30).toList();
  }

  String _imageUrl(dynamic image) {
    if (image == null) return '';
    final attrs = image.attributes;
    for (final key in ['data-src', 'data-original', 'data-lazy-src', 'src']) {
      final value = attrs[key];
      if (value != null && value.trim().isNotEmpty && !value.startsWith('data:')) {
        return Uri.parse(_base).resolve(value.trim()).toString();
      }
    }
    final srcset = attrs['srcset'];
    if (srcset != null && srcset.trim().isNotEmpty) {
      return Uri.parse(_base).resolve(srcset.split(',').first.trim().split(' ').first).toString();
    }
    return '';
  }

  String _clean(String value) => value
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  void dispose() => _client.close();
}

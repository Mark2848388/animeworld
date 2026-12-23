import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import '../widgets/native_video_surface.dart';
import '../data/animego_service.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Hybrid playback:
/// - authorized direct media URLs use Android's native video_player backend;
/// - AnimeGO episode pages are opened in an embedded WebView so the site's
///   own player and its visible episode/voice controls can work.
/// Protected streams are not extracted and provider restrictions are not bypassed.
class PlayerScreen extends StatefulWidget {
  const PlayerScreen({
    super.key,
    this.authorizedStreamUrl,
    this.animeGoPageUrl = '',
    this.animeTitle = '',
    this.altTitles = const [],
  });
  final String? authorizedStreamUrl;
  final String animeGoPageUrl;
  final String animeTitle;
  final List<String> altTitles;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  VideoPlayerController? _video;
  WebViewController? _web;
  String? _error;
  int _progress = 0;
  bool _webReady = false;
  late String _pageUrl;

  // Conservative ad filtering: block known ad destinations and hide only
  // recognisable advertising containers. Video/CDN hosts remain allowed.
  static const Set<String> _adHosts = {
    'doubleclick.net', 'googlesyndication.com', 'googleadservices.com',
    'adservice.google.com', 'popads.net', 'popcash.net', 'exoclick.com',
    'propellerads.com', 'trafficjunky.net', 'adsterra.com',
    'ad-maven.com', 'onclicka.com', ' RichAds.com'.trim().toLowerCase(),
  };

  bool _isAdHost(Uri uri) {
    final host = uri.host.toLowerCase();
    return _adHosts.any((domain) => host == domain || host.endsWith('.$domain'));
  }

  Future<void> _applyAdFiltering() async {
    final web = _web;
    if (web == null) return;
    try {
      await web.runJavaScript(r\'''(() => {
        if (window.__animeWorldAdFilterInstalled) return;
        window.__animeWorldAdFilterInstalled = true;

        const adSelectors = [
          'ins.adsbygoogle', '.adsbygoogle', '[id^="google_ads"]',
          '[id*="ad-container"]', '[class*="ad-container"]',
          '[id*="advertisement"]', '[class*="advertisement"]',
          '[id*="banner-ad"]', '[class*="banner-ad"]',
          'iframe[src*="doubleclick.net"]',
          'iframe[src*="googlesyndication.com"]',
          'iframe[src*="googleadservices.com"]',
          'iframe[src*="popads.net"]', 'iframe[src*="popcash.net"]'
        ];

        const hideAds = () => {
          document.querySelectorAll(adSelectors.join(',')).forEach((el) => {
            // Never hide a video element or an ancestor containing the player.
            if (el.matches('video') || el.querySelector('video')) return;
            el.style.setProperty('display', 'none', 'important');
            el.setAttribute('data-animeworld-ad-hidden', 'true');
          });
        };

        // Prevent ad scripts from opening extra tabs/popups from the page.
        const originalOpen = window.open;
        window.open = function(url, ...args) {
          try {
            const parsed = new URL(url, location.href);
            const host = parsed.hostname.toLowerCase();
            const blocked = [
              'doubleclick.net', 'googlesyndication.com', 'googleadservices.com',
              'popads.net', 'popcash.net', 'exoclick.com', 'propellerads.com',
              'trafficjunky.net', 'adsterra.com', 'ad-maven.com', 'onclicka.com'
            ].some(domain => host === domain || host.endsWith('.' + domain));
            if (blocked) return null;
          } catch (_) { return null; }
          return originalOpen.call(window, url, ...args);
        };

        hideAds();
        new MutationObserver(hideAds).observe(document.documentElement, {
          childList: true, subtree: true
        });
      })();\''');
    } catch (_) {
      // Some pages disable script execution in embedded frames; playback continues.
    }
  }

  bool get _hasPage => _isAnimeGoPage(Uri.tryParse(_pageUrl));

  bool _isAnimeGoPage(Uri? uri) {
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return false;
    final host = uri.host.toLowerCase();
    return host == 'animego.me' || host.endsWith('.animego.me') ||
        host == 'animego.org' || host.endsWith('.animego.org');
  }

  @override
  void initState() {
    super.initState();
    _pageUrl = widget.animeGoPageUrl;
    _startPlayback();
  }

  Future<void> _startPlayback() async {
    final raw = widget.authorizedStreamUrl?.trim();
    final uri = raw == null ? null : Uri.tryParse(raw);
    if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http') && uri.host.isNotEmpty) {
      final controller = VideoPlayerController.networkUrl(uri);
      _video = controller;
      try {
        await controller.initialize();
        if (!mounted) return;
        setState(() {});
        await controller.play();
        return;
      } catch (e) {
        await controller.dispose();
        _video = null;
        if (mounted) setState(() => _error = 'Не удалось запустить прямой поток: $e');
      }
    }
    if (!_hasPage && widget.animeTitle.trim().isNotEmpty) {
      await _resolveAnimeGoPage();
    }
    await _openAnimeGoPage();
  }

  String _normalizeTitle(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-zа-яё0-9]+', unicode: true), ' ')
      .trim();

  /// Ищет страницу по всем известным названиям. Если точного совпадения нет,
  /// открывает поиск AnimeGO, чтобы не включить другое аниме.
  Future<void> _resolveAnimeGoPage() async {
    final titles = <String>{widget.animeTitle, ...widget.altTitles}
        .where((t) => t.trim().isNotEmpty)
        .toList();
    if (titles.isEmpty) return;
    final wanted = titles.map(_normalizeTitle).toSet();
    final service = AnimeGoService();
    try {
      for (final title in titles) {
        try {
          final results = await service.search(title);
          for (final item in results) {
            if (wanted.contains(_normalizeTitle(item.title))) {
              _pageUrl = item.animeGoUrl;
              return;
            }
          }
        } catch (_) {
          // Ниже откроется страница поиска в самом плеере.
        }
      }
      _pageUrl = Uri.https('animego.me', '/search/all', {'q': titles.first}).toString();
    } finally {
      service.dispose();
    }
  }

  Future<void> _openAnimeGoPage() async {
    if (!_hasPage) {
      if (mounted) setState(() => _error ??= 'Ссылка на страницу AnimeGO отсутствует или имеет неподдерживаемый адрес.');
      return;
    }
    final controller = WebViewController();
    final platform = controller.platform;
    if (platform is AndroidWebViewController) {
      await platform.setMediaPlaybackRequiresUserGesture(false);
      await platform.setCustomWidgetCallbacks(
        onShowCustomWidget: _showFullscreen,
        onHideCustomWidget: _hideFullscreen,
      );
    }
    await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    await controller.setBackgroundColor(Colors.black);
    await controller.setNavigationDelegate(NavigationDelegate(
      onProgress: (value) { if (mounted) setState(() => _progress = value); },
      onPageStarted: (_) { if (mounted) setState(() { _webReady = false; _error = null; }); },
      onPageFinished: (_) {
        _applyAdFiltering();
        if (mounted) setState(() { _webReady = true; _progress = 100; });
      },
      onWebResourceError: (error) {
        if (error.isForMainFrame == true && mounted) setState(() => _error = 'Ошибка загрузки страницы: ${error.description}');
      },
      onNavigationRequest: (request) {
        final next = Uri.tryParse(request.url);
        if (next == null) return NavigationDecision.prevent;
        // Block known ad landing domains, but preserve AnimeGO, embeds and CDNs.
        if (_isAdHost(next)) return NavigationDecision.prevent;
        if (next.scheme == 'https' || next.scheme == 'http') return NavigationDecision.navigate;
        return NavigationDecision.prevent;
      },
    ));
    _web = controller;
    if (mounted) setState(() { _error = null; _progress = 0; });
    try {
      await controller.loadRequest(Uri.parse(_pageUrl), headers: const {
        'Accept-Language': 'ru-RU,ru;q=0.9,en;q=0.7',
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Не удалось загрузить AnimeGO: $e');
    }
  }

  bool _fullscreen = false;

  void _showFullscreen(Widget view, void Function() onHidden) {
    if (!mounted || _fullscreen) return;
    _fullscreen = true;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    Navigator.of(context)
        .push(MaterialPageRoute<void>(
          builder: (_) => Scaffold(backgroundColor: Colors.black, body: view),
        ))
        .then((_) {
      // Пользователь вышел кнопкой «Назад».
      if (_fullscreen) {
        _fullscreen = false;
        _restoreSystemUi();
        onHidden();
      }
    });
  }

  void _hideFullscreen() {
    if (!mounted || !_fullscreen) return;
    _fullscreen = false;
    _restoreSystemUi();
    Navigator.of(context).pop();
  }

  void _restoreSystemUi() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  }

  Future<void> _retry() async {
    setState(() { _error = null; _progress = 0; });
    if (_web != null) {
      await _web!.reload();
    } else {
      await _openAnimeGoPage();
    }
  }

  Future<bool> _goBackInWeb() async {
    final web = _web;
    if (web != null && await web.canGoBack()) {
      await web.goBack();
      return true;
    }
    return false;
  }

  Future<void> _openInBrowser() async {
    final uri = Uri.tryParse(_pageUrl);
    if (_isAnimeGoPage(uri)) await launchUrl(uri!, mode: LaunchMode.externalApplication);
  }

  @override
  void dispose() {
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final video = _video;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (!await _goBackInWeb() && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          title: const Text('Плеер AnimeWorld'),
          backgroundColor: const Color(0xFF090A12),
          actions: [
            if (_web != null) IconButton(tooltip: 'Обновить', onPressed: _retry, icon: const Icon(Icons.refresh)),
            if (_hasPage) IconButton(tooltip: 'Открыть в браузере', onPressed: _openInBrowser, icon: const Icon(Icons.open_in_browser)),
          ],
        ),
        body: video != null && video.value.isInitialized
            ? NativeVideoSurface(controller: video)
            : _web != null
                ? Stack(children: [
                    WebViewWidget(controller: _web!),
                    if (!_webReady && _error == null)
                      LinearProgressIndicator(value: _progress == 0 ? null : _progress / 100),
                    if (_error != null) Center(child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.wifi_off_rounded, color: Color(0xFFFF70AA), size: 48),
                        const SizedBox(height: 14),
                        Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                        const SizedBox(height: 16),
                        FilledButton.icon(onPressed: _retry, icon: const Icon(Icons.refresh), label: const Text('Повторить')),
                        TextButton(onPressed: _openInBrowser, child: const Text('Открыть в браузере')),
                      ]),
                    )),
                  ])
                : Center(child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.play_circle_outline_rounded, size: 64, color: Color(0xFFFF70AA)),
                      const SizedBox(height: 18),
                      const Text('Запускаем AnimeGO', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Text(_error ?? 'Открываем страницу просмотра со встроенным плеером AnimeGO.',
                        textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, height: 1.5)),
                      const SizedBox(height: 18),
                      if (_hasPage) FilledButton.icon(onPressed: _openAnimeGoPage, icon: const Icon(Icons.play_arrow), label: const Text('Открыть плеер')),
                      const SizedBox(height: 8),
                      OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Назад')),
                    ]),
                  )),
      ),
    );
  }
}

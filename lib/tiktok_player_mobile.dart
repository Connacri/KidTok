import 'dart:async';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';
import 'video.dart';

class TikTokPlayer extends StatefulWidget {
  final Video video;
  const TikTokPlayer({super.key, required this.video});
  @override
  State<TikTokPlayer> createState() => _TikTokPlayerState();
}

class _TikTokPlayerState extends State<TikTokPlayer>
    with WidgetsBindingObserver {
  static const _base = 'https://kidtok.app/';
  late final WebViewController _web;
  Timer? _timeout;
  bool _ready = false, _error = false, _paused = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final PlatformWebViewControllerCreationParams params =
        WebViewPlatform.instance is WebKitWebViewPlatform
            ? WebKitWebViewControllerCreationParams(
                allowsInlineMediaPlayback: true,
                mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{})
            : const PlatformWebViewControllerCreationParams();
    _web = WebViewController.fromPlatformCreationParams(params)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..addJavaScriptChannel('App', onMessageReceived: _onMessage)
      // Aucune navigation hors du lecteur.
      ..setNavigationDelegate(NavigationDelegate(
          onNavigationRequest: (r) => !r.isMainFrame || r.url == _base
              ? NavigationDecision.navigate
              : NavigationDecision.prevent));
    final platform = _web.platform;
    if (platform is AndroidWebViewController) {
      platform.setMediaPlaybackRequiresUserGesture(false);
    }
    _load();
  }

  void _load() {
    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: 15), () {
      if (mounted && !_ready) setState(() => _error = true);
    });
    final src = 'https://www.tiktok.com/player/v1/${widget.video.tiktokId}'
        '?autoplay=1&loop=1&controls=0&rel=0&description=0&music_info=0'
        '&closed_caption=0&native_context_menu=0';
    _web.loadHtmlString('''
<meta name="viewport" content="width=device-width,initial-scale=1">
<body style="margin:0;background:#000">
<iframe id="p" src="$src" allow="autoplay; encrypted-media"
 style="border:0;width:100vw;height:100vh"></iframe>
<script>
addEventListener('message', e => {
  if (e.origin === 'https://www.tiktok.com' && e.data['x-tiktok-player'])
    App.postMessage(e.data.type);
});
function send(type) {
  document.getElementById('p').contentWindow.postMessage(
    {type: type, 'x-tiktok-player': true}, 'https://www.tiktok.com');
}
</script>''', baseUrl: _base);
  }

  void _send(String type) => _web.runJavaScript("send('$type')");

  void _onMessage(JavaScriptMessage m) {
    if (!mounted) return;
    if (m.message == 'onPlayerReady') {
      _timeout?.cancel();
      _send('unMute');
      _send(_paused ? 'pause' : 'play');
      setState(() => _ready = true);
    } else if (m.message == 'onPlayerError') {
      setState(() => _error = true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _send('pause');
    } else if (!_paused) {
      _send('play');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timeout?.cancel();
    _web.loadHtmlString('', baseUrl: _base); // coupe le son immédiatement
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          setState(() => _paused = !_paused);
          _send(_paused ? 'pause' : 'play');
        },
        child: Stack(fit: StackFit.expand, children: [
          // L'enfant ne peut toucher aucun lien TikTok ; le défilement marche.
          IgnorePointer(child: WebViewWidget(controller: _web)),
          if (!_ready && !_error)
            const Center(child: CircularProgressIndicator()),
          if (_paused)
            const Icon(Icons.play_arrow, size: 96, color: Colors.white70),
          if (_error)
            Center(
              child: FilledButton(
                onPressed: () {
                  setState(() => _error = _ready = false);
                  _load();
                },
                child: const Text('Réessayer'),
              ),
            ),
        ]),
      );
}

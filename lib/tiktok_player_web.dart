import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import 'video.dart';

/// Lecteur TikTok pour le web : un iframe TikTok intégré via HtmlElementView.
/// L'iframe n'intercepte pas les pointeurs (pointer-events: none) afin que
/// l'enfant ne puisse pas cliquer dans le lecteur et que le défilement
/// vertical de la page fonctionne comme sur mobile.
class TikTokPlayer extends StatefulWidget {
  final Video video;
  const TikTokPlayer({super.key, required this.video});
  @override
  State<TikTokPlayer> createState() => _TikTokPlayerState();
}

class _TikTokPlayerState extends State<TikTokPlayer>
    with WidgetsBindingObserver {
  static const _origin = 'https://www.tiktok.com';
  static int _nextId = 0;

  late final String _viewType;
  late final web.HTMLIFrameElement _iframe;
  late final web.EventListener _listener;
  Timer? _timeout;
  bool _ready = false, _error = false, _paused = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _viewType = 'kidtok-tiktok-player-${_nextId++}';
    _iframe = web.HTMLIFrameElement()
      ..allow = 'autoplay; encrypted-media'
      ..allowFullscreen = true
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.border = 'none'
      ..style.backgroundColor = '#000'
      ..style.pointerEvents = 'none';
    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => _iframe,
    );
    _listener = ((web.MessageEvent event) {
      if (event.origin != _origin) return;
      final data = event.data?.dartify();
      if (data is! Map || data['x-tiktok-player'] != true) return;
      _onPlayerEvent(data['type']);
    }).toJS;
    web.window.addEventListener('message', _listener);
    _load();
  }

  void _load() {
    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: 15), () {
      if (mounted && !_ready) setState(() => _error = true);
    });
    _iframe.src = '$_origin/player/v1/${widget.video.tiktokId}'
        '?autoplay=1&loop=1&controls=0&rel=0&description=0&music_info=0'
        '&closed_caption=0&native_context_menu=0';
  }

  void _send(String type) {
    _iframe.contentWindow?.postMessage(
      <String, Object?>{'type': type, 'x-tiktok-player': true}.jsify(),
      _origin.toJS,
    );
  }

  void _onPlayerEvent(Object? type) {
    if (!mounted) return;
    if (type == 'onPlayerReady') {
      _timeout?.cancel();
      _send('unMute');
      _send(_paused ? 'pause' : 'play');
      setState(() => _ready = true);
    } else if (type == 'onPlayerError') {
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
    web.window.removeEventListener('message', _listener);
    _iframe.src = 'about:blank'; // coupe le son immédiatement
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          setState(() => _paused = !_paused);
          if (!_paused) _send('unMute');
          _send(_paused ? 'pause' : 'play');
        },
        child: Stack(fit: StackFit.expand, children: [
          HtmlElementView(viewType: _viewType),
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

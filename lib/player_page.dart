import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'tiktok_player.dart';
import 'video.dart';

class PlayerPage extends StatefulWidget {
  final List<Video> videos;
  final int start;
  const PlayerPage({super.key, required this.videos, required this.start});
  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  late final _pages = PageController(initialPage: widget.start);
  late int _index = widget.start;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    _pages.dispose();
    super.dispose();
  }

  Future<void> _choose() async {
    final i = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => GridView.extent(
        maxCrossAxisExtent: 100,
        padding: const EdgeInsets.all(16),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        children: [
          for (var i = 0; i < widget.videos.length; i++)
            IconButton(
              style: IconButton.styleFrom(
                  backgroundColor: i == _index
                      ? Colors.amber
                      : Theme.of(context).colorScheme.primaryContainer),
              onPressed: () => Navigator.pop(context, i),
              icon: Text('${widget.videos[i].episode}',
                  style: const TextStyle(fontSize: 28)),
            ),
        ],
      ),
    );
    if (i != null && mounted) _pages.jumpToPage(i);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: Stack(children: [
          PageView.builder(
            controller: _pages,
            scrollDirection: Axis.vertical,
            itemCount: widget.videos.length,
            onPageChanged: (i) => setState(() => _index = i),
            // Lazy : une seule WebView, pour l'épisode affiché.
            itemBuilder: (_, i) => i == _index
                ? TikTokPlayer(
                    key: ValueKey(widget.videos[i].tiktokId),
                    video: widget.videos[i])
                : Center(
                    child: Text('Épisode ${widget.videos[i].episode}',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 28))),
          ),
          SafeArea(
            child: IconButton.filled(
              iconSize: 32,
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.home),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: FilledButton.icon(
                onPressed: _choose,
                icon: const Icon(Icons.grid_view),
                label: Text('Épisode ${widget.videos[_index].episode}',
                    style: const TextStyle(fontSize: 20)),
              ),
            ),
          ),
        ]),
      );
}

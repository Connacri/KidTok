import 'package:flutter/material.dart';
import 'admin_page.dart';
import 'player_page.dart';
import 'video.dart';

class KidPage extends StatefulWidget {
  const KidPage({super.key});
  @override
  State<KidPage> createState() => _KidPageState();
}

class _KidPageState extends State<KidPage> {
  late Future<List<Video>> _videos = fetchVideos();
  String? _age, _type, _theme;

  void _reload() => setState(() {
        _theme = null;
        _videos = fetchVideos();
      });

  Widget _filter(String label, List<String> values, String? selected,
          ValueChanged<String?> onPick) =>
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        child: Row(children: [
          SizedBox(width: 64, child: Text(label)),
          for (final v in values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(v, style: const TextStyle(fontSize: 18)),
                selected: v == selected,
                onSelected: (on) => setState(() => onPick(on ? v : null)),
              ),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Mes vidéos'), actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
          // Appui long : un enfant ne l'ouvre pas en touchant au hasard.
          GestureDetector(
            onLongPress: () async {
              await Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AdminPage()));
              _reload();
            },
            child: const Padding(
                padding: EdgeInsets.all(16), child: Icon(Icons.lock_outline)),
          ),
        ]),
        body: FutureBuilder<List<Video>>(
          future: _videos,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Center(
                  child: FilledButton(
                      onPressed: _reload,
                      child: const Text('Pas de connexion. Réessayer')));
            }
            final all = snap.data!;
            final list = all
                .where((v) =>
                    (_age == null || v.age == _age) &&
                    (_type == null || v.type == _type) &&
                    (_theme == null || v.theme == _theme))
                .toList()
              ..sort((a, b) => a.episode.compareTo(b.episode));
            final series = <String, List<Video>>{};
            for (final v in list) {
              series.putIfAbsent(v.title, () => []).add(v);
            }
            final names = series.keys.toList()..sort();
            return Column(children: [
              _filter('Âge', ages, _age, (v) => _age = v),
              _filter('Type', types, _type, (v) => _type = v),
              _filter('Thème', all.map((v) => v.theme).toSet().toList(), _theme,
                  (v) => _theme = v),
              Expanded(
                child: list.isEmpty
                    ? const Center(child: Text('Pas encore de vidéo ici.'))
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 220,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12),
                        itemCount: names.length,
                        itemBuilder: (context, i) => Card(
                          color: Colors.primaries[
                                  names[i].hashCode.abs() %
                                      Colors.primaries.length]
                              .shade100,
                          child: InkWell(
                            onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => EpisodesPage(
                                        episodes: series[names[i]]!))),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.play_circle_fill, size: 72),
                                Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Text(names[i],
                                      maxLines: 2,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 18)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
              ),
            ]);
          },
        ),
      );
}

class EpisodesPage extends StatelessWidget {
  final List<Video> episodes;
  const EpisodesPage({super.key, required this.episodes});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(episodes.first.title)),
        body: GridView.extent(
          maxCrossAxisExtent: 130,
          padding: const EdgeInsets.all(16),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          children: [
            for (var i = 0; i < episodes.length; i++)
              FilledButton(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            PlayerPage(videos: episodes, start: i))),
                child: Text('${episodes[i].episode}',
                    style: const TextStyle(fontSize: 32)),
              ),
          ],
        ),
      );
}

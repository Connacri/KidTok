import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'player_page.dart';
import 'video.dart';

class ImportPage extends StatefulWidget {
  const ImportPage({super.key});
  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  final _link = TextEditingController(),
      _title = TextEditingController(),
      _theme = TextEditingController();
  String _type = types.first, _age = ages.first;
  List<Video> _found = [];
  List<String> _captions = [];
  final _checked = <int>{}; // épisodes validés par le parent
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Échec : $e')));
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _fetch() => _run(() async {
        final title = _title.text.trim(), theme = _theme.text.trim();
        if (title.isEmpty || theme.isEmpty) {
          throw Exception('Indiquez le nom de la série et le thème');
        }
        final id = await resolvePlaylistId(_link.text);
        final res = await Supabase.instance.client.functions
            .invoke('playlist', body: {'playlist_id': id});
        final list = res.data['videos'] as List;
        if (list.isEmpty) throw Exception('Playlist vide ou introuvable');
        _checked.clear();
        _captions = [for (final m in list) '${m['caption'] ?? ''}'];
        _found = [
          for (var i = 0; i < list.length; i++)
            Video(
                title: title, theme: theme, type: _type, age: _age,
                url: list[i]['url'], tiktokId: list[i]['id'], episode: i + 1)
        ];
      });

  Future<void> _save() => _run(() async {
        await saveVideos(
            [for (final i in _checked.toList()..sort()) _found[i]],
            onConflict: 'title,episode');
        if (mounted) Navigator.pop(context);
      });

  Widget _pick(List<String> values, String value, String label,
          ValueChanged<String> set) =>
      DropdownButtonFormField<String>(
        initialValue: value,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final x in values) DropdownMenuItem(value: x, child: Text(x))
        ],
        onChanged: (x) => set(x!),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Importer une playlist')),
        body: _busy
            ? const Center(child: CircularProgressIndicator())
            : _found.isEmpty
                ? ListView(padding: const EdgeInsets.all(24), children: [
                    TextField(
                        controller: _link,
                        decoration: const InputDecoration(
                            labelText: 'Lien de la playlist TikTok')),
                    TextField(
                        controller: _title,
                        decoration: const InputDecoration(
                            labelText: 'Nom de la série')),
                    TextField(
                        controller: _theme,
                        decoration:
                            const InputDecoration(labelText: 'Thème')),
                    _pick(types, _type, 'Type', (x) => _type = x),
                    _pick(ages, _age, 'Âge', (x) => _age = x),
                    const SizedBox(height: 24),
                    FilledButton(
                        onPressed: _fetch,
                        child: const Text('Chercher les épisodes')),
                  ])
                : ListView.builder(
                    itemCount: _found.length,
                    itemBuilder: (context, i) => CheckboxListTile(
                      value: _checked.contains(i),
                      onChanged: (on) => setState(() =>
                          on! ? _checked.add(i) : _checked.remove(i)),
                      title: Text('Épisode ${i + 1}'),
                      subtitle: Text(_captions[i],
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      secondary: IconButton(
                        icon: const Icon(Icons.play_circle_outline),
                        onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => PlayerPage(
                                    videos: [_found[i]], start: 0))),
                      ),
                    ),
                  ),
        bottomNavigationBar: _busy || _found.isEmpty
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: FilledButton(
                    onPressed: _checked.isEmpty ? null : _save,
                    child: Text('Ajouter ${_checked.length} épisode(s)'),
                  ),
                ),
              ),
      );

  @override
  void dispose() {
    _link.dispose();
    _title.dispose();
    _theme.dispose();
    super.dispose();
  }
}

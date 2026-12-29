import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'import_page.dart';
import 'video.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});
  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final _auth = Supabase.instance.client.auth;
  final _email = TextEditingController(), _password = TextEditingController();
  late Future<List<Video>> _videos = fetchVideos();

  void _reload() => setState(() => _videos = fetchVideos());

  Video? _last; // préremplit l'ajout suivant

  static List<String> _links(String text) =>
      RegExp(r'https://(?:[\w-]+\.)*tiktok\.com/[^\s,]+')
          .allMatches(text)
          .map((m) => m.group(0)!)
          .toList();

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      if (mounted) _reload();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Échec : $e')));
      }
    }
  }

  Future<void> _delete(Video v) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Supprimer ${v.title}, épisode ${v.episode} ?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok == true && mounted) await _run(() => deleteVideo(v.id!));
  }

  Future<void> _edit([Video? v]) async {
    final form = GlobalKey<FormState>();
    final base = v ?? _last;
    final title = TextEditingController(text: base?.title);
    final url = TextEditingController(text: v?.url);
    final theme = TextEditingController(text: base?.theme);
    final episode = TextEditingController(
        text: (v?.episode ?? (_last == null ? 1 : _last!.episode + 1))
            .toString());
    var type = base?.type ?? types.first;
    var age = base?.age ?? ages.first;

    Widget field(TextEditingController c, String label,
            [String? Function(String)? check, int lines = 1]) =>
        TextFormField(
          controller: c,
          minLines: 1,
          maxLines: lines,
          decoration: InputDecoration(labelText: label),
          validator: (s) => s == null || s.trim().isEmpty
              ? 'Obligatoire'
              : check?.call(s.trim()),
        );
    Widget pick(List<String> values, String value, String label,
            ValueChanged<String> set) =>
        DropdownButtonFormField<String>(
          initialValue: value,
          decoration: InputDecoration(labelText: label),
          items: [
            for (final x in values) DropdownMenuItem(value: x, child: Text(x))
          ],
          onChanged: (x) => set(x!),
        );

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(v == null ? 'Ajouter une vidéo' : 'Modifier la vidéo'),
        content: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              field(title, 'Nom de la série'),
              field(episode, v == null ? 'Premier numéro d’épisode' : 'Numéro d’épisode',
                  (s) => (int.tryParse(s) ?? 0) > 0 ? null : 'Nombre positif'),
              field(url, v == null ? 'Liens TikTok (un par ligne)' : 'Lien TikTok',
                  (s) {
                final n = _links(s).length;
                if (n == 0) return 'Lien https TikTok';
                return v != null && n > 1 ? 'Un seul lien' : null;
              }, v == null ? 6 : 1),
              field(theme, 'Thème (ex. Animaux)'),
              pick(types, type, 'Type', (x) => type = x),
              pick(ages, age, 'Âge', (x) => age = x),
            ]),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler')),
          FilledButton(
              onPressed: () {
                if (form.currentState!.validate()) Navigator.pop(context, true);
              },
              child: const Text('Enregistrer')),
        ],
      ),
    );
    if (ok == true) {
      await _run(() async {
        final links = _links(url.text);
        final first = int.parse(episode.text.trim());
        final videos = <Video>[];
        // Tous les liens sont vérifiés avant d'enregistrer.
        for (var i = 0; i < links.length; i++) {
          videos.add(Video(
              id: v?.id, title: title.text.trim(), url: links[i],
              tiktokId: await resolveTikTokId(links[i]),
              episode: first + i,
              theme: theme.text.trim(), type: type, age: age));
        }
        await saveVideos(videos);
        if (v == null) _last = videos.last;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_auth.currentSession == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Espace parent')),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'E-mail')),
          TextField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Mot de passe')),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => _run(() => _auth.signInWithPassword(
                email: _email.text.trim(), password: _password.text)),
            child: const Text('Se connecter'),
          ),
        ]),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Vidéos'), actions: [
        IconButton(
            tooltip: 'Importer une playlist',
            icon: const Icon(Icons.playlist_add),
            onPressed: () async {
              await Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ImportPage()));
              if (mounted) _reload();
            }),
        IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _run(_auth.signOut)),
      ]),
      floatingActionButton: FloatingActionButton(
          onPressed: _edit, child: const Icon(Icons.add)),
      body: FutureBuilder<List<Video>>(
        future: _videos,
        builder: (context, snap) => ListView(children: [
          if (snap.hasError) const ListTile(title: Text('Chargement impossible')),
          for (final v in snap.data ?? <Video>[])
            ListTile(
              title: Text('${v.title}, épisode ${v.episode}'),
              subtitle: Text('${v.theme}, ${v.type}, ${v.age} ans'),
              onTap: () => _edit(v),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(v),
              ),
            ),
        ]),
      ),
    );
  }

  @override
  void dispose() {
    _auth.signOut();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }
}

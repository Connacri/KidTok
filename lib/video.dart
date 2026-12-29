import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

const ages = ['2-4', '5-7', '8-12'];
const types = ['Dessin animé', 'Chanson', 'Histoire', 'Apprendre'];

class Video {
  final String? id;
  final String title, url, theme, type, age, tiktokId; // title = série
  final int episode;
  const Video({this.id, required this.title, required this.url,
      required this.theme, required this.type, required this.age,
      required this.tiktokId, required this.episode});

  factory Video.fromMap(Map<String, dynamic> m) => Video(
      id: m['id'], title: m['title'], url: m['url'],
      theme: m['theme'], type: m['type'], age: m['age'],
      tiktokId: m['tiktok_id'], episode: m['episode']);

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'title': title, 'url': url, 'theme': theme, 'type': type, 'age': age,
        'tiktok_id': tiktokId, 'episode': episode,
      };
}

SupabaseQueryBuilder get _table => Supabase.instance.client.from('videos');

Future<List<Video>> fetchVideos() async =>
    (await _table.select().order('created_at', ascending: false))
        .map(Video.fromMap)
        .toList();

Future<void> saveVideos(List<Video> videos, {String? onConflict}) => _table
    .upsert(videos.map((v) => v.toMap()).toList(), onConflict: onConflict);

Future<void> deleteVideo(String id) => _table.delete().eq('id', id);

/// Suit les redirections (vt.tiktok.com/...) jusqu'à l'identifiant de la vidéo.
Future<String> resolveTikTokId(String link) async {
  var uri = Uri.parse(link);
  final client = http.Client();
  try {
    for (var i = 0; i < 6; i++) {
      final host = uri.host;
      if (host != 'tiktok.com' && !host.endsWith('.tiktok.com')) break;
      final id = RegExp(r'/video/(\d+)').firstMatch(uri.path)?.group(1);
      if (id != null) return id;
      final request = http.Request('GET', uri)..followRedirects = false;
      final response =
          await client.send(request).timeout(const Duration(seconds: 10));
      final next = response.headers['location'];
      if (next == null) break;
      uri = uri.resolve(next);
    }
    throw Exception('Aucune vidéo TikTok trouvée à ce lien');
  } finally {
    client.close();
  }
}

/// Accepte le lien complet ou court (vt.tiktok.com/...) d'une playlist.
Future<String> resolvePlaylistId(String text) async {
  final link = RegExp(r'https://\S+').firstMatch(text)?.group(0);
  if (link == null) throw Exception('Lien https TikTok attendu');
  var uri = Uri.parse(link);
  final client = http.Client();
  try {
    for (var i = 0; i < 6; i++) {
      final host = uri.host;
      if (host != 'tiktok.com' && !host.endsWith('.tiktok.com')) break;
      final id = RegExp(r'/playlist/[^/]*?(\d+)/?$').firstMatch(uri.path)?.group(1);
      if (id != null) return id;
      final request = http.Request('GET', uri)..followRedirects = false;
      final response =
          await client.send(request).timeout(const Duration(seconds: 10));
      final next = response.headers['location'];
      if (next == null) break;
      uri = uri.resolve(next);
    }
    throw Exception('Aucune playlist TikTok trouvée à ce lien');
  } finally {
    client.close();
  }
}

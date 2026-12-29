import 'package:flutter_test/flutter_test.dart';
import 'package:kidtok/video.dart';

void main() {
  test('Video : aller-retour avec la base', () {
    const map = {
      'id': '1', 'title': 'Série', 'url': 'https://www.tiktok.com/@a/video/2',
      'theme': 'Animaux', 'type': 'Histoire', 'age': '5-7',
      'tiktok_id': '2', 'episode': 3,
    };
    expect(Video.fromMap(map).toMap(), map);
  });
}

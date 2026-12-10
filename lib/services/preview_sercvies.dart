import 'dart:convert';
import 'package:http/http.dart' as http;

class Preview {
  Preview(this.audioUrl, this.coverUrl);
  final String audioUrl;
  final String? coverUrl;
}

class PreviewService {
  static final Map<String, Preview?> _cache = {};

  /// iTunes Search API: free, key nahi chahiye. Title + artist se 30 sec ka preview dhoondta hai.
  static Future<Preview?> find(String title, String artist) async {
    final key = '$title|$artist';
    if (_cache.containsKey(key)) return _cache[key];
    try {
      final uri = Uri.https('itunes.apple.com', '/search', {
        'term': '$title $artist',
        'media': 'music',
        'entity': 'song',
        'limit': '1',
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final results = jsonDecode(res.body)['results'] as List;
      if (results.isEmpty || results.first['previewUrl'] == null) {
        return _cache[key] = null;
      }
      final r = results.first as Map<String, dynamic>;
      return _cache[key] = Preview(
        (r['previewUrl'] as String).replaceFirst('http://', 'https://'),
        r['artworkUrl100'] as String?,
      );
    } catch (_) {
      return null; // internet nahi ya timeout
    }
  }
}
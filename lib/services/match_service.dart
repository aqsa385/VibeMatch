import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/utils/color_extractor.dart';
import '../data/models/mood.dart';
import '../features/result/widgets/song_tile.dart';

/// Saari database calls yahan. RLS har user ko sirf uska data deta hai.
class MatchService {
  final SupabaseClient _db = Supabase.instance.client;

  /// Nayi match banata hai aur uski id deta hai.
  Future<String> createMatch({
    required Mood mood,
    String? imagePath,
    List<ExtractedColor> colors = const [],
  }) async {
    final row = await _db
        .from('moods')
        .select('id')
        .eq('name', mood.label)
        .single();

    final moodId = row['id'] as int;

    if (imagePath == null) {
      return await _db.rpc(
        'create_match',
        params: {
          'p_mood_id': moodId,
          'p_song_count': 5,
        },
      ) as String;
    }

    final imageId = await _uploadImage(imagePath, colors);

    return await _db.rpc(
      'create_photo_match',
      params: {
        'p_image_id': imageId,
        'p_mood_id': moodId,
      },
    ) as String;
  }

  Future<String> _uploadImage(
    String path,
    List<ExtractedColor> colors,
  ) async {
    final userId = _db.auth.currentUser!.id;
    final lower = path.toLowerCase();

    final ext = lower.endsWith('.png')
        ? 'png'
        : lower.endsWith('.webp')
            ? 'webp'
            : 'jpg';

    final storagePath =
        '$userId/${DateTime.now().microsecondsSinceEpoch}.$ext';

    await _db.storage.from('vibe-images').upload(
          storagePath,
          File(path),
          fileOptions: FileOptions(
            contentType: ext == 'jpg' ? 'image/jpeg' : 'image/$ext',
          ),
        );

    final image = await _db
        .from('images')
        .insert({
          'user_id': userId,
          'storage_path': storagePath,
        })
        .select('id')
        .single();

    final imageId = image['id'] as String;

    if (colors.isNotEmpty) {
      await _db.from('image_colors').insert([
        for (var i = 0; i < colors.length && i < 10; i++)
          {
            'image_id': imageId,
            'rank': i + 1,
            'hex': _hex(colors[i]),
            'proportion': double.parse(
              colors[i].share.clamp(0.001, 1.0).toStringAsFixed(3),
            ),
          },
      ]);
    }

    return imageId;
  }

  String _hex(ExtractedColor c) {
    final rgb = c.color.toARGB32() & 0xFFFFFF;

    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  /// Database se songs, artists, IDs aur preview URLs fetch karta hai.
  Future<List<PlaceholderSong>> songs(
    String matchId,
    Mood mood,
  ) async {
    final rows = await _db
        .from('match_songs')
        .select(
          'position, songs(id, title, preview_url, youtube_video_id, song_artists(position, artists(name)))', // CHANGED
        )
        .eq('match_id', matchId)
        .order('position', ascending: true);

    return rows.map((row) {
      final song = row['songs'] as Map<String, dynamic>;

      final links = List<Map<String, dynamic>>.from(
        song['song_artists'] as List,
      )..sort(
          (a, b) => (a['position'] as int).compareTo(
            b['position'] as int,
          ),
        );

      final artist = links
          .map((link) => link['artists']['name'] as String)
          .join(', ');

      return PlaceholderSong(
        id: song['id'] as String,
        title: song['title'] as String,
        artist: artist,
        genre: artist,
        duration: '',
        previewUrl: song['preview_url'] as String?,
        youtubeVideoId: song['youtube_video_id'] as String?, // NEW
        colors: [
          mood.color,
          mood.color.withValues(alpha: 0.5),
        ],
      );
    }).toList();
  }

  Future<int> moreSongs(String matchId) async {
    return await _db.rpc(
      'more_songs',
      params: {
        'p_match_id': matchId,
      },
    ) as int;
  }

  Future<void> save(String matchId) async {
    await _db
        .from('matches')
        .update({'is_saved': true})
        .eq('id', matchId);
  }
}
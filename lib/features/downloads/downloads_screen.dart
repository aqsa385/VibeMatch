import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/widgets/app_bottom_nav.dart';
import '../../data/models/mood.dart';
import '../../services/song_player.dart';
import '../player/full_song_sheet.dart';

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final rows = await Supabase.instance.client
        .from('matches')
        .select(
      'id, input_type, created_at, moods(name, tagline), '
          'match_songs(position, songs(id, title, preview_url, youtube_video_id, duration_sec, '
          'song_artists(position, artists(name))))',
    )
        .eq('is_saved', true)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _future = next);
    await next.catchError((_) => <Map<String, dynamic>>[]);
  }

  @override
  void dispose() {
    SongPlayer.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF40335F);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/home');
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFFAF8FF),
        appBar: AppBar(
          backgroundColor: const Color(0xFFFAF8FF),
          elevation: 0,
          title: const Text('Your library', style: TextStyle(color: ink, fontWeight: FontWeight.w800)),
          centerTitle: true,
        ),
        bottomNavigationBar: const AppBottomNav(current: NavTab.library),
        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(width: 34, height: 34, child: CircularProgressIndicator(strokeWidth: 3, color: Color(0xFF7657D6))),
                    SizedBox(height: 14),
                    Text('Gathering your saved vibes...', style: TextStyle(color: ink, fontSize: 12)),
                  ],
                ),
              );
            }
            if (snapshot.hasError) {
              return _Message(
                icon: Icons.cloud_off_rounded,
                title: 'Could not load playlists',
                subtitle: 'Check your connection and try again.',
                action: FilledButton(
                  onPressed: _refresh,
                  child: const Text('Try again'),
                ),
              );
            }
            final matches = snapshot.data ?? const [];
            if (matches.isEmpty) {
              return const _Message(
                icon: Icons.bookmark_rounded,
                title: 'Your library is waiting',
                subtitle: 'Save a playlist you love and it will be collected here.',
              );
            }
            return RefreshIndicator(
              color: const Color(0xFF7657D6),
              onRefresh: _refresh,
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                itemCount: matches.length,
                separatorBuilder: (_, __) => const SizedBox(height: 13),
                itemBuilder: (_, i) => _PlaylistCard(match: matches[i]),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PlaylistCard extends StatelessWidget {
  const _PlaylistCard({required this.match});
  final Map<String, dynamic> match;

  String _artist(Map<String, dynamic> song) {
    final artists = List<Map<String, dynamic>>.from(
      (song['song_artists'] as List?) ?? const [],
    )..sort((a, b) =>
        ((a['position'] as num?) ?? 0).compareTo((b['position'] as num?) ?? 0));
    return artists
        .map((a) => (a['artists'] as Map<String, dynamic>?)?['name'])
        .whereType<String>()
        .join(', ');
  }

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF40335F);
    final moodRow = match['moods'] as Map<String, dynamic>?;
    final moodName = moodRow?['name'] as String?;
    final mood = Mood.values.firstWhere(
          (m) => m.label == moodName,
      orElse: () => Mood.chill,
    );

    final songRows = List<Map<String, dynamic>>.from(
      (match['match_songs'] as List?) ?? const [],
    )..sort((a, b) =>
        ((a['position'] as num?) ?? 0).compareTo((b['position'] as num?) ?? 0));

    // Build a YouTube-only queue in playlist order. The player sheet uses this
    // same queue for both Previous and Next, regardless of which row is tapped.
    final youtubeRows = <Map<String, dynamic>>[];
    final queue = <PlaylistTrack>[];
    for (final row in songRows) {
      final song = row['songs'] as Map<String, dynamic>? ?? const {};
      final videoId = song['youtube_video_id'] as String?;
      if (videoId == null || videoId.isEmpty) continue;
      youtubeRows.add(row);
      queue.add(PlaylistTrack(
        title: '${song['title'] ?? 'Unknown song'}',
        artist: _artist(song).isEmpty ? 'Unknown artist' : _artist(song),
        videoId: videoId,
      ));
    }

    final created = DateTime.tryParse('${match['created_at']}')?.toLocal();
    final date = created == null ? '' : '${created.day}/${created.month}/${created.year}';
    final source = match['input_type'] == 'photo' ? 'Photo mood' : 'Mood selection';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: mood.color.withValues(alpha: .24)),
        boxShadow: [
          BoxShadow(color: const Color(0xFF5B438C).withValues(alpha: .055), blurRadius: 18, offset: const Offset(0, 7)),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [mood.color, mood.color.withValues(alpha: .72)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(mood.icon, color: Colors.white, size: 25),
          ),
          title: Text(
            '${mood.label} vibes',
            style: const TextStyle(color: ink, fontWeight: FontWeight.w800, fontSize: 15),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('$source  ·  ${songRows.length} songs${date.isEmpty ? '' : '  ·  $date'}',
                style: TextStyle(color: ink.withValues(alpha: .58), fontSize: 11)),
          ),
          children: [
            if (songRows.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('This playlist does not contain any songs yet.'),
              ),
            for (final row in songRows)
              _SongRow(
                row: row,
                queue: queue,
                currentIndex: _queueIndexForRow(row, youtubeRows),
              ),
            if (queue.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, size: 15, color: Color(0xFF8B7AA8)),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Previous and Next move through the YouTube tracks in this playlist.',
                        style: TextStyle(color: ink.withValues(alpha: .55), fontSize: 10.5),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  int _queueIndexForRow(
      Map<String, dynamic> row,
      List<Map<String, dynamic>> youtubeRows,
      ) {
    final song = row['songs'] as Map<String, dynamic>? ?? const {};
    final id = song['youtube_video_id'] as String?;
    if (id == null || id.isEmpty) return -1;
    return youtubeRows.indexWhere((item) {
      final itemSong = item['songs'] as Map<String, dynamic>? ?? const {};
      return itemSong['youtube_video_id'] == id;
    });
  }
}

class _SongRow extends StatelessWidget {
  const _SongRow({
    required this.row,
    required this.queue,
    required this.currentIndex,
  });

  final Map<String, dynamic> row;
  final List<PlaylistTrack> queue;
  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF40335F);
    final song = row['songs'] as Map<String, dynamic>? ?? const {};
    final artists = List<Map<String, dynamic>>.from(
      (song['song_artists'] as List?) ?? const [],
    )..sort((a, b) =>
        ((a['position'] as num?) ?? 0).compareTo((b['position'] as num?) ?? 0));
    final artistNames = artists
        .map((a) => (a['artists'] as Map<String, dynamic>?)?['name'])
        .whereType<String>()
        .join(', ');

    final songId = song['id'] as String?;
    final title = '${song['title'] ?? 'Unknown song'}';
    final artist = artistNames.isEmpty ? 'Unknown artist' : artistNames;
    final previewUrl = song['preview_url'] as String?;
    final youtubeId = song['youtube_video_id'] as String?;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: const Color(0xFFFAF8FF),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            Container(
              width: 37,
              height: 37,
              decoration: BoxDecoration(
                color: const Color(0xFFECE5FB),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.music_note_rounded, color: Color(0xFF7657D6), size: 20),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: ink, fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(artist, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: ink.withValues(alpha: .56), fontSize: 10.5)),
                ],
              ),
            ),
            if (songId != null)
              ListenableBuilder(
                listenable: SongPlayer.instance,
                builder: (context, _) {
                  final player = SongPlayer.instance;
                  final busy = player.loading && player.currentId == songId;
                  return IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: busy
                        ? null
                        : () => playSong(
                      context,
                      id: songId,
                      title: title,
                      artist: artist,
                      previewUrl: previewUrl,
                      youtubeVideoId: youtubeId,
                      playlist: currentIndex >= 0 ? queue : const [],
                      currentIndex: currentIndex >= 0 ? currentIndex : 0,
                    ),
                    icon: busy
                        ? const SizedBox(width: 19, height: 19, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF7657D6)))
                        : Icon(
                      youtubeId != null && youtubeId.isNotEmpty
                          ? Icons.play_circle_fill_rounded
                          : player.isPlaying(songId)
                          ? Icons.pause_circle_filled_rounded
                          : Icons.play_circle_fill_rounded,
                      color: const Color(0xFF7657D6),
                      size: 29,
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF40335F);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [Color(0xFFECE5FB), Color(0xFFF9EAF4)]),
              ),
              child: Icon(icon, size: 43, color: const Color(0xFF7657D6)),
            ),
            const SizedBox(height: 18),
            Text(title, textAlign: TextAlign.center,
                style: const TextStyle(color: ink, fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 7),
            Text(subtitle, textAlign: TextAlign.center,
                style: TextStyle(color: ink.withValues(alpha: .62), fontSize: 12, height: 1.4)),
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

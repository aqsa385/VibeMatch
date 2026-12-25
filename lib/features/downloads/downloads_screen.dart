import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/widgets/app_bottom_nav.dart';
import '../../data/models/mood.dart';
import '../../services/song_player.dart';
import '../player/full_song_sheet.dart'; // NEW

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

  // CHANGED: songs(...) ke andar `id` aur `preview_url` add kiye (play ke liye zaroori)
  Future<List<Map<String, dynamic>>> _load() async {
    final rows = await Supabase.instance.client
        .from('matches')
        .select('id, input_type, created_at, moods(name, tagline), '
        'match_songs(position, songs(id, title, preview_url, youtube_video_id, duration_sec, '
        'song_artists(position, artists(name))))')
        .eq('is_saved', true)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _future = next);
    await next.catchError((_) => <Map<String, dynamic>>[]);
  }

  // NEW: screen band hone par music ruk jaye
  @override
  void dispose() {
    SongPlayer.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/home');
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Saved Playlists'), centerTitle: true),
        bottomNavigationBar: const AppBottomNav(current: NavTab.downloads),
        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return _Message(
                icon: Icons.error_outline_rounded,
                title: 'Could not load playlists',
                subtitle: 'Check your internet and try again.',
                action: FilledButton(
                  onPressed: _refresh,
                  child: const Text('Retry'),
                ),
              );
            }
            final matches = snapshot.data ?? const [];
            if (matches.isEmpty) {
              return const _Message(
                icon: Icons.bookmark_border_rounded,
                title: 'No saved playlists yet',
                subtitle:
                'Playlists you save from the result screen will appear here.',
              );
            }
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: matches.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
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

  @override
  Widget build(BuildContext context) {
    final moodRow = match['moods'] as Map<String, dynamic>?;
    final moodName = moodRow?['name'] as String?;
    final mood = Mood.values.firstWhere(
          (m) => m.label == moodName,
      orElse: () => Mood.chill,
    );

    final songRows = List<Map<String, dynamic>>.from(
        (match['match_songs'] as List?) ?? const [])
      ..sort((a, b) =>
          ((a['position'] as num?) ?? 0).compareTo((b['position'] as num?) ?? 0));

    final created = DateTime.tryParse('${match['created_at']}')?.toLocal();
    final date = created == null
        ? ''
        : '${created.day}/${created.month}/${created.year}';
    final source = match['input_type'] == 'photo' ? 'From photo' : 'From mood';

    return Card(
      elevation: 0,
      color: mood.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: mood.color.withValues(alpha: 0.4)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          leading: CircleAvatar(
            radius: 24,
            backgroundColor: mood.color,
            child: Icon(mood.icon, color: Colors.white),
          ),
          title: Text('${mood.label} : ${mood.tagline}',
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('$source  ·  ${songRows.length} songs  ·  $date'),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          children: [
            if (songRows.isEmpty) const Text('No songs in this playlist.'),
            for (final row in songRows) _SongRow(row: row),
          ],
        ),
      ),
    );
  }
}

class _SongRow extends StatelessWidget {
  const _SongRow({required this.row});
  final Map<String, dynamic> row;

  // NEW: play/pause, result screen jaisa hi SongPlayer use karta hai
  @override
  Widget build(BuildContext context) {
    final song = row['songs'] as Map<String, dynamic>? ?? const {};
    final artists = List<Map<String, dynamic>>.from(
        (song['song_artists'] as List?) ?? const [])
      ..sort((a, b) =>
          ((a['position'] as num?) ?? 0).compareTo((b['position'] as num?) ?? 0));
    final artistNames = artists
        .map((a) => (a['artists'] as Map<String, dynamic>?)?['name'])
        .whereType<String>()
        .join(', ');
    final secs = song['duration_sec'] as int?;
    final duration = secs == null
        ? ''
        : '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}';

    final songId = song['id'] as String?;
    final title = '${song['title'] ?? 'Unknown'}';
    final previewUrl = song['preview_url'] as String?;
    final youtubeId = song['youtube_video_id'] as String?; // NEW

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          const Icon(Icons.music_note_rounded, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                if (artistNames.isNotEmpty)
                  Text(artistNames,
                      style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          if (duration.isNotEmpty)
            Text(duration, style: Theme.of(context).textTheme.bodySmall),
          // NEW: play / pause button
          if (songId != null)
            ListenableBuilder(
              listenable: SongPlayer.instance,
              builder: (context, _) {
                final player = SongPlayer.instance;
                final busy = player.loading && player.currentId == songId;
                return IconButton(
                  iconSize: 34,
                  onPressed: busy
                      ? null
                      : () => playSong(
                            context,
                            id: songId,
                            title: title,
                            artist: artistNames,
                            previewUrl: previewUrl,
                            youtubeVideoId: youtubeId,
                          ),
                  icon: busy
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          player.isPlaying(songId)
                              ? Icons.pause_circle_outline_rounded
                              : Icons.play_circle_outline_rounded,
                        ),
                );
              },
            ),
        ],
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
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: Colors.black38),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center, style: textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(subtitle,
                textAlign: TextAlign.center, style: textTheme.bodyMedium),
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

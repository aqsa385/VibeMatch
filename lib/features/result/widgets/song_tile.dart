import 'package:flutter/material.dart';
import '../../../services/song_player.dart';

class PlaceholderSong {
  const PlaceholderSong({
    required this.id,
    required this.title,
    required this.artist,
    required this.genre,
    required this.duration,
    required this.colors,
    this.previewUrl,
    this.youtubeVideoId, // NEW: poora song chalane ke liye
  });

  final String id;
  final String title;
  final String artist;
  final String genre;
  final String duration;
  final List<Color> colors;
  final String? previewUrl;
  final String? youtubeVideoId; // NEW

}

class SongTile extends StatelessWidget {
  const SongTile({
    super.key,
    required this.song,
    required this.onPlay,
  });

  final PlaceholderSong song;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: song.colors,
              ),
            ),
            child: const Icon(
              Icons.music_note_rounded,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  song.title,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  song.duration.isEmpty
                      ? song.genre
                      : '${song.genre}  -  ${song.duration}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          ListenableBuilder(
            listenable: SongPlayer.instance,
            builder: (context, _) {
              final player = SongPlayer.instance;

              final busy =
                  player.loading && player.currentId == song.id;

              return IconButton(
                iconSize: 38,
                onPressed: busy ? null : onPlay,
                icon: busy
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : Icon(
                        player.isPlaying(song.id)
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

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
    this.youtubeVideoId,
  });

  final String id;
  final String title;
  final String artist;
  final String genre;
  final String duration;
  final List<Color> colors;
  final String? previewUrl;
  final String? youtubeVideoId;

  /// Standard YouTube thumbnail for the matching video.
  String? get thumbnailUrl {
    final videoId = youtubeVideoId;
    if (videoId == null || videoId.isEmpty) return null;
    return 'https://img.youtube.com/vi/$videoId/hqdefault.jpg';
  }
}

class SongTile extends StatelessWidget {
  const SongTile({
    super.key,
    required this.song,
    required this.onPlay,
    this.index,
  });

  final PlaceholderSong song;
  final VoidCallback onPlay;
  final int? index;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFDF9),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: const Color(0xFFF0E6DE)),
        ),
        child: Row(
          children: [
            if (index != null) ...[
              SizedBox(
                width: 19,
                child: Text(
                  '$index',
                  style: const TextStyle(
                    color: Color(0xFFAA9690),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: SizedBox(
                width: 62,
                height: 62,
                child: song.thumbnailUrl != null
                    ? Image.network(
                  song.thumbnailUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _fallbackArtwork(),
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return _fallbackArtwork();
                  },
                )
                    : _fallbackArtwork(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF493B3B),
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    song.artist.isEmpty ? 'Unknown artist' : song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF927D76),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            ListenableBuilder(
              listenable: SongPlayer.instance,
              builder: (context, _) {
                final player = SongPlayer.instance;
                final busy = player.loading && player.currentId == song.id;
                final playing = player.isPlaying(song.id);

                return Material(
                  color: const Color(0xFFF2E8EC),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: busy ? null : onPlay,
                    child: SizedBox(
                      width: 39,
                      height: 39,
                      child: Center(
                        child: busy
                            ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF78566F),
                          ),
                        )
                            : Icon(
                          playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: const Color(0xFF78566F),
                          size: 23,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _fallbackArtwork() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: song.colors.length >= 2
              ? song.colors.take(2).toList()
              : const [Color(0xFFE8C6B8), Color(0xFFB78D9F)],
        ),
      ),
      child: const Center(
        child: Icon(
          Icons.music_note_rounded,
          color: Colors.white,
          size: 27,
        ),
      ),
    );
  }
}

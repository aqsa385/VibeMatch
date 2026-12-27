import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../services/song_player.dart';

/// Result and Saved screens both use this playback entry point.
/// YouTube playback remains the official embedded player; preview playback
/// continues to use the existing SongPlayer service.
Future<void> playSong(
    BuildContext context, {
      required String id,
      required String title,
      required String artist,
      String? previewUrl,
      String? youtubeVideoId,
    }) async {
  final player = SongPlayer.instance;

  if (youtubeVideoId != null && youtubeVideoId.isNotEmpty) {
    await player.stop();
    if (!context.mounted) return;
    await showFullSongSheet(
      context,
      title: title,
      artist: artist,
      videoId: youtubeVideoId,
    );
    return;
  }

  await player.toggle(
    id: id,
    title: title,
    artist: artist,
    previewUrl: previewUrl,
  );
  final error = player.error;
  if (error != null && context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error)));
  }
}

Future<void> showFullSongSheet(
    BuildContext context, {
      required String title,
      required String artist,
      required String videoId,
    }) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0xFF241B38).withValues(alpha: 0.48),
    builder: (_) => _FullSongSheet(
      title: title,
      artist: artist,
      videoId: videoId,
    ),
  );
}

class _FullSongSheet extends StatefulWidget {
  const _FullSongSheet({
    required this.title,
    required this.artist,
    required this.videoId,
  });

  final String title;
  final String artist;
  final String videoId;

  @override
  State<_FullSongSheet> createState() => _FullSongSheetState();
}

class _FullSongSheetState extends State<_FullSongSheet> {
  late final YoutubePlayerController _controller;

  static const _ink = Color(0xFF40335F);
  static const _purple = Color(0xFF7657D6);
  static const _background = Color(0xFFF7F3FF);

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController.fromVideoId(
      videoId: widget.videoId,
      autoPlay: true,
      params: const YoutubePlayerParams(showFullscreenButton: true),
    );
  }

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: const BoxDecoration(
          color: _background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _ink.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF9B7BEA), Color(0xFF7657D6)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(Icons.graphic_eq_rounded,
                          color: Colors.white, size: 26),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'NOW PLAYING',
                            style: TextStyle(
                              color: _purple,
                              fontSize: 10,
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _ink,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _ink.withValues(alpha: 0.62),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close player',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, color: _ink),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // Keep the official YouTube player unobstructed and unchanged.
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: YoutubePlayer(
                    controller: _controller,
                    aspectRatio: 16 / 9,
                  ),
                ),
                const SizedBox(height: 17),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.82),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE9E1F8)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.headphones_rounded,
                          color: _purple, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Enjoy your music. You can close this panel anytime.',
                          style: TextStyle(
                            color: _ink.withValues(alpha: 0.75),
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

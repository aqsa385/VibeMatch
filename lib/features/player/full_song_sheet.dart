import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../services/song_player.dart';

/// Lightweight queue item used by the YouTube sheet. Keep this independent
/// from the result-screen widget/model so Saved and other screens can reuse it.
class PlaylistTrack {
  const PlaylistTrack({
    required this.title,
    required this.artist,
    required this.videoId,
  });

  final String title;
  final String artist;
  final String videoId;
}

Future<void> playSong(
    BuildContext context, {
      required String id,
      required String title,
      required String artist,
      String? previewUrl,
      String? youtubeVideoId,
      List<PlaylistTrack> playlist = const [],
      int currentIndex = 0,
    }) async {
  final player = SongPlayer.instance;

  if (youtubeVideoId != null && youtubeVideoId.isNotEmpty) {
    await player.stop();
    if (!context.mounted) return;
    final queue = playlist.isEmpty
        ? [PlaylistTrack(title: title, artist: artist, videoId: youtubeVideoId)]
        : playlist;
    final safeIndex = currentIndex.clamp(0, queue.length - 1).toInt();
    await showFullSongSheet(context, playlist: queue, initialIndex: safeIndex);
    return;
  }

  await player.toggle(id: id, title: title, artist: artist, previewUrl: previewUrl);
  final error = player.error;
  if (error != null && context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error)));
  }
}

Future<void> showFullSongSheet(
    BuildContext context, {
      required List<PlaylistTrack> playlist,
      int initialIndex = 0,
    }) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0xFF241B38).withValues(alpha: 0.48),
    builder: (_) => _FullSongSheet(playlist: playlist, initialIndex: initialIndex),
  );
}

class _FullSongSheet extends StatefulWidget {
  const _FullSongSheet({required this.playlist, required this.initialIndex});

  final List<PlaylistTrack> playlist;
  final int initialIndex;

  @override
  State<_FullSongSheet> createState() => _FullSongSheetState();
}

class _FullSongSheetState extends State<_FullSongSheet> {
  late final YoutubePlayerController _controller;
  late int _index;
  bool _changingTrack = false;

  static const _ink = Color(0xFF40335F);
  static const _purple = Color(0xFF7657D6);
  static const _background = Color(0xFFF7F3FF);

  PlaylistTrack get _track => widget.playlist[_index];

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.playlist.length - 1).toInt();
    _controller = YoutubePlayerController.fromVideoId(
      videoId: _track.videoId,
      autoPlay: true,
      params: const YoutubePlayerParams(showFullscreenButton: true),
    );
  }

  Future<void> _move(int amount) async {
    final next = _index + amount;
    if (next < 0 || next >= widget.playlist.length || _changingTrack) return;
    setState(() => _changingTrack = true);
    _index = next;
    await _controller.loadVideoById(videoId: _track.videoId);
    if (mounted) setState(() => _changingTrack = false);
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
                Center(child: Container(width: 42, height: 4,
                    decoration: BoxDecoration(color: _ink.withValues(alpha: .20), borderRadius: BorderRadius.circular(10)))),
                const SizedBox(height: 22),
                Row(children: [
                  Container(width: 46, height: 46,
                      decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF9B7BEA), _purple]), borderRadius: BorderRadius.circular(15)),
                      child: const Icon(Icons.graphic_eq_rounded, color: Colors.white, size: 26)),
                  const SizedBox(width: 13),
                  Expanded(child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Column(key: ValueKey(_index), crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('NOW PLAYING', style: TextStyle(color: _purple, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(_track.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _ink, fontSize: 18, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(_track.artist, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: _ink.withValues(alpha: .62), fontSize: 13)),
                    ]),
                  )),
                  IconButton(tooltip: 'Close player', onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close_rounded, color: _ink)),
                ]),
                const SizedBox(height: 20),
                // Official YouTube player remains visible and unobstructed.
                ClipRRect(borderRadius: BorderRadius.circular(18), child: YoutubePlayer(controller: _controller, aspectRatio: 16 / 9)),
                const SizedBox(height: 15),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  IconButton.filledTonal(
                    tooltip: 'Previous song',
                    onPressed: _index == 0 || _changingTrack ? null : () => _move(-1),
                    icon: const Icon(Icons.skip_previous_rounded, size: 30),
                    style: IconButton.styleFrom(backgroundColor: const Color(0xFFE9E1F8), foregroundColor: _ink),
                  ),
                  const SizedBox(width: 28),
                  IconButton.filledTonal(
                    tooltip: 'Next song',
                    onPressed: _index == widget.playlist.length - 1 || _changingTrack ? null : () => _move(1),
                    icon: const Icon(Icons.skip_next_rounded, size: 30),
                    style: IconButton.styleFrom(backgroundColor: const Color(0xFFE9E1F8), foregroundColor: _ink),
                  ),
                ]),
                Center(child: Text('Track ${_index + 1} of ${widget.playlist.length}',
                    style: TextStyle(color: _ink.withValues(alpha: .55), fontSize: 11, fontWeight: FontWeight.w600))),
                const SizedBox(height: 13),
                Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .82), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE9E1F8))),
                    child: Row(children: [
                      const Icon(Icons.headphones_rounded, color: _purple, size: 20),
                      const SizedBox(width: 10),
                      Expanded(child: Text('Enjoy your music. You can move through this playlist using the controls above.',
                          style: TextStyle(color: _ink.withValues(alpha: .75), fontSize: 12, height: 1.35))),
                    ])),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

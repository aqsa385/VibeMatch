import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../services/song_player.dart';

/// Result aur Saved dono screens yahi use karti hain.
/// Agar song ki YouTube id hai -> poora song (app ke andar sheet mein).
/// Warna -> purana 30 sec iTunes preview.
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
    await player.stop(); // 30 sec wala preview chal raha ho to band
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

/// Poora song app ke andar chalata hai (YouTube ka official embedded player).
/// YouTube ka rule: player poora nazar aana chahiye (kam az kam 200x200),
/// aur us ke upar koi overlay nahi lagana. Isliye yahan player bina kisi cheez
/// ke upar rakhe, seedha dikhaya gaya hai.
Future<void> showFullSongSheet(
  BuildContext context, {
  required String title,
  required String artist,
  required String videoId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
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
    _controller.close(); // sheet band = music band
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(widget.artist, style: textTheme.bodyMedium),
            const SizedBox(height: 14),
            YoutubePlayer(
              controller: _controller,
              aspectRatio: 16 / 9,
            ),
          ],
        ),
      ),
    );
  }
}

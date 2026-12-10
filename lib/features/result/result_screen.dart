import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/color_extractor.dart';
import '../../data/models/mood.dart';
import '../../services/match_service.dart';
import '../../services/song_player.dart';
import 'widgets/song_tile.dart';

class ResultArgs {
  const ResultArgs({
    this.mood,
    this.imagePath,
    this.colors = const [],
    this.valence,
    this.energy,
  });

  final Mood? mood;
  final String? imagePath;
  final List<ExtractedColor> colors;
  final double? valence;
  final double? energy;
}

class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, this.args});

  final ResultArgs? args;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  final _service = MatchService();

  String? _matchId;
  List<PlaceholderSong> _songs = [];

  bool _loading = true;
  bool _saved = false;
  String? _error;

  Mood get _mood => widget.args?.mood ?? Mood.chill;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      _matchId ??= await _service.createMatch(
        mood: _mood,
        imagePath: widget.args?.imagePath,
        colors: widget.args?.colors ?? const [],
      );

      _songs = await _service.songs(_matchId!, _mood);
    } catch (e) {
      debugPrint('Supabase error: $e');
      _error = 'Could not load your playlist.';
    }

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  /// Song preview play/pause karta hai.
  Future<void> _play(PlaceholderSong song) async {
    await SongPlayer.instance.toggle(
      id: song.id,
      title: song.title,
      artist: song.artist,
      previewUrl: song.previewUrl,
    );

    if (!mounted) return;

    final error = SongPlayer.instance.error;

    if (error != null) {
      _snack(error);
    }
  }

  Future<void> _save() async {
    if (_matchId == null) return;

    try {
      await _service.save(_matchId!);

      if (!mounted) return;

      setState(() => _saved = true);
      _snack('Playlist saved');
    } catch (e) {
      debugPrint('Supabase error: $e');
      _snack('Could not save. Try again.');
    }
  }

  Future<void> _more() async {
    if (_matchId == null) return;

    try {
      final added = await _service.moreSongs(_matchId!);
      final songs = await _service.songs(_matchId!, _mood);

      if (!mounted) return;

      setState(() => _songs = songs);

      _snack(
        added == 0
            ? 'No more songs for this mood'
            : '$added songs added',
      );
    } catch (e) {
      debugPrint('Supabase error: $e');
      _snack('Could not get more songs.');
    }
  }

  void _snack(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  @override
  void dispose() {
    SongPlayer.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final path = widget.args?.imagePath;
    final colors = widget.args?.colors ?? const <ExtractedColor>[];
    final mood = _mood;

    final fromPhoto = path != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vibe Match'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                children: [
                  if (path != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.file(
                        File(path),
                        height: 220,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),

                  const SizedBox(height: 16),

                  Text(
                    'Your Vibe',
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  if (colors.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      'Colors extracted',
                      style: textTheme.titleSmall,
                    ),
                    const SizedBox(height: 10),
                    _PaletteRow(colors: colors),
                  ],

                  const SizedBox(height: 18),

                  _MoodChip(
                    mood: mood,
                    text: '${mood.label} : ${mood.tagline}',
                  ),

                  Padding(
                    padding: const EdgeInsets.only(top: 6, left: 6),
                    child: Text(
                      fromPhoto
                          ? 'Detected from your photo'
                          : 'Mood you picked',
                      style: textTheme.bodySmall,
                    ),
                  ),

                  const SizedBox(height: 24),

                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Playlist',
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed:
                            _saved || _matchId == null ? null : _save,
                        icon: Icon(
                          _saved
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                        ),
                        label: Text(_saved ? 'Saved' : 'Save'),
                      ),
                    ],
                  ),

                  if (_loading)
                    const Center(
                      child: CircularProgressIndicator(),
                    )
                  else if (_error != null)
                    Column(
                      children: [
                        Text(_error!),
                        TextButton(
                          onPressed: _load,
                          child: const Text('Retry'),
                        ),
                      ],
                    )
                  else if (_songs.isEmpty)
                    const Text(
                      'No songs found for this mood yet.',
                    )
                  else
                    for (final song in _songs)
                      SongTile(
                        song: song,
                        onPlay: () => _play(song),
                      ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => context.push('/select-mood'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                      ),
                      child: const Text('Change mood'),
                    ),
                  ),

                  const SizedBox(width: 14),

                  Expanded(
                    child: FilledButton(
                      onPressed: _matchId == null ? null : _more,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                      ),
                      child: const Text('More songs'),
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
}

class _PaletteRow extends StatelessWidget {
  const _PaletteRow({required this.colors});

  final List<ExtractedColor> colors;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;

        final n = colors.length;

        final size = ((constraints.maxWidth - gap * (n - 1)) / n)
            .clamp(30.0, 56.0);

        return Row(
          children: [
            for (var i = 0; i < n; i++) ...[
              if (i > 0) const SizedBox(width: gap),
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: colors[i].color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.black12,
                    width: 1.5,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _MoodChip extends StatelessWidget {
  const _MoodChip({
    required this.mood,
    required this.text,
  });

  final Mood mood;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: mood.background,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: mood.color,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Icon(
            mood.icon,
            color: mood.color,
            size: 30,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
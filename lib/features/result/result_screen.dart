import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/color_extractor.dart';
import '../../data/models/mood.dart';
import '../../services/match_service.dart';
import '../../services/song_player.dart';
import '../player/full_song_sheet.dart';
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
  bool _saving = false;
  bool _saved = false;
  bool _loadingMore = false;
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

    if (mounted) setState(() => _loading = false);
  }

  Future<void> _play(PlaceholderSong song) {
    final playableTracks = _songs
        .where((item) => item.youtubeVideoId != null && item.youtubeVideoId!.isNotEmpty)
        .map((item) => PlaylistTrack(
      title: item.title,
      artist: item.artist,
      videoId: item.youtubeVideoId!,
    ))
        .toList();
    final queueIndex = playableTracks.indexWhere((item) => item.videoId == song.youtubeVideoId);

    return playSong(
      context,
      id: song.id,
      title: song.title,
      artist: song.artist,
      previewUrl: song.previewUrl,
      youtubeVideoId: song.youtubeVideoId,
      playlist: playableTracks,
      currentIndex: queueIndex < 0 ? 0 : queueIndex,
    );
  }

  Future<void> _save() async {
    if (_matchId == null || _saving || _saved) return;
    setState(() => _saving = true);
    try {
      await _service.save(_matchId!);
      if (!mounted) return;
      setState(() => _saved = true);
      _snack('Playlist saved to your library');
    } catch (e) {
      debugPrint('Supabase error: $e');
      _snack('Could not save. Try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _more() async {
    if (_matchId == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final added = await _service.moreSongs(_matchId!);
      final songs = await _service.songs(_matchId!, _mood);
      if (!mounted) return;
      setState(() => _songs = songs);
      _snack(added == 0 ? 'No more songs for this mood' : '$added songs added');
    } catch (e) {
      debugPrint('Supabase error: $e');
      _snack('Could not get more songs.');
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    SongPlayer.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mood = _mood;
    final path = widget.args?.imagePath;
    final colors = widget.args?.colors ?? const <ExtractedColor>[];
    final fromPhoto = path != null;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFF8F0),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF493B3B)),
        ),
        title: const Text(
          'Your Vibe',
          style: TextStyle(
            color: Color(0xFF493B3B),
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Home',
            onPressed: () => context.go('/home'),
            icon: const Icon(Icons.home_rounded, color: Color(0xFF493B3B)),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
                children: [
                  _MoodHero(
                    mood: mood,
                    fromPhoto: fromPhoto,
                    imagePath: path,
                  ),
                  if (colors.isNotEmpty) ...[
                    const SizedBox(height: 19),
                    const Text(
                      'Colors from your photo',
                      style: TextStyle(
                        color: Color(0xFF493B3B),
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 11),
                    _PaletteRow(colors: colors),
                  ],
                  const SizedBox(height: 27),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Made for this mood',
                              style: TextStyle(
                                color: Color(0xFF493B3B),
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'A little collection for how you feel.',
                              style: TextStyle(
                                color: Color(0xFF8C7771),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _saved || _saving || _matchId == null
                            ? null
                            : _save,
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF78566F),
                        ),
                        icon: _saving
                            ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                            : Icon(
                          _saved
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                        ),
                        label: Text(_saved ? 'Saved' : 'Save'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: _loading
                        ? const Padding(
                      key: ValueKey('loading'),
                      padding: EdgeInsets.symmetric(vertical: 36),
                      child: Center(
                        child: Column(
                          children: [
                            SizedBox(
                              width: 30,
                              height: 30,
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                color: Color(0xFF78566F),
                              ),
                            ),
                            SizedBox(height: 13),
                            Text('Finding songs for your mood...',
                                style: TextStyle(color: Color(0xFF8C7771), fontSize: 12)),
                          ],
                        ),
                      ),
                    )
                        : _error != null
                        ? _MessageState(
                      key: const ValueKey('error'),
                      message: _error!,
                      actionLabel: 'Try again',
                      onAction: _load,
                    )
                        : _songs.isEmpty
                        ? const _EmptyPlaylistState(key: ValueKey('empty'))
                        : Column(
                      key: const ValueKey('songs'),
                      children: _songs.asMap().entries.map(
                            (entry) => TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: Duration(milliseconds: 260 + (entry.key * 45).clamp(0, 360).toInt()),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, child) => Opacity(
                            opacity: value,
                            child: Transform.translate(
                              offset: Offset(0, 12 * (1 - value)),
                              child: child,
                            ),
                          ),
                          child: SongTile(
                            song: entry.value,
                            onPlay: () => _play(entry.value),
                            index: entry.key + 1,
                          ),
                        ),
                      ).toList(),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8F0),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF604B45).withOpacity(0.07),
                    blurRadius: 16,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => context.push('/select-mood'),
                      icon: const Icon(Icons.tune_rounded, size: 18),
                      label: const Text('Change mood'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF78566F),
                        side: const BorderSide(color: Color(0xFFD9C7D3)),
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(17),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _matchId == null || _loadingMore ? null : _more,
                      icon: _loadingMore
                          ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Icon(Icons.add_rounded, size: 19),
                      label: Text(_loadingMore ? 'Loading' : 'More songs'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF78566F),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(17),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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

class _MoodHero extends StatelessWidget {
  const _MoodHero({
    required this.mood,
    required this.fromPhoto,
    this.imagePath,
  });

  final Mood mood;
  final bool fromPhoto;
  final String? imagePath;

  _MoodStyle get _style {
    switch (mood) {
      case Mood.happy:
        return const _MoodStyle(
          top: Color(0xFFF7C47D),
          bottom: Color(0xFFE68F75),
          ink: Color(0xFF704A3C),
          title: 'A little sunshine\nfor your day.',
          note: 'Bright sounds and happy moments.',
          icon: Icons.wb_sunny_rounded,
        );
      case Mood.romantic:
        return const _MoodStyle(
          top: Color(0xFFF2C1C8),
          bottom: Color(0xFFD98E9F),
          ink: Color(0xFF704653),
          title: 'For the soft\nside of life.',
          note: 'Warm melodies, close to the heart.',
          icon: Icons.favorite_rounded,
        );
      case Mood.chill:
        return const _MoodStyle(
          top: Color(0xFFC5D8D7),
          bottom: Color(0xFF8FAEAE),
          ink: Color(0xFF3F6263),
          title: 'Take it slow.\nStay a while.',
          note: 'Easy sounds for a quieter moment.',
          icon: Icons.waves_rounded,
        );
      case Mood.sad:
        return const _MoodStyle(
          top: Color(0xFFC8C5D8),
          bottom: Color(0xFF9295B3),
          ink: Color(0xFF4F506F),
          title: 'Some feelings\nneed their songs.',
          note: 'A gentle place for the heavier days.',
          icon: Icons.cloud_rounded,
        );
      case Mood.energetic:
        return const _MoodStyle(
          top: Color(0xFFF5B58E),
          bottom: Color(0xFFE77D65),
          ink: Color(0xFF744437),
          title: 'Turn the day\nall the way up.',
          note: 'Big energy, bold sounds.',
          icon: Icons.bolt_rounded,
        );
      case Mood.dreamy:
        return const _MoodStyle(
          top: Color(0xFFE8C7D8),
          bottom: Color(0xFFB69BBF),
          ink: Color(0xFF684F70),
          title: 'Somewhere\nbetween dreams.',
          note: 'Floaty sounds for your own little world.',
          icon: Icons.air_rounded,
        );
      case Mood.focused:
        return const _MoodStyle(
          top: Color(0xFFC5D9D0),
          bottom: Color(0xFF8EADA2),
          ink: Color(0xFF45645A),
          title: 'Find your flow.\nKeep it going.',
          note: 'Steady sounds to stay in the moment.',
          icon: Icons.center_focus_strong_rounded,
        );
      case Mood.nostalgic:
        return const _MoodStyle(
          top: Color(0xFFE4C5A5),
          bottom: Color(0xFFB98770),
          ink: Color(0xFF704D40),
          title: 'A little trip\ndown memory lane.',
          note: 'Familiar feelings, wrapped in music.',
          icon: Icons.history_rounded,
        );
      case Mood.mysterious:
        return const _MoodStyle(
          top: Color(0xFFB8B8D0),
          bottom: Color(0xFF777A9D),
          ink: Color(0xFF41435F),
          title: 'Let the night\nkeep its secrets.',
          note: 'Deep sounds with a little mystery.',
          icon: Icons.nights_stay_rounded,
        );
      case Mood.confident:
        return const _MoodStyle(
          top: Color(0xFFE7B0A0),
          bottom: Color(0xFFC87563),
          ink: Color(0xFF713F36),
          title: 'This is your\nmain character day.',
          note: 'Strong sounds. Your kind of confidence.',
          icon: Icons.local_fire_department_rounded,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = _style;

    return Container(
      height: 238,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [style.top, style.bottom],
        ),
      ),
      child: Stack(
        children: [
          if (fromPhoto && imagePath != null)
            Positioned.fill(
              child: Image.file(
                File(imagePath!),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          if (fromPhoto && imagePath != null)
            Positioned.fill(
              child: ColoredBox(
                color: const Color(0xFF493B3B).withOpacity(0.28),
              ),
            ),
          Positioned(
            right: -25,
            top: -35,
            child: Icon(
              style.icon,
              size: 180,
              color: (fromPhoto ? Colors.white : style.ink)
                  .withOpacity(fromPhoto ? 0.19 : 0.10),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            top: 18,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.40),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    fromPhoto ? 'PHOTO INSPIRED' : 'YOUR SELECTED MOOD',
                    style: TextStyle(
                      color: fromPhoto ? Colors.white : style.ink,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const Spacer(),
                Icon(
                  style.icon,
                  color: fromPhoto ? Colors.white : style.ink,
                  size: 22,
                ),
              ],
            ),
          ),
          Positioned(
            left: 21,
            right: 18,
            bottom: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mood.label.toUpperCase(),
                  style: TextStyle(
                    color: fromPhoto ? Colors.white : style.ink,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  style.title,
                  style: TextStyle(
                    color: fromPhoto ? Colors.white : style.ink,
                    fontSize: 27,
                    height: 1.08,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.7,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  style.note,
                  style: TextStyle(
                    color: fromPhoto
                        ? Colors.white.withOpacity(0.9)
                        : style.ink.withOpacity(0.85),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MoodStyle {
  const _MoodStyle({
    required this.top,
    required this.bottom,
    required this.ink,
    required this.title,
    required this.note,
    required this.icon,
  });

  final Color top;
  final Color bottom;
  final Color ink;
  final String title;
  final String note;
  final IconData icon;
}

class _PaletteRow extends StatelessWidget {
  const _PaletteRow({required this.colors});
  final List<ExtractedColor> colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < colors.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 39,
              decoration: BoxDecoration(
                color: colors[i].color,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: Colors.black12),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _EmptyPlaylistState extends StatelessWidget {
  const _EmptyPlaylistState({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(22, 25, 22, 22),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F0E9),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFEADDD2)),
      ),
      child: Column(children: [
        Container(
          width: 58,
          height: 58,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFEADCE6),
          ),
          child: const Icon(Icons.music_off_rounded, color: Color(0xFF78566F), size: 28),
        ),
        const SizedBox(height: 12),
        const Text('Your playlist is taking a quiet moment',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF493B3B), fontWeight: FontWeight.w800, fontSize: 15)),
        const SizedBox(height: 5),
        const Text('Try loading more songs or choose another mood.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF8C7771), fontSize: 12, height: 1.4)),
      ]),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    super.key,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Text(message, style: const TextStyle(color: Color(0xFF8C7771))),
          TextButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}

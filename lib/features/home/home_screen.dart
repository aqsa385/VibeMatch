import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/app_bottom_nav.dart';

/// VibeMatch home dashboard.
///
/// Keeps the existing GoRouter routes and bottom navigation while giving
/// the home screen a more visual, music-focused layout.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const Color _background = Color(0xFFF7F3FF);
  static const Color _purple = Color(0xFF7657D6);
  static const Color _deepPurple = Color(0xFF40335F);
  static const Color _mutedText = Color(0xFF777087);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      bottomNavigationBar: const AppBottomNav(current: NavTab.home),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            _buildHeader(context),
            const SizedBox(height: 28),
            _buildGreeting(context),
            const SizedBox(height: 20),
            _buildHeroCard(context),
            const SizedBox(height: 30),
            _buildSectionHeading(
              title: 'Create your vibe',
              subtitle: 'Choose how you want to find your sound.',
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _FeatureCard(
                    title: 'From a photo',
                    subtitle: 'Turn colors into music',
                    icon: Icons.photo_library_rounded,
                    gradient: const [
                      Color(0xFFE9DEFF),
                      Color(0xFFF4EFFF),
                    ],
                    iconColor: const Color(0xFF7252D0),
                    onTap: () => context.push('/upload-photo'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _FeatureCard(
                    title: 'From a mood',
                    subtitle: 'Choose how you feel',
                    icon: Icons.mood_rounded,
                    gradient: const [
                      Color(0xFFFFEBCB),
                      Color(0xFFFFF5E3),
                    ],
                    iconColor: const Color(0xFFE18A24),
                    onTap: () => context.push('/select-mood'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            _buildLibraryCard(context),
            const SizedBox(height: 22),
            Center(
              child: Text(
                'A little moment. A whole new soundtrack.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _mutedText.withValues(alpha: 0.85),
                  fontSize: 12,
                  letterSpacing: 0.2,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF8D70EA), Color(0xFF6447C5)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: _purple.withValues(alpha: 0.22),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(
            Icons.music_note_rounded,
            color: Colors.white,
            size: 27,
          ),
        ),
        const SizedBox(width: 11),
        const Text(
          'VibeMatch',
          style: TextStyle(
            color: _deepPurple,
            fontSize: 21,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const Spacer(),
        Material(
          color: Colors.white.withValues(alpha: 0.85),
          shape: const CircleBorder(),
          child: IconButton(
            tooltip: 'Profile',
            onPressed: () => context.go('/profile'),
            icon: const Icon(
              Icons.person_outline_rounded,
              color: _deepPurple,
              size: 23,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGreeting(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'YOUR PERSONAL SOUNDTRACK',
          style: TextStyle(
            color: _purple,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'What does your world\nsound like today?',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: _deepPurple,
            fontWeight: FontWeight.w800,
            height: 1.12,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Turn a photo or a feeling into your next favorite playlist.',
          style: TextStyle(
            color: _mutedText,
            fontSize: 13,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  Widget _buildHeroCard(BuildContext context) {
    // Use the real system text scale (without an upper cap), because the
    // Text widgets below also respect the user's accessibility setting.
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final showIllustration = textScale <= 1.25;
    final heroHeight = 240 * textScale;

    return Container(
      constraints: BoxConstraints(minHeight: heroHeight),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(27),
        gradient: const LinearGradient(
          colors: [Color(0xFF8B6BE5), Color(0xFF5941A6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6247B8).withValues(alpha: 0.24),
            blurRadius: 22,
            offset: const Offset(0, 11),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -35,
            top: -55,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            right: 16,
            bottom: -78,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.13),
                  width: 24,
                ),
              ),
            ),
          ),
          if (showIllustration)
            Positioned(
              right: 27,
              top: 38,
              child: Transform.rotate(
                angle: -0.16,
                child: Container(
                  width: 104,
                  height: 126,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFDDAA),
                    borderRadius: BorderRadius.circular(19),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.16),
                        blurRadius: 18,
                        offset: const Offset(0, 9),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Positioned(
                        top: 13,
                        left: 13,
                        child: Icon(
                          Icons.auto_awesome_rounded,
                          color: Color(0xFFB77B45),
                          size: 17,
                        ),
                      ),
                      Icon(
                        Icons.waves_rounded,
                        color: const Color(0xFF7657D6).withValues(alpha: 0.9),
                        size: 54,
                      ),
                      const Positioned(
                        bottom: 12,
                        child: Text(
                          'YOUR VIBE',
                          style: TextStyle(
                            color: Color(0xFF66518D),
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (showIllustration)
            Positioned(
              right: 111,
              bottom: 31,
              child: Icon(
                Icons.music_note_rounded,
                size: 35,
                color: Colors.white.withValues(alpha: 0.65),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              21,
              22,
              showIllustration ? 142 : 21,
              20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.17),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                  child: const Text(
                    'DISCOVER YOUR SOUND',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Your moments.\nYour music.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  'Find the playlist that feels like you.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.83),
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 39,
                  child: FilledButton(
                    onPressed: () => context.push('/choose-option'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: _deepPurple,
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Find my vibe'),
                        SizedBox(width: 5),
                        Icon(Icons.arrow_forward_rounded, size: 15),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeading({
    required String title,
    required String subtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _deepPurple,
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            color: _mutedText,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildLibraryCard(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.82),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: () => context.go('/downloads'),
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFECE4FF),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.library_music_rounded,
                  color: _purple,
                  size: 25,
                ),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your saved playlists',
                      style: TextStyle(
                        color: _deepPurple,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'All your favorite vibes in one place',
                      style: TextStyle(
                        color: _mutedText,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: _purple,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.iconColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> gradient;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(23),
        child: Ink(
          height: 164 * textScale,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(23),
            border: Border.all(
              color: iconColor.withValues(alpha: 0.08),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const Spacer(),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF40335F),
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                maxLines: 2,
                style: TextStyle(
                  color: const Color(0xFF51466B).withValues(alpha: 0.82),
                  fontSize: 10,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
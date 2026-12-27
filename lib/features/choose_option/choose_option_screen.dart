import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/app_bottom_nav.dart';
import 'widgets/option_card.dart';

class ChooseOptionScreen extends StatelessWidget {
  const ChooseOptionScreen({super.key});

  static const _ink = Color(0xFF40335F);
  static const _purple = Color(0xFF7657D6);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF8FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF8FF),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          tooltip: 'Go back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: _ink,
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          },
        ),
        title: const Text(
          'Create your vibe',
          style: TextStyle(color: _ink, fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      bottomNavigationBar: const AppBottomNav(current: NavTab.create),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight - 42),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFEDE5FF), Color(0xFFF8EFFF), Color(0xFFFFF0F5)],
                      ),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 66,
                          height: 66,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .82),
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: const Icon(Icons.auto_awesome_rounded, color: _purple, size: 34),
                        ),
                        const SizedBox(height: 15),
                        Text(
                          'Choose your option',
                          textAlign: TextAlign.center,
                          style: textTheme.headlineSmall?.copyWith(
                            color: _ink,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.5,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          'Let a picture or your current mood set the soundtrack.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: _ink.withValues(alpha: .68),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  OptionCard(
                    icon: Icons.photo_camera_back_rounded,
                    iconColor: const Color(0xFF7657D6),
                    background: const Color(0xFFF0EAFE),
                    title: 'Use a picture',
                    subtitle: 'Capture a moment or choose from gallery',
                    eyebrow: 'VISUAL MOOD',
                    onTap: () => context.push('/upload-photo'),
                  ),
                  const SizedBox(height: 16),
                  OptionCard(
                    icon: Icons.mood_rounded,
                    iconColor: const Color(0xFF9A65C8),
                    background: const Color(0xFFF9EAF4),
                    title: 'Choose a mood',
                    subtitle: 'Tell us how you feel right now',
                    eyebrow: 'FEELING FIRST',
                    onTap: () => context.push('/select-mood'),
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: Text(
                      'A playlist that feels like you.',
                      style: TextStyle(
                        color: _ink.withValues(alpha: .48),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: .2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

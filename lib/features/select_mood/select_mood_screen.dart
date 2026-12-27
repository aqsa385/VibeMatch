import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/mood.dart';
import '../result/result_screen.dart';
import 'widgets/mood_card.dart';

class SelectMoodScreen extends StatefulWidget {
  const SelectMoodScreen({super.key});

  @override
  State<SelectMoodScreen> createState() => _SelectMoodScreenState();
}

class _SelectMoodScreenState extends State<SelectMoodScreen> {
  Mood? _selected;

  static const _background = Color(0xFFF7F3FF);
  static const _purple = Color(0xFF7657D6);
  static const _deepPurple = Color(0xFF40335F);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'Choose your mood',
          style: TextStyle(color: _deepPurple, fontWeight: FontWeight.w800),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: _selected == null ? 0.55 : 1,
            child: SizedBox(
              height: 56,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _purple,
                  disabledBackgroundColor: _purple.withValues(alpha: 0.35),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: _selected == null
                    ? null
                    : () => context.push(
                  '/result',
                  extra: ResultArgs(mood: _selected),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Create my playlist'),
                    const SizedBox(width: 10),
                    const Icon(Icons.arrow_forward_rounded, size: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'What does today feel like?',
                    style: TextStyle(
                      color: _deepPurple,
                      fontSize: 23,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Pick a feeling and we’ll find the music for it.',
                    style: TextStyle(
                      color: _deepPurple.withValues(alpha: 0.65),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 14.0;
                  final width = (constraints.maxWidth - 44 - gap) / 2;
                  final textScale = MediaQuery.textScalerOf(context)
                      .scale(1)
                      .clamp(1.0, 1.8)
                      .toDouble();
                  final baseHeight =
                  (width * 0.94).clamp(148.0, 190.0).toDouble();
                  final height = baseHeight * textScale;
                  return GridView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(22, 2, 22, 22),
                    itemCount: Mood.values.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: gap,
                      mainAxisSpacing: gap,
                      mainAxisExtent: height,
                    ),
                    itemBuilder: (context, index) {
                      final mood = Mood.values[index];
                      return MoodCard(
                        mood: mood,
                        selected: _selected == mood,
                        onTap: () => setState(() => _selected = mood),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

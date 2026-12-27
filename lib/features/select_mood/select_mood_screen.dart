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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Choose Your Mood'), centerTitle: true),

      // Next button is pinned here, so it is always visible.
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: SizedBox(
            height: 54,
            child: FilledButton(
              onPressed: _selected == null
                  ? null
                  : () => context.push(
                '/result',
                extra: ResultArgs(mood: _selected),
              ),
              child: const Text('Next'),
            ),
          ),
        ),
      ),

      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Column(
            children: [
              Text('How are you feeling today?', style: textTheme.titleMedium),
              const SizedBox(height: 16),
              Expanded(
                child: LayoutBuilder(builder: (context, constraints) {
                  const spacing = 14.0;
                  final cellWidth = (constraints.maxWidth - spacing) / 2;
                  // Tile height follows the screen width, never too small or too big.
                  final cellHeight = (cellWidth * 0.9).clamp(110.0, 170.0);
                  return GridView.builder(
                    padding: const EdgeInsets.only(bottom: 12),
                    itemCount: Mood.values.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: spacing,
                      mainAxisSpacing: spacing,
                      mainAxisExtent: cellHeight,
                    ),
                    itemBuilder: (context, i) {
                      final mood = Mood.values[i];
                      return MoodCard(
                        mood: mood,
                        selected: _selected == mood,
                        onTap: () => setState(() => _selected = mood),
                      );
                    },
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
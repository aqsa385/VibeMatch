import 'package:flutter/material.dart';

/// Heading + cards that adapt to any screen height. Scrolls if it still doesn't fit.
class OptionPageLayout extends StatelessWidget {
  const OptionPageLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.cards,
    this.footer,
  });

  final String title;
  final String subtitle;
  final List<Widget> cards;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: LayoutBuilder(builder: (context, constraints) {
        const verticalPadding = 28.0; // 8 top + 20 bottom
        const gap = 16.0;
        const headerEstimate = 110.0;

        final free = constraints.maxHeight -
            verticalPadding -
            headerEstimate -
            gap * (cards.length - 1);
        final cardHeight = (free / cards.length).clamp(140.0, 220.0);

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight - verticalPadding,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(subtitle,
                    textAlign: TextAlign.center, style: textTheme.bodyMedium),
                const SizedBox(height: 24),
                for (var i = 0; i < cards.length; i++) ...[
                  if (i > 0) const SizedBox(height: gap),
                  SizedBox(height: cardHeight, child: cards[i]),
                ],
                if (footer != null) ...[
                  const SizedBox(height: 20),
                  Center(child: footer!),
                ],
              ],
            ),
          ),
        );
      }),
    );
  }
}
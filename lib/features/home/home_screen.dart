import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/widgets/app_bottom_nav.dart';
/// Placeholder. The real home / choose-option screen comes next.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('VibeMatch')),
      bottomNavigationBar: const AppBottomNav(current: NavTab.home),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Home screen coming soon'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => context.push('/choose-option'),
              child: const Text('Start Vibe Match'),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () async {
                await Supabase.instance.client.auth.signOut();
                if (context.mounted) context.go('/');
              },
              child: const Text('Log out'),
            ),
          ],
        ),
      ),
    );
  }
}

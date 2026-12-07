import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

enum NavTab { home, downloads, profile }

/// Bottom bar: Home (left), Downloads = saved playlists (center), Profile (right).
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.current});
  final NavTab current;

  void _go(BuildContext context, NavTab tab) {
    switch (tab) {
      case NavTab.home:
        context.go('/home');
      case NavTab.downloads:
        context.go('/downloads');
      case NavTab.profile:
        context.go('/profile');
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      elevation: 12,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 76,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _NavItem(
                label: 'Home',
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                selected: current == NavTab.home,
                onTap: () => _go(context, NavTab.home),
              ),
              Tooltip(
                message: 'Saved playlists',
                child: GestureDetector(
                  onTap: () => _go(context, NavTab.downloads),
                  child: Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2B2B3A),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: current == NavTab.downloads
                            ? scheme.primary
                            : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: const Icon(Icons.arrow_downward_rounded,
                        color: Colors.white, size: 30),
                  ),
                ),
              ),
              _NavItem(
                label: 'Profile',
                icon: Icons.person_outline_rounded,
                activeIcon: Icons.person_rounded,
                selected: current == NavTab.profile,
                onTap: () => _go(context, NavTab.profile),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;
    return InkResponse(
      onTap: onTap,
      radius: 40,
      child: SizedBox(
        width: 80,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? activeIcon : icon, color: color, size: 28),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
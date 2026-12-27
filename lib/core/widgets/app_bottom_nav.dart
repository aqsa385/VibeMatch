import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

enum NavTab { home, create, library, profile }

/// Bottom bar: Home | Create (center button) | Library (saved playlists) | Profile
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.current});
  final NavTab current;

  void _go(BuildContext context, NavTab tab) {
    switch (tab) {
      case NavTab.home:
        context.go('/home');
      case NavTab.create:
        context.go('/choose-option');
      case NavTab.library:
        context.go('/downloads');
      case NavTab.profile:
        context.go('/profile');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: Material(
          color: const Color(0xFFFBF8FF),
          elevation: 4,
          shadowColor: Colors.black26,
          borderRadius: BorderRadius.circular(28),
          child: SizedBox(
            height: 88,
            child: Row(
              children: [
                Expanded(
                  child: _NavItem(
                    label: 'Home',
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    selected: current == NavTab.home,
                    onTap: () => _go(context, NavTab.home),
                  ),
                ),
                Expanded(
                  child: _CreateItem(
                    selected: current == NavTab.create,
                    onTap: () => _go(context, NavTab.create),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    label: 'Library',
                    icon: Icons.library_music_outlined,
                    activeIcon: Icons.library_music_rounded,
                    selected: current == NavTab.library,
                    onTap: () => _go(context, NavTab.library),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    label: 'Profile',
                    icon: Icons.person_outline_rounded,
                    activeIcon: Icons.person_rounded,
                    selected: current == NavTab.profile,
                    onTap: () => _go(context, NavTab.profile),
                  ),
                ),
              ],
            ),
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
    final color = selected ? scheme.primary : Colors.black54;
    return InkResponse(
      onTap: onTap,
      radius: 40,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(selected ? activeIcon : icon, color: color, size: 28),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreateItem extends StatelessWidget {
  const _CreateItem({required this.selected, required this.onTap});
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkResponse(
      onTap: onTap,
      radius: 44,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: scheme.primary.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(Icons.add_rounded,
                    color: Colors.white, size: 34),
              ),
              const SizedBox(height: 4),
              Text(
                'Create',
                maxLines: 1,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? scheme.primary : scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
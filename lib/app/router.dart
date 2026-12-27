import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/animation.dart';

import 'package:flutter/material.dart';
import '../features/auth/account_created_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/signup_screen.dart';
import '../features/auth/welcome_screen.dart';
import '../features/home/home_screen.dart';

import '../features/choose_option/choose_option_screen.dart';
import '../features/upload_photo/upload_photo_screen.dart';
import '../features/select_mood/select_mood_screen.dart';
import '../features/result/result_screen.dart';

import '../features/analyzing/analyzing_screen.dart';
import '../features/downloads/downloads_screen.dart';
import '../features/profile/profile_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  // Login ke baghair andar ki screens band; logged-in user seedha home.
  redirect: (context, state) {
    final loggedIn = Supabase.instance.client.auth.currentSession != null;
    final path = state.matchedLocation;
    final isPublic = path == '/' || path == '/login' || path == '/signup';
    if (!loggedIn && !isPublic) return '/';
    if (loggedIn && isPublic) return '/home';
    return null;
  },
  routes: [
    GoRoute(path: '/', builder: (context, state) => const WelcomeScreen()),
    GoRoute(path: '/signup', builder: (context, state) => const SignupScreen()),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(path: '/account-created', builder: (context, state) => const AccountCreatedScreen(),),
    GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
    GoRoute(path: '/choose-option', builder: (c, s) => const ChooseOptionScreen()),
    GoRoute(path: '/upload-photo', builder: (c, s) => const UploadPhotoScreen()),
    GoRoute(
      path: '/select-mood',
      pageBuilder: (context, state) => CustomTransitionPage<void>(
        key: state.pageKey,
        child: const SelectMoodScreen(),
        transitionDuration: const Duration(milliseconds: 320),
        reverseTransitionDuration: const Duration(milliseconds: 260),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0.035, 0), end: Offset.zero).animate(curved),
              child: child,
            ),
          );
        },
      ),
    ),
    GoRoute(
      path: '/result',
      pageBuilder: (context, state) => CustomTransitionPage<void>(
        key: state.pageKey,
        child: ResultScreen(args: state.extra as ResultArgs?),
        transitionDuration: const Duration(milliseconds: 380),
        reverseTransitionDuration: const Duration(milliseconds: 280),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0, 0.045), end: Offset.zero).animate(curved),
              child: child,
            ),
          );
        },
      ),
    ),
    GoRoute(path: '/analyzing', builder: (c, s) => AnalyzingScreen(imagePath: s.extra as String),),
    GoRoute(path: '/downloads', builder: (c, s) => const DownloadsScreen()),
    GoRoute(path: '/profile', builder: (c, s) => const ProfileScreen()),
  ],
);

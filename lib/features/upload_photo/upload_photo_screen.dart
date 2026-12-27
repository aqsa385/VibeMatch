import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/widgets/app_bottom_nav.dart';
import '../../services/photo_picker_service.dart';

class UploadPhotoScreen extends StatefulWidget {
  const UploadPhotoScreen({super.key});

  @override
  State<UploadPhotoScreen> createState() => _UploadPhotoScreenState();
}

class _UploadPhotoScreenState extends State<UploadPhotoScreen> {
  final _service = PhotoPickerService();
  bool _busy = false;

  static const _ink = Color(0xFF40335F);
  static const _purple = Color(0xFF7657D6);

  Future<void> _pick(PhotoSource source) async {
    if (_busy) return;
    setState(() => _busy = true);

    final result = await _service.pick(source);
    if (!mounted) return;
    setState(() => _busy = false);

    switch (result.status) {
      case PickStatus.success:
        context.push('/analyzing', extra: result.path!);
        break;
      case PickStatus.cancelled:
        break;
      case PickStatus.denied:
        _snack(source == PhotoSource.camera
            ? 'Camera permission is needed to take a photo.'
            : 'Photo access is needed to choose an image.');
        break;
      case PickStatus.permanentlyDenied:
        _showSettingsDialog(source);
        break;
      case PickStatus.error:
        _snack('We could not open that image. Please try again.');
        break;
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _showSettingsDialog(PhotoSource source) {
    final what = source == PhotoSource.camera ? 'camera' : 'photos';
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Permission needed'),
        content: Text('VibeMatch needs access to your $what. Enable it in app settings to continue.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Not now')),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              openAppSettings();
            },
            child: const Text('Open settings'),
          ),
        ],
      ),
    );
  }

  Widget _choice({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color tint,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(23),
      child: InkWell(
        onTap: _busy ? null : onTap,
        borderRadius: BorderRadius.circular(23),
        child: Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(23),
            border: Border.all(color: tint.withValues(alpha: .18)),
          ),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, color: tint, size: 29),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: _ink, fontSize: 15, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: TextStyle(color: _ink.withValues(alpha: .58), fontSize: 11)),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, size: 16, color: tint),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF8FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF8FF),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          tooltip: 'Go back',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: _ink),
        ),
        title: const Text('Add a picture', style: TextStyle(color: _ink, fontWeight: FontWeight.w800)),
      ),
      bottomNavigationBar: const AppBottomNav(current: NavTab.create),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFEDE5FF), Color(0xFFF8EFFF), Color(0xFFFFEFF6)],
                  ),
                  borderRadius: BorderRadius.circular(27),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 104,
                      height: 104,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .85),
                        shape: BoxShape.circle,
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const Icon(Icons.image_rounded, color: _purple, size: 48),
                          Positioned(
                            right: 13,
                            bottom: 13,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(color: _purple, shape: BoxShape.circle),
                              child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 14),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 17),
                    const Text('A moment, a mood, a playlist.', textAlign: TextAlign.center,
                        style: TextStyle(color: _ink, fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text(
                      'Choose a photo with colors or a scene that matches the feeling you want to hear.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _ink.withValues(alpha: .65), fontSize: 12, height: 1.45),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text('CHOOSE YOUR PHOTO', style: TextStyle(color: _purple, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
              const SizedBox(height: 12),
              _choice(
                icon: Icons.camera_alt_rounded,
                title: 'Take a photo',
                subtitle: 'Capture something around you',
                tint: _purple,
                onTap: () => _pick(PhotoSource.camera),
              ),
              const SizedBox(height: 13),
              _choice(
                icon: Icons.photo_library_rounded,
                title: 'Upload from gallery',
                subtitle: 'Choose a photo already on your device',
                tint: const Color(0xFFAD68B8),
                onTap: () => _pick(PhotoSource.gallery),
              ),
              if (_busy) ...[
                const SizedBox(height: 24),
                const Center(child: CircularProgressIndicator(color: _purple)),
                const SizedBox(height: 8),
                const Center(child: Text('Opening your photo...', style: TextStyle(color: _ink, fontSize: 12))),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

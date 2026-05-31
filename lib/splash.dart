import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'dashboard_page.dart';

const Color kBg      = Color(0xFF0A0010);
const Color kSurface = Color(0xFF1A0030);
const Color kPrimary = Color(0xFFFF007A);
const Color kAccent  = Color(0xFFFF007A);
const Color kText    = Color(0xFFE2E8F0);
const Color kTextDim = Color(0xFF9AA4B2);

class SplashScreen extends StatefulWidget {
  final String username;
  final String password;
  final String role;
  final String sessionKey;
  final String expiredDate;
  final List<Map<String, dynamic>> listBug;
  final List<Map<String, dynamic>> listBugGroup;
  final List<Map<String, dynamic>> listDoos;
  final List<Map<String, dynamic>> news;

  const SplashScreen({
    super.key,
    required this.username,
    required this.password,
    required this.role,
    required this.sessionKey,
    required this.expiredDate,
    required this.listBug,
    required this.listBugGroup,
    required this.listDoos,
    required this.news,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late VideoPlayerController _videoCtrl;
  bool _videoInit = false;

  late AnimationController _fadeCtrl;
  late AnimationController _scaleCtrl;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();

    _fadeCtrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..forward();
    _scaleCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))..forward();
    _fadeAnim  = CurvedAnimation(parent: _fadeCtrl,  curve: Curves.easeOut);
    _scaleAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
        CurvedAnimation(parent: _scaleCtrl, curve: Curves.easeOutBack));

    _initVideo();
    // Tidak pakai delay tetap - navigasi setelah video selesai
  }

  Future<void> _initVideo() async {
    try {
      _videoCtrl = VideoPlayerController.asset('assets/videos/splash.mp4');
      await _videoCtrl.initialize();
      _videoCtrl.setLooping(false); // tidak loop - play sekali sampai habis
      _videoCtrl.setVolume(1.0);
      // Navigasi otomatis saat video selesai
      _videoCtrl.addListener(() {
        if (_videoCtrl.value.isInitialized &&
            !_videoCtrl.value.isPlaying &&
            _videoCtrl.value.position >= _videoCtrl.value.duration &&
            mounted) {
          _navigate();
        }
      });
      _videoCtrl.play();
      if (mounted) setState(() => _videoInit = true);
    } catch (_) {
      // Fallback jika video gagal load - tunggu 3 detik
      await Future.delayed(const Duration(seconds: 3));
      if (mounted) _navigate();
    }
  }

  void _navigate() {
    if (!mounted) return;
    Navigator.pushReplacement(context, PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, a, __) => DashboardPage(
        username: widget.username, password: widget.password,
        role: widget.role, sessionKey: widget.sessionKey,
        expiredDate: widget.expiredDate, listBug: widget.listBug,
        listBugGroup: widget.listBugGroup, listDoos: widget.listDoos,
        news: widget.news,
      ),
      transitionsBuilder: (_, a, __, child) =>
          FadeTransition(opacity: a, child: child),
    ));
  }

  @override
  void dispose() {
    _fadeCtrl.dispose(); _scaleCtrl.dispose();
    if (_videoInit) _videoCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: Stack(children: [
        // Background gradient
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [kBg, Color(0xFF0A0010), Color(0xFF0A0010)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
        // Video background
        if (_videoInit)
          SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: _videoCtrl.value.size.width,
                height: _videoCtrl.value.size.height,
                child: VideoPlayer(_videoCtrl),
              ),
            ),
          ),
        // Dark overlay
        Container(color: Colors.black.withOpacity(_videoInit ? 0.55 : 0.0)),
        // Top accent line
        Positioned(
          top: 0, left: 0, right: 0,
          child: Container(height: 2,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                Colors.transparent, kPrimary.withOpacity(0.8), kAccent, kPrimary.withOpacity(0.8), Colors.transparent,
              ]),
            ),
          ),
        ),
        // Center content
        Center(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: ScaleTransition(
              scale: _scaleAnim,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                // Logo
                Container(
                  width: 100, height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: kPrimary.withOpacity(0.5), width: 2.5),
                    boxShadow: [
                      BoxShadow(color: kPrimary.withOpacity(0.3), blurRadius: 30, spreadRadius: 3),
                      BoxShadow(color: kAccent.withOpacity(0.15), blurRadius: 60),
                    ],
                    color: kSurface,
                  ),
                  child: ClipOval(child: Image.asset('assets/images/logo.jpg', fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.shield_outlined, color: kPrimary, size: 40))),
                ),
                const SizedBox(height: 28),
                // App name
                const Text('LAWLIET EMPIRE',
                  style: TextStyle(
                    color: kText, fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 4,
                  ),
                ),
                const SizedBox(height: 8),
                Text('One Tap, One Dead',
                  style: TextStyle(color: kPrimary.withOpacity(0.7), fontSize: 13, letterSpacing: 2)),
                const SizedBox(height: 48),
                // Loading dots
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  _Dot(delay: 0),
                  const SizedBox(width: 8),
                  _Dot(delay: 200),
                  const SizedBox(width: 8),
                  _Dot(delay: 400),
                ]),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

class _Dot extends StatefulWidget {
  final int delay;
  const _Dot({required this.delay});
  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double> _a;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _a = Tween<double>(begin: 0.3, end: 1.0).animate(_c);
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _c.repeat(reverse: true);
    });
  }
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _a,
    child: Container(width: 7, height: 7,
      decoration: const BoxDecoration(shape: BoxShape.circle, color: kPrimary)),
  );
}

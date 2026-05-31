import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'splash.dart';

const String baseUrl = "http://papi.queen-official.com:2429";

// ── Palet Warna ──────────────────────────────────────────────
const Color kBg       = Color(0xFF0A0010);
const Color kSurface  = Color(0xFF1A0030);
const Color kPrimary  = Color(0xFFFF007A);
const Color kAccent   = Color(0xFFFF007A);
const Color kText     = Color(0xFFE2E8F0);
const Color kTextDim  = Color(0xFF9AA4B2);
const Color kBg2      = Color(0xFF0A0010);
const Color kBlue     = Color(0xFFFF44AA);
const Color kBlueAcc  = Color(0xFFFF007A);
const Color kSuccess  = Color(0xFF10B981);
const Color kError    = Color(0xFFEF4444);

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with TickerProviderStateMixin {
  final userController = TextEditingController();
  final passController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool isLoading = false;
  bool _obscurePassword = true;
  String? androidId;

  late AnimationController _fadeCtrl;
  late AnimationController _slideCtrl;
  late AnimationController _pulseCtrl;
  late AnimationController _orbitCtrl;
  late Animation<double>   _fadeAnim;
  late Animation<Offset>   _slideAnim;
  late Animation<double>   _pulseAnim;
  late Animation<double>   _orbitAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
    _slideCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat(reverse: true);
    _orbitCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 18))..repeat();

    _fadeAnim  = CurvedAnimation(parent: _fadeCtrl,  curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.18), end: Offset.zero)
        .animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOutCubic));
    _pulseAnim = Tween<double>(begin: 0.96, end: 1.04).animate(_pulseCtrl);
    _orbitAnim = Tween<double>(begin: 0, end: 1).animate(_orbitCtrl);

    _initAndroidId();
  }

  Future<void> _initAndroidId() async {
    try {
      final info = DeviceInfoPlugin();
      final android = await info.androidInfo;
      androidId = android.id;
    } catch (_) {}
    _tryAutoLogin();
  }

  Future<void> _tryAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final u = prefs.getString('username');
    final p = prefs.getString('password');
    final k = prefs.getString('key');
    if (u == null || p == null || k == null) return;
    try {
      final res = await http.get(Uri.parse(
          '$baseUrl/myInfo?username=$u&password=$p&androidId=$androidId&key=$k'))
          .timeout(const Duration(seconds: 15));
      final data = jsonDecode(res.body);
      if (data['valid'] == true && mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (_) => SplashScreen(
            username: u, password: p,
            role: data['role'], sessionKey: data['key'],
            expiredDate: data['expiredDate'],
            listBug: (data['listBug'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
            listBugGroup: (data['listBugGroup'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
            listDoos: (data['listDDoS'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
            news: (data['news'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
          ),
        ));
      }
    } catch (_) {}
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => isLoading = true);
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/validate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': userController.text.trim(),
          'password': passController.text.trim(),
          'androidId': androidId,
        }),
      ).timeout(const Duration(seconds: 20));
      final data = jsonDecode(res.body);
      if (data['valid'] == true && mounted) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('username', userController.text.trim());
        await prefs.setString('password', passController.text.trim());
        await prefs.setString('key', data['key']);
        Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (_) => SplashScreen(
            username: userController.text.trim(),
            password: passController.text.trim(),
            role: data['role'], sessionKey: data['key'],
            expiredDate: data['expiredDate'],
            listBug: (data['listBug'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
            listBugGroup: (data['listBugGroup'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
            listDoos: (data['listDDoS'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
            news: (data['news'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
          ),
        ));
      } else {
        _showError(data['message'] ?? 'Username atau password salah');
      }
    } on TimeoutException {
      _showError('Koneksi timeout. Coba lagi.');
    } catch (_) {
      _showError('Tidak dapat terhubung ke server.');
    }
    if (mounted) setState(() => isLoading = false);
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      content: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: kSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: kError.withOpacity(0.6)),
        ),
        child: Row(children: [
          const Icon(Icons.error_outline, color: kError, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(msg, style: const TextStyle(color: kText, fontSize: 13))),
        ]),
      ),
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 3),
    ));
  }

  @override
  void dispose() {
    _fadeCtrl.dispose(); _slideCtrl.dispose();
    _pulseCtrl.dispose(); _orbitCtrl.dispose();
    userController.dispose(); passController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: kBg,
      body: Stack(children: [
        // ── Gradient background ──
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [kBg, kBg2, Color(0xFF0A0010)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        // ── Orbiting glow rings ──
        AnimatedBuilder(
          animation: _orbitAnim,
          builder: (_, __) => Stack(children: [
            Positioned(
              top: size.height * 0.08,
              left: size.width * 0.5 + cos(_orbitAnim.value * 2 * pi) * 140,
              child: Container(
                width: 220, height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    kAccent.withOpacity(0.08), Colors.transparent,
                  ]),
                ),
              ),
            ),
            Positioned(
              bottom: size.height * 0.1,
              right: size.width * 0.1 + sin(_orbitAnim.value * 2 * pi) * 80,
              child: Container(
                width: 180, height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    kBlueAcc.withOpacity(0.07), Colors.transparent,
                  ]),
                ),
              ),
            ),
          ]),
        ),
        // ── Top accent line ──
        Positioned(
          top: 0, left: 0, right: 0,
          child: Container(height: 2,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                Colors.transparent, kPrimary.withOpacity(0.6),
                kAccent, kPrimary.withOpacity(0.6), Colors.transparent,
              ]),
            ),
          ),
        ),
        // ── Main content ──
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: Column(children: [
                  // ── Logo area ──
                  AnimatedBuilder(
                    animation: _pulseAnim,
                    builder: (_, child) => Transform.scale(scale: _pulseAnim.value, child: child),
                    child: Container(
                      width: 88, height: 88,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: kPrimary.withOpacity(0.5), width: 2),
                        boxShadow: [
                          BoxShadow(color: kPrimary.withOpacity(0.25), blurRadius: 24, spreadRadius: 2),
                          BoxShadow(color: kAccent.withOpacity(0.1), blurRadius: 48),
                        ],
                        color: kSurface,
                      ),
                      child: ClipOval(child: Image.asset('assets/images/logo.jpg', fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.shield_outlined, color: kPrimary, size: 36))),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // ── App name ──
                  const Text('Lawliet Empire',
                    style: TextStyle(
                      color: kText, fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('One Tap, One Dead',
                    style: TextStyle(color: kPrimary.withOpacity(0.7), fontSize: 12, letterSpacing: 2.5)),
                  const SizedBox(height: 36),
                  // ── Card form ──
                  Container(
                    decoration: BoxDecoration(
                      color: kSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: kPrimary.withOpacity(0.15), width: 1),
                      boxShadow: [
                        BoxShadow(color: Color(0x66000000), blurRadius: 30, offset: const Offset(0, 12)),
                        BoxShadow(color: kAccent.withOpacity(0.06), blurRadius: 40),
                      ],
                    ),
                    padding: const EdgeInsets.all(28),
                    child: Form(
                      key: _formKey,
                      child: Column(children: [
                        // Username
                        _buildField(userController, 'Username', Icons.person_outline, false),
                        const SizedBox(height: 14),
                        // Password
                        _buildField(passController, 'Password', Icons.lock_outline, true),
                        const SizedBox(height: 28),
                        // Login button
                        _buildButton(),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // ── Contact ──
                  GestureDetector(
                    onTap: () => launchUrl(Uri.parse('https://t.me/chicaatractiva'), mode: LaunchMode.externalApplication),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.telegram, color: kTextDim, size: 15),
                      const SizedBox(width: 6),
                      Text('Hubungi @chicaatractiva untuk membeli akun', style: TextStyle(color: kTextDim, fontSize: 12)),
                    ]),
                  ),
                  const SizedBox(height: 32),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildField(TextEditingController ctrl, String hint, IconData icon, bool isPass) {
    return Container(
      decoration: BoxDecoration(
        color: kBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kPrimary.withOpacity(0.2)),
      ),
      child: TextFormField(
        controller: ctrl,
        obscureText: isPass ? _obscurePassword : false,
        style: const TextStyle(color: kText, fontSize: 14),
        validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: kTextDim.withOpacity(0.5), fontSize: 14),
          prefixIcon: Icon(icon, color: kAccent.withOpacity(0.7), size: 20),
          suffixIcon: isPass ? IconButton(
            icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility,
              color: kTextDim.withOpacity(0.5), size: 18),
            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
          ) : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildButton() {
    return SizedBox(
      width: double.infinity, height: 50,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(
            colors: [kAccent, kBlueAcc],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          boxShadow: [
            BoxShadow(color: kAccent.withOpacity(0.35), blurRadius: 16, offset: const Offset(0, 5)),
          ],
        ),
        child: ElevatedButton(
          onPressed: isLoading ? null : _login,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent, foregroundColor: Colors.white,
            shadowColor: Colors.transparent, elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: isLoading
              ? const SizedBox(width: 20, height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
              : const Text('Masuk', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
        ),
      ),
    );
  }
}

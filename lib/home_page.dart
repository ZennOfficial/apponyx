import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class HomePage extends StatefulWidget {
  final String username;
  final String password;
  final String sessionKey;
  final List<Map<String, dynamic>> listBug;
  final String role;
  final String expiredDate;

  const HomePage({
    super.key,
    required this.username,
    required this.password,
    required this.sessionKey,
    required this.listBug,
    required this.role,
    required this.expiredDate,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  final targetController = TextEditingController();
  late AnimationController _fadeController;
  late AnimationController _pulseController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _pulseAnimation;

  String selectedBugId = "";
  String _senderMode   = 'global';
  bool _isSending      = false;
  String? _responseMessage;

  // Death Note theme colors
  final Color cardDark         = const Color(0xFF1A0030);
  final Color cardDarker       = const Color(0xFF0A0010);
  final Color successGreen     = const Color(0xFF10B981);
  final Color warningOrange    = const Color(0xFFF59E0B);
  final Color dangerRed        = const Color(0xFFFF007A);

  @override
  void initState() {
    super.initState();
    _fadeController  = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..forward();
    _pulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat(reverse: true);
    _fadeAnimation   = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut));
    _pulseAnimation  = Tween<double>(begin: 0.9, end: 1.05).animate(_pulseController);
    if (widget.listBug.isNotEmpty) selectedBugId = widget.listBug[0]['bug_id'];
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _pulseController.dispose();
    targetController.dispose();
    super.dispose();
  }

  String? formatPhoneNumber(String input) {
    final cleaned = input.replaceAll(RegExp(r'[^\d+]'), '');
    if (!cleaned.startsWith('+') || cleaned.length < 8) return null;
    return cleaned;
  }

  Future<void> _sendBug() async {
    final rawInput = targetController.text.trim();
    final target   = formatPhoneNumber(rawInput);
    final key      = widget.sessionKey;

    if (target == null || key.isEmpty) {
      _showSnack('Invalid Number', 'Gunakan format +62xxxxxxxxxx', dangerRed);
      return;
    }
    if (selectedBugId.isEmpty) {
      _showSnack('Pilih Bug', 'Pilih bug terlebih dahulu', warningOrange);
      return;
    }

    setState(() { _isSending = true; _responseMessage = null; });

    try {
      final url = 'http://papi.queen-official.com:2429/sendBug'
          '?key=$key&target=$target&bug=$selectedBugId&mode=$_senderMode';
      final res  = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 30));
      final data = jsonDecode(res.body);

      if (data['cooldown'] == true) {
        final wait = data['wait'] ?? '';
        setState(() => _responseMessage = '⏳ Cooldown: Tunggu${wait != '' ? ' $wait detik' : ' beberapa saat'}.');
      } else if (data['valid'] == false) {
        setState(() => _responseMessage = '❌ ${data['message'] ?? 'Silakan login ulang.'}');
      } else if (data['sended'] == false) {
        setState(() => _responseMessage = '⚠️ Gagal: Server sedang maintenance.');
      } else {
        setState(() => _responseMessage = '✅ Berhasil mengirim bug ke $target!');
        targetController.clear();
      }
    } on TimeoutException {
      setState(() => _responseMessage = '❌ Timeout: Server tidak merespons.');
    } catch (_) {
      setState(() => _responseMessage = '❌ Error: Terjadi kesalahan. Coba lagi.');
    } finally {
      setState(() => _isSending = false);
    }
  }

  void _showSnack(String title, String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: Colors.transparent, elevation: 0,
      content: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cardDarker, borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.5)),
          boxShadow: [BoxShadow(color: color.withOpacity(0.3), blurRadius: 8)],
        ),
        child: Row(children: [
          Icon(color == successGreen ? Icons.check_circle : color == dangerRed ? Icons.error : Icons.info, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
            Text(msg,   style: TextStyle(color: Color(0xB2FFFFFF), fontSize: 11)),
          ])),
        ]),
      ),
      behavior: SnackBarBehavior.floating, margin: const EdgeInsets.all(14),
      duration: const Duration(seconds: 4),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0010),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            _buildHeader(),
            const SizedBox(height: 20),
            _buildControlPanel(),
            const SizedBox(height: 20),
            if (_responseMessage != null) ...[
              _buildResponseMessage(),
              const SizedBox(height: 16),
            ],
            _buildSendButton(),
            const SizedBox(height: 24),
          ]),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFF1A0030), const Color(0x4CFF007A)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x66FF007A)),
        boxShadow: [BoxShadow(color: const Color(0x26FF007A), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Row(children: [
        AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (_, child) => Transform.scale(scale: _pulseAnimation.value, child: child),
          child: Container(width: 54, height: 54,
            decoration: BoxDecoration(shape: BoxShape.circle,
              border: Border.all(color: const Color(0x99FF007A), width: 2)),
            child: ClipOval(child: Image.asset('assets/images/logo.jpg', fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(Icons.person, color: Colors.white54, size: 28))),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.username, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0x4CFF007A), borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0x80FF007A)),
              ),
              child: Text(widget.role.toUpperCase(),
                style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 8),
            Text('Exp: ${widget.expiredDate}', style: TextStyle(color: Color(0x66FFFFFF), fontSize: 10)),
          ]),
        ])),
        const Icon(Icons.bug_report, color: Color(0xFFFF007A), size: 28),
      ]),
    );
  }

  Widget _buildControlPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1A0030),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x4CFF007A)),
        boxShadow: [BoxShadow(color: Color(0x66000000), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Control Panel', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        _buildLabel('Target Number'),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(color: cardDarker, borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x59FF007A))),
          child: TextField(
            controller: targetController,
            keyboardType: TextInputType.phone,
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              hintText: 'e.g. +62xxxxxxxxxx',
              hintStyle: TextStyle(color: Color(0x4CFFFFFF), fontSize: 13),
              prefixIcon: Icon(Icons.phone_android, color: const Color(0xB2FF007A), size: 20),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _buildLabel('Pilihan Sender'),
        const SizedBox(height: 8),
        _buildSenderToggle(),
        const SizedBox(height: 16),
        _buildLabel('Select Bug'),
        const SizedBox(height: 8),
        _buildBugList(),
      ]),
    );
  }

  Widget _buildLabel(String text) => Text(text,
    style: TextStyle(color: Color(0xB2FFFFFF), fontSize: 13, fontWeight: FontWeight.w500));

  Widget _buildSenderToggle() {
    return Container(
      decoration: BoxDecoration(color: cardDarker, borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x40FF007A))),
      padding: const EdgeInsets.all(4),
      child: Row(children: [
        _buildToggleBtn('Global',  'global',  Icons.public, const Color(0xFFFF007A)),
        _buildToggleBtn('Private', 'private', Icons.lock,   const Color(0xFFFF007A)),
      ]),
    );
  }

  Widget _buildToggleBtn(String label, String value, IconData icon, Color activeColor) {
    final isSelected = _senderMode == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _senderMode = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: isSelected ? activeColor.withOpacity(0.18) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: isSelected
                ? Border.all(color: activeColor.withOpacity(0.6))
                : Border.all(color: Colors.transparent),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: isSelected ? activeColor : Color(0x59FFFFFF), size: 15),
            const SizedBox(width: 7),
            Text(label, style: TextStyle(
              color: isSelected ? activeColor : Color(0x59FFFFFF),
              fontSize: 13, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
          ]),
        ),
      ),
    );
  }

  Widget _buildBugList() {
    if (widget.listBug.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: cardDark, borderRadius: BorderRadius.circular(12)),
        child: Center(child: Text('Tidak ada bug', style: TextStyle(color: Color(0x66FFFFFF)))),
      );
    }
    final List<Color> bugColors = [
      const Color(0xFFFF007A), const Color(0xFFFF007A), const Color(0xFFFF007A),
      const Color(0xFFFF007A), const Color(0xFFFF007A), const Color(0xFFFF007A), const Color(0xFFFF44AA),
    ];
    return Container(
      decoration: BoxDecoration(color: cardDark, borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x33FF007A))),
      child: Column(
        children: widget.listBug.asMap().entries.map((entry) {
          final idx     = entry.key;
          final bug     = entry.value;
          final bugId   = bug['bug_id'] as String;
          final bugName = bug['bug_name'] as String;
          final isSelected = selectedBugId == bugId;
          final isLast  = idx == widget.listBug.length - 1;
          final itemColor = bugColors[idx % bugColors.length];
          return Column(children: [
            GestureDetector(
              onTap: () => setState(() => selectedBugId = bugId),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: BoxDecoration(
                  color: isSelected ? itemColor.withOpacity(0.1) : Colors.transparent,
                  borderRadius: BorderRadius.circular(isLast ? 12 : 0),
                ),
                child: Row(children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 20, height: 20,
                    decoration: BoxDecoration(
                      color: isSelected ? itemColor : itemColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: itemColor.withOpacity(isSelected ? 1.0 : 0.4)),
                    ),
                    child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 13) : null,
                  ),
                  const SizedBox(width: 12),
                  Container(width: 34, height: 34,
                    decoration: BoxDecoration(color: itemColor.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
                    child: Icon(Icons.bug_report, color: itemColor, size: 17)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(bugName, style: TextStyle(
                    color: isSelected ? Colors.white : Color(0xA6FFFFFF),
                    fontSize: 13, fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal))),
                  Text('#$bugId', style: TextStyle(color: itemColor.withOpacity(0.45), fontSize: 10)),
                ]),
              ),
            ),
            if (!isLast) Divider(height: 1, color: Color(0x0DFFFFFF), indent: 14, endIndent: 14),
          ]);
        }).toList(),
      ),
    );
  }

  Widget _buildSendButton() {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (_, child) => Container(
        width: double.infinity, height: 54,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(
            colors: [Color(0xFFCC0066), Color(0xFFFF007A)],
            begin: Alignment.centerLeft, end: Alignment.centerRight,
          ),
          boxShadow: [BoxShadow(
            color: const Color(0x66FF007A),
            blurRadius: 10 + (_pulseAnimation.value - 1.0) * 8,
            offset: const Offset(0, 4))],
          border: Border.all(color: const Color(0x4CFF44AA)),
        ),
        child: ElevatedButton(
          onPressed: _isSending ? null : _sendBug,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent, foregroundColor: Colors.white,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0),
          child: _isSending
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
              : const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.send, size: 18, color: Color(0xFFFF007A)),
                  SizedBox(width: 8),
                  Text('SEND BUG', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 2, color: Color(0xFFFF007A))),
                ]),
        ),
      ),
    );
  }

  Widget _buildResponseMessage() {
    Color bgColor, borderColor, textColor;
    IconData icon;
    if (_responseMessage!.startsWith('✅')) {
      bgColor = successGreen.withOpacity(0.1); borderColor = successGreen; textColor = successGreen; icon = Icons.check_circle;
    } else if (_responseMessage!.startsWith('❌')) {
      bgColor = dangerRed.withOpacity(0.2); borderColor = dangerRed; textColor = dangerRed; icon = Icons.error;
    } else {
      bgColor = warningOrange.withOpacity(0.1); borderColor = warningOrange; textColor = warningOrange; icon = Icons.info;
    }
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12), border: Border.all(color: borderColor)),
      child: Row(children: [
        Icon(icon, color: textColor, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(_responseMessage!, style: TextStyle(color: textColor, fontWeight: FontWeight.w500, fontSize: 13))),
      ]),
    );
  }
}

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class BugGroupPage extends StatefulWidget {
  final String sessionKey;
  final List<Map<String, dynamic>> listBug;

  const BugGroupPage({
    super.key,
    required this.sessionKey,
    required this.listBug,
  });

  @override
  State<BugGroupPage> createState() => _BugGroupPageState();
}

class _BugGroupPageState extends State<BugGroupPage>
    with TickerProviderStateMixin {
  final TextEditingController _linkController = TextEditingController();

  // Sender mode: 'global' or 'private'
  String _senderMode = 'global';

  // Selected bug IDs (multi-select)
  final Set<String> _selectedBugIds = {};

  bool _isSending = false;
  String? _responseMessage;

  late AnimationController _fadeController;
  late AnimationController _pulseController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _pulseAnimation;

  // ── Warna tema ──────────────────────────────────────
  final Color primaryDark = const Color(0xFF0A0010);
  final Color accentPurple = const Color(0xFFFF007A);
  final Color accentBlue = const Color(0xFF1A0030);
  final Color cardDark = const Color(0xFF1A0030);
  final Color cardDarker = const Color(0xFF0A0010);
  final Color successGreen = const Color(0xFF10B981);
  final Color warningOrange = const Color(0xFFF59E0B);
  final Color dangerRed = const Color(0xFFFF007A);

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );
    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _pulseController.dispose();
    _linkController.dispose();
    super.dispose();
  }

  // ── Validasi & Kirim ─────────────────────────────────
  Future<void> _sendToGroup() async {
    final link = _linkController.text.trim();

    if (link.isEmpty) {
      _showSnack('Link Kosong', 'Masukkan link group terlebih dahulu.', dangerRed);
      return;
    }

    if (!link.startsWith('https://') && !link.startsWith('http://')) {
      _showSnack('Link Tidak Valid', 'Link harus diawali dengan https:// atau http://', dangerRed);
      return;
    }

    if (_selectedBugIds.isEmpty) {
      _showSnack('Pilih Bug', 'Pilih minimal satu bug untuk dikirim.', warningOrange);
      return;
    }

    setState(() {
      _isSending = true;
      _responseMessage = null;
    });

    try {
      final bugsParam = _selectedBugIds.join(',');
      final endpoint =
          'http://papi.queen-official.com:2429/sendBugGroup'
          '?key=${widget.sessionKey}'
          '&link=${Uri.encodeComponent(link)}'
          '&bugs=$bugsParam'
          '&mode=$_senderMode';

      final res = await http.get(Uri.parse(endpoint));
      final data = jsonDecode(res.body);

      if (data['cooldown'] == true) {
        setState(() => _responseMessage = '⏳ Cooldown: Tunggu beberapa saat.');
      } else if (data['valid'] == false) {
        setState(() => _responseMessage = '❌ Key Invalid: Silakan login ulang.');
      } else if (data['sended'] == false) {
        setState(() => _responseMessage = '⚠️ Gagal: Server sedang maintenance.');
      } else {
        setState(() => _responseMessage = '✅ Berhasil mengirim bug ke group!');
        _linkController.clear();
        _selectedBugIds.clear();
      }
    } catch (_) {
      setState(() => _responseMessage = '❌ Error: Terjadi kesalahan. Coba lagi.');
    } finally {
      setState(() => _isSending = false);
    }
  }

  void _showSnack(String title, String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        content: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardDarker,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withOpacity(0.5)),
            boxShadow: [
              BoxShadow(color: color.withOpacity(0.3), blurRadius: 8, spreadRadius: 1),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  color == successGreen
                      ? Icons.check_circle
                      : color == dangerRed
                          ? Icons.error
                          : Icons.info,
                  color: color,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(msg,
                        style: TextStyle(
                            color: Color(0xCCFFFFFF), fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: primaryDark,
      appBar: AppBar(
        backgroundColor: cardDarker,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0x26FF007A),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.groups, color: Color(0xFFFF007A), size: 20),
            ),
            const SizedBox(width: 10),
            const Text(
              'Bug Group',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                fontFamily: 'Orbitron',
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        centerTitle: false,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: const Color(0x4CFF007A),
          ),
        ),
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Kolom Input Link ──────────────────────────────
              _buildSectionLabel('Link Group', Icons.link),
              const SizedBox(height: 8),
              _buildLinkInput(),

              const SizedBox(height: 20),

              // ── Pilihan Sender (Global / Private) ───────────
              _buildSectionLabel('Pilihan Sender', Icons.send),
              const SizedBox(height: 8),
              _buildSenderToggle(),

              const SizedBox(height: 20),

              // ── Daftar Bug ───────────────────────────────────
              _buildSectionLabel('Pilih Bug', Icons.bug_report),
              const SizedBox(height: 4),
              Text(
                'Pilih satu atau lebih bug yang akan dikirim',
                style: TextStyle(
                  color: Color(0x66FFFFFF),
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 10),
              _buildBugList(),

              const SizedBox(height: 24),

              // ── Response Message ─────────────────────────────
              if (_responseMessage != null) ...[
                _buildResponseMessage(),
                const SizedBox(height: 16),
              ],

              // ── Tombol Eksekusi ──────────────────────────────
              _buildSendButton(),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // ── Section Label ─────────────────────────────────────
  Widget _buildSectionLabel(String label, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFFFF007A), size: 16),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // ── Input Link ────────────────────────────────────────
  Widget _buildLinkInput() {
    return Container(
      decoration: BoxDecoration(
        color: cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x40FF007A)),
        boxShadow: [
          BoxShadow(
            color: Color(0x4C000000),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _linkController,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        keyboardType: TextInputType.url,
        decoration: InputDecoration(
          hintText: 'Tempel link group di sini...',
          hintStyle: TextStyle(color: Color(0x4CFFFFFF), fontSize: 13),
          prefixIcon: Icon(Icons.link, color: const Color(0xB2FF007A), size: 20),
          suffixIcon: IconButton(
            icon: Icon(Icons.clear, color: Color(0x4CFFFFFF), size: 18),
            onPressed: () => _linkController.clear(),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  // ── Sender Toggle ─────────────────────────────────────
  Widget _buildSenderToggle() {
    return Container(
      decoration: BoxDecoration(
        color: cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentPurple.withOpacity(0.3)),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          _buildToggleButton('Global', 'global', Icons.public),
          _buildToggleButton('Private', 'private', Icons.lock),
        ],
      ),
    );
  }

  Widget _buildToggleButton(String label, String value, IconData icon) {
    final isSelected = _senderMode == value;
    final Color activeColor = value == 'global'
        ? const Color(0xFFFF007A)
        : const Color(0xFFFF007A);

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _senderMode = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? activeColor.withOpacity(0.2) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: isSelected
                ? Border.all(color: activeColor.withOpacity(0.6))
                : Border.all(color: Colors.transparent),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isSelected ? activeColor : Color(0x66FFFFFF),
                size: 16,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? activeColor : Color(0x66FFFFFF),
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Bug List ──────────────────────────────────────────
  Widget _buildBugList() {
    if (widget.listBug.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: cardDark,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: accentPurple.withOpacity(0.2)),
        ),
        child: Center(
          child: Text(
            'Tidak ada bug tersedia',
            style: TextStyle(color: Color(0x66FFFFFF), fontSize: 13),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentPurple.withOpacity(0.2)),
      ),
      child: Column(
        children: widget.listBug.asMap().entries.map((entry) {
          final index = entry.key;
          final bug = entry.value;
          final bugId = bug['bug_id'] as String;
          final bugName = bug['bug_name'] as String;
          final isSelected = _selectedBugIds.contains(bugId);
          final isLast = index == widget.listBug.length - 1;

          // Warna berbeda tiap item (cycling)
          final List<Color> bugColors = [
            const Color(0xFFFF007A),
            const Color(0xFFFF007A),
            const Color(0xFFFF007A),
            const Color(0xFFFF007A),
            const Color(0xFFFF007A),
            const Color(0xFFFF007A),
            const Color(0xFFFF44AA),
          ];
          final itemColor = bugColors[index % bugColors.length];

          return Column(
            children: [
              GestureDetector(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedBugIds.remove(bugId);
                    } else {
                      _selectedBugIds.add(bugId);
                    }
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? itemColor.withOpacity(0.1)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(isLast ? 12 : 0),
                  ),
                  child: Row(
                    children: [
                      // Color dot / checkbox visual
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? itemColor
                              : itemColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: itemColor.withOpacity(isSelected ? 1.0 : 0.4),
                          ),
                        ),
                        child: isSelected
                            ? const Icon(Icons.check, color: Colors.white, size: 14)
                            : null,
                      ),
                      const SizedBox(width: 12),
                      // Icon bug
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: itemColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.bug_report, color: itemColor, size: 18),
                      ),
                      const SizedBox(width: 12),
                      // Nama bug
                      Expanded(
                        child: Text(
                          bugName,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Color(0xB2FFFFFF),
                            fontSize: 13,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ),
                      // ID kecil
                      Text(
                        '#$bugId',
                        style: TextStyle(
                          color: itemColor.withOpacity(0.5),
                          fontSize: 10,
                          fontFamily: 'ShareTechMono',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (!isLast)
                Divider(
                  height: 1,
                  color: Color(0x0DFFFFFF),
                  indent: 16,
                  endIndent: 16,
                ),
            ],
          );
        }).toList(),
      ),
    );
  }

  // ── Response Message ──────────────────────────────────
  Widget _buildResponseMessage() {
    Color bgColor;
    Color borderColor;
    Color textColor;
    IconData icon;

    if (_responseMessage!.startsWith('✅')) {
      bgColor = successGreen.withOpacity(0.1);
      borderColor = successGreen;
      textColor = successGreen;
      icon = Icons.check_circle;
    } else if (_responseMessage!.startsWith('❌')) {
      bgColor = dangerRed.withOpacity(0.2);
      borderColor = dangerRed;
      textColor = dangerRed;
      icon = Icons.error;
    } else {
      bgColor = warningOrange.withOpacity(0.1);
      borderColor = warningOrange;
      textColor = warningOrange;
      icon = Icons.info;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: textColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _responseMessage!,
              style: TextStyle(color: textColor, fontWeight: FontWeight.w500, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  // ── Send Button ───────────────────────────────────────
  Widget _buildSendButton() {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Container(
          width: double.infinity,
          height: 54,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(
              colors: [Color(0xFFCC0066), Color(0xFFFF007A)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF007A)
                    .withOpacity(0.35 + (_pulseAnimation.value - 1.0) * 0.2),
                blurRadius: 10 + (_pulseAnimation.value - 1.0) * 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ElevatedButton(
            onPressed: _isSending ? null : _sendToGroup,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              foregroundColor: Colors.white,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: _isSending
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2.5),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.groups, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'KIRIM KE GROUP  ${_selectedBugIds.isNotEmpty ? "(${_selectedBugIds.length} bug)" : ""}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

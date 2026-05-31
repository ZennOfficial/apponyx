import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
const String APP_NAME    = 'Lawliet Empire'; 
const String OWNER_NAME  = 'EDGAR';
const String TG_USERNAME = '@chicaatractiva';
const String FOOTER_TEXT = '© 2026 $APP_NAME  •  All Rights Reserved\nDeveloped with ❤️ by the $APP_NAME Team'; 
const Color _bg        = Color(0xFF0A0010);
const Color _surface   = Color(0xFF120020);
const Color _card      = Color(0xFF1A0030);
const Color _purple    = Color(0xFFFF007A);
const Color _pink      = Color(0xFFFF007A);
const Color _pinkLight = Color(0xFFFF44AA);
const Color _white     = Colors.white;

List<BoxShadow> _glowShadow(Color color, {double blur = 18, double spread = 0}) => [
  BoxShadow(color: color.withOpacity(0.45), blurRadius: blur, spreadRadius: spread),
  BoxShadow(color: color.withOpacity(0.15), blurRadius: blur * 2.5, spreadRadius: spread),
];


class _NeonCard extends StatelessWidget {
  final Widget child;
  final Color borderColor;
  const _NeonCard({required this.child, this.borderColor = _purple});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor.withOpacity(0.55), width: 1.2),
        boxShadow: _glowShadow(borderColor, blur: 14),
      ),
      child: child,
    );
  }
}

// ── Reusable Section Header ─────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  const _SectionHeader({required this.icon, required this.title, this.color = _purple});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withOpacity(0.15),
            boxShadow: _glowShadow(color, blur: 10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: TextStyle(
            color: color,
            fontSize: 15,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
            shadows: [Shadow(color: color.withOpacity(0.8), blurRadius: 8)],
          ),
        ),
      ]),
    );
  }
}

// ── Reusable Copy/Open Link Button ─────────────────────────────
class _LinkTile extends StatelessWidget {
  final String label;
  final String url;
  const _LinkTile({required this.label, required this.url});

  void _copy(BuildContext ctx) {
    Clipboard.setData(ClipboardData(text: url));
    ScaffoldMessenger.of(ctx).showSnackBar(
      SnackBar(
        content: Text('✅ Link "$label" disalin!', style: const TextStyle(color: _white)),
        backgroundColor: _card,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: _purple),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _pink.withOpacity(0.4)),
        boxShadow: _glowShadow(_pink, blur: 10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: _pinkLight, fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 4),
          Text(url,
              style: TextStyle(color: _white.withOpacity(0.6), fontSize: 11),
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: GestureDetector(
                onTap: () => _copy(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_purple, _pink]),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: _glowShadow(_purple, blur: 8),
                  ),
                  child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.copy_rounded, size: 14, color: _white),
                    SizedBox(width: 6),
                    Text('COPY LINK', style: TextStyle(color: _white, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
                  ]),
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
//  MAIN PAGE
// ══════════════════════════════════════════════════════════════
class PanduanPage extends StatelessWidget {
  const PanduanPage({super.key});

  // ── FAQ Data ───────────────────────────────────────────────
  static const List<Map<String, String>> _faqs = [
    {
      'q': 'Apakah aplikasi ini gratis?',
      'a': 'Tidak. Akses aplikasi hanya diberikan kepada member resmi yang telah melakukan pembelian.',
    },
    {
      'q': 'Bagaimana cara mendapatkan akses?',
      'a': 'Hubungi admin/seller resmi $APP_NAME dan lakukan pembelian sesuai harga yang ditentukan.',
    },
    {
      'q': 'Apakah bisa berbagi akun?',
      'a': 'Tidak diperbolehkan. Setiap akun hanya untuk satu pengguna. Pelanggaran dapat menyebabkan pemblokiran akun.',
    },
    {
      'q': 'Bagaimana jika akses saya bermasalah?',
      'a': 'Hubungi tim support: Edgar atau Zenn  melalui platform resmi yang tersedia.',
    },
    {
      'q': 'Apakah ada program reseller?',
      'a': 'Ya! Tersedia program reseller hingga founder. Hubungi $OWNER_NAME untuk informasi lebih lanjut.',
    },
  ];

  // ── Team TQTO ─────────────────────────────────────────────
  static const List<Map<String, dynamic>> _team = [
    {'name': 'EDGAR',  'role': 'DEVELOPER',  'icon': Icons.code,            'color': _purple},
    {'name': 'ZENN',   'role': 'SUPPORT',    'icon': Icons.support_agent,   'color': _pink},
    {'name': 'QUEEN',  'role': 'SUPPORT',    'icon': Icons.support_agent,   'color': _pinkLight},
    {'name': 'ARJUN', 'role': 'TK',  'icon': Icons.shield,          'color': _pink},
    {'name': 'LANZZ',  'role': 'MODERATOR',  'icon': Icons.shield,          'color': _purple},
    {'name': 'KAISER', 'role': 'MODERATOR',  'icon': Icons.shield,          'color': _pink},
    {'name': 'ZIYY',   'role': 'MODERATOR',  'icon': Icons.shield,          'color': _pinkLight},
  ];

  // ── Rules ────────────────────────────────────────────────
  static const List<String> _rules = [
    'Tidak memberikan akses ke siapapun secara free',
    'Menjual apps dengan harga yang ditentukan',
    'Menyimak info yang diberikan',
    'Mengikuti semua channel',
    'Rajin mempromosikan jualan apps $APP_NAME di TikTok, WhatsApp atau Telegram\nuntuk role Reseller sampai Founder',
    'Stor buyer sertakan bukti transaksi kepada admin',
  ];

  // ── Cara Pakai ──────────────────────────────────────────
  static const List<Map<String, dynamic>> _steps = [
    {'icon': Icons.login,          'step': '1', 'title': 'Login',         'desc': 'Masukkan username dan password yang sudah diberikan admin ke halaman login.'},
    {'icon': Icons.home_filled,    'step': '2', 'title': 'Dashboard',     'desc': 'Setelah login, kamu masuk ke dashboard utama. Pilih tools yang ingin digunakan.'},
    {'icon': Icons.build_circle,   'step': '3', 'title': 'Gunakan Tools', 'desc': 'Pilih fitur sesuai kebutuhan. Ikuti instruksi di tiap halaman tools.'},
    {'icon': Icons.groups,         'step': '4', 'title': 'Group Chat',    'desc': 'Gunakan Group Chat untuk koordinasi, tanya jawab, dan update info terbaru.'},
    {'icon': Icons.info_outline,   'step': '5', 'title': 'Update Info',   'desc': 'Selalu cek tab Home dan Group Chat untuk informasi dan pembaruan terbaru.'},
  ];

  // ── Info Penting ────────────────────────────────────────
  static const List<String> _infoPenting = [
    '⚠️ Jangan bagikan akun kepada siapapun',
    '🔐 Pengunaan apps untuk pribadi saja',
    '📱 Gunakan aplikasi di perangkat sendiri tidak meberikan kepada siapa siapa',
    '💬 Info terbaru selalu diumumkan di Group Chat',
    '🚫 Penyalahgunaan akun akan diblokir permanen tanpa refund',
    '✅ Pastikan koneksi internet stabil saat menggunakan apps',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _bg,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 20),
            _buildDeskripsi(),
            _buildRules(),
            _buildCaraPakai(),
            _buildInfoPenting(),
            _buildFaq(context),
            _buildTeam(),
            _buildKomunitas(context),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  // ── Header ──────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF1A0030), Color(0xFF0A0010), Color(0xFF1A0030)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: _purple.withOpacity(0.6), width: 1.5),
        boxShadow: [
          BoxShadow(color: _purple.withOpacity(0.4), blurRadius: 24, spreadRadius: 2),
          BoxShadow(color: _pink.withOpacity(0.2), blurRadius: 40, spreadRadius: 0),
        ],
      ),
      child: Column(children: [
        // Neon glow icon
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(colors: [_purple, _pink]),
            boxShadow: [
              BoxShadow(color: _purple.withOpacity(0.7), blurRadius: 20, spreadRadius: 2),
              BoxShadow(color: _pink.withOpacity(0.4), blurRadius: 35, spreadRadius: 0),
            ],
          ),
          child: const Icon(Icons.auto_awesome, color: _white, size: 32),
        ),
        const SizedBox(height: 14),
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [_purple, _pink, _pinkLight],
          ).createShader(bounds),
          child: Text(
            APP_NAME,
            style: const TextStyle(
              color: _white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
              letterSpacing: 3,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'P A N D U A N   P E N G G U N A A N',
          style: TextStyle(
            color: _pink.withOpacity(0.85),
            fontSize: 11,
            letterSpacing: 4,
          ),
        ),
      ]),
    );
  }

  // ── Deskripsi ───────────────────────────────────────────
  Widget _buildDeskripsi() {
    return _NeonCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _SectionHeader(icon: Icons.info_outline, title: 'TENTANG APLIKASI'),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Text(
            '$APP_NAME adalah platform tools eksklusif berbasis langganan yang menyediakan berbagai fitur canggih untuk para member resmi. '
            'Akses hanya diberikan kepada pengguna yang telah terdaftar dan memiliki izin dari admin. '
            'Dikelola langsung oleh tim profesional dengan dukungan penuh dari $OWNER_NAME selaku owner.',
            style: TextStyle(color: _white.withOpacity(0.8), fontSize: 13, height: 1.6),
          ),
        ),
      ]),
    );
  }

  // ── Rules ────────────────────────────────────────────────
  Widget _buildRules() {
    return _NeonCard(
      borderColor: _pink,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _SectionHeader(icon: Icons.rule, title: 'RULES PENGGUNAAN', color: _pink),
        // Banner RULES
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [_pink.withOpacity(0.25), _purple.withOpacity(0.25)]),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _pink.withOpacity(0.6)),
            boxShadow: _glowShadow(_pink, blur: 12),
          ),
          child: const Center(
            child: Text(
              '⚡  R U L E S  R U L E S  ⚡',
              style: TextStyle(
                color: _pink,
                fontWeight: FontWeight.bold,
                fontSize: 13,
                letterSpacing: 3,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            children: List.generate(_rules.length, (i) => _RuleItem(number: i + 1, text: _rules[i])),
          ),
        ),
      ]),
    );
  }

  // ── Cara Pakai ──────────────────────────────────────────
  Widget _buildCaraPakai() {
    return _NeonCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _SectionHeader(icon: Icons.play_circle_outline, title: 'CARA PEMAKAIAN'),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            children: _steps.map((s) => _StepItem(
              step: s['step'],
              icon: s['icon'],
              title: s['title'],
              desc: s['desc'],
            )).toList(),
          ),
        ),
      ]),
    );
  }

  // ── Info Penting ────────────────────────────────────────
  Widget _buildInfoPenting() {
    return _NeonCard(
      borderColor: const Color(0xFFFFD700),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _SectionHeader(icon: Icons.warning_amber_rounded, title: 'INFORMASI PENTING', color: Color(0xFFFFD700)),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            children: _infoPenting.map((info) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0x12FFD700),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0x40FFD700)),
                ),
                child: Row(children: [
                  Expanded(
                    child: Text(info, style: TextStyle(color: _white.withOpacity(0.85), fontSize: 12.5, height: 1.4)),
                  ),
                ]),
              ),
            )).toList(),
          ),
        ),
      ]),
    );
  }

  // ── FAQ ──────────────────────────────────────────────────
  Widget _buildFaq(BuildContext context) {
    return _NeonCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _SectionHeader(icon: Icons.quiz_outlined, title: 'FAQ'),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            children: _faqs.map((faq) => _FaqItem(q: faq['q']!, a: faq['a']!)).toList(),
          ),
        ),
      ]),
    );
  }

  // ── Team TQTO ────────────────────────────────────────────
  Widget _buildTeam() {
    return _NeonCard(
      borderColor: _pinkLight,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _SectionHeader(icon: Icons.people_alt_outlined, title: 'TIM KAMI (TQTO)', color: _pinkLight),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            children: _team.map((m) => _TeamMemberTile(
              name: m['name'],
              role: m['role'],
              icon: m['icon'],
              color: m['color'],
            )).toList(),
          ),
        ),
      ]),
    );
  }

  // ── Komunitas & Sosmed ──────────────────────────────────
  Widget _buildKomunitas(BuildContext context) {
    return _NeonCard(
      borderColor: _pink,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _SectionHeader(icon: Icons.link, title: 'KOMUNITAS & SOSIAL MEDIA', color: _pink),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(children: [
            _LinkTile(
              label: 'WhatsApp Channel',
              url: 'https://whatsapp.com/channel/0029Vb7aRcNIHphQXODJbr2G',
            ),
            _LinkTile(
              label: 'Telegram $TG_USERNAME',
              url: 'https://t.me/chicaatractiva',
            ),
          ]),
        ),
      ]),
    );
  }

  // ── Footer ───────────────────────────────────────────────
  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          colors: [_purple.withOpacity(0.12), _pink.withOpacity(0.08)],
        ),
        border: Border.all(color: _purple.withOpacity(0.3)),
      ),
      child: Column(children: [
        ShaderMask(
          shaderCallback: (b) => const LinearGradient(colors: [_purple, _pink]).createShader(b),
          child: const Icon(Icons.auto_awesome, color: _white, size: 22),
        ),
        const SizedBox(height: 10),
        Text(
          FOOTER_TEXT,
          textAlign: TextAlign.center,
          style: TextStyle(color: _white.withOpacity(0.45), fontSize: 11, height: 1.6, letterSpacing: 0.5),
        ),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════
//  REUSABLE CHILD WIDGETS
// ══════════════════════════════════════════════════════════════

// ── Rule Item ───────────────────────────────────────────────
class _RuleItem extends StatelessWidget {
  final int number;
  final String text;
  const _RuleItem({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 26,
          height: 26,
          margin: const EdgeInsets.only(right: 10, top: 2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(colors: [_pink, _purple]),
            boxShadow: _glowShadow(_pink, blur: 8),
          ),
          child: Center(
            child: Text(
              '$number',
              style: const TextStyle(color: _white, fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: _white.withOpacity(0.85), fontSize: 13, height: 1.5),
          ),
        ),
      ]),
    );
  }
}

// ── Step Item ───────────────────────────────────────────────
class _StepItem extends StatelessWidget {
  final String step;
  final IconData icon;
  final String title;
  final String desc;
  const _StepItem({required this.step, required this.icon, required this.title, required this.desc});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Column(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _purple.withOpacity(0.15),
              border: Border.all(color: _purple.withOpacity(0.6)),
              boxShadow: _glowShadow(_purple, blur: 8),
            ),
            child: Icon(icon, color: _purple, size: 18),
          ),
          if (step != '5')
            Container(width: 1.5, height: 30, color: _purple.withOpacity(0.3)),
        ]),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              'STEP $step  •  $title',
              style: const TextStyle(color: _purple, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1),
            ),
            const SizedBox(height: 4),
            Text(desc, style: TextStyle(color: _white.withOpacity(0.75), fontSize: 12.5, height: 1.5)),
            const SizedBox(height: 8),
          ]),
        ),
      ]),
    );
  }
}

// ── FAQ Item (Expandable) ───────────────────────────────────
class _FaqItem extends StatefulWidget {
  final String q;
  final String a;
  const _FaqItem({required this.q, required this.a});

  @override
  State<_FaqItem> createState() => _FaqItemState();
}

class _FaqItemState extends State<_FaqItem> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _open = !_open),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: (_open ? _purple : _purple.withOpacity(0.3))),
          boxShadow: _open ? _glowShadow(_purple, blur: 10) : [],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(children: [
              const Icon(Icons.help_outline, color: _purple, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.q,
                  style: const TextStyle(color: _white, fontWeight: FontWeight.bold, fontSize: 12.5),
                ),
              ),
              Icon(_open ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: _purple, size: 18),
            ]),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Text(
                widget.a,
                style: TextStyle(color: _white.withOpacity(0.75), fontSize: 12.5, height: 1.5),
              ),
            ),
        ]),
      ),
    );
  }
}

// ── Team Member Tile ────────────────────────────────────────
class _TeamMemberTile extends StatelessWidget {
  final String name;
  final String role;
  final IconData icon;
  final Color color;
  const _TeamMemberTile({required this.name, required this.role, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.4)),
        boxShadow: _glowShadow(color, blur: 8),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withOpacity(0.15),
            boxShadow: _glowShadow(color, blur: 6),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 1)),
          Text(role, style: TextStyle(color: _white.withOpacity(0.5), fontSize: 11, letterSpacing: 0.5)),
        ]),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withOpacity(0.35)),
          ),
          child: Text(role, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 0.8)),
        ),
      ]),
    );
  }
}

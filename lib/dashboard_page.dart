import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as status;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:video_player/video_player.dart';
import 'package:http/http.dart' as http;
import 'bug_sender.dart';
import 'group_chat_page.dart';
import 'bug_group_page.dart';
import 'ddos_panel.dart';
import 'wifi_internal.dart';
import 'wifi_external.dart';
import 'qr_gen.dart';
import 'domain_page.dart';
import 'tiktok_page.dart';
import 'instagram_page.dart';
import 'spam_ngl.dart';

import 'nik_check.dart';
import 'admin_page.dart';
import 'home_page.dart';
import 'seller_page.dart';
import 'change_password_page.dart';
import 'tools_gateway.dart';
import 'login_page.dart';
import 'panduan_page.dart';

class DashboardPage extends StatefulWidget {
  final String username;
  final String password;
  final String role;
  final String expiredDate;
  final String sessionKey;
  final List<Map<String, dynamic>> listBug;
  final List<Map<String, dynamic>> listBugGroup;
  final List<Map<String, dynamic>> listDoos;
  final List<dynamic> news;

  const DashboardPage({
    super.key,
    required this.username,
    required this.password,
    required this.role,
    required this.expiredDate,
    required this.listBug,
    required this.listBugGroup,
    required this.listDoos,
    required this.sessionKey,
    required this.news,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late AnimationController _fadeController;
  late Animation<double> _animation;
  late Animation<double> _fadeAnimation;
  late WebSocketChannel channel;

  late String sessionKey;
  late String username;
  late String password;
  late String role;
  late String expiredDate;
  late List<Map<String, dynamic>> listBug;
  late List<Map<String, dynamic>> listBugGroup;
  late List<Map<String, dynamic>> listDoos;
  late List<dynamic> newsList;
  String androidId = "unknown";

  int _selectedTabIndex = 0;
  Widget _selectedPage = const Placeholder();

  late VideoPlayerController _bannerVideoCtrl;
  bool _isBannerVideoInit = false;

  int onlineUsers = 0;
  int activeConnections = 0;

  // ── Warna tema ──────────────────────────────────────────────
  final Color primaryDark = const Color(0xFF0A0010);
  final Color accentPurple = const Color(0xFFFF007A);
  final Color accentSecondary = const Color(0xFF1A0030);
  final Color primaryWhite = Colors.white;
  final Color accentGrey = Colors.grey;
  final Color cardDark = const Color(0xFF1A0030);
  final Color cardDarker = const Color(0xFF0A0010);
  final Color gradientStart = const Color(0xFFFF007A);
  final Color gradientEnd = const Color(0xFF1A0030);

  // ── Weather state ────────────────────────────────────────────
  String _weatherTemp = "--";
  String _weatherDesc = "Memuat...";
  String _weatherCity = "Memuat lokasi...";
  String _weatherHumidity = "--%";
  String _weatherWind = "-- km/h";
  bool _weatherLoading = true;

  // ── Quick Actions slider ──────────────────────────────────────
  final PageController _quickActionsController = PageController(viewportFraction: 0.88);
  int _quickActionsPage = 0;

  @override
  void initState() {
    super.initState();
    sessionKey = widget.sessionKey;
    username = widget.username;
    password = widget.password;
    role = widget.role;
    expiredDate = widget.expiredDate;
    listBug = widget.listBug;
    listBugGroup = widget.listBugGroup;
    listDoos = widget.listDoos;
    newsList = widget.news;

    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    _controller.forward();
    _fadeController.forward();

    _selectedPage = _buildNewsPage();

    _initAndroidIdAndConnect();
    _fetchWeather();
    _initBannerVideo();
  }

  Future<void> _initBannerVideo() async {
    try {
      _bannerVideoCtrl = VideoPlayerController.asset('assets/videos/banner.mp4');
      await _bannerVideoCtrl.initialize();
      _bannerVideoCtrl.setLooping(true);
      _bannerVideoCtrl.setVolume(1.0);
      _bannerVideoCtrl.play();
      if (mounted) setState(() => _isBannerVideoInit = true);
    } catch (_) {}
  }

  Future<void> _fetchWeather() async {
    try {
      // Open-Meteo + ip-api untuk lokasi (no key needed)
      final locRes = await http.get(Uri.parse('http://ip-api.com/json/?fields=city,lat,lon'));
      if (!mounted) return;
      final locData = jsonDecode(locRes.body);
      final lat = locData['lat'] ?? -6.2;
      final lon = locData['lon'] ?? 106.8;
      final city = locData['city'] ?? 'Tidak diketahui';

      final wxRes = await http.get(Uri.parse(
          'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon'
          '&current=temperature_2m,relative_humidity_2m,wind_speed_10m,weathercode'
          '&wind_speed_unit=kmh'));
      if (!mounted) return;
      final wxData = jsonDecode(wxRes.body);
      final current = wxData['current'];

      final temp = current['temperature_2m']?.toStringAsFixed(0) ?? '--';
      final humidity = current['relative_humidity_2m']?.toString() ?? '--';
      final wind = current['wind_speed_10m']?.toStringAsFixed(0) ?? '--';
      final code = current['weathercode'] ?? 0;

      setState(() {
        _weatherTemp = temp;
        _weatherHumidity = '$humidity%';
        _weatherWind = '$wind km/h';
        _weatherCity = city;
        _weatherDesc = _wmoCodeToDesc(code);
        _weatherLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _weatherTemp = '--';
        _weatherDesc = 'Gagal memuat';
        _weatherCity = 'Tidak tersedia';
        _weatherLoading = false;
      });
    }
  }

  String _wmoCodeToDesc(int code) {
    if (code == 0) return 'Cerah';
    if (code <= 3) return 'Berawan Sebagian';
    if (code <= 9) return 'Berkabut';
    if (code <= 19) return 'Hujan Gerimis';
    if (code <= 29) return 'Hujan';
    if (code <= 39) return 'Berkabut Tebal';
    if (code <= 49) return 'Kabut Beku';
    if (code <= 59) return 'Gerimis';
    if (code <= 69) return 'Hujan Deras';
    if (code <= 79) return 'Salju';
    if (code <= 84) return 'Hujan Lebat';
    if (code <= 94) return 'Badai Petir';
    return 'Badai Parah';
  }

  Future<void> _initAndroidIdAndConnect() async {
    final deviceInfo = await DeviceInfoPlugin().androidInfo;
    androidId = deviceInfo.id;
    _connectToWebSocket();
  }

  void _connectToWebSocket() {
    channel = WebSocketChannel.connect(Uri.parse('ws://papa.queen-official.com:2663'));
    channel.sink.add(jsonEncode({
      "type": "validate",
      "key": sessionKey,
      "androidId": androidId,
    }));
    channel.sink.add(jsonEncode({"type": "stats"}));

    channel.stream.listen((event) {
      final data = jsonDecode(event);
      if (data['type'] == 'myInfo') {
        if (data['valid'] == false) {
          if (data['reason'] == 'androidIdMismatch') {
            _handleInvalidSession("Your account has logged on another device.");
          } else if (data['reason'] == 'keyInvalid') {
            _handleInvalidSession("Key is not valid. Please login again.");
          }
        }
      }
      if (data['type'] == 'stats') {
        setState(() {
          onlineUsers = data['onlineUsers'] ?? 0;
          activeConnections = data['activeConnections'] ?? 0;
        });
      }
    });
  }

  void _handleInvalidSession(String message) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: cardDarker,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text("⚠️ Session Expired",
            style: TextStyle(color: accentPurple, fontWeight: FontWeight.bold)),
        content: Text(message, style: TextStyle(color: accentGrey)),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginPage()),
                (route) => false,
              );
            },
            child: Text("OK",
                style: TextStyle(
                    color: accentPurple, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _onTabTapped(int index) {
    setState(() {
      _selectedTabIndex = index;
      if (index == 0) {
        _selectedPage = _buildNewsPage();
      } else if (index == 1) {
        _selectedPage = GroupChatPage(
          sessionKey: sessionKey,
          username: username,
          role: role,
        );
      } else if (index == 2) {
        _selectedPage = const PanduanPage();
      }
    });
  }

  void _onDrawerItemSelected(int index) {
    setState(() {
      if (index == 3) _selectedPage = NikCheckerPage();
      else if (index == 4) _selectedPage = ChangePasswordPage(username: username, sessionKey: sessionKey);
      else if (index == 5) _selectedPage = SellerPage(keyToken: sessionKey);
      else if (index == 6) _selectedPage = AdminPage(sessionKey: sessionKey, userRole: role);
    });
  }

  // ════════════════════════════════════════════════════════════
  //  NEWS PAGE  — Struktur 5-bagian referensi dashboard
  // ════════════════════════════════════════════════════════════
  Widget _buildNewsPage() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ① Header Utama
            _buildMainHeader(),

            const SizedBox(height: 20),

            // ② 3 Info Cards
            _buildInfoCards(),

            const SizedBox(height: 20),

            // ③a Widget Cuaca
            _buildWeatherWidget(),

            const SizedBox(height: 14),

            // ③b Widget Banner Tim (video/news card)
            _buildBannerWidget(),

            const SizedBox(height: 24),

            // ④ Quick Actions Slider
            _buildQuickActionsSection(),

            const SizedBox(height: 24),

            // ⑤ Tools Dashboard Grid
            _buildToolsDashboardSection(),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // ── ① Header Utama ──────────────────────────────────────────
  Widget _buildMainHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Sisi Kiri: Sapaan besar
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Halo,',
                style: TextStyle(
                  color: Color(0x99FFFFFF),
                  fontSize: 15,
                  fontFamily: 'Orbitron',
                ),
              ),
              const SizedBox(height: 2),
              Text(
                username,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Orbitron',
                  letterSpacing: 0.5,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),

        const SizedBox(width: 12),

        // Sisi Kanan: Badge Role + Expired
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Badge Role
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [_getRoleColor(role), _getRoleColor(role).withOpacity(0.6)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: _getRoleColor(role).withOpacity(0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Text(
                role.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Orbitron',
                  letterSpacing: 1.2,
                ),
              ),
            ),
            const SizedBox(height: 6),
            // Expired date
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.schedule, size: 11, color: Color(0x80FFFFFF)),
                const SizedBox(width: 4),
                Text(
                  'Exp: $expiredDate',
                  style: TextStyle(
                    color: Color(0x8CFFFFFF),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  // ── ② 3 Info Cards ──────────────────────────────────────────
  Widget _buildInfoCards() {
    final cards = [
      {
        'icon': Icons.people_alt_outlined,
        'label': 'Online',
        'value': '$onlineUsers',
        'desc': 'Pengguna aktif',
        'color': const Color(0xFFFF007A),
      },
      {
        'icon': Icons.link_rounded,
        'label': 'Koneksi',
        'value': '$activeConnections',
        'desc': 'Sesi terhubung',
        'color': const Color(0xFFFF007A),
      },
      {
        'icon': Icons.bug_report_outlined,
        'label': 'Bug List',
        'value': '${listBug.length}',
        'desc': 'Bug tersedia',
        'color': const Color(0xFFFF007A),
      },
    ];

    return Row(
      children: cards.map((card) {
        final color = card['color'] as Color;
        return Expanded(
          child: Container(
            margin: EdgeInsets.only(
              right: card == cards.last ? 0 : 10,
            ),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cardDark,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color.withOpacity(0.25)),
              boxShadow: [
                BoxShadow(
                  color: Color(0x4C000000),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon pojok kiri atas
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(card['icon'] as IconData, color: color, size: 16),
                ),
                const SizedBox(height: 8),
                // Label
                Text(
                  card['label'] as String,
                  style: TextStyle(
                    color: Color(0x8CFFFFFF),
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'Orbitron',
                  ),
                ),
                const SizedBox(height: 2),
                // Angka besar
                Text(
                  card['value'] as String,
                  style: TextStyle(
                    color: color,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Orbitron',
                  ),
                ),
                const SizedBox(height: 2),
                // Deskripsi kecil
                Text(
                  card['desc'] as String,
                  style: TextStyle(
                    color: Color(0x66FFFFFF),
                    fontSize: 9,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // ── ③a Widget Cuaca ─────────────────────────────────────────
  Widget _buildWeatherWidget() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFF1A0030), const Color(0xFF0A0010)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Color(0x14FFFFFF)),
        boxShadow: [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: _weatherLoading
          ? const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: CircularProgressIndicator(
                  color: Colors.white54,
                  strokeWidth: 2,
                ),
              ),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Sisi kiri: Suhu + Lokasi
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _weatherTemp,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 52,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Orbitron',
                              height: 1,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              '°C',
                              style: TextStyle(
                                color: Color(0xB2FFFFFF),
                                fontSize: 22,
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.location_on,
                              size: 13, color: Color(0x99FFFFFF)),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              _weatherCity,
                              style: TextStyle(
                                color: Color(0xA6FFFFFF),
                                fontSize: 12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Color(0x1AFFFFFF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _weatherDesc,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 16),

                // Sisi kanan: Kelembapan + Angin
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildWeatherInfo(
                        Icons.water_drop_outlined, 'Kelembapan', _weatherHumidity),
                    const SizedBox(height: 12),
                    _buildWeatherInfo(
                        Icons.air, 'Kecepatan', _weatherWind),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _buildWeatherInfo(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Color(0x12FFFFFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Color(0x1AFFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: Color(0x99FFFFFF)),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  color: Color(0x8CFFFFFF),
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              fontFamily: 'Orbitron',
            ),
          ),
        ],
      ),
    );
  }

  // ── ③b Widget Banner — Video banner.mp4 ────────────────────
  Widget _buildBannerWidget() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        width: double.infinity,
        height: 180,
        child: _isBannerVideoInit
            ? Stack(
                children: [
                  SizedBox.expand(
                    child: FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: _bannerVideoCtrl.value.size.width,
                        height: _bannerVideoCtrl.value.size.height,
                        child: VideoPlayer(_bannerVideoCtrl),
                      ),
                    ),
                  ),
                  // overlay gelap tipis + teks
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.transparent, Color(0x8C000000)],
                        begin: Alignment.topCenter, end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 14, left: 16, right: 16,
                    child: Text(
                      'One Tap, One Dead — ${newsList.length} news tersedia',
                      style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 12),
                    ),
                  ),
                ],
              )
            : Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [gradientStart, gradientEnd],
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                  ),
                ),
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.white54, strokeWidth: 2),
                ),
              ),
      ),
    );
  }

  // ── ④ Quick Actions Slider ───────────────────────────────────
  Widget _buildQuickActionsSection() {
    final List<Map<String, dynamic>> actions = [
      // ① Sender Sessions
      {
        'icon': FontAwesomeIcons.whatsapp,
        'color': const Color(0xFF25D366),
        'title': 'Sender Sessions',
        'desc': 'Wajib add sender',
        'onTap': () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BugSenderPage(
                  sessionKey: sessionKey,
                  username: username,
                  role: role,
                ),
              ),
            ),
      },
      // ② Bug Menu — buka tab BugMenu (HomePage)
      {
        'icon': Icons.bug_report,
        'color': const Color(0xFFFF007A),
        'title': 'Bug Menu',
        'desc': 'Kirim bug ke nomor target',
        'onTap': () {
          setState(() {
            _selectedTabIndex = 1;
            _selectedPage = HomePage(
              username: username,
              password: password,
              listBug: listBug,
              role: role,
              expiredDate: expiredDate,
              sessionKey: sessionKey,
            );
          });
        },
      },
      // ③ Bug Group — kirim bug ke group WA
      {
        'icon': Icons.groups,
        'color': const Color(0xFFFF007A),
        'title': 'Bug Group',
        'desc': 'Kirim bug ke group WA',
        'onTap': () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BugGroupPage(
                  sessionKey: sessionKey,
                  listBug: listBugGroup,
                ),
              ),
            ),
      },
      if (role != 'member')
        {
          'icon': Icons.store_mall_directory_outlined,
          'color': const Color(0xFFFF007A),
          'title': 'Seller Page',
          'desc': 'Kelola penjualan kunci',
          'onTap': () => _onDrawerItemSelected(5),
        },
      if (role != 'member')
        {
          'icon': Icons.admin_panel_settings_outlined,
          'color': const Color(0xFFFF007A),
          'title': 'Admin Panel',
          'desc': 'Manajemen pengguna',
          'onTap': () => _onDrawerItemSelected(6),
        },
      {
        'icon': Icons.lock_reset,
        'color': const Color(0xFFFF44AA),
        'title': 'Ganti Password',
        'desc': 'Ubah kata sandi akun',
        'onTap': () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChangePasswordPage(
                    username: username, sessionKey: sessionKey),
              ),
            ),
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Judul bagian
        Row(
          children: [
            const Text(
              'QUICK ACTIONS',
              style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.bold,
                fontFamily: 'Orbitron',
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '• Geser untuk melihat semua fitur...',
              style: TextStyle(
                color: Color(0x66FFFFFF),
                fontSize: 11,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Slider
        SizedBox(
          height: 88,
          child: PageView.builder(
            controller: _quickActionsController,
            itemCount: actions.length,
            onPageChanged: (i) => setState(() => _quickActionsPage = i),
            itemBuilder: (context, index) {
              final item = actions[index];
              final color = item['color'] as Color;
              return GestureDetector(
                onTap: item['onTap'] as VoidCallback,
                child: Container(
                  margin: const EdgeInsets.only(right: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: cardDark,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: color.withOpacity(0.3)),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x4C000000),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      // Icon kotak sisi kiri
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: FaIcon(
                            item['icon'] is IconData
                                ? item['icon'] as IconData
                                : item['icon'] as IconData,
                            color: color,
                            size: 22,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      // Judul + deskripsi tengah
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              item['title'] as String,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item['desc'] as String,
                              style: TextStyle(
                                color: Color(0x80FFFFFF),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Arrow sisi kanan
                      Icon(
                        Icons.chevron_right,
                        color: Color(0x66FFFFFF),
                        size: 20,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Pagination dots
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(actions.length, (i) {
            final isActive = i == _quickActionsPage;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: isActive ? 18 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: isActive
                    ? accentPurple
                    : Color(0x40FFFFFF),
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
    );
  }

  // ── ⑤ Tools Dashboard Grid 2-kolom ──────────────────────────
  Widget _buildToolsDashboardSection() {
    final List<Map<String, dynamic>> tools = [
      {
        'icon': Icons.flash_on,
        'title': 'DDoS Panel',
        'desc': 'Serangan DDoS',
        'color': const Color(0xFFFF007A),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => AttackPanel(sessionKey: sessionKey, listDoos: listDoos))),
      },
      {
        'icon': Icons.wifi_find,
        'title': 'WiFi Internal',
        'desc': 'Scan jaringan internal',
        'color': const Color(0xFFFF007A),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => WifiInternalPage(sessionKey: sessionKey))),
      },
      {
        'icon': Icons.wifi_lock,
        'title': 'WiFi External',
        'desc': 'Monitor wifi eksternal',
        'color': const Color(0xFF009688),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => WifiKillerPage())),
      },
      {
        'icon': Icons.qr_code_scanner,
        'title': 'QR Generator',
        'desc': 'Buat kode QR custom',
        'color': const Color(0xFFFF007A),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => QrGeneratorPage())),
      },
      {
        'icon': Icons.language,
        'title': 'Domain Check',
        'desc': 'Cek status domain',
        'color': const Color(0xFFFF007A),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => DomainOsintPage())),
      },
      {
        'icon': FontAwesomeIcons.tiktok,
        'title': 'TikTok Tools',
        'desc': 'Unduh Video TikTok',
        'color': const Color(0xFFE91E63),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => TiktokDownloaderPage())),
      },
      {
        'icon': FontAwesomeIcons.instagram,
        'title': 'Instagram',
        'desc': 'Unduh Video Instagram',
        'color': const Color(0xFFFF007A),
        'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => InstagramDownloaderPage())),
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tools Dashboard',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
            fontFamily: 'Orbitron',
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Akses semua fitur unggulan',
          style: TextStyle(
            color: Color(0x73FFFFFF),
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 14),

        // Grid 2 kolom
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.1,
          ),
          itemCount: tools.length,
          itemBuilder: (context, index) {
            final tool = tools[index];
            final color = tool['color'] as Color;
            return GestureDetector(
              onTap: tool['onTap'] as VoidCallback,
              child: Container(
                decoration: BoxDecoration(
                  color: cardDark,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: color.withOpacity(0.2)),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x4C000000),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Icon besar
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: tool['icon'] is IconData
                          ? Icon(tool['icon'] as IconData, color: color, size: 28)
                          : FaIcon(tool['icon'] as IconData, color: color, size: 24),
                    ),
                    const SizedBox(height: 10),
                    // Judul menu
                    Text(
                      tool['title'] as String,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    // Deskripsi kecil
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        tool['desc'] as String,
                        style: TextStyle(
                          color: Color(0x73FFFFFF),
                          fontSize: 10,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  // ════════════════════════════════════════════════════════════
  //  Helper
  // ════════════════════════════════════════════════════════════
  Color _getRoleColor(String role) {
    switch (role.toLowerCase()) {
      case 'owner':
        return Colors.redAccent;
      case 'vip':
        return const Color(0xFFFF007A);
      case 'reseller':
        return Colors.green;
      case 'premium':
        return Colors.orange;
      default:
        return accentSecondary;
    }
  }

  // ── Drawer ───────────────────────────────────────────────────
  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: cardDarker,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [gradientStart, gradientEnd],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SafeArea(child: SizedBox.shrink()),
                const Text(
                  'Lawliet Empire',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                _buildDrawerInfo('User:', username),
                _buildDrawerInfo('Role:', role),
                _buildDrawerInfo('Expired:', expiredDate),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (role != 'member')
            _buildDrawerItem(
              icon: Icons.store,
              label: 'Seller Page',
              onTap: () {
                Navigator.pop(context);
                _onDrawerItemSelected(5);
              },
            ),
          if (role != 'member')
            _buildDrawerItem(
              icon: Icons.admin_panel_settings,
              label: 'Admin Page',
              onTap: () {
                Navigator.pop(context);
                _onDrawerItemSelected(6);
              },
            ),
          const Divider(color: Colors.white24),
          _buildDrawerItem(
            icon: Icons.logout,
            label: 'Logout',
            onTap: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              if (!mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginPage()),
                (route) => false,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerInfo(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(width: 8),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: accentPurple),
      title: Text(label, style: const TextStyle(color: Colors.white)),
      onTap: onTap,
    );
  }

  // ── Account Menu ─────────────────────────────────────────────
  void _showAccountMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: cardDarker,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: accentPurple,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Account Information',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            _infoCard(FontAwesomeIcons.user, 'Username', username),
            _infoCard(FontAwesomeIcons.calendar, 'Expired', expiredDate),
            _infoCard(FontAwesomeIcons.shieldHalved, 'Role', role),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.lock_reset, color: Colors.white),
                    label: const Text('Change Password'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentPurple,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChangePasswordPage(
                              username: username, sessionKey: sessionKey),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.logout, color: Colors.white),
                    label: const Text('Logout'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey.shade700,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () async {
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.clear();
                      if (!mounted) return;
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const LoginPage()),
                        (route) => false,
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _infoCard(IconData icon, String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentPurple.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accentPurple.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: FaIcon(icon, color: accentPurple, size: 16),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        color: Color(0xB2FFFFFF), fontSize: 14)),
                Text(value,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  //  BUILD
  // ════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: primaryDark,
      appBar: AppBar(
        title: const Text(
          'Lawliet Empire',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: primaryDark,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: Colors.white),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.account_circle, color: Colors.white),
            onPressed: _showAccountMenu,
          ),
        ],
      ),
      drawer: _buildDrawer(),
      body: FadeTransition(opacity: _animation, child: _selectedPage),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: cardDarker,
          boxShadow: [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: BottomNavigationBar(
          backgroundColor: Colors.transparent,
          selectedItemColor: accentPurple,
          unselectedItemColor: Colors.white54,
          currentIndex: _selectedTabIndex,
          onTap: _onTabTapped,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.groups_outlined),
              activeIcon: Icon(Icons.groups),
              label: 'Group Chat',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.menu_book_outlined),
              activeIcon: Icon(Icons.menu_book),
              label: 'Panduan',
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    channel.sink.close(status.goingAway);
    _controller.dispose();
    _fadeController.dispose();
    if (_isBannerVideoInit) _bannerVideoCtrl.dispose();
    _quickActionsController.dispose();
    super.dispose();
  }
}

// ── NewsMedia helper (tidak berubah) ────────────────────────────
class NewsMedia extends StatefulWidget {
  final String url;
  const NewsMedia({super.key, required this.url});

  @override
  State<NewsMedia> createState() => _NewsMediaState();
}

class _NewsMediaState extends State<NewsMedia> {
  VideoPlayerController? _controller;

  @override
  void initState() {
    super.initState();
    if (_isVideo(widget.url)) {
      _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
        ..initialize().then((_) {
          setState(() {});
          _controller?.setLooping(true);
          _controller?.setVolume(1.0);
          _controller?.play();
        });
    }
  }

  bool _isVideo(String url) =>
      url.endsWith('.mp4') ||
      url.endsWith('.webm') ||
      url.endsWith('.mov') ||
      url.endsWith('.mkv');

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isVideo(widget.url)) {
      if (_controller != null && _controller!.value.isInitialized) {
        return AspectRatio(
          aspectRatio: _controller!.value.aspectRatio,
          child: VideoPlayer(_controller!),
        );
      }
      return Center(
        child: CircularProgressIndicator(color: Color(0xFFFF007A)),
      );
    }
    return Image.network(
      widget.url,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        color: Colors.grey.shade800,
        child: const Icon(Icons.error, color: Color(0xFFFF007A)),
      ),
    );
  }
}

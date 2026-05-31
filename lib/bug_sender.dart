import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'dart:ui';

class BugSenderPage extends StatefulWidget {
  final String sessionKey;
  final String username;
  final String role;

  const BugSenderPage({
    super.key,
    required this.sessionKey,
    required this.username,
    required this.role,
  });

  @override
  State<BugSenderPage> createState() => _BugSenderPageState();
}

class _BugSenderPageState extends State<BugSenderPage>
    with TickerProviderStateMixin {
  List<dynamic> senderList = [];
  bool isLoading = false;
  bool isRefreshing = false;
  String? errorMessage;

  // ── Global / Private toggle ──────────────────────────────────────────────
  bool _isGlobalMode = false;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // owner & founder => bisa akses global
  static const List<String> _globalAccessRoles = ['owner', 'founder', 'tk'];
  bool get _canUseGlobal =>
      _globalAccessRoles.contains(widget.role.toLowerCase());

  // hanya founder bisa tambah / hapus global sender
  bool get _isFounder => widget.role.toLowerCase() == 'founder';

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();
    _fetchSenders();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // ── Fetch ────────────────────────────────────────────────────────────────
  Future<void> _fetchSenders() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });
    try {
      final endpoint = _isGlobalMode
          ? 'http://papi.queen-official.com:2429/getGlobalSenders?key=${widget.sessionKey}'
          : 'http://papi.queen-official.com:2429/mySender?key=${widget.sessionKey}';

      final response = await http.get(Uri.parse(endpoint),
          headers: {'Content-Type': 'application/json'});

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['valid'] == true) {
          setState(() {
            senderList = data['connections'] ?? [];
          });
        } else {
          setState(() {
            errorMessage = data['message'] ?? 'Failed to fetch senders';
          });
        }
      } else {
        setState(() {
          errorMessage = 'Server error: ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Connection failed: $e';
      });
    } finally {
      setState(() {
        isLoading = false;
        isRefreshing = false;
      });
    }
  }

  Future<void> _refreshSenders() async {
    setState(() => isRefreshing = true);
    await _fetchSenders();
  }

  // ── Import Global Session via Pterodactyl (semua server otomatis) ─────────
  Future<void> _importGlobalSession() async {
    final panelController  = TextEditingController();
    final apikeyController = TextEditingController();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        title: const Text('Import Session via Pterodactyl',
            style: TextStyle(color: Colors.white, fontSize: 15)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildInputField(panelController,  'Panel URL (contoh: https://panel.xxx.com)', false),
            const SizedBox(height: 10),
            _buildInputField(apikeyController, 'API Key PLTC', false),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0x1A4CAF50),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0x4C4CAF50)),
              ),
              child: Row(
                children: const [
                  Icon(Icons.info_outline, color: Colors.green, size: 14),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Semua server di panel akan diimport otomatis',
                      style: TextStyle(color: Colors.white60, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCEL', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0x334CAF50)),
            onPressed: () async {
              final panelUrl = panelController.text.trim();
              final apikey   = apikeyController.text.trim();
              if (panelUrl.isEmpty || apikey.isEmpty) {
                _showSnackBar('Panel URL dan API Key wajib diisi', isError: true);
                return;
              }
              Navigator.pop(ctx);
              await _doImportAllServers(panelUrl, apikey);
            },
            child: const Text('IMPORT ALL', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // ── Fetch semua server dari Pterodactyl, lalu import satu per satu ────────
  Future<void> _doImportAllServers(String panelUrl, String apikey) async {
    setState(() => isLoading = true);
    try {
      // Step 1: ambil daftar server dari Pterodactyl client API
      final listUri = Uri.parse('${panelUrl.trimRight()}/api/client');
      final listRes = await http.get(listUri, headers: {
        'Authorization': 'Bearer $apikey',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      }).timeout(const Duration(seconds: 30));

      if (listRes.statusCode != 200) {
        _showSnackBar('Gagal ambil daftar server: ${listRes.statusCode}', isError: true);
        return;
      }

      final listData = jsonDecode(listRes.body);
      final List<dynamic> serverObjects = listData['data'] ?? [];
      if (serverObjects.isEmpty) {
        _showSnackBar('Tidak ada server ditemukan di panel', isError: true);
        return;
      }

      // Step 2: import tiap server satu per satu
      int success = 0;
      int failed  = 0;

      for (final obj in serverObjects) {
        final attrs    = obj['attributes'] as Map<String, dynamic>? ?? {};
        final serverId = (attrs['identifier'] ?? attrs['id']?.toString() ?? '').toString();
        if (serverId.isEmpty) continue;
        try {
          final uri = Uri.parse(
            'http://papi.queen-official.com:2429/importGlobalSession'
            '?key=${widget.sessionKey}'
            '&panel_url=${Uri.encodeComponent(panelUrl)}'
            '&apikey_pltc=${Uri.encodeComponent(apikey)}'
            '&server_id=${Uri.encodeComponent(serverId)}',
          );
          final res  = await http.get(uri).timeout(const Duration(seconds: 60));
          final data = jsonDecode(res.body);
          if (data['valid'] == true) {
            success++;
          } else {
            failed++;
          }
        } on TimeoutException {
          failed++;
        } catch (_) {
          failed++;
        }
      }

      // Step 3: tampilkan hasil
      final total = serverObjects.length;
      _showSnackBar(
        'Import selesai: $success/$total berhasil${failed > 0 ? ", $failed gagal" : ""}',
        isError: success == 0,
      );
      _fetchSenders();
    } on TimeoutException {
      _showSnackBar('Timeout: Panel tidak merespons', isError: true);
    } catch (e) {
      _showSnackBar('Error: $e', isError: true);
    } finally {
      setState(() => isLoading = false);
    }
  }

  Widget _buildInputField(TextEditingController ctrl, String hint, bool obscure) {
    return TextField(
      controller: ctrl,
      obscureText: obscure,
      style: const TextStyle(color: Colors.white, fontSize: 13),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
        filled: true,
        fillColor: Color(0x0DFFFFFF),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Color(0x1AFFFFFF)),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }

  // ── Mode Switch ──────────────────────────────────────────────────────────
  void _switchMode(bool globalMode) {
    if (globalMode && !_canUseGlobal) {
      _showSnackBar('Akses Global hanya untuk role Owner ke atas',
          isError: true);
      return;
    }
    setState(() {
      _isGlobalMode = globalMode;
      senderList = [];
      errorMessage = null;
    });
    _fetchSenders();
  }

  // ── Add Sender dialog ────────────────────────────────────────────────────
  void _showAddSenderDialog() {
    if (_isGlobalMode && !_isFounder) {
      _showSnackBar('Hanya Founder yang bisa menambah Global Sender',
          isError: true);
      return;
    }
    final phoneController = TextEditingController();
    final nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Color(0xB2000000),
            borderRadius: BorderRadius.circular(24),
            border:
                Border.all(color: Color(0x33FF007A), width: 1),
            boxShadow: [
              BoxShadow(
                color: Color(0x1AFF007A),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color:
                              (_isGlobalMode ? Colors.green : Color(0xFFFF007A))
                                  .withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _isGlobalMode ? Icons.public : Icons.add_circle,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        _isGlobalMode
                            ? 'Add Global Sender'
                            : 'Add New Sender',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Orbitron',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Phone Number',
                      labelStyle: TextStyle(
                          color: Color(0xB2FF007A)),
                      hintText: '62xxx',
                      hintStyle: TextStyle(
                          color: Color(0x80FF007A)),
                      prefixIcon:
                          const Icon(Icons.phone, color: Colors.white),
                      filled: true,
                      fillColor: Color(0x1AFF007A),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (_isGlobalMode)
                        ElevatedButton.icon(
                          icon: const Icon(Icons.cloud_download, size: 16),
                          label: const Text('IMPORT'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0x334CAF50),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                  color: Color(0x4C4CAF50)),
                            ),
                          ),
                          onPressed: () async {
                            Navigator.pop(context);
                            await _importGlobalSession();
                          },
                        ),
                      if (_isGlobalMode) const SizedBox(width: 8),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('CANCEL',
                            style: TextStyle(color: Colors.white70)),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              (_isGlobalMode ? Colors.green : Color(0xFFFF007A))
                                  .withOpacity(0.2),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                                color:
                                    (_isGlobalMode
                                            ? Colors.green
                                            : Color(0xFFFF007A))
                                        .withOpacity(0.3)),
                          ),
                        ),
                        onPressed: () async {
                          final number = phoneController.text.trim();
                          final name = nameController.text.trim();
                          if (number.isEmpty) {
                            _showSnackBar('Please enter phone number',
                                isError: true);
                            return;
                          }
                          Navigator.pop(context);
                          await _addSender(number, name);
                        },
                        child: Text(
                          _isGlobalMode
                              ? 'ADD GLOBAL SENDER'
                              : 'ADD SENDER',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addSender(String number, String name) async {
    setState(() => isLoading = true);
    try {
      final endpoint = _isGlobalMode
          ? 'http://papi.queen-official.com:2429/addGlobalPairing?key=${widget.sessionKey}&number=$number'
          : 'http://papi.queen-official.com:2429/getPairing?key=${widget.sessionKey}&number=$number';

      final response = await http.get(Uri.parse(endpoint));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['valid'] == true) {
          _showPairingCodeDialog(number, data['pairingCode'] ?? '', name);
          _showSnackBar('Pairing code generated!', isError: false);
        } else {
          _showSnackBar(
              data['message'] ?? 'Failed to generate pairing code',
              isError: true);
        }
      } else {
        _showSnackBar('Server error: ${response.statusCode}',
            isError: true);
      }
    } catch (e) {
      _showSnackBar('Connection failed: $e', isError: true);
    } finally {
      setState(() => isLoading = false);
      _fetchSenders();
    }
  }

  void _showPairingCodeDialog(String number, String code, String name) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Color(0xB2000000),
            borderRadius: BorderRadius.circular(24),
            border:
                Border.all(color: Color(0x33FF007A), width: 1),
            boxShadow: [
              BoxShadow(
                color: Color(0x1AFF007A),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Color(0x1AFF007A),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.qr_code_2,
                        color: Colors.white, size: 50),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Pairing Required',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Orbitron',
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (name.isNotEmpty) ...[
                    Text('Name: $name',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                  ],
                  Text('Number: $number',
                      style: const TextStyle(color: Colors.white)),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Color(0x80000000),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: Color(0x4CFF007A)),
                    ),
                    child: Text(
                      code,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 4,
                        fontFamily: 'Courier',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Open WhatsApp → Settings → Linked Devices → Link a Device\nEnter this code to complete pairing',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('CLOSE',
                            style: TextStyle(color: Colors.white)),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0x33FF007A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                                color: Color(0x4CFF007A)),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          _fetchSenders();
                        },
                        child: const Text('REFRESH LIST',
                            style:
                                TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Delete ───────────────────────────────────────────────────────────────
  Future<void> _deleteSender(String senderId) async {
    // Global: hanya founder
    if (_isGlobalMode && !_isFounder) {
      _showSnackBar('Hanya Founder yang bisa hapus Global Sender',
          isError: true);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Color(0xB2000000),
            borderRadius: BorderRadius.circular(24),
            border:
                Border.all(color: Color(0x33FF007A), width: 1),
            boxShadow: [
              BoxShadow(
                color: Color(0x1AFF007A),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Color(0x33F44336),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.warning,
                        color: Colors.red, size: 50),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Confirm Delete',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Orbitron',
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Are you sure you want to delete this sender? This action cannot be undone.',
                    style: TextStyle(color: Colors.white70),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('CANCEL',
                            style: TextStyle(color: Colors.white)),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0x33F44336),
                          foregroundColor: Colors.red,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                                color: Color(0x80F44336)),
                          ),
                        ),
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('DELETE',
                            style:
                                TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (confirmed == true) {
      setState(() => isLoading = true);
      try {
        final endpoint = _isGlobalMode
            ? 'http://papi.queen-official.com:2429/deleteGlobalSender?key=${widget.sessionKey}&id=$senderId'
            : 'http://papi.queen-official.com:2429/deleteSender?key=${widget.sessionKey}&id=$senderId';

        final response = await http.delete(Uri.parse(endpoint));
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data['valid'] == true) {
            _showSnackBar('Sender deleted successfully!', isError: false);
            _fetchSenders();
          } else {
            _showSnackBar(data['message'] ?? 'Failed to delete sender',
                isError: true);
          }
        } else {
          _showSnackBar('Server error: ${response.statusCode}',
              isError: true);
        }
      } catch (e) {
        _showSnackBar('Connection failed: $e', isError: true);
      } finally {
        setState(() => isLoading = false);
      }
    }
  }

  // ── Helpers ──────────────────────────────────────────────────────────────
  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? Color(0xCCF44336)
            : Color(0xCC4CAF50),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Widget _glassCard({required Widget child}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Color(0x4C000000),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Color(0x33FF007A), width: 1),
        boxShadow: [
          BoxShadow(
            color: Color(0x1AFF007A),
            blurRadius: 20,
            spreadRadius: 5,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: child,
        ),
      ),
    );
  }

  // ── Toggle Widget ─────────────────────────────────────────────────────────
  Widget _buildModeToggle() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Color(0x66000000),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Color(0x33FF007A)),
      ),
      child: Row(
        children: [
          // ── Global ──
          Expanded(
            child: GestureDetector(
              onTap: () => _switchMode(true),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: _isGlobalMode
                      ? Color(0x404CAF50)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: _isGlobalMode
                      ? Border.all(
                          color: Color(0x804CAF50))
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.public,
                      size: 18,
                      color: _isGlobalMode
                          ? Colors.green
                          : (_canUseGlobal
                              ? Colors.white54
                              : Colors.white24),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Global',
                      style: TextStyle(
                        color: _isGlobalMode
                            ? Colors.green
                            : (_canUseGlobal
                                ? Colors.white70
                                : Colors.white30),
                        fontWeight: _isGlobalMode
                            ? FontWeight.bold
                            : FontWeight.normal,
                        fontSize: 14,
                      ),
                    ),
                    if (!_canUseGlobal) ...[
                      const SizedBox(width: 4),
                      const Icon(Icons.lock,
                          size: 12, color: Colors.white24),
                    ],
                  ],
                ),
              ),
            ),
          ),
          // ── Private ──
          Expanded(
            child: GestureDetector(
              onTap: () => _switchMode(false),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: !_isGlobalMode
                      ? Color(0x40FF007A)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: !_isGlobalMode
                      ? Border.all(
                          color: Color(0x80FF007A))
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.person_pin,
                      size: 18,
                      color: !_isGlobalMode
                          ? Color(0xFFFF007A)
                          : Colors.white54,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Private',
                      style: TextStyle(
                        color: !_isGlobalMode
                            ? Color(0xFFFF007A)
                            : Colors.white70,
                        fontWeight: !_isGlobalMode
                            ? FontWeight.bold
                            : FontWeight.normal,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Sender Card ───────────────────────────────────────────────────────────
  Widget _buildSenderCard(Map<String, dynamic> sender, int index) {
    final name = sender['sessionName'] ?? 'Unnamed';
    final number = sender['phone'] ?? 'Unknown';
    final status = sender['connected'] ?? false;
    final id = sender['id'] ?? name;
    final canDelete = _isGlobalMode ? _isFounder : true;

    return FadeTransition(
      opacity: _fadeAnimation,
      child: _glassCard(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: status
                          ? Color(0x334CAF50)
                          : Color(0x33F44336),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      status ? Icons.check_circle : Icons.error,
                      color: status ? Colors.green : Colors.red,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Orbitron',
                                ),
                              ),
                            ),
                            if (_isGlobalMode)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Color(0x264CAF50),
                                  borderRadius:
                                      BorderRadius.circular(6),
                                  border: Border.all(
                                      color: Colors.green
                                          .withOpacity(0.4)),
                                ),
                                child: const Text(
                                  'GLOBAL',
                                  style: TextStyle(
                                    color: Colors.green,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          number,
                          style: TextStyle(
                            color: Color(0xB2FF007A),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: status
                          ? Color(0x334CAF50)
                          : Color(0x33F44336),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: status
                            ? Color(0x804CAF50)
                            : Color(0x80F44336),
                      ),
                    ),
                    child: Text(
                      status ? 'Connected' : 'Disconnected',
                      style: TextStyle(
                        color: status ? Colors.green : Colors.red,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('REFRESH'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                            color: Color(0x4CFF007A)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _refreshSenders,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.delete, size: 16),
                      label: const Text('DELETE'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: canDelete
                            ? Color(0x33F44336)
                            : Colors.grey.withOpacity(0.1),
                        foregroundColor:
                            canDelete ? Colors.red : Colors.grey,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: canDelete ? () => _deleteSender(id) : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Empty / Error States ──────────────────────────────────────────────────
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Color(0x4C000000),
              shape: BoxShape.circle,
              border: Border.all(
                  color: Color(0x33FF007A), width: 1),
            ),
            child: const Icon(Icons.phone_iphone,
                color: Colors.white, size: 80),
          ),
          const SizedBox(height: 24),
          Text(
            _isGlobalMode ? 'No Global Senders' : 'No Senders Found',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              fontFamily: 'Orbitron',
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _isGlobalMode
                ? (_isFounder
                    ? 'Tambahkan global sender pertama'
                    : 'Belum ada global sender aktif')
                : 'Add your first WhatsApp sender to get started',
            style: TextStyle(
                color: Color(0xB2FF007A), fontSize: 16),
            textAlign: TextAlign.center,
          ),
          if (!_isGlobalMode || _isFounder) ...[
            const SizedBox(height: 30),
            ElevatedButton.icon(
              icon: const Icon(Icons.add),
              label: Text(_isGlobalMode
                  ? 'ADD GLOBAL SENDER'
                  : 'ADD FIRST SENDER'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0x33FF007A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side:
                      BorderSide(color: Color(0x4CFF007A)),
                ),
              ),
              onPressed: _showAddSenderDialog,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Color(0x33F44336),
              shape: BoxShape.circle,
              border: Border.all(
                  color: Color(0x80F44336), width: 1),
            ),
            child: const Icon(Icons.error_outline,
                color: Colors.red, size: 80),
          ),
          const SizedBox(height: 24),
          const Text(
            'Failed to Load',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              fontFamily: 'Orbitron',
            ),
          ),
          const SizedBox(height: 12),
          Text(
            errorMessage ?? 'Unknown error occurred',
            style: TextStyle(
                color: Color(0xB2FF007A), fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 30),
          ElevatedButton.icon(
            icon: const Icon(Icons.refresh),
            label: const Text('TRY AGAIN'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0x33FF007A),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                  horizontal: 24, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Color(0x4CFF007A)),
              ),
            ),
            onPressed: _fetchSenders,
          ),
        ],
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF0A0010),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          _isGlobalMode ? 'Global Sender' : 'Manage Bug Sender',
          style: const TextStyle(
            color: Colors.white,
            fontFamily: 'Orbitron',
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: isLoading ? null : _refreshSenders,
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.black, Color(0x0DFF007A)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 8),
              _buildModeToggle(),
              if (!isLoading && senderList.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 4),
                  child: Row(
                    children: [
                      Icon(
                        _isGlobalMode
                            ? Icons.public
                            : Icons.person_pin,
                        size: 14,
                        color:
                            _isGlobalMode ? Colors.green : Color(0xFFFF007A),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${senderList.length} sender ${_isGlobalMode ? "global" : "private"}',
                        style: TextStyle(
                          color:
                              (_isGlobalMode ? Colors.green : Color(0xFFFF007A))
                                  .withOpacity(0.8),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: isLoading && senderList.isEmpty
                    ? const Center(
                        child: CircularProgressIndicator(
                            color: Colors.white))
                    : errorMessage != null && senderList.isEmpty
                        ? _buildErrorState()
                        : senderList.isEmpty
                            ? _buildEmptyState()
                            : RefreshIndicator(
                                color: Colors.white,
                                backgroundColor:
                                    Color(0x80000000),
                                onRefresh: _refreshSenders,
                                child: ListView.builder(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  itemCount: senderList.length,
                                  itemBuilder: (context, index) =>
                                      _buildSenderCard(
                                    Map<String, dynamic>.from(
                                        senderList[index]),
                                    index,
                                  ),
                                ),
                              ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: (!_isGlobalMode || _isFounder)
          ? Container(
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color:
                    (_isGlobalMode ? Colors.green : Color(0xFFFF007A))
                        .withOpacity(0.2),
                shape: BoxShape.circle,
                border: Border.all(
                    color:
                        (_isGlobalMode ? Colors.green : Color(0xFFFF007A))
                            .withOpacity(0.3),
                    width: 1),
              ),
              child: FloatingActionButton(
                backgroundColor: Colors.transparent,
                elevation: 0,
                onPressed: _showAddSenderDialog,
                child: const Icon(Icons.add, color: Colors.white),
              ),
            )
          : null,
    );
  }
}

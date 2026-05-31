import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class GroupChatPage extends StatefulWidget {
  final String sessionKey;
  final String username;
  final String role;

  const GroupChatPage({
    super.key,
    required this.sessionKey,
    required this.username,
    required this.role,
  });

  @override
  State<GroupChatPage> createState() => _GroupChatPageState();
}

class _GroupChatPageState extends State<GroupChatPage>
    with TickerProviderStateMixin {
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late WebSocketChannel _channel;

  bool _connected = false;
  bool _connecting = true;
  final List<Map<String, dynamic>> _messages = [];
  Timer? _reconnectTimer;
  int _onlineCount = 0;

  // ── Tema ─────────────────────────────────────────────
  final Color primaryDark  = const Color(0xFF0A0010);
  final Color cardDark     = const Color(0xFF1A0030);
  final Color cardDarker   = const Color(0xFF0A0010);
  final Color accentPurple = const Color(0xFFFF007A);
  final Color accentBlue   = const Color(0xFF1A0030);

  // Warna badge role
  Color _roleColor(String r) {
    switch (r.toLowerCase()) {
      case 'founder':  return const Color(0xFFFF007A);   // Neon Purple
      case 'tk':       return const Color(0xFFFF007A);   // Neon Pink
      case 'owner':    return Colors.redAccent;
      case 'moderator':return const Color(0xFFFF44AA);   // Light Neon Purple
      case 'partner':  return const Color(0xFFFF44AA);   // Light Neon Pink
      case 'reseller': return Colors.green;
      case 'premium':  return Colors.orange;
      default:         return const Color(0xFF1A0030);
    }
  }

  @override
  void initState() {
    super.initState();
    _connectWS();
  }

  void _connectWS() {
    if (!mounted) return;
    _reconnectTimer?.cancel();
    setState(() { _connecting = true; _connected = false; });
    try {
      _channel = WebSocketChannel.connect(
        Uri.parse('ws://papi.queen-official.com:2429'),
      );

      _channel.sink.add(jsonEncode({
        'type': 'groupAuth',
        'key': widget.sessionKey,
      }));

      if (mounted) setState(() => _connecting = false);

      _channel.stream.listen(
        (event) {
          final data = jsonDecode(event as String);
          _handleMessage(data);
        },
        onError: (_) => _scheduleReconnect(),
        onDone:  () => _scheduleReconnect(),
      );
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (!mounted) return;
    setState(() { _connecting = false; _connected = false; });
    _reconnectTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) _connectWS();
    });
  }

  void _setDisconnected() {
    if (!mounted) return;
    setState(() { _connecting = false; _connected = false; });
  }

  void _handleMessage(Map<String, dynamic> data) {
    if (!mounted) return;
    switch (data['type']) {
      case 'groupHistory':
        final history = (data['messages'] as List?) ?? [];
        setState(() {
          _connected = true;
          _connecting = false;
          _messages.clear();
          for (final m in history) {
            _messages.add({
              'from': m['from'] ?? '',
              'role': m['role'] ?? 'member',
              'message': m['message'] ?? '',
              'time': m['time'] ?? '',
              'fromMe': m['from'] == widget.username,
            });
          }
        });
        _scrollToBottom();
        break;

      case 'groupMessage':
        setState(() {
          _messages.add({
            'from': data['from'] ?? '',
            'role': data['role'] ?? 'member',
            'message': data['message'] ?? '',
            'time': data['time'] ?? '',
            'fromMe': data['from'] == widget.username,
          });
        });
        _scrollToBottom();
        break;

      case 'groupOnline':
        final users = (data['users'] as List?) ?? [];
        setState(() => _onlineCount = users.length);
        break;
    }
  }

  void _sendMessage() {
    final text = _msgController.text.trim();
    if (text.isEmpty || !_connected) return;

    _channel.sink.add(jsonEncode({
      'type': 'groupMessage',
      'key': widget.sessionKey,
      'message': text,
    }));

    _msgController.clear();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _reconnectTimer?.cancel();
    try { _channel.sink.close(); } catch (_) {}
    _msgController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ── Helpers ───────────────────────────────────────────
  String _formatTime(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      final h  = dt.hour.toString().padLeft(2, '0');
      final m  = dt.minute.toString().padLeft(2, '0');
      return '$h:$m';
    } catch (_) {
      return '';
    }
  }

  Color _avatarColor(String name) {
    final colors = [
      const Color(0xFFFF007A), const Color(0xFF1A0030),
      const Color(0xFF00695C), const Color(0xFF2A0045),
      const Color(0xFF1A0030), const Color(0xFF2A0045),
    ];
    int hash = 0;
    for (final c in name.runes) { hash = (hash * 31 + c) & 0xFFE2E8F0; }
    return colors[hash % colors.length];
  }

  // ── Build ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Header Bar ────────────────────────────────
        _buildHeader(),

        // ── Status Bar ───────────────────────────────
        if (!_connected && !_connecting) _buildOfflineBanner(),

        // ── Message List ─────────────────────────────
        Expanded(
          child: _connecting
              ? _buildLoading()
              : _messages.isEmpty
                  ? _buildEmptyState()
                  : _buildMessageList(),
        ),

        // ── Input Bar ────────────────────────────────
        _buildInputBar(),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: cardDark,
        border: Border(
          bottom: BorderSide(color: accentPurple.withOpacity(0.4), width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x4C000000),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [accentPurple, accentBlue],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.groups, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Lawliet Empire',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Orbitron',
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      margin: const EdgeInsets.only(right: 5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _connected
                            ? const Color(0xFF10B981)
                            : Colors.grey,
                      ),
                    ),
                    Text(
                      _connected ? 'Online · Group Chat' : 'Menghubungkan...',
                      style: TextStyle(
                        color: Color(0x80FFFFFF),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Reconnect button jika offline
          if (!_connected && !_connecting)
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white60, size: 20),
              onPressed: _connectWS,
              tooltip: 'Reconnect',
            ),
        ],
      ),
    );
  }

  Widget _buildOfflineBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 16),
      color: const Color(0xFFFF007A),
      child: Row(
        children: [
          const Icon(Icons.wifi_off, color: Colors.redAccent, size: 14),
          const SizedBox(width: 8),
          const Text(
            'Koneksi terputus. Tap refresh untuk mencoba lagi.',
            style: TextStyle(color: Colors.redAccent, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: accentPurple, strokeWidth: 2),
          const SizedBox(height: 14),
          Text(
            'Menghubungkan ke Group Chat...',
            style: TextStyle(color: Color(0x80FFFFFF), fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.chat_bubble_outline,
              color: Color(0x26FFFFFF), size: 64),
          const SizedBox(height: 14),
          Text(
            'Belum ada pesan',
            style: TextStyle(
              color: Color(0x66FFFFFF),
              fontSize: 15,
              fontFamily: 'Orbitron',
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Jadilah yang pertama memulai percakapan!',
            style: TextStyle(
                color: Color(0x40FFFFFF), fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final msg = _messages[index];
        final fromMe = msg['fromMe'] as bool;

        // Tandai apakah perlu tampil nama (berbeda dari pesan sebelumnya)
        final showSender = !fromMe &&
            (index == 0 || _messages[index - 1]['from'] != msg['from']);

        return _buildBubble(msg, fromMe, showSender);
      },
    );
  }

  Widget _buildBubble(
      Map<String, dynamic> msg, bool fromMe, bool showSender) {
    final sender  = msg['from'] as String;
    final role    = msg['role'] as String;
    final message = msg['message'] as String;
    final time    = _formatTime(msg['time'] as String);
    final rColor  = _roleColor(role);
    final aColor  = _avatarColor(sender);

    return Padding(
      padding: EdgeInsets.only(
        top: showSender ? 10 : 3,
        bottom: 3,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment:
            fromMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          // Avatar (hanya untuk pesan orang lain)
          if (!fromMe) ...[
            Column(
              children: [
                if (showSender)
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: aColor,
                    child: Text(
                      sender.isNotEmpty
                          ? sender[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold),
                    ),
                  )
                else
                  const SizedBox(width: 32),
              ],
            ),
            const SizedBox(width: 8),
          ],

          // Bubble
          Flexible(
            child: Column(
              crossAxisAlignment: fromMe
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                // Nama + badge role (hanya pertama kali)
                if (!fromMe && showSender)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          sender,
                          style: TextStyle(
                            color: aColor.withOpacity(0.9),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: rColor.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                                color: rColor.withOpacity(0.5), width: 0.8),
                          ),
                          child: Text(
                            role.toUpperCase(),
                            style: TextStyle(
                              color: rColor,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Teks pesan
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.68,
                  ),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 13, vertical: 9),
                  decoration: BoxDecoration(
                    color: fromMe
                        ? accentPurple.withOpacity(0.7)
                        : cardDark,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(fromMe ? 16 : 4),
                      bottomRight: Radius.circular(fromMe ? 4 : 16),
                    ),
                    border: Border.all(
                      color: fromMe
                          ? accentPurple.withOpacity(0.4)
                          : Color(0x0FFFFFFF),
                      width: 0.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        message,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        time,
                        style: TextStyle(
                          color: Color(0x66FFFFFF),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Spacer kanan untuk pesan sendiri
          if (fromMe) const SizedBox(width: 4),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: cardDark,
        border: Border(
          top: BorderSide(color: accentPurple.withOpacity(0.25), width: 1),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: cardDarker,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: accentPurple.withOpacity(0.3)),
              ),
              child: TextField(
                controller: _msgController,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                maxLines: null,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
                decoration: InputDecoration(
                  hintText: 'Ketik pesan...',
                  hintStyle: TextStyle(
                      color: Color(0x4CFFFFFF), fontSize: 13),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _sendMessage,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [accentPurple, accentBlue],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: accentPurple.withOpacity(0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

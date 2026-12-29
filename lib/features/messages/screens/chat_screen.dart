import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/providers/auth_provider.dart';
import 'threads_screen.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final int houseId;
  final int otherUserId;
  final String otherUserName;
  final String houseTitle;

  const ChatScreen({
    super.key,
    required this.houseId,
    required this.otherUserId,
    this.otherUserName = 'Propriétaire',
    this.houseTitle = '',
  });

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _msgCtrl = TextEditingController();
  List<Map<String, dynamic>> _messages = [];
  bool _loading = true;
  bool _sending = false;
  String? _error;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _fetchMessages();
    _timer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _fetchMessages(silent: true),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchMessages({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final res = await ref
          .read(apiClientProvider)
          .dio
          .get('/messages/${widget.houseId}/${widget.otherUserId}');
      final list = res.data is List ? res.data as List : const [];
      if (!mounted) return;
      setState(() {
        _messages = list
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (!silent) _error = 'Accès restreint ou erreur de chargement.';
      });
    }
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await ref.read(apiClientProvider).dio.post('/messages', data: {
        'house_id': widget.houseId,
        'receiver_id': widget.otherUserId,
        'body': text,
      });
      _msgCtrl.clear();
      await _fetchMessages(silent: true);
      ref.invalidate(messageThreadsProvider);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Envoi impossible : $e')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  DateTime? _parseDate(dynamic raw) {
    if (raw == null) return null;
    return DateTime.tryParse(raw.toString())?.toLocal();
  }

  String _dayHeaderLabel(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final msgDay = DateTime(dt.year, dt.month, dt.day);
    if (msgDay == today) return 'Aujourd\'hui';
    if (msgDay == today.subtract(const Duration(days: 1))) return 'Hier';
    return DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(dt);
  }

  bool _isSameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = ref.watch(authProvider).value?.id ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.otherUserName, style: const TextStyle(fontSize: 16)),
            if (widget.houseTitle.isNotEmpty)
              Text(
                widget.houseTitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: MendeneColors.textSecondary,
                ),
              ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!))
                    : _messages.isEmpty
                        ? const Center(
                            child: Text('Aucun message pour l\'instant.'),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _messages.length,
                            itemBuilder: (_, i) {
                              final m = _messages[i];
                              final isMe =
                                  (m['sender_id'] as num?)?.toInt() ==
                                      currentUserId;
                              final dt = _parseDate(m['created_at']);
                              final prevDt = i > 0
                                  ? _parseDate(_messages[i - 1]['created_at'])
                                  : null;
                              final showDayDivider =
                                  dt != null && !_isSameDay(dt, prevDt);
                              final formattedDateTime = dt != null
                                  ? DateFormat('dd/MM/yyyy • HH:mm').format(dt)
                                  : '';

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (showDayDivider)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      child: Center(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: MendeneColors.lilac
                                                .withValues(alpha: 0.35),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            _dayHeaderLabel(dt),
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: MendeneColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  Align(
                                    alignment: isMe
                                        ? Alignment.centerRight
                                        : Alignment.centerLeft,
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 10,
                                      ),
                                      constraints:
                                          const BoxConstraints(maxWidth: 310),
                                      decoration: BoxDecoration(
                                        color: isMe
                                            ? MendeneColors.primary
                                            : Colors.white,
                                        borderRadius: BorderRadius.circular(14),
                                        border: isMe
                                            ? null
                                            : Border.all(
                                                color: Colors.grey.shade300,
                                              ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: isMe
                                            ? CrossAxisAlignment.end
                                            : CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            m['body']?.toString() ?? '',
                                            style: TextStyle(
                                              color: isMe
                                                  ? Colors.white
                                                  : Colors.black87,
                                            ),
                                          ),
                                          if (formattedDateTime.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              formattedDateTime,
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                color: isMe
                                                    ? Colors.white
                                                        .withValues(alpha: 0.78)
                                                    : MendeneColors
                                                        .textSecondary,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Votre message...',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

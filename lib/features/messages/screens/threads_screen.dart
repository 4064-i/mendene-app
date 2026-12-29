import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/theme/app_colors.dart';

final messageThreadsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final res = await ref.read(apiClientProvider).dio.get('/messages/threads');
  final list = res.data is List ? res.data as List : const [];
  return list
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();
});

class ThreadsScreen extends ConsumerWidget {
  const ThreadsScreen({super.key});

  String _formatThreadDate(dynamic raw) {
    if (raw == null) return '';
    final dt = DateTime.tryParse(raw.toString())?.toLocal();
    if (dt == null) return '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final msgDay = DateTime(dt.year, dt.month, dt.day);
    final time = DateFormat('HH:mm').format(dt);
    if (msgDay == today) return 'Aujourd\'hui $time';
    if (msgDay == today.subtract(const Duration(days: 1))) {
      return 'Hier $time';
    }
    return DateFormat('dd/MM/yyyy HH:mm').format(dt);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final threadsAsync = ref.watch(messageThreadsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: threadsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erreur : $e')),
        data: (threads) {
          if (threads.isEmpty) {
            return const Center(child: Text('Aucun message pour l\'instant.'));
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(messageThreadsProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: threads.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final t = threads[i];
                final cover =
                    AppConfig.resolveImageUrl(t['house_cover']?.toString());
                final unread = (t['unread_count'] as num?)?.toInt() ?? 0;
                final otherName =
                    t['other_user_name']?.toString() ?? 'Propriétaire';
                final houseTitle = t['house_title']?.toString() ?? '';
                final dateStr = _formatThreadDate(t['last_message_at']);

                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: MendeneColors.lilac.withValues(alpha: 0.3),
                    backgroundImage:
                        cover.isNotEmpty ? NetworkImage(cover) : null,
                    child: cover.isEmpty ? const Icon(Icons.home_outlined) : null,
                  ),
                  title: Text(
                    otherName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '$houseTitle\n${t['last_body'] ?? ''}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  isThreeLine: true,
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (dateStr.isNotEmpty)
                        Text(
                          dateStr,
                          style: const TextStyle(
                            fontSize: 11,
                            color: MendeneColors.textSecondary,
                          ),
                        ),
                      if (unread > 0) ...[
                        const SizedBox(height: 4),
                        CircleAvatar(
                          radius: 11,
                          backgroundColor: MendeneColors.primary,
                          child: Text(
                            '$unread',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  onTap: () => context.push(
                    '/chat/${t['house_id']}/${t['other_user_id']}?name=${Uri.encodeComponent(otherName)}&house=${Uri.encodeComponent(houseTitle)}',
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

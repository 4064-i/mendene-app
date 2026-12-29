import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../providers/house_provider.dart';

class MyHousesScreen extends ConsumerWidget {
  const MyHousesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final housesAsync = ref.watch(myHousesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mes annonces')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: MendeneColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => context.push('/add-house'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nouveau bien'),
      ),
      body: housesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erreur : $e')),
        data: (houses) {
          if (houses.isEmpty) {
            return const Center(
              child: Text('Vous n\'avez encore publié aucune annonce.'),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(myHousesProvider),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 84),
              itemCount: houses.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final h = houses[i];
                final price = NumberFormat('#,###', 'fr_FR').format(h.price.round());

                return Card(
                  child: ListTile(
                    leading: h.coverUrl != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              h.coverUrl!,
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                            ),
                          )
                        : const Icon(Icons.home_work_outlined, size: 36),
                    title: Text(
                      h.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text('$price FCFA • Statut : ${h.status}'),
                    onTap: () => context.push('/house/${h.id}'),
                    trailing: PopupMenuButton<String>(
                      onSelected: (action) async {
                        final dio = ref.read(apiClientProvider).dio;
                        if (action == 'edit') {
                          context.push('/edit-house/${h.id}');
                          return;
                        }
                        if (action == 'delete') {
                          await dio.delete('/houses/${h.id}');
                        } else {
                          await dio.post(
                            '/houses/${h.id}/status',
                            data: {'status': action},
                          );
                        }
                        ref.invalidate(myHousesProvider);
                        ref.invalidate(housesProvider);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Modifier')),
                        PopupMenuItem(value: 'active', child: Text('Marquer actif')),
                        PopupMenuItem(value: 'rented', child: Text('Marquer loué')),
                        PopupMenuItem(value: 'sold', child: Text('Marquer vendu')),
                        PopupMenuItem(
                          value: 'inactive',
                          child: Text('Désactiver'),
                        ),
                        PopupMenuDivider(),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(
                            'Supprimer',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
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

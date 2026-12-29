import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../providers/house_provider.dart';
import '../widgets/house_card.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favsAsync = ref.watch(favoritesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes Favoris'),
        actions: favsAsync.whenOrNull(
              data: (houses) => houses.isEmpty
                  ? const []
                  : [
                      IconButton(
                        tooltip: 'Partager mes favoris',
                        icon: const Icon(Icons.share_outlined),
                        onPressed: () {
                          final buffer = StringBuffer(
                            '🏠 Mes biens favoris sur Mendene Location\n\n',
                          );
                          for (final h in houses) {
                            buffer.writeln(
                              '  🔗 https://mendenelocation.de/web#/house/${h.id}\n',
                            );
                          }
                          buffer.write(
                            'Mendene Location — annonces immobilières au Gabon\nConnectez-vous pour voir le détail : https://mendenelocation.de/web\n',
                          );
                          SharePlus.instance.share(
                            ShareParams(
                              text: buffer.toString(),
                              subject: 'Mes favoris Mendene Location',
                            ),
                          );
                        },
                      ),
                    ],
            ) ??
            const [],
      ),
      body: favsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text('Impossible de charger les favoris: $e'),
        ),
        data: (houses) {
          if (houses.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.favorite_border_rounded,
                      size: 56,
                      color: MendeneColors.lilac,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Aucun favori pour le moment',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Appuyez sur ♡ sur une annonce pour l\'ajouter à vos favoris.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: MendeneColors.textSecondary),
                    ),
                  ],
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(favoritesProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: houses.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final h = houses[i];
                return HouseCard(
                  house: h,
                  onTap: () => context.push('/house/${h.id}'),
                  onToggleFavorite: () async {
                    await ref
                        .read(apiClientProvider)
                        .dio
                        .post('/houses/${h.id}/favorite');
                    ref.invalidate(favoritesProvider);
                    ref.invalidate(housesProvider);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Retiré des favoris.')),
                      );
                    }
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}

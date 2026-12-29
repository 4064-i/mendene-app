import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/gabon_locations.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../models/house_model.dart';
import '../providers/house_provider.dart';

class AlertsScreen extends ConsumerWidget {
  const AlertsScreen({super.key});

  void _openCreateAlertDialog(BuildContext context, WidgetRef ref) {
    final kwCtrl = TextEditingController();
    final districtCtrl = TextEditingController();
    final minPriceCtrl = TextEditingController();
    final maxPriceCtrl = TextEditingController();
    final bedroomsCtrl = TextEditingController();
    bool isFurnished = false;
    String city = 'Libreville';
    String? selectedKind;
    final allCities = gabonProvincesAndCities.values.expand((e) => e).toList();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text('Alertes annonces'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Décrivez ce que vous cherchez. Vous serez notifié dès qu\'une annonce correspondante arrive.',
                  style: TextStyle(
                    fontSize: 13,
                    color: MendeneColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: city,
                  decoration: const InputDecoration(labelText: 'Ville'),
                  items: allCities
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setModal(() => city = v ?? city),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: districtCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Quartier (Optionnel)',
                    hintText: 'Ex: Nzeng-Ayong, Charbonnages...',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String?>(
                  initialValue: selectedKind,
                  decoration: const InputDecoration(
                    labelText: 'Type de bien',
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Tous les types'),
                    ),
                    ...propertyKindLabels.entries.map(
                      (e) => DropdownMenuItem<String?>(
                        value: e.key,
                        child: Text(e.value),
                      ),
                    ),
                  ],
                  onChanged: (v) => setModal(() => selectedKind = v),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: kwCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Mot-clé libre (Optionnel)',
                    hintText: 'Ex: climatisé, clôturé...',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: minPriceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Prix min (FCFA)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: maxPriceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Prix max (FCFA)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: bedroomsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de chambres',
                  ),
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Meublé uniquement'),
                  value: isFurnished,
                  onChanged: (v) => setModal(() => isFurnished = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () async {
                final kwText = kwCtrl.text.trim();
                final effectiveKeywords = [
                  if (selectedKind != null) selectedKind!,
                  if (kwText.isNotEmpty) kwText,
                ].join(' ');

                try {
                  final res = await ref.read(apiClientProvider).dio.post(
                    '/alerts',
                    data: {
                      'city': city,
                      if (districtCtrl.text.trim().isNotEmpty)
                        'district': districtCtrl.text.trim(),
                      if (effectiveKeywords.isNotEmpty)
                        'keywords': effectiveKeywords,
                      if (double.tryParse(minPriceCtrl.text.trim()) != null)
                        'min_price': double.parse(minPriceCtrl.text.trim()),
                      if (double.tryParse(maxPriceCtrl.text.trim()) != null)
                        'max_price': double.parse(maxPriceCtrl.text.trim()),
                      if (int.tryParse(bedroomsCtrl.text.trim()) != null)
                        'bedrooms': int.parse(bedroomsCtrl.text.trim()),
                      'is_furnished': isFurnished,
                    },
                  );
                  ref.invalidate(alertsProvider);
                  ref.invalidate(alertNotificationsProvider);
                  final matches = (res.data is Map
                          ? (res.data['matches_count'] as num?)?.toInt()
                          : null) ??
                      0;
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          matches > 0
                              ? 'Alerte enregistrée : $matches annonce(s) trouvée(s) !'
                              : 'Alerte enregistrée. Vous serez notifié dès qu\'une annonce correspond.',
                        ),
                      ),
                    );
                  }
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Impossible d\'enregistrer l\'alerte.'),
                      ),
                    );
                  }
                }
              },
              child: const Text('Enregistrer cette alerte'),
            ),
          ],
        ),
      ),
    );
  }

  void _openMatchesSheet(
    BuildContext context,
    WidgetRef ref,
    SeekerAlertModel alert,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        builder: (_, scrollCtrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Maisons pour ${alert.city}${alert.district != null ? ' • ${alert.district}' : ''}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: FutureBuilder<List<HouseModel>>(
                future: ref
                    .read(apiClientProvider)
                    .dio
                    .get('/alerts/${alert.id}/matches')
                    .then((res) {
                  final list = res.data is List ? res.data as List : const [];
                  return list
                      .whereType<Map>()
                      .map((e) =>
                          HouseModel.fromJson(Map<String, dynamic>.from(e)))
                      .toList();
                }),
                builder: (ctx, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return Center(child: Text('Erreur : ${snap.error}'));
                  }
                  final houses = snap.data ?? const [];
                  if (houses.isEmpty) {
                    return const Center(
                      child: Text('Aucune maison active ne correspond encore.'),
                    );
                  }
                  return ListView.separated(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.all(12),
                    itemCount: houses.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final h = houses[i];
                      final price =
                          NumberFormat('#,###', 'fr_FR').format(h.price.round());
                      return ListTile(
                        leading: h.coverUrl != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  h.coverUrl!,
                                  width: 54,
                                  height: 54,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : const Icon(Icons.home_outlined, size: 34),
                        title: Text(h.title),
                        subtitle:
                            Text('${h.district}, ${h.city} • $price FCFA'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          Navigator.pop(ctx);
                          context.push('/house/${h.id}');
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteAlert(
    BuildContext context,
    WidgetRef ref,
    int alertId,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer l\'alerte'),
        content: const Text(
          'Voulez-vous vraiment supprimer cette alerte ? Vous ne recevrez plus de notifications pour ces critères.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: MendeneColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(apiClientProvider).dio.delete('/alerts/$alertId');
    ref.invalidate(alertsProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alerte supprimée.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertsAsync = ref.watch(alertsProvider);
    final notifsAsync = ref.watch(alertNotificationsProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Alertes'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Nouvelles maisons pour vous !'),
              Tab(text: 'Mes alertes'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: MendeneColors.primary,
          foregroundColor: Colors.white,
          onPressed: () => _openCreateAlertDialog(context, ref),
          icon: const Icon(Icons.add_alert_rounded),
          label: const Text('Enregistrer cette alerte'),
        ),
        body: TabBarView(
          children: [
            notifsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Erreur : $e')),
              data: (notifs) {
                if (notifs.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () async =>
                        ref.invalidate(alertNotificationsProvider),
                    child: ListView(
                      children: const [
                        SizedBox(height: 120),
                        Center(
                          child: Text('Aucune nouvelle maison correspondante.'),
                        ),
                      ],
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async =>
                      ref.invalidate(alertNotificationsProvider),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 84),
                    itemCount: notifs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final n = notifs[i];
                      final price = n.house != null
                          ? '${NumberFormat('#,###', 'fr_FR').format(n.house!.price.round())} FCFA'
                          : '';
                      return Card(
                        color: n.isRead
                            ? Colors.white
                            : MendeneColors.lilac.withValues(alpha: 0.2),
                        child: ListTile(
                          leading: n.house?.coverUrl != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    n.house!.coverUrl!,
                                    width: 50,
                                    height: 50,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : const Icon(
                                  Icons.home_rounded,
                                  color: MendeneColors.primary,
                                ),
                          title: Text(
                            n.house?.title ?? 'Nouveau bien correspondant',
                          ),
                          subtitle: Text(
                            n.house != null
                                ? '${n.house!.district}, ${n.house!.city} • $price'
                                : 'Appuyez pour consulter',
                          ),
                          trailing: !n.isRead
                              ? const Icon(
                                  Icons.circle,
                                  size: 10,
                                  color: MendeneColors.primary,
                                )
                              : null,
                          onTap: () async {
                            if (!n.isRead) {
                              await ref
                                  .read(apiClientProvider)
                                  .dio
                                  .patch('/alerts/notifications/${n.id}/read');
                              ref.invalidate(alertNotificationsProvider);
                            }
                            if (context.mounted) {
                              context.push('/house/${n.houseId}');
                            }
                          },
                        ),
                      );
                    },
                  ),
                );
              },
            ),
            alertsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Erreur : $e')),
              data: (alerts) {
                if (alerts.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () async => ref.invalidate(alertsProvider),
                    child: ListView(
                      children: const [
                        SizedBox(height: 120),
                        Center(child: Text('Aucune alerte pour le moment.')),
                      ],
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => ref.invalidate(alertsProvider),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 84),
                    itemCount: alerts.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final a = alerts[i];
                      final kindLabel = a.keywords != null
                          ? (propertyKindLabels[a.keywords!] ?? a.keywords!)
                          : 'Tous types';
                      return Card(
                        child: ListTile(
                          title: Text(
                            '${a.city}${a.district != null ? ' • ${a.district}' : ''}',
                          ),
                          subtitle: Text(
                            '$kindLabel • ${a.matchesCount} bien(s) actif(s) (appuyer pour voir)',
                          ),
                          onTap: () => _openMatchesSheet(context, ref, a),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                            onPressed: () =>
                                _confirmDeleteAlert(context, ref, a.id),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

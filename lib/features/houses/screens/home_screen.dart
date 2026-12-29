import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/gabon_locations.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/house_provider.dart';
import '../widgets/house_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      final current = ref.read(houseFilterProvider);
      if (current.query != value.trim()) {
        ref
            .read(houseFilterProvider.notifier)
            .update(current.copyWith(query: value.trim()));
      }
    });
  }

  Future<void> _toggleFavorite(int houseId) async {
    final user = ref.read(authProvider).value;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connecte-toi pour utiliser les favoris.')),
      );
      return;
    }
    try {
      await ref.read(apiClientProvider).dio.post('/houses/$houseId/favorite');
      ref.invalidate(housesProvider);
      ref.invalidate(favoritesProvider);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de modifier les favoris.')),
      );
    }
  }

  void _openFilterSheet() {
    final current = ref.read(houseFilterProvider);
    String? province = current.province;
    String? city = current.city;
    String? type = current.type;
    String? kind = current.propertyKind;
    bool? isFurnished = current.isFurnished;
    final minCtrl = TextEditingController(
      text: current.priceMin?.round().toString() ?? '',
    );
    final maxCtrl = TextEditingController(
      text: current.priceMax?.round().toString() ?? '',
    );
    final bedCtrl = TextEditingController(
      text: current.bedrooms?.toString() ?? '',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final cities = province != null
              ? (gabonProvincesAndCities[province] ?? const <String>[])
              : const <String>[];

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              24 + MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Filtres actifs',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          ref.read(houseFilterProvider.notifier).reset();
                          _searchCtrl.clear();
                          Navigator.pop(ctx);
                        },
                        child: const Text('Effacer les filtres'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: province,
                    decoration: const InputDecoration(labelText: 'Province'),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Toutes les provinces'),
                      ),
                      ...gabonProvincesAndCities.keys.map(
                        (p) => DropdownMenuItem<String?>(
                          value: p,
                          child: Text(p),
                        ),
                      ),
                    ],
                    onChanged: (v) => setModal(() {
                      province = v;
                      city = null;
                    }),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: city,
                    decoration: const InputDecoration(labelText: 'Ville'),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Toutes les villes'),
                      ),
                      ...cities.map(
                        (c) => DropdownMenuItem<String?>(
                          value: c,
                          child: Text(c),
                        ),
                      ),
                    ],
                    onChanged: (v) => setModal(() => city = v),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: type,
                          decoration: const InputDecoration(labelText: 'Statut'),
                          items: const [
                            DropdownMenuItem<String?>(
                              value: null,
                              child: Text('Tous'),
                            ),
                            DropdownMenuItem<String?>(
                              value: 'rent',
                              child: Text('À louer'),
                            ),
                            DropdownMenuItem<String?>(
                              value: 'sale',
                              child: Text('À vendre'),
                            ),
                          ],
                          onChanged: (v) => setModal(() => type = v),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: kind,
                          decoration: const InputDecoration(
                            labelText: 'Type de bien',
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('Tous'),
                            ),
                            ...propertyKindLabels.entries.map(
                              (e) => DropdownMenuItem<String?>(
                                value: e.key,
                                child: Text(e.value),
                              ),
                            ),
                          ],
                          onChanged: (v) => setModal(() => kind = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: minCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Prix min (FCFA)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: maxCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Prix max (FCFA)',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: bedCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Nombre de chambres',
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    title: const Text('Meublé uniquement'),
                    value: isFurnished ?? false,
                    onChanged: (v) =>
                        setModal(() => isFurnished = v ? true : null),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () {
                      ref.read(houseFilterProvider.notifier).update(
                            current.copyWith(
                              province: province,
                              clearProvince: province == null,
                              city: city,
                              clearCity: city == null,
                              type: type,
                              clearType: type == null,
                              propertyKind: kind,
                              clearKind: kind == null,
                              isFurnished: isFurnished,
                              clearFurnished: isFurnished == null,
                              priceMin: double.tryParse(minCtrl.text.trim()),
                              clearPriceMin: minCtrl.text.trim().isEmpty,
                              priceMax: double.tryParse(maxCtrl.text.trim()),
                              clearPriceMax: maxCtrl.text.trim().isEmpty,
                              bedrooms: int.tryParse(bedCtrl.text.trim()),
                              clearBedrooms: bedCtrl.text.trim().isEmpty,
                            ),
                          );
                      Navigator.pop(ctx);
                    },
                    child: const Text('Appliquer les filtres'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).value;
    final housesAsync = ref.watch(housesProvider);
    final filter = ref.watch(houseFilterProvider);
    final canExplore = user?.canExplore ?? false;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset('assets/logo.png', width: 28, height: 28),
            ),
            const SizedBox(width: 8),
            const Text(
              'Mendene Location',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              if (!canExplore) context.push('/payment-pass');
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: MendeneColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                canExplore ? 'Explorer' : 'Visiter (500F)',
                style: const TextStyle(
                  color: MendeneColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Nouvelle annonce',
            icon: const Icon(Icons.add_box_outlined),
            onPressed: () => context.push('/add-house'),
          ),
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Rechercher quartier, ville, prix (ex: 80000)...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded),
                              onPressed: () {
                                _searchDebounce?.cancel();
                                _searchCtrl.clear();
                                setState(() {});
                                ref.read(houseFilterProvider.notifier).update(
                                      filter.copyWith(query: ''),
                                    );
                              },
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    ),
                    onChanged: _onSearchChanged,
                    onSubmitted: (v) {
                      _searchDebounce?.cancel();
                      ref.read(houseFilterProvider.notifier).update(
                            filter.copyWith(query: v.trim()),
                          );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filledTonal(
                  onPressed: _openFilterSheet,
                  icon: const Icon(Icons.tune_rounded),
                  tooltip: 'Filtres',
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Tous'),
                  selected: filter.propertyKind == null,
                  onSelected: (_) => ref
                      .read(houseFilterProvider.notifier)
                      .update(filter.copyWith(clearKind: true)),
                ),
                const SizedBox(width: 8),
                ...propertyKindLabels.entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(e.key == 'building' ? 'Appartement' : e.value),
                      selected: filter.propertyKind == e.key,
                      onSelected: (_) =>
                          ref.read(houseFilterProvider.notifier).update(
                                filter.copyWith(propertyKind: e.key),
                              ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => ref.invalidate(housesProvider),
              child: housesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.wifi_off_rounded, size: 48),
                        const SizedBox(height: 12),
                        Text(
                          'Impossible de charger l\'annonce.\n$err',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () => ref.invalidate(housesProvider),
                          child: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  ),
                ),
                data: (houses) {
                  if (houses.isEmpty) {
                    return ListView(
                      children: const [
                        SizedBox(height: 80),
                        Center(child: Text('Aucune annonce trouvée.')),
                      ],
                    );
                  }
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      const paddingH = 12.0;
                      const spacing = 12.0;
                      final cardWidth =
                          (constraints.maxWidth - (paddingH * 2) - spacing) / 2;
                      final cardHeight = (cardWidth * 10 / 16) + 124;

                      return GridView.builder(
                        padding: const EdgeInsets.fromLTRB(
                          paddingH,
                          8,
                          paddingH,
                          84,
                        ),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: spacing,
                          mainAxisSpacing: spacing,
                          mainAxisExtent: cardHeight,
                        ),
                        itemCount: houses.length,
                        itemBuilder: (_, i) {
                          final h = houses[i];
                          return HouseCard(
                            house: h,
                            onTap: () => context.push('/house/${h.id}'),
                            onToggleFavorite: () => _toggleFavorite(h.id),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

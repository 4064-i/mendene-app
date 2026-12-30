import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/providers/auth_provider.dart';

final adminDashboardProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final res = await ref.read(apiClientProvider).dio.get('/admin/dashboard');
  return Map<String, dynamic>.from(res.data as Map);
});

final adminDetailedStatsProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, period) async {
  final res = await ref
      .read(apiClientProvider)
      .dio
      .get('/admin/detailed-stats?period=$period');
  return Map<String, dynamic>.from(res.data as Map);
});

final adminUsersProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final res = await ref.read(apiClientProvider).dio.get('/admin/users');
  final list = res.data is List ? res.data as List : const [];
  return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
});

final adminHousesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final res = await ref.read(apiClientProvider).dio.get('/admin/houses');
  final list = res.data is List ? res.data as List : const [];
  return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
});

final adminTransactionsQueryProvider = FutureProvider.family<
    List<Map<String, dynamic>>,
    ({String query, String status})>((ref, params) async {
  final queryParams = <String, dynamic>{'limit': 200};
  if (params.query.trim().isNotEmpty) {
    queryParams['q'] = params.query.trim();
  }
  if (params.status.isNotEmpty) {
    queryParams['status'] = params.status;
  }
  final res = await ref
      .read(apiClientProvider)
      .dio
      .get('/admin/transactions', queryParameters: queryParams);
  final list = res.data is List ? res.data as List : const [];
  return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
});

final adminUnlocksProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final res = await ref.read(apiClientProvider).dio.get('/admin/unlocks');
  final list = res.data is List ? res.data as List : const [];
  return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
});

final adminBannedPhonesProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final res = await ref.read(apiClientProvider).dio.get('/admin/banned-phones');
  final list = res.data is List ? res.data as List : const [];
  return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
});

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  String _period = 'month';

  String _fcfa(num value) =>
      '${NumberFormat('#,###', 'fr_FR').format(value.round())} FCFA';

  Future<void> _openCreateUserDialog() async {
    final firstCtrl = TextEditingController();
    final lastCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String role = 'seeker';
    final isMainAdmin = ref.read(authProvider).value?.isAdmin == true;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text('Créer un utilisateur / sous-admin'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: firstCtrl,
                  decoration: const InputDecoration(labelText: 'Prénom'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: lastCtrl,
                  decoration: const InputDecoration(labelText: 'Nom'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Numéro de Téléphone'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Mot de passe'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  decoration: const InputDecoration(labelText: 'Rôle'),
                  items: [
                    const DropdownMenuItem(
                      value: 'seeker',
                      child: Text('Locataire / Chercheur'),
                    ),
                    const DropdownMenuItem(
                      value: 'owner',
                      child: Text('Propriétaire'),
                    ),
                    if (isMainAdmin) ...[
                      const DropdownMenuItem(
                        value: 'sub_admin',
                        child: Text('Sous-admin'),
                      ),
                      const DropdownMenuItem(
                        value: 'associer',
                        child: Text('Associer (Partenaire)'),
                      ),
                      const DropdownMenuItem(
                        value: 'admin',
                        child: Text('Admin principal'),
                      ),
                    ],
                  ],
                  onChanged: (v) => setModal(() => role = v ?? 'seeker'),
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
                try {
                  await ref.read(apiClientProvider).dio.post('/admin/users', data: {
                    'first_name': firstCtrl.text.trim(),
                    'last_name': lastCtrl.text.trim(),
                    'phone': phoneCtrl.text.trim(),
                    'password': passCtrl.text,
                    'role': role,
                  });
                  ref.invalidate(adminUsersProvider);
                  ref.invalidate(adminDashboardProvider);
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Erreur : $e')),
                    );
                  }
                }
              },
              child: const Text('Créer l\'utilisateur'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openBanPhoneDialog() async {
    final phoneCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bannir un numéro de téléphone'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Un numéro banni ne peut plus se connecter ou créer un compte, même si son compte est supprimé.',
              style: TextStyle(fontSize: 12.5, color: MendeneColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Numéro de Téléphone'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(labelText: 'Motif (optionnel)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: MendeneColors.danger),
            onPressed: () async {
              await ref.read(apiClientProvider).dio.post('/admin/banned-phones', data: {
                'phone': phoneCtrl.text.trim(),
                if (reasonCtrl.text.trim().isNotEmpty)
                  'reason': reasonCtrl.text.trim(),
              });
              ref.invalidate(adminBannedPhonesProvider);
              ref.invalidate(adminUsersProvider);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Bannir ce numéro'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(authProvider).value;
    final isMainAdmin = currentUser?.isAdmin == true;
    final dashAsync = ref.watch(adminDashboardProvider);
    final statsAsync = ref.watch(adminDetailedStatsProvider(_period));
    final unlocksAsync = ref.watch(adminUnlocksProvider);
    final bannedAsync = ref.watch(adminBannedPhonesProvider);

    return DefaultTabController(
      length: 7,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tableau de bord — Administration'),
          actions: [
            if (isMainAdmin)
              IconButton(
                tooltip: 'Créer un utilisateur / sous-admin',
                icon: const Icon(Icons.person_add_outlined),
                onPressed: _openCreateUserDialog,
              ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Tableau de bord'),
              Tab(text: 'Stats Avancées'),
              Tab(text: 'Utilisateurs'),
              Tab(text: 'Annonces'),
              Tab(text: 'Transactions'),
              Tab(text: 'Déblocages'),
              Tab(text: 'Numéros bannis'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            dashAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Impossible de charger le panneau admin.\n$e'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => ref.invalidate(adminDashboardProvider),
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
              data: (data) {
                final stats = Map<String, dynamic>.from(
                  (data['stats'] as Map?) ?? {},
                );
                final visitors = Map<String, dynamic>.from(
                  (data['visitors'] as Map?) ?? {},
                );
                final history = (data['history'] as List?) ?? const [];

                return RefreshIndicator(
                  onRefresh: () async => ref.invalidate(adminDashboardProvider),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _KpiCard(
                            label: 'Utilisateurs',
                            value: '${stats['total_users'] ?? 0}',
                          ),
                          _KpiCard(
                            label: 'Maisons',
                            value: '${stats['total_houses'] ?? 0}',
                          ),
                          _KpiCard(
                            label: 'Actives',
                            value: '${stats['active_houses'] ?? 0}',
                          ),
                          _KpiCard(
                            label: 'Inscrits (mois)',
                            value: '${stats['users_this_month'] ?? 0}',
                          ),
                          _KpiCard(
                            label: 'Locations OK',
                            value: '${stats['successful_transactions'] ?? 0}',
                          ),
                          _KpiCard(
                            label: 'Revenus (FCFA)',
                            value: _fcfa((stats['total_revenue'] as num?) ?? 0),
                          ),
                          _KpiCard(
                            label: 'Revenus globaux',
                            value: _fcfa((stats['global_revenue'] as num?) ?? 0),
                          ),
                          _KpiCard(
                            label: 'Déblocages',
                            value: '${stats['total_unlocks'] ?? 0}',
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Fréquentation',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _KpiCard(
                            label: 'Aujourd\'hui',
                            value: '${visitors['today'] ?? 0}',
                          ),
                          _KpiCard(
                            label: 'Cette semaine',
                            value: '${visitors['week'] ?? 0}',
                          ),
                          _KpiCard(
                            label: 'Ce mois',
                            value: '${visitors['month'] ?? 0}',
                          ),
                        ],
                      ),
                      if (history.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        const Text(
                          'Mois / Année',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...history.whereType<Map>().map(
                              (m) => Card(
                                child: ListTile(
                                  title: Text('${m['month']}/${m['year']}'),
                                  subtitle: Text(
                                    'Inscrits: ${m['users'] ?? 0} • Transactions: ${m['transactions'] ?? 0}',
                                  ),
                                  trailing: Text(
                                    _fcfa(
                                      num.tryParse(
                                            m['revenue']?.toString() ?? '0',
                                          ) ??
                                          0,
                                    ),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: MendeneColors.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                      ],
                    ],
                  ),
                );
              },
            ),
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: DropdownButtonFormField<String>(
                    initialValue: _period,
                    decoration: const InputDecoration(labelText: 'Période'),
                    items: const [
                      DropdownMenuItem(value: 'today', child: Text('Aujourd\'hui')),
                      DropdownMenuItem(value: 'yesterday', child: Text('Hier')),
                      DropdownMenuItem(value: 'week', child: Text('Cette semaine')),
                      DropdownMenuItem(
                        value: 'last_week',
                        child: Text('Semaine dernière'),
                      ),
                      DropdownMenuItem(value: 'month', child: Text('Ce mois')),
                      DropdownMenuItem(
                        value: 'last_month',
                        child: Text('Mois dernier'),
                      ),
                    ],
                    onChanged: (v) => setState(() => _period = v ?? 'month'),
                  ),
                ),
                Expanded(
                  child: statsAsync.when(
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(child: Text('Erreur : $e')),
                    data: (data) {
                      final dailySignups =
                          (data['daily_signups'] as List?) ?? const [];
                      final dailyVisits =
                          (data['daily_visits'] as List?) ?? const [];
                      return ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          const Text(
                            'Historique quotidien des inscriptions',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          if (dailySignups.isEmpty)
                            const Text('Aucune donnée disponible.')
                          else
                            ...dailySignups.whereType<Map>().map(
                                  (d) => ListTile(
                                    dense: true,
                                    title: Text(d['date']?.toString() ?? ''),
                                    trailing: Text(
                                      '${d['count']} inscrit(s)',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                          const Divider(height: 24),
                          const Text(
                            'Visites quotidiennes',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          if (dailyVisits.isEmpty)
                            const Text('Aucune donnée disponible.')
                          else
                            ...dailyVisits.whereType<Map>().map(
                                  (d) => ListTile(
                                    dense: true,
                                    title: Text(d['date']?.toString() ?? ''),
                                    trailing: Text(
                                      '${d['count']} visite(s)',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
            _AdminUsersTab(isMainAdmin: isMainAdmin),
            const AdminHousesTab(canManage: true),
            const _AdminTransactionsTab(),
            unlocksAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Erreur : $e')),
              data: (unlocks) => ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: unlocks.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final u = unlocks[i];
                  final userMap = u['user'] as Map?;
                  final houseMap = u['house'] as Map?;
                  return ListTile(
                    title: Text(
                      houseMap?['title']?.toString() ?? 'Bien #${u['house_id']}',
                    ),
                    subtitle: Text(
                      userMap != null
                          ? '${userMap['first_name']} ${userMap['last_name']} (${userMap['phone']})'
                          : 'Utilisateur #${u['user_id']}',
                    ),
                  );
                },
              ),
            ),
            Scaffold(
              floatingActionButton: isMainAdmin
                  ? FloatingActionButton.extended(
                      backgroundColor: MendeneColors.danger,
                      foregroundColor: Colors.white,
                      onPressed: _openBanPhoneDialog,
                      icon: const Icon(Icons.block),
                      label: const Text('Bannir ce numéro'),
                    )
                  : null,
              body: bannedAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Erreur : $e')),
                data: (items) {
                  if (items.isEmpty) {
                    return const Center(
                      child: Text('Aucun numéro banni pour le moment.'),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final b = items[i];
                      return ListTile(
                        title: Text(b['phone']?.toString() ?? ''),
                        subtitle: Text(b['reason']?.toString() ?? 'Sans motif'),
                        trailing: isMainAdmin
                            ? IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.green,
                                ),
                                onPressed: () async {
                                  await ref
                                      .read(apiClientProvider)
                                      .dio
                                      .delete('/admin/banned-phones/${b['id']}');
                                  ref.invalidate(adminBannedPhonesProvider);
                                },
                              )
                            : null,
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
}

class _AdminUsersTab extends ConsumerStatefulWidget {
  final bool isMainAdmin;

  const _AdminUsersTab({required this.isMainAdmin});

  @override
  ConsumerState<_AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends ConsumerState<_AdminUsersTab> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _roleFilter = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'owner':
        return 'Propriétaire';
      case 'admin':
        return 'Admin';
      case 'sub_admin':
        return 'Sous-admin';
      case 'associer':
        return 'Associé';
      default:
        return 'Chercheur / Locataire';
    }
  }

  bool _matchesUser(Map<String, dynamic> u) {
    final role = u['role']?.toString() ?? 'seeker';
    final banned = u['is_banned'] == true || u['is_banned'] == 1;

    if (_roleFilter == 'banned' && !banned) return false;
    if (_roleFilter.isNotEmpty && _roleFilter != 'banned' && role != _roleFilter) {
      return false;
    }

    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;

    final firstName = (u['first_name']?.toString() ?? '').toLowerCase();
    final lastName = (u['last_name']?.toString() ?? '').toLowerCase();
    final fullName = '$firstName $lastName'.trim();
    final phone = (u['phone']?.toString() ?? '').toLowerCase();
    final idStr = (u['id']?.toString() ?? '').toLowerCase();
    final roleLabel = _roleLabel(role).toLowerCase();

    final normalizedPhone = phone.replaceAll(RegExp(r'[\s\-\.\+]'), '');
    final normalizedQuery = q.replaceAll(RegExp(r'[\s\-\.\+]'), '');
    final altQueryPhone = normalizedQuery.startsWith('0') && normalizedQuery.length >= 2
        ? '241${normalizedQuery.substring(1)}'
        : normalizedQuery;

    return fullName.contains(q) ||
        firstName.contains(q) ||
        lastName.contains(q) ||
        phone.contains(q) ||
        (normalizedQuery.isNotEmpty &&
            (normalizedPhone.contains(normalizedQuery) ||
                normalizedPhone.contains(altQueryPhone))) ||
        role.toLowerCase().contains(q) ||
        roleLabel.contains(q) ||
        idStr == q;
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(adminUsersProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'Rechercher nom, prénom, téléphone, rôle...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              for (final item in const [
                ('', 'Tous'),
                ('seeker', 'Chercheurs'),
                ('owner', 'Propriétaires'),
                ('banned', 'Bannis'),
                ('sub_admin', 'Sous-admins'),
                ('associer', 'Associés'),
                ('admin', 'Admins'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(item.$2),
                    selected: _roleFilter == item.$1,
                    onSelected: (_) => setState(() => _roleFilter = item.$1),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: usersAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Erreur : $e')),
            data: (users) {
              final filtered = users.where(_matchesUser).toList();
              if (filtered.isEmpty) {
                return const Center(
                  child: Text('Aucun utilisateur trouvé pour cette recherche.'),
                );
              }
              return RefreshIndicator(
                onRefresh: () async => ref.invalidate(adminUsersProvider),
                child: ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final u = filtered[i];
                    final role = u['role']?.toString() ?? 'seeker';
                    final banned =
                        u['is_banned'] == true || u['is_banned'] == 1;
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: banned
                            ? MendeneColors.danger.withValues(alpha: 0.14)
                            : MendeneColors.primary.withValues(alpha: 0.12),
                        child: Icon(
                          banned ? Icons.block : Icons.person_outline_rounded,
                          color: banned
                              ? MendeneColors.danger
                              : MendeneColors.primary,
                        ),
                      ),
                      title: Text(
                        '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'.trim(),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${u['phone'] ?? ''} • ${_roleLabel(role)}${banned ? ' • BANNI' : ''}',
                      ),
                      trailing: widget.isMainAdmin
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(
                                    banned ? Icons.lock_open : Icons.block,
                                    color:
                                        banned ? Colors.green : Colors.orange,
                                  ),
                                  tooltip: banned
                                      ? 'Débannir'
                                      : 'Bannir cet utilisateur',
                                  onPressed: () async {
                                    await ref
                                        .read(apiClientProvider)
                                        .dio
                                        .post('/admin/users/${u['id']}/ban');
                                    ref.invalidate(adminUsersProvider);
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  tooltip: 'Supprimer',
                                  onPressed: () async {
                                    final ok = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text(
                                          'Supprimer cet utilisateur ?',
                                        ),
                                        content: Text(
                                          'Cette action supprimera définitivement ${u['first_name']} ${u['last_name']}.',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(ctx, false),
                                            child: const Text('Annuler'),
                                          ),
                                          FilledButton(
                                            style: FilledButton.styleFrom(
                                              backgroundColor:
                                                  MendeneColors.danger,
                                            ),
                                            onPressed: () =>
                                                Navigator.pop(ctx, true),
                                            child: const Text('Supprimer'),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (ok == true) {
                                      await ref
                                          .read(apiClientProvider)
                                          .dio
                                          .delete('/admin/users/${u['id']}');
                                      ref.invalidate(adminUsersProvider);
                                      ref.invalidate(adminDashboardProvider);
                                    }
                                  },
                                ),
                              ],
                            )
                          : null,
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class AdminHousesTab extends ConsumerStatefulWidget {
  final bool canManage;

  const AdminHousesTab({super.key, this.canManage = true});

  @override
  ConsumerState<AdminHousesTab> createState() => _AdminHousesTabState();
}

class _AdminHousesTabState extends ConsumerState<AdminHousesTab> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _statusFilter = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String? _resolveCoverUrl(Map<String, dynamic> h) {
    final imagesRaw = h['images'];
    if (imagesRaw is! List || imagesRaw.isEmpty) return null;

    final images = imagesRaw.whereType<Map>().toList();
    if (images.isEmpty) return null;

    final cover = images.where(
      (img) => img['is_cover'] == true || img['is_cover'] == 1,
    ).firstOrNull ?? images.first;

    final imagePath = cover['image_path']?.toString() ?? '';
    if (imagePath.isNotEmpty) {
      return AppConfig.resolveImageUrl(imagePath);
    }
    final fallbackUrl = cover['url']?.toString() ?? '';
    if (fallbackUrl.isNotEmpty) {
      return AppConfig.resolveImageUrl(fallbackUrl);
    }
    return null;
  }

  (String, Color) _statusBadge(String status) {
    switch (status) {
      case 'active':
        return ('Active', MendeneColors.success);
      case 'rented':
        return ('Loué', Colors.blue);
      case 'sold':
        return ('Vendu', Colors.orange);
      default:
        return ('Inactif', MendeneColors.danger);
    }
  }

  bool _matchesHouse(Map<String, dynamic> h) {
    final status = h['status']?.toString() ?? 'active';
    if (_statusFilter.isNotEmpty && status != _statusFilter) {
      return false;
    }

    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;

    final title = (h['title']?.toString() ?? '').toLowerCase();
    final city = (h['city']?.toString() ?? '').toLowerCase();
    final district = (h['district']?.toString() ?? '').toLowerCase();
    final province = (h['province']?.toString() ?? '').toLowerCase();
    final priceRaw = (h['price']?.toString() ?? '').toLowerCase();
    final priceDigits = priceRaw.replaceAll(RegExp(r'\D'), '');
    final kind = (h['property_kind']?.toString() ?? '').toLowerCase();
    final idStr = (h['id']?.toString() ?? '').toLowerCase();
    final statusLabel = _statusBadge(status).$1.toLowerCase();

    final owner = h['owner'] is Map ? h['owner'] as Map : null;
    final ownerName = owner != null
        ? '${owner['first_name'] ?? ''} ${owner['last_name'] ?? ''}'
            .trim()
            .toLowerCase()
        : '';
    final ownerPhone = (owner?['phone']?.toString() ?? '').toLowerCase();

    final qDigits = q.replaceAll(RegExp(r'[\s.,]+'), '');
    final altPhone = qDigits.startsWith('0') && qDigits.length >= 2
        ? '241${qDigits.substring(1)}'
        : qDigits;

    return title.contains(q) ||
        city.contains(q) ||
        district.contains(q) ||
        province.contains(q) ||
        kind.contains(q) ||
        status.toLowerCase().contains(q) ||
        statusLabel.contains(q) ||
        ownerName.contains(q) ||
        ownerPhone.contains(q) ||
        (altPhone.isNotEmpty &&
            ownerPhone.replaceAll(RegExp(r'\D'), '').contains(altPhone)) ||
        idStr == q ||
        priceRaw.contains(q) ||
        (qDigits.isNotEmpty && priceDigits.contains(qDigits));
  }

  String _formatPrice(dynamic rawPrice) {
    final val = double.tryParse(rawPrice?.toString() ?? '0') ?? 0;
    return '${NumberFormat('#,###', 'fr_FR').format(val.round())} FCFA';
  }

  @override
  Widget build(BuildContext context) {
    final housesAsync = ref.watch(adminHousesProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'Rechercher titre, ville, quartier, prix, propriétaire...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              for (final item in const [
                ('', 'Toutes'),
                ('active', 'Actives'),
                ('rented', 'Louées'),
                ('sold', 'Vendues'),
                ('inactive', 'Inactives'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(item.$2),
                    selected: _statusFilter == item.$1,
                    onSelected: (_) => setState(() => _statusFilter = item.$1),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: housesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Erreur : $e')),
            data: (houses) {
              final filtered = houses.where(_matchesHouse).toList();
              if (filtered.isEmpty) {
                return const Center(
                  child: Text('Aucune annonce trouvée pour cette recherche.'),
                );
              }
              return RefreshIndicator(
                onRefresh: () async => ref.invalidate(adminHousesProvider),
                child: ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final h = filtered[i];
                    final coverUrl = _resolveCoverUrl(h);
                    final status = h['status']?.toString() ?? 'active';
                    final (badgeLabel, badgeColor) = _statusBadge(status);
                    final owner = h['owner'] is Map ? h['owner'] as Map : null;
                    final ownerName = owner != null
                        ? '${owner['first_name'] ?? ''} ${owner['last_name'] ?? ''}'
                            .trim()
                        : '';
                    final district = h['district']?.toString() ?? '';
                    final city = h['city']?.toString() ?? '';
                    final location = [district, city]
                        .where((e) => e.trim().isNotEmpty)
                        .join(', ');

                    return Card(
                      margin: EdgeInsets.zero,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => context.push('/house/${h['id']}'),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: SizedBox(
                                  width: 68,
                                  height: 68,
                                  child: coverUrl != null
                                      ? Image.network(
                                          coverUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) =>
                                              _HouseCoverPlaceholder(),
                                        )
                                      : const _HouseCoverPlaceholder(),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      h['title']?.toString() ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${location.isNotEmpty ? '$location • ' : ''}${_formatPrice(h['price'])}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: MendeneColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: badgeColor.withValues(
                                              alpha: 0.14,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          child: Text(
                                            badgeLabel,
                                            style: TextStyle(
                                              color: badgeColor,
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        if (ownerName.isNotEmpty) ...[
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              ownerName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color:
                                                    MendeneColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              if (widget.canManage)
                                PopupMenuButton<String>(
                                  onSelected: (action) async {
                                    final dio =
                                        ref.read(apiClientProvider).dio;
                                    if (action == 'delete') {
                                      await dio.delete(
                                        '/admin/houses/${h['id']}',
                                      );
                                    } else {
                                      await dio.post(
                                        '/admin/houses/${h['id']}/status',
                                        data: {'status': action},
                                      );
                                    }
                                    ref.invalidate(adminHousesProvider);
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'active',
                                      child: Text('Activer'),
                                    ),
                                    PopupMenuItem(
                                      value: 'rented',
                                      child: Text('Loué'),
                                    ),
                                    PopupMenuItem(
                                      value: 'sold',
                                      child: Text('Vendu'),
                                    ),
                                    PopupMenuItem(
                                      value: 'inactive',
                                      child: Text('Inactif (Masqué)'),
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
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _HouseCoverPlaceholder extends StatelessWidget {
  const _HouseCoverPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: MendeneColors.lilac.withValues(alpha: 0.25),
      child: const Center(
        child: Icon(
          Icons.home_work_outlined,
          color: MendeneColors.primary,
          size: 26,
        ),
      ),
    );
  }
}

class _AdminTransactionsTab extends ConsumerStatefulWidget {
  const _AdminTransactionsTab();

  @override
  ConsumerState<_AdminTransactionsTab> createState() =>
      _AdminTransactionsTabState();
}

class _AdminTransactionsTabState extends ConsumerState<_AdminTransactionsTab> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  String _query = '';
  String _statusFilter = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _query = val.trim());
    });
  }

  Future<void> _updateTransaction({
    required int id,
    required bool confirm,
    required String reference,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          confirm ? 'Confirmer ce paiement ?' : 'Infirmer ce paiement ?',
        ),
        content: Text(
          confirm
              ? 'La transaction $reference sera marquée validée et le Pass 24h de l\'utilisateur sera activé.'
              : 'La transaction $reference sera marquée échouée (et le Pass retiré s\'il n\'y a pas d\'autre paiement valide).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor:
                  confirm ? MendeneColors.success : MendeneColors.danger,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirm ? 'Confirmer' : 'Infirmer'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      final endpoint = confirm
          ? '/admin/transactions/$id/confirm'
          : '/admin/transactions/$id/reject';
      final res = await ref.read(apiClientProvider).dio.post(endpoint);
      ref.invalidate(
        adminTransactionsQueryProvider((query: _query, status: _statusFilter)),
      );
      ref.invalidate(adminDashboardProvider);
      if (!mounted) return;
      final msg = (res.data is Map ? res.data['message']?.toString() : null) ??
          (confirm ? 'Paiement confirmé.' : 'Paiement infirmé.');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: confirm ? MendeneColors.success : MendeneColors.danger,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Action impossible : $e'),
          backgroundColor: MendeneColors.danger,
        ),
      );
    }
  }

  (String, Color) _statusBadge(String status) {
    switch (status) {
      case 'success':
        return ('Confirmé', MendeneColors.success);
      case 'failed':
        return ('Infirmé / Échoué', MendeneColors.danger);
      default:
        return ('En attente', MendeneColors.warning);
    }
  }

  @override
  Widget build(BuildContext context) {
    final params = (query: _query, status: _statusFilter);
    final txAsync = ref.watch(adminTransactionsQueryProvider(params));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'Rechercher référence, téléphone, nom, montant...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _debounce?.cancel();
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
            ),
            onChanged: _onSearchChanged,
            onSubmitted: (v) {
              _debounce?.cancel();
              setState(() => _query = v.trim());
            },
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              for (final item in const [
                ('', 'Tous'),
                ('pending', 'En attente'),
                ('success', 'Confirmés'),
                ('failed', 'Échoués'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(item.$2),
                    selected: _statusFilter == item.$1,
                    onSelected: (_) => setState(() => _statusFilter = item.$1),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: txAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Erreur : $e')),
            data: (txs) {
              if (txs.isEmpty) {
                return const Center(
                  child: Text('Aucun paiement trouvé pour cette recherche.'),
                );
              }
              return RefreshIndicator(
                onRefresh: () async =>
                    ref.invalidate(adminTransactionsQueryProvider(params)),
                child: ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: txs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final t = txs[i];
                    final id = (t['id'] as num?)?.toInt() ?? 0;
                    final refCode = t['reference']?.toString() ?? '-';
                    final status = t['status']?.toString() ?? 'pending';
                    final (badgeLabel, badgeColor) = _statusBadge(status);
                    final userMap = t['user'] as Map?;
                    final userName = userMap != null
                        ? '${userMap['first_name'] ?? ''} ${userMap['last_name'] ?? ''}'
                            .trim()
                        : 'Utilisateur #${t['user_id'] ?? ''}';
                    final userPhone = userMap?['phone']?.toString() ?? '';
                    final payPhone = t['phone']?.toString() ?? '';
                    final dt = t['created_at'] != null
                        ? DateTime.tryParse(t['created_at'].toString())
                            ?.toLocal()
                        : null;
                    final dateLabel = dt != null
                        ? DateFormat('dd/MM/yyyy HH:mm').format(dt)
                        : '';

                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '$refCode • ${t['amount']} FCFA',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: badgeColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    badgeLabel,
                                    style: TextStyle(
                                      color: badgeColor,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '$userName${userPhone.isNotEmpty ? ' ($userPhone)' : ''}',
                              style: const TextStyle(fontSize: 13.5),
                            ),
                            Text(
                              'N° paiement : ${payPhone.isNotEmpty ? payPhone : '-'}'
                              '${dateLabel.isNotEmpty ? ' • $dateLabel' : ''}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: MendeneColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: MendeneColors.success,
                                      side: const BorderSide(
                                        color: MendeneColors.success,
                                      ),
                                    ),
                                    onPressed: status == 'success'
                                        ? null
                                        : () => _updateTransaction(
                                              id: id,
                                              confirm: true,
                                              reference: refCode,
                                            ),
                                    icon: const Icon(
                                      Icons.check_circle_outline,
                                      size: 18,
                                    ),
                                    label: const Text('Confirmer'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: MendeneColors.danger,
                                      side: const BorderSide(
                                        color: MendeneColors.danger,
                                      ),
                                    ),
                                    onPressed: status == 'failed'
                                        ? null
                                        : () => _updateTransaction(
                                              id: id,
                                              confirm: false,
                                              reference: refCode,
                                            ),
                                    icon: const Icon(
                                      Icons.cancel_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('Infirmer'),
                                  ),
                                ),
                              ],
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
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label;
  final String value;

  const _KpiCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 170,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MendeneColors.lilac.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: MendeneColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: MendeneColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

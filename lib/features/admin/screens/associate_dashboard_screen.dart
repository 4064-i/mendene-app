import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/theme/app_colors.dart';
import 'admin_dashboard_screen.dart';

final associateDashboardProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  final res = await ref.read(apiClientProvider).dio.get('/associate/dashboard');
  return Map<String, dynamic>.from(res.data as Map);
});

class AssociateDashboardScreen extends ConsumerWidget {
  const AssociateDashboardScreen({super.key});

  Future<void> _openCreateUserDialog(BuildContext context, WidgetRef ref) async {
    final firstCtrl = TextEditingController();
    final lastCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String role = 'seeker';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text('Propriétaire ou Locataire uniquement'),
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
                  items: const [
                    DropdownMenuItem(
                      value: 'seeker',
                      child: Text('Locataire / Chercheur'),
                    ),
                    DropdownMenuItem(
                      value: 'owner',
                      child: Text('Propriétaire'),
                    ),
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
                await ref.read(apiClientProvider).dio.post('/admin/users', data: {
                  'first_name': firstCtrl.text.trim(),
                  'last_name': lastCtrl.text.trim(),
                  'phone': phoneCtrl.text.trim(),
                  'password': passCtrl.text,
                  'role': role,
                });
                ref.invalidate(associateDashboardProvider);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Créer l\'utilisateur'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashAsync = ref.watch(associateDashboardProvider);
    final housesAsync = ref.watch(adminHousesProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Espace Associé'),
          actions: [
            IconButton(
              tooltip: 'Créer un utilisateur',
              icon: const Icon(Icons.person_add_outlined),
              onPressed: () => _openCreateUserDialog(context, ref),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Tableau de bord'),
              Tab(text: 'Annonces'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            dashAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Erreur : $e')),
              data: (data) {
                final stats =
                    Map<String, dynamic>.from((data['stats'] as Map?) ?? {});
                final visits =
                    Map<String, dynamic>.from((data['visits'] as Map?) ?? {});
                return RefreshIndicator(
                  onRefresh: () async =>
                      ref.invalidate(associateDashboardProvider),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _StatBox('Utilisateurs', '${stats['total_users'] ?? 0}'),
                          _StatBox(
                            'Propriétaires',
                            '${stats['total_owners'] ?? 0}',
                          ),
                          _StatBox('Chercheurs', '${stats['total_seekers'] ?? 0}'),
                          _StatBox(
                            'Annonces actives',
                            '${stats['active_houses'] ?? 0}',
                          ),
                          _StatBox(
                            'Visites aujourd\'hui',
                            '${visits['today'] ?? 0}',
                          ),
                          _StatBox('Visites hier', '${visits['yesterday'] ?? 0}'),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            housesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Erreur : $e')),
              data: (houses) => ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: houses.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final h = houses[i];
                  return ListTile(
                    title: Text(h['title']?.toString() ?? ''),
                    subtitle: Text('${h['city']} • ${h['status']}'),
                    onTap: () => context.push('/house/${h['id']}'),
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

class _StatBox extends StatelessWidget {
  final String title;
  final String value;

  const _StatBox(this.title, this.value);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 165,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MendeneColors.lilac.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: MendeneColors.textSecondary)),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: MendeneColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

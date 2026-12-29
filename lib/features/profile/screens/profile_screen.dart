import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/gabon_locations.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/providers/auth_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _paymentAlertPref = true;

  (String, Color) _roleDisplay(String role) {
    switch (role) {
      case 'owner':
        return ('Propriétaire / Bailleur', MendeneColors.lilac);
      case 'admin':
        return ('Administrateur', MendeneColors.accent);
      case 'sub_admin':
        return (
          'Sous-administrateur',
          MendeneColors.accent.withValues(alpha: 0.7),
        );
      case 'associer':
        return ('Associé', Colors.teal);
      default:
        return (
          'Locataire / Chercheur',
          MendeneColors.lilac.withValues(alpha: 0.6),
        );
    }
  }

  Future<void> _confirmUpgradeToOwner() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Devenir Propriétaire'),
        content: const Text(
          'Souhaitez-vous vraiment devenir propriétaire pour commencer à publier vos maisons ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Oui, je le veux'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    try {
      await ref.read(authProvider.notifier).upgradeToOwner();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Félicitations, vous êtes désormais propriétaire !'),
          backgroundColor: MendeneColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e')),
      );
    }
  }

  Future<void> _showSessionsDialog() async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Appareils connectés'),
        content: FutureBuilder<List<Map<String, dynamic>>>(
          future: ref.read(apiClientProvider).dio.get('/sessions').then((res) {
            final data = res.data;
            final list = data is Map && data['sessions'] is List
                ? data['sessions'] as List
                : const [];
            return list
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }),
          builder: (ctx, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 80,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final sessions = snap.data ?? const [];
            if (sessions.isEmpty) {
              return const Text('Aucune session trouvée.');
            }
            return SizedBox(
              width: 360,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: sessions.length,
                itemBuilder: (_, i) {
                  final s = sessions[i];
                  return ListTile(
                    leading: const Icon(Icons.devices_rounded),
                    title: Text(s['name']?.toString() ?? 'Appareil inconnu'),
                    subtitle: Text(
                      'Dernière activité: ${s['last_used_at'] ?? 'Récemment'}',
                    ),
                  );
                },
              ),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).value;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mon Profil')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.person_outline_rounded,
                  size: 64,
                  color: MendeneColors.primary,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Connectez-vous pour accéder à toutes les fonctionnalités.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () => context.go('/login'),
                  child: const Text('Se connecter'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final (roleLabel, roleColor) = _roleDisplay(user.role);
    final expiresLabel = user.passExpiresAt != null
        ? DateFormat('dd/MM/yyyy HH:mm').format(user.passExpiresAt!.toLocal())
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mon Profil'),
        actions: [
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
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: MendeneColors.primary.withValues(alpha: 0.14),
                    child: Text(
                      user.firstName.isNotEmpty
                          ? user.firstName[0].toUpperCase()
                          : 'M',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: MendeneColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.fullName,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user.phone,
                          style: const TextStyle(
                            color: MendeneColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: roleColor.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            roleLabel,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: MendeneColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        user.canExplore
                            ? Icons.verified_rounded
                            : Icons.lock_outline_rounded,
                        color: user.canExplore
                            ? MendeneColors.success
                            : MendeneColors.warning,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          user.hasActivePass
                              ? 'Pass Visiteur 24h actif'
                              : (user.isPrivileged
                                  ? 'Accès administrateur / partenaire actif'
                                  : 'Pas de pass'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    user.hasActivePass
                        ? 'Votre pass visiteur est actif. Vous pouvez visiter tous les biens.${expiresLabel != null ? '\nExpire le $expiresLabel' : ''}'
                        : 'Activez le Pass 500 FCFA pour accéder aux contacts et galeries pendant 24h.',
                    style: const TextStyle(
                      fontSize: 13,
                      color: MendeneColors.textSecondary,
                    ),
                  ),
                  if (!user.canExplore) ...[
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => context.push('/payment-pass'),
                      icon: const Icon(Icons.workspace_premium_rounded),
                      label: const Text('Obtenir le pass 500 FCFA — 24h'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (user.isAdmin || user.isSubAdmin)
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.admin_panel_settings_rounded,
                  color: MendeneColors.primary,
                ),
                title: const Text('Ouvrir l\'administration'),
                subtitle: const Text('Tableau de bord, utilisateurs, annonces'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/admin'),
              ),
            ),
          if (user.isAssociate)
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.analytics_rounded,
                  color: Colors.teal,
                ),
                title: const Text('Ouvrir mon espace Associé'),
                subtitle: const Text('Statistiques de visites et annonces'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/associate'),
              ),
            ),
          if (user.role == 'seeker')
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.home_work_outlined,
                  color: MendeneColors.primary,
                ),
                title: const Text('Devenir Propriétaire'),
                subtitle: const Text('Publiez vos annonces gratuitement'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: _confirmUpgradeToOwner,
              ),
            ),
          if (user.isOwner || user.isAdmin || user.isSubAdmin) ...[
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.list_alt_rounded,
                  color: MendeneColors.primary,
                ),
                title: const Text('Gérer mes biens (Modifier / Supprimer)'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/my-houses'),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.add_home_work_outlined,
                  color: MendeneColors.primary,
                ),
                title: const Text('Publier une annonce'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/add-house'),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.security_rounded),
                  title: const Text('Sécurité du compte'),
                  subtitle: const Text('Gérer mot de passe et sessions actives'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _showSessionsDialog,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.payments_outlined),
                  title: const Text('Préférences'),
                  subtitle: const Text('Recevoir des alertes pour les paiements'),
                  value: _paymentAlertPref,
                  onChanged: (v) => setState(() => _paymentAlertPref = v),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.language_rounded),
                  title: Text('Langue'),
                  trailing: Text('🇫🇷 Français'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.support_agent_rounded,
                    color: Color(0xFF25D366),
                  ),
                  title: const Text('Contacter l\'équipe Mendene'),
                  subtitle: const Text(
                    'Support & Assistance • WhatsApp $supportPhoneDisplay',
                  ),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => openSupportWhatsApp(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: MendeneColors.danger,
              side: const BorderSide(color: MendeneColors.danger),
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: () async {
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) context.go('/login');
            },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Se déconnecter'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/gabon_locations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/network/api_providers.dart';
import '../../auth/providers/auth_provider.dart';
import '../../houses/providers/house_provider.dart';

class PassPaymentScreen extends ConsumerStatefulWidget {
  const PassPaymentScreen({super.key});

  @override
  ConsumerState<PassPaymentScreen> createState() => _PassPaymentScreenState();
}

class _PassPaymentScreenState extends ConsumerState<PassPaymentScreen> {
  final _phoneController = TextEditingController();
  String _selectedOperator = 'airtel'; // 'airtel' ou 'moov'

  bool _isInitiating = false;
  bool _isPolling = false;
  String? _pendingRef;
  Timer? _pollingTimer;
  int _pollCount = 0;

  Map<String, dynamic>? _stats;
  bool _loadingStats = true;

  @override
  void initState() {
    super.initState();
    _fetchPublicStats();
    _prefillUserPhone();
  }

  void _prefillUserPhone() {
    final user = ref.read(authProvider).value;
    if (user != null && user.phone.isNotEmpty) {
      String p = user.phone.replaceAll(RegExp(r'^\+241'), '0');
      if (p.isNotEmpty) {
        _phoneController.text = p;
        if (p.startsWith('06') || p.startsWith('062') || p.startsWith('065') || p.startsWith('066')) {
          _selectedOperator = 'moov';
        } else if (p.startsWith('07') || p.startsWith('074') || p.startsWith('077')) {
          _selectedOperator = 'airtel';
        }
      }
    }
  }

  Future<void> _fetchPublicStats() async {
    try {
      final res = await ref.read(apiClientProvider).dio.get('/public/stats');
      if (mounted) {
        setState(() {
          _stats = res.data is Map ? Map<String, dynamic>.from(res.data) : null;
          _loadingStats = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadingStats = false);
      }
    }
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _phoneController.dispose();
    super.dispose();
  }

  void _handlePublishButton() {
    final user = ref.read(authProvider).value;

    if (user == null) {
      context.push('/login');
      return;
    }

    final isOwnerOrAdmin = user.role == 'owner' || user.role == 'admin' || user.role == 'sub_admin';

    if (isOwnerOrAdmin) {
      context.push('/my-houses');
      return;
    }

    // Utilisateur locataire / chercheur : lui proposer d'activer son espace propriétaire
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: MendeneColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.add_home_work_rounded, color: MendeneColors.primary),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Espace Propriétaire',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Vous avez un bien à louer ou à vendre au Gabon ?',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            const SizedBox(height: 10),
            Text(
              'La publication d\'annonces est 100% GRATUITE pour les propriétaires et bailleurs. Vous n\'avez pas besoin de payer de pass pour publier et gérer vos annonces.',
              style: TextStyle(color: Colors.grey.shade700, height: 1.4),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amber.shade300),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded, color: Colors.amber.shade900, size: 20),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Le pass de 500 FCFA ne concerne que la visite des annonces des autres.',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Plus tard'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: MendeneColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ref.read(authProvider.notifier).upgradeToOwner();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Félicitations ! Votre compte propriétaire est activé.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  context.push('/my-houses');
                }
              } catch (_) {
                if (mounted) {
                  context.push('/add-house');
                }
              }
            },
            icon: const Icon(Icons.check_circle_rounded, size: 18),
            label: const Text('Activer & Publier'),
          ),
        ],
      ),
    );
  }

  Future<void> _initiatePayment() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez entrer votre numéro de téléphone.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isInitiating = true;
    });

    try {
      final dio = ref.read(apiClientProvider).dio;
      final res = await dio.post('/payments/init', data: {
        'phone': phone,
        'operator': _selectedOperator == 'moov' ? 'moov_money' : 'airtel_money',
      });

      final data = res.data is Map ? Map<String, dynamic>.from(res.data) : {};
      final reference = data['reference']?.toString();

      if (reference != null && reference.isNotEmpty) {
        setState(() {
          _pendingRef = reference;
          _isInitiating = false;
          _isPolling = true;
          _pollCount = 0;
        });

        _startPolling(reference);
      } else {
        throw Exception(data['message'] ?? 'Référence de transaction introuvable.');
      }
    } on DioException catch (e) {
      final msg = e.response?.data?['message']?.toString() ??
          e.response?.data?['error']?.toString() ??
          'Erreur lors de l\'initiation du paiement.';
      if (mounted) {
        setState(() => _isInitiating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isInitiating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _startPolling(String reference) {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      _pollCount++;
      if (_pollCount > 50) {
        // Stop après ~2.5 minutes
        timer.cancel();
        if (mounted) {
          setState(() => _isPolling = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Délai d\'attente dépassé. Si vous avez validé, cliquez sur "Vérifier".'),
              duration: Duration(seconds: 5),
            ),
          );
        }
        return;
      }

      await _checkStatus(reference, isAuto: true);
    });
  }

  Future<void> _checkStatus(String reference, {bool isAuto = false}) async {
    try {
      final dio = ref.read(apiClientProvider).dio;
      final res = await dio.get('/payments/status/$reference');
      final data = res.data is Map ? Map<String, dynamic>.from(res.data) : {};
      final status = data['status']?.toString().toLowerCase();

      if (status == 'success') {
        _pollingTimer?.cancel();
        if (mounted) {
          setState(() => _isPolling = false);
          ref.invalidate(authProvider);
          ref.invalidate(housesProvider);
          ref.invalidate(houseDetailProvider);

          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  SizedBox(height: 10),
                  Icon(Icons.check_circle_rounded, color: Colors.green, size: 68),
                  SizedBox(height: 16),
                  Text(
                    'Paiement validé avec succès !',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Votre Pass 24H est désormais actif. Vous avez accès à toutes les annonces et contacts de l\'application.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, height: 1.35),
                  ),
                  SizedBox(height: 10),
                ],
              ),
              actions: [
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: MendeneColors.primary,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    context.go('/');
                  },
                  child: const Text('Commencer mes visites'),
                ),
              ],
            ),
          );
        }
      } else if (status == 'failed') {
        _pollingTimer?.cancel();
        if (mounted) {
          setState(() => _isPolling = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Le paiement a échoué ou a été annulé.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } else {
        if (!isAuto && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Paiement toujours en attente de votre confirmation mobile.'),
            ),
          );
        }
      }
    } catch (_) {
      if (!isAuto && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible de vérifier le statut pour le moment.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).value;
    final isOwnerOrAdmin = user?.role == 'owner' || user?.role == 'admin' || user?.role == 'sub_admin';

    return Scaffold(
      backgroundColor: MendeneColors.scaffold,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        leadingWidth: 150,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12, top: 8, bottom: 8),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _handlePublishButton,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: MendeneColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: MendeneColors.primary.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isOwnerOrAdmin ? Icons.dashboard_rounded : Icons.add_circle_outline_rounded,
                      color: MendeneColors.primary,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        isOwnerOrAdmin ? 'Mes biens' : 'Publier',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: MendeneColors.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Retour à l\'accueil',
            icon: const Icon(Icons.home_outlined, color: MendeneColors.primary),
            onPressed: () => context.go('/'),
          ),
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout_rounded, color: Colors.grey),
            onPressed: () async {
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) context.go('/login');
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // CARTE PRINCIPALE — PRÉSENTATION DU PASS 500 FCFA
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [MendeneColors.primary, MendeneColors.accent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: MendeneColors.primary.withValues(alpha: 0.28),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.workspace_premium_rounded, color: Colors.amber, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'PASS VISITEUR 24 HEURES',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '500 FCFA',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Accès illimité à toutes les annonces pendant 24h',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      'Bienvenue sur Mendene Location ! Pour garantir des annonces de qualité et financer la vérification des biens au Gabon, l\'accès aux détails complets et aux coordonnées des bailleurs est débloqué pour seulement 500 FCFA.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.95),
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // STATISTIQUES EN DIRECT DU CATALOGUE
            if (!_loadingStats && _stats != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: MendeneColors.lilac.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.insights_rounded, color: MendeneColors.primary, size: 18),
                        SizedBox(width: 8),
                        Text(
                          'Actuellement disponibles :',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildStatChip('🏠 Maisons', '${_stats!['total_houses'] ?? 0}'),
                        _buildStatChip('🏢 Studios', '${_stats!['total_studios'] ?? 0}'),
                        _buildStatChip('🛏️ Chambres', '${_stats!['total_rooms'] ?? 0}'),
                        _buildStatChip('🏷️ À vendre', '${_stats!['total_sales'] ?? 0}'),
                        _buildStatChip('✨ Total actif', '${_stats!['total_active'] ?? 0}'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // AVANTAGES INCLUS DANS LE PASS
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Ce que vous débloquez immédiatement :',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 14),
                  _FeatureRow(
                    icon: Icons.phone_in_talk_rounded,
                    color: Color(0xFF25D366),
                    title: 'Numéros directs des propriétaires',
                    subtitle: 'Appel direct ou contact direct via WhatsApp sans intermédiaire.',
                  ),
                  SizedBox(height: 12),
                  _FeatureRow(
                    icon: Icons.chat_rounded,
                    color: MendeneColors.primary,
                    title: 'Messagerie instantanée sécurisée',
                    subtitle: 'Échangez avec les bailleurs directement dans l\'application.',
                  ),
                  SizedBox(height: 12),
                  _FeatureRow(
                    icon: Icons.photo_library_rounded,
                    color: MendeneColors.accent,
                    title: 'Galerie photo complète & caractéristiques',
                    subtitle: 'Toutes les pièces, surface, modalité de caution et loyer.',
                  ),
                  SizedBox(height: 12),
                  _FeatureRow(
                    icon: Icons.all_inclusive_rounded,
                    color: Colors.orange,
                    title: 'Toutes les annonces pendant 24h',
                    subtitle: 'Libreville, Akanda, Owendo, Port-Gentil, sans limite de biens.',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // FORMULAIRE DE PAIEMENT MOBILE
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: MendeneColors.lilac.withValues(alpha: 0.6)),
                boxShadow: [
                  BoxShadow(
                    color: MendeneColors.primary.withValues(alpha: 0.06),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Paiement Mobile Money',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Sélectionnez votre opérateur et entrez votre numéro de compte.',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 16),

                  // SÉLECTEUR D'OPÉRATEUR
                  Row(
                    children: [
                      Expanded(
                        child: _OperatorSelectorCard(
                          label: 'Airtel Money',
                          subtitle: '074, 076, 077...',
                          color: const Color(0xFFE31837),
                          isSelected: _selectedOperator == 'airtel',
                          onTap: () => setState(() => _selectedOperator = 'airtel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _OperatorSelectorCard(
                          label: 'Moov Money',
                          subtitle: '060, 062, 065, 066...',
                          color: const Color(0xFF005BAA),
                          isSelected: _selectedOperator == 'moov',
                          onTap: () => setState(() => _selectedOperator = 'moov'),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // CHAMP DE TÉLÉPHONE
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                    decoration: InputDecoration(
                      labelText: 'Numéro de téléphone Gabon',
                      hintText: '074 XX XX XX ou 065 XX XX XX',
                      prefixIcon: const Icon(Icons.phone_android_rounded, color: MendeneColors.primary),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ÉTAT DU PAIEMENT : EN ATTENTE / BOUTON
                  if (_isPolling) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.amber.shade300),
                      ),
                      child: Column(
                        children: [
                          const SizedBox(
                            width: 32,
                            height: 32,
                            child: CircularProgressIndicator(strokeWidth: 3, color: MendeneColors.primary),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Validation en attente sur votre téléphone',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Un message de confirmation a été envoyé sur votre téléphone. Veuillez saisir votre code secret Airtel Money ou Moov Money pour valider les 500 FCFA.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700, height: 1.35),
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: MendeneColors.primary,
                              side: const BorderSide(color: MendeneColors.primary),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: () {
                              if (_pendingRef != null) {
                                _checkStatus(_pendingRef!, isAuto: false);
                              }
                            },
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Vérifier maintenant'),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: MendeneColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(54),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 2,
                      ),
                      onPressed: _isInitiating ? null : _initiatePayment,
                      child: _isInitiating
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(Icons.lock_open_rounded, size: 20),
                                SizedBox(width: 10),
                                Text(
                                  'Payer 500 FCFA — Activer le Pass 24h',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 24),

            // BANDEAU INFORMATIF PROPRIÉTAIRES
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: MendeneColors.lilac.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: MendeneColors.lilac.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: MendeneColors.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.real_estate_agent_rounded, color: MendeneColors.primary, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Vous êtes bailleur ou propriétaire ?',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'La publication de vos biens est 100% gratuite. Vous pouvez ajouter autant d\'annonces que vous souhaitez sans aucun frais.',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade700, height: 1.35),
                        ),
                        const SizedBox(height: 6),
                        GestureDetector(
                          onTap: _handlePublishButton,
                          child: const Text(
                            'Accéder à mon espace publication →',
                            style: TextStyle(
                              color: MendeneColors.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: OutlinedButton.icon(
                onPressed: () => openSupportWhatsApp(
                  'Bonjour le support Mendene, j\'ai besoin d\'aide pour le paiement du Pass 24h.',
                ),
                icon: const Icon(
                  Icons.chat_rounded,
                  color: Color(0xFF25D366),
                  size: 18,
                ),
                label: const Text(
                  'Support WhatsApp : $supportPhoneDisplay',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildStatChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: MendeneColors.scaffold,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: MendeneColors.lilac.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: MendeneColors.primary,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              value,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

class _OperatorSelectorCard extends StatelessWidget {
  final String label;
  final String subtitle;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _OperatorSelectorCard({
    required this.label,
    required this.subtitle,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.08) : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: isSelected ? color : Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: isSelected ? color.withValues(alpha: 0.85) : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  const _FeatureRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600, height: 1.3),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

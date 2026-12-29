import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/gabon_locations.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/house_model.dart';
import '../providers/house_provider.dart';

class HouseDetailScreen extends ConsumerStatefulWidget {
  final int houseId;

  const HouseDetailScreen({super.key, required this.houseId});

  @override
  ConsumerState<HouseDetailScreen> createState() => _HouseDetailScreenState();
}

class _HouseDetailScreenState extends ConsumerState<HouseDetailScreen> {
  int _pageIndex = 0;

  String _formatPrice(double price) {
    final formatted = NumberFormat('#,###', 'fr_FR').format(price.round());
    return '$formatted FCFA';
  }

  Future<void> _callPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _openWhatsApp(String phone, String houseTitle) async {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    final formatted = digits.startsWith('241')
        ? digits
        : (digits.startsWith('0') ? '241${digits.substring(1)}' : digits);
    final text = Uri.encodeComponent(
      'Bonjour, je vous contacte depuis Mendene Location au sujet de : $houseTitle',
    );
    final uri = Uri.parse('https://wa.me/$formatted?text=$text');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _toggleFavorite() async {
    final user = ref.read(authProvider).value;
    if (user == null) {
      context.push('/login');
      return;
    }
    await ref
        .read(apiClientProvider)
        .dio
        .post('/houses/${widget.houseId}/favorite');
    ref.invalidate(houseDetailProvider(widget.houseId));
    ref.invalidate(favoritesProvider);
    ref.invalidate(housesProvider);
  }

  void _shareHouse(HouseModel house) {
    SharePlus.instance.share(
      ShareParams(
        text:
            '${house.title} (${house.district}, ${house.city}) — ${_formatPrice(house.price)}\nhttps://mendenelocation.de/web#/house/${house.id}',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(houseDetailProvider(widget.houseId));
    final user = ref.watch(authProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Annonce'),
        actions: detailAsync.whenOrNull(
              data: (house) => [
                IconButton(
                  icon: Icon(
                    house.isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: house.isFavorite ? Colors.red : null,
                  ),
                  onPressed: _toggleFavorite,
                ),
                IconButton(
                  icon: const Icon(Icons.share_outlined),
                  onPressed: () => _shareHouse(house),
                ),
              ],
            ) ??
            const [],
      ),
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Impossible de charger l\'annonce.\n$err'),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () =>
                      ref.invalidate(houseDetailProvider(widget.houseId)),
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          ),
        ),
        data: (house) {
          final isLocked = house.access?.isLocked ?? true;
          final ownerPhone = house.owner?.phone;
          final images = house.images;

          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 280,
                  child: images.isEmpty
                      ? Container(
                          color: MendeneColors.lilac.withValues(alpha: 0.2),
                          child: const Icon(
                            Icons.home_work_outlined,
                            size: 64,
                            color: MendeneColors.primary,
                          ),
                        )
                      : Stack(
                          children: [
                            PageView.builder(
                              itemCount: images.length,
                              onPageChanged: (i) =>
                                  setState(() => _pageIndex = i),
                              itemBuilder: (_, i) => Image.network(
                                images[i].fullUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const Center(
                                  child: Icon(Icons.broken_image_outlined),
                                ),
                              ),
                            ),
                            if (images.length > 1)
                              Positioned(
                                bottom: 12,
                                right: 12,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    '${_pageIndex + 1} / ${images.length}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatPrice(house.price),
                        style: const TextStyle(
                          color: MendeneColors.primary,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        house.title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            size: 18,
                            color: MendeneColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '${house.district}, ${house.city}${house.province != null ? ' (${house.province})' : ''}',
                              style: const TextStyle(
                                color: MendeneColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          _SpecChip(
                            icon: Icons.bed_outlined,
                            label: '${house.bedrooms} chambre(s)',
                          ),
                          if (house.bathrooms != null)
                            _SpecChip(
                              icon: Icons.bathtub_outlined,
                              label: '${house.bathrooms} sdb',
                            ),
                          if (house.area != null && house.area!.isNotEmpty)
                            _SpecChip(
                              icon: Icons.square_foot_rounded,
                              label: '${house.area}',
                            ),
                          if (house.isFurnished)
                            const _SpecChip(
                              icon: Icons.chair_outlined,
                              label: 'Meublé',
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Informations complètes',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        house.description,
                        style: const TextStyle(height: 1.5),
                      ),
                      if (!isLocked) ...[
                        const SizedBox(height: 16),
                        if (house.paymentMode != null)
                          Text(
                            'Mode de paiement : ${formatPaymentMode(house.paymentMode)}',
                          ),
                        if (house.paymentCondition != null &&
                            house.paymentCondition!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Conditions de paiement : ${house.paymentCondition}',
                            ),
                          ),
                      ],
                      const SizedBox(height: 22),
                      if (isLocked)
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: MendeneColors.lilac.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: MendeneColors.primary.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.lock_outline_rounded,
                                    color: MendeneColors.primary,
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Débloquez un bien pour contacter le propriétaire.',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              FilledButton.icon(
                                onPressed: () {
                                  if (user == null) {
                                    context.push('/login');
                                  } else {
                                    context.push('/payment-pass');
                                  }
                                },
                                icon: const Icon(Icons.lock_open_rounded),
                                label: const Text('Obtenir le pass 500 FCFA — 24h'),
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: MendeneColors.lilac.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Contact propriétaire : ${house.owner?.fullName ?? "Bailleur"}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (ownerPhone != null && ownerPhone.isNotEmpty)
                                Row(
                                  children: [
                                    Expanded(
                                      child: FilledButton.icon(
                                        onPressed: () => _callPhone(ownerPhone),
                                        icon: const Icon(Icons.call_rounded),
                                        label: Text(ownerPhone),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: const Color(0xFF25D366),
                                        ),
                                        onPressed: () => _openWhatsApp(
                                          ownerPhone,
                                          house.title,
                                        ),
                                        icon: const Icon(Icons.chat_rounded),
                                        label: const Text('WhatsApp'),
                                      ),
                                    ),
                                  ],
                                ),
                              if (user != null && user.id != house.ownerId) ...[
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed: () {
                                    final name = Uri.encodeComponent(
                                      house.owner?.fullName ?? 'Propriétaire',
                                    );
                                    final hTitle = Uri.encodeComponent(house.title);
                                    context.push(
                                      '/chat/${house.id}/${house.ownerId}?name=$name&house=$hTitle',
                                    );
                                  },
                                  icon: const Icon(Icons.forum_outlined),
                                  label: const Text('Écrire au propriétaire'),
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SpecChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _SpecChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: MendeneColors.primary),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }
}

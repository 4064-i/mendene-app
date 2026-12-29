import 'package:url_launcher/url_launcher.dart';

const Map<String, List<String>> gabonProvincesAndCities = {
  'Estuaire': ['Libreville', 'Owendo', 'Akanda', 'Ntoum', 'Kango'],
  'Haut-Ogooué': ['Franceville', 'Moanda', 'Mounana', 'Bakoumba'],
  'Moyen-Ogooué': ['Lambaréné', 'Ndjolé'],
  'Ngounié': ['Mouila', 'Ndendé', 'Fougamou', 'Lébamba'],
  'Nyanga': ['Tchibanga', 'Moabi', 'Mayumba'],
  'Ogooué-Ivindo': ['Makokou', 'Booué', 'Ovan'],
  'Ogooué-Lolo': ['Koulamoutou', 'Lastoursville'],
  'Ogooué-Maritime': ['Port-Gentil', 'Omboué', 'Gamba'],
  'Woleu-Ntem': ['Oyem', 'Bitam', 'Minvoul', 'Mitzic'],
};

const Map<String, String> propertyKindLabels = {
  'room': 'Chambre',
  'house': 'Maison',
  'studio': 'Studio',
  'building': 'Immeuble / Appartement',
  'villa': 'Villa',
  'land': 'Terrain',
};

const Map<String, String> paymentModeLabels = {
  'monthly': 'Mensuel',
  'quarterly': 'Trimestriel',
  'yearly': 'Annuel',
  'one_time': 'Paiement unique',
};

const List<String> paymentConditionOptions = [
  'Pas de caution',
  '1 mois de caution',
  '2 mois de caution',
  '3 mois de caution',
  '6 mois de caution',
  'Paiement à l\'avance',
  'Autre',
];

const String supportPhoneDisplay = '077474999';
const String supportWhatsAppNumber = '24177474999';

Future<void> openSupportWhatsApp([String? message]) async {
  final text = Uri.encodeComponent(
    message ?? 'Bonjour l\'équipe Mendene Location, j\'ai besoin d\'assistance.',
  );
  final uri = Uri.parse('https://wa.me/$supportWhatsAppNumber?text=$text');
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

String formatPaymentMode(String? mode) {
  if (mode == null || mode.isEmpty) return '-';
  return paymentModeLabels[mode] ?? mode;
}

String normalizeGabonPhone(String raw) {
  final cleaned = raw.trim().replaceAll(RegExp(r'[\s\-\.]'), '');
  if (cleaned.isEmpty) return cleaned;
  if (cleaned.startsWith('+241')) return cleaned;
  if (cleaned.startsWith('241') && cleaned.length >= 11) return '+$cleaned';
  if (RegExp(r'^0\d{8,9}$').hasMatch(cleaned)) {
    return '+241${cleaned.substring(1)}';
  }
  return cleaned;
}

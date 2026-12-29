class AppConfig {
  AppConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://mendenelocation.de/api/v1',
  );

  static const String storageBaseUrl = String.fromEnvironment(
    'STORAGE_URL',
    defaultValue: 'https://mendenelocation.de/api/storage/',
  );

  static const String webBaseUrl = 'https://mendenelocation.de/web';

  static String resolveImageUrl(String? path) {
    if (path == null || path.trim().isEmpty) return '';
    final clean = path.trim();
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return clean;
    }
    final normalized = clean.startsWith('/') ? clean.substring(1) : clean;
    return '$storageBaseUrl$normalized';
  }
}

/// Uygulama genelindeki sabit konfigürasyonlar ve ortam değişkenleri.
class AppConfig {
  const AppConfig._();

  static const String appName = 'Kamu Atama';

  /// Supabase proje URL ve herkese açık publishable anahtarı (--dart-define ile ezilebilir).
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://yudvukfvkakvcxpztyvk.supabase.co',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_qpQn4iT3gPcX8r-WJRArPQ_MibJH7Xq',
  );

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  /// Bellek koruması için sayfa başına yüklenecek maksimum ilan sayısı.
  static const int pageSize = 20;

  /// Arama çubuğu debounce süresi (milisaniye).
  static const int searchDebounceMs = 300;

  /// Örnek merkezi atama tarihi (geri sayım kartı için).
  static final DateTime nextCentralAppointmentStart = DateTime(2026, 12, 17);
  static const String centralAppointmentTitle = 'KPSS-2026/2 Merkezi Atama';
  static const String centralAppointmentRangeText = '17–24 Aralık (beklenen)';
}

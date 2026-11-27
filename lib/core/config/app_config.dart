/// Uygulama genelindeki sabit konfigürasyonlar ve ortam değişkenleri.
class AppConfig {
  const AppConfig._();

  static const String appName = 'Kamu Atama';

  /// Derleme zamanında `--dart-define` ile verilir; kaynak koda anahtar gömülmez.
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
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

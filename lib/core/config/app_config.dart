/// Uygulama genelindeki sabit konfigürasyonlar ve ayrık veritabanı ayarları.
class AppConfig {
  const AppConfig._();

  static const String appName = 'Kamu Atama';

  /// DB 1 — İlanlar ve kurum logoları veritabanı (public read + Edge Function sync).
  static const String jobsSupabaseUrl = String.fromEnvironment(
    'JOBS_SUPABASE_URL',
    defaultValue: 'https://yudvukfvkakvcxpztyvk.supabase.co',
  );
  static const String jobsSupabaseAnonKey = String.fromEnvironment(
    'JOBS_SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_qpQn4iT3gPcX8r-WJRArPQ_MibJH7Xq',
  );

  /// DB 2 — Kullanıcılar, profiller, kayıtlı ilanlar ve Auth veritabanı.
  static const String usersSupabaseUrl = String.fromEnvironment(
    'USERS_SUPABASE_URL',
    defaultValue: 'https://mqduwezopgxwekbdigmc.supabase.co',
  );
  static const String usersSupabaseAnonKey = String.fromEnvironment(
    'USERS_SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_6wBDdkdSSVIO2e0Ma02Reg_AIVQa4iB',
  );

  static bool get isJobsDbConfigured =>
      jobsSupabaseUrl.isNotEmpty && jobsSupabaseAnonKey.isNotEmpty;

  static bool get isUsersDbConfigured =>
      usersSupabaseUrl.isNotEmpty && usersSupabaseAnonKey.isNotEmpty;

  /// Bellek koruması için sayfa başına yüklenecek maksimum ilan sayısı.
  static const int pageSize = 200;

  /// Arama çubuğu debounce süresi (milisaniye).
  static const int searchDebounceMs = 300;

  /// Örnek merkezi atama tarihi (geri sayım kartı için).
  static final DateTime nextCentralAppointmentStart = DateTime(2026, 12, 17);
  static const String centralAppointmentTitle = 'KPSS-2026/2 Merkezi Atama';
  static const String centralAppointmentRangeText = '17–24 Aralık (beklenen)';
}

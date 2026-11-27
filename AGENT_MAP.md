# AGENT_MAP.md — Proje Haritası

## Proje Durumu
- **Proje:** Kamu Atama & KPSS Bildirim Uygulaması (`kamu_atama_app`)
- **Klasör:** `c:\Users\Admin\Downloads\kamu_atama_app`
- **Mimari:** Flutter 3.50.1 (`material_ui`, Material 3, `ChangeNotifier` + `ListenableBuilder`) + Supabase PostgreSQL + Python Resmî Gazete Tarayıcısı + GitHub Actions
- **Şartname:** [SPEC.md](file:///c:/Users/Admin/Downloads/kamu_atama_app/SPEC.md)

## Dosya ve Modül Haritası
- **Konfigürasyon, Loglama ve Sabitler:**
  - `lib/core/config/app_config.dart` — Supabase `--dart-define` değişkenleri, sayfa boyutu, debounce ve merkezi atama tarihi
  - `lib/core/logging/app_logger.dart` — Bellek sınırlı (`200` kayıt) standart log yöneticisi
  - `lib/core/constants/turkey_cities.dart` — 81 il plaka haritası, yaygın belgeler ve ehliyet sınıfları
- **Domain Modelleri ve Eşleştirme Motoru:**
  - `lib/domain/models/user_profile.dart` — 4 adımlı aday profil modeli (`UserProfile`, `EducationLevel`, `CandidateGender`)
  - `lib/domain/models/job_listing.dart` — Kamu ilanı modeli (`JobListing`, `JobCategory`, `SavedJobStatus`)
  - `lib/domain/use_cases/eligibility_matcher.dart` — Profil/ilan uyumluluk motoru (`EligibilityMatcher`, `MatchResult`, `certificateOpportunities`)
- **Veri Katmanı:**
  - `lib/data/services/local_storage_service.dart` — `SharedPreferences` ile profil, kayıtlı ilanlar, tema ve filtre alarmları
  - `lib/data/services/sample_jobs_data.dart` — Çevrimdışı / demo örnek kamu ilanları
  - `lib/data/repositories/job_repository.dart` — Supabase REST API sayfalama + çevrimdışı fallback
- **Arayüz (UI) — Kurumsal Lacivert & Zümrüt + Koyu Mod:**
  - `lib/ui/core/theme/app_theme.dart` — `AppTheme.light()`, `AppTheme.dark()`, `AppSemanticColors` token'ları
  - `lib/ui/core/app_state.dart` — `AppController`
  - `lib/ui/core/app_shell.dart` — 4 sekmeli `IndexedStack` + `NavigationBar`
  - `lib/ui/features/home/home_screen.dart` — Özet kartı, tema anahtarı, Şansını Artır, Merkezi Atama geri sayımı
  - `lib/ui/features/jobs/jobs_screen.dart` — `Tüm İlanlar` / `Sana Özel` (`Uygun`, `Tek Eksik`, `Uygun Değil`), il/kategori/arama filtreleri, ücretsiz filtre alarmı
  - `lib/ui/features/jobs/job_detail_sheet.dart` — Şart analizi, başvuru durum takibi ve resmî kaynak linki kopyalama
  - `lib/ui/features/calendar/calendar_screen.dart` — Günlere göre ilan zaman çizelgesi + kayıtlı/başvurulan ilanlar
  - `lib/ui/features/profile/profile_wizard_screen.dart` — 4 adımlı aday profil sihirbazı
  - `lib/main.dart` — Uygulama giriş noktası (`KamuAtamaApp`)
- **Backend, Scraper ve Bulut APK Derleme:**
  - `supabase/migrations/001_initial_schema.sql` — RLS korumalı `profiles`, `job_listings`, `saved_jobs`, `saved_filter_alerts` tabloları
  - `scraper/fetch_official_jobs.py` — Resmî Gazete tarayıcısı ve Supabase upsert script'i
  - `.github/workflows/build-apk.yml` — Ücretsiz GitHub Actions APK derleyici
  - `.github/workflows/sync-jobs.yml` — 4 saatte bir ücretsiz çalışan ilan senkronizasyonu
- **Testler:**
  - `test/eligibility_matcher_test.dart` — Eşleştirme motoru birim testleri
  - `test/widget_test.dart` — Uygulama açılış ve sekme geçiş testi

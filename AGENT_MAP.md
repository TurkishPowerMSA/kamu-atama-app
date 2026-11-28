# AGENT_MAP.md — Proje Haritası

## Proje Durumu
- **Proje:** Kamu Atama & KPSS Bildirim Uygulaması (`kamu_atama_app`)
- **Platformlar:** Android APK (GitHub Actions) + Web (`http://13.114.101.243:8000` AWS)
- **Ayrık Veritabanı Mimarisi:**
  - **DB 1 (`kamu-atama-app` / `yudvukfvkakvcxpztyvk`):** İlanlar (`job_listings`), Kurum Logoları (`logos` Storage bucket), Edge Functions (`admin-jobs`, `sync-jobs`)
  - **DB 2 (`kamu-atama-users` / `mqduwezopgxwekbdigmc`):** Kullanıcı Auth (Google OAuth + E-posta), `profiles`, `saved_jobs`, `saved_filter_alerts` (`supabase/users_migrations/001_users_schema.sql`)
- **Şartname ve Analiz:** [SPEC.md](file:///c:/Users/Admin/Downloads/kamu_atama_app/SPEC.md) · [KAMUILAN_ANALIZ.md](file:///c:/Users/Admin/Downloads/kamu_atama_app/KAMUILAN_ANALIZ.md)

## Dosya ve Modül Haritası
- **Konfigürasyon, Loglama ve Sabitler:**
  - `lib/core/config/app_config.dart` (DB1 & DB2 ayrık config)
  - `lib/core/logging/app_logger.dart`
  - `lib/core/constants/turkey_cities.dart`
- **Domain ve Eşleştirme Motoru:**
  - `lib/domain/models/user_profile.dart`
  - `lib/domain/models/job_listing.dart`
  - `lib/domain/use_cases/eligibility_matcher.dart`
- **Veri Katmanı:**
  - `lib/data/services/local_storage_service.dart`
  - `lib/data/services/supabase_auth_service.dart` (DB2 Auth/Google OAuth/Profil + DB1 `admin-jobs` Edge Function)
  - `lib/data/repositories/job_repository.dart` (Yalnızca DB1 canlı ilan sorguları)
- **Arayüz (UI — Mobil + Responsive Web):**
  - `lib/ui/core/theme/app_theme.dart`
  - `lib/ui/core/app_state.dart`
  - `lib/ui/core/app_shell.dart` (Web'de Onboarding atlanır, doğrudan ilan akışı)
  - `lib/ui/features/onboarding/onboarding_screen.dart` (yalnızca Mobil)
  - `lib/ui/features/auth/auth_sheet.dart` (Google OAuth + E-posta)
  - `lib/ui/features/admin/admin_screen.dart`
  - `lib/ui/features/home/home_screen.dart`
  - `lib/ui/features/jobs/jobs_screen.dart`, `jobs_filter_sidebar.dart`, `job_card.dart`, `job_detail_sheet.dart`
  - `lib/ui/features/calendar/calendar_screen.dart`
  - `lib/ui/features/profile/profile_wizard_screen.dart`, `profile_sections.dart`
- **Scraper, AWS & CI:**
  - `scraper/ai_parser.py` (Ücretsiz Gemini Flash çoklu API anahtarı + önbellek ile akıllı PDF analiz)
  - `scraper/pdf_parser.py`, `scraper/fetch_official_jobs.py`, `scraper/test_pdf_parser.py`
  - `.github/workflows/build-apk.yml` (Yalnızca Android APK build)
- **Testler:** `test/eligibility_matcher_test.dart`, `test/widget_test.dart`

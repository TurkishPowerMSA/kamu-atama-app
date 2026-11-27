# AGENT_MAP.md — Proje Haritası

## Proje Durumu
- **Proje:** Kamu Atama & KPSS Bildirim Uygulaması (`kamu_atama_app`)
- **Platformlar:** Android APK + Responsive Web (`web/`), Supabase tek kimlik uyumlu
- **Şartname ve Analiz:** [SPEC.md](file:///c:/Users/Admin/Downloads/kamu_atama_app/SPEC.md) · [KAMUILAN_ANALIZ.md](file:///c:/Users/Admin/Downloads/kamu_atama_app/KAMUILAN_ANALIZ.md)

## Dosya ve Modül Haritası
- **Konfigürasyon, Loglama ve Sabitler:**
  - `lib/core/config/app_config.dart`
  - `lib/core/logging/app_logger.dart`
  - `lib/core/constants/turkey_cities.dart`
- **Domain ve Eşleştirme Motoru:**
  - `lib/domain/models/user_profile.dart` (Lise..Doktora, KPSS, boy/kilo, ehliyet, belge, SGK, `onboardingDone`)
  - `lib/domain/models/job_listing.dart` (`JobListing`, `JobPosition`, çoklu KPSS/eğitim, mülakat durumu)
  - `lib/domain/use_cases/eligibility_matcher.dart`
- **Veri Katmanı:**
  - `assets/data/jobs_snapshot.json` (109 güncel `kamuilan.sbb.gov.tr` ilanı)
  - `lib/data/services/local_storage_service.dart`
  - `lib/data/services/supabase_auth_service.dart` (Tek Kimlik Auth + Admin CRUD)
  - `lib/data/services/sample_jobs_data.dart`
  - `lib/data/repositories/job_repository.dart`
- **Arayüz (UI — Mobil + Responsive Web):**
  - `lib/ui/core/theme/app_theme.dart`
  - `lib/ui/core/app_state.dart`
  - `lib/ui/core/app_shell.dart` (`OnboardingScreen`, `NavigationBar` / `NavigationRail`, `AnimatedSwitcher`)
  - `lib/ui/features/onboarding/onboarding_screen.dart`
  - `lib/ui/features/auth/auth_sheet.dart`
  - `lib/ui/features/admin/admin_screen.dart`
  - `lib/ui/features/home/home_screen.dart` (Ana ekranda Sana Özel ilanlar + eşit Bento kartlar)
  - `lib/ui/features/jobs/job_card.dart`
  - `lib/ui/features/jobs/jobs_screen.dart` (Web filtre yan çubuğu + 2 sütun grid / Mobil liste)
  - `lib/ui/features/jobs/job_detail_sheet.dart` (Alt kadrolar + `url_launcher` PDF/Başvuru)
  - `lib/ui/features/calendar/calendar_screen.dart`
  - `lib/ui/features/profile/profile_wizard_screen.dart`
  - `lib/main.dart`
- **Backend, Scraper ve CI:**
  - `supabase/migrations/001_initial_schema.sql` & `002_positions_and_filters.sql`
  - `scraper/pdf_parser.py`, `scraper/fetch_official_jobs.py`, `scraper/test_pdf_parser.py`
  - `.github/workflows/build-apk.yml` (Android APK + Web build) & `sync-jobs.yml`
- **Testler:** `test/eligibility_matcher_test.dart`, `test/widget_test.dart`

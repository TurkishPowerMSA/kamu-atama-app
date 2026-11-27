# Kamu Atama & KPSS Bildirim Uygulaması — Teknik ve Ürün Şartnamesi (SPEC)

> Amaç: 3 rakip uygulamanın en güçlü, en mantıklı özelliklerini tek çatı altında toplayan; tamamen ücretsiz, reklamsız, modern (Material 3 + Impeller), düşük RAM/CPU tüketimli ve akıcı bir Android/iOS uygulaması geliştirmek.

## 1. Teknoloji Yığını (Modern & Yüksek Performans)
- **Mobil Arayüz:** Flutter (Material 3, Impeller GPU motoru, 60/120 FPS akıcılık)
- **Tema Seçimi (Onaylanan):** Kurumsal Lacivert & Zümrüt (Açık Tema: `#0F294A` / `#059669` / `#F4F7FA`) + Tam Koyu Mod (`#0B0F17` / `#22D3EE` / `#141B29`) tema token sistemi (`ThemeMode.system` + manuel geçiş)
- **Durum Yönetimi (State Management):** `flutter_riverpod` (derleme zamanı güvenli, gereksiz rebuild yok)
- **Navigasyon:** `go_router` (bildirimlerden ve haritadan doğrudan ilana derin bağlantı / deep link)
- **Backend & Veritabanı:** Supabase (PostgreSQL + Auth + Realtime + Storage + Edge Functions)
- **Anlık Bildirim:** Firebase Cloud Messaging (FCM) + `flutter_local_notifications` (son gün yerel alarmları)
- **Yerel Önbellek:** `shared_preferences` (hızlı ayar/taslak) + bellek sınırlandırmalı sayfalama (`pageSize = 20`)

## 2. Performans ve Kaynak Yönetimi Kuralları
- Tüm listelerde sanal/tembel render (`ListView.builder` / `SliverList.builder`) kullanılır; tüm ilanlar tek seferde RAM'e yüklenmez.
- Değişmeyen widget'lar `const` olarak tanımlanır.
- Arama kutularında 300 ms debounce uygulanır.
- Her açılan stream/controller/timer `dispose()` içinde kapatılır.
- Hata durumları kullanıcıya anlaşılır Türkçe mesaj ve "Tekrar Dene" butonu ile gösterilir; sessiz çökme olmaz.

## 3. Seçilen Özellikler (3 Uygulamanın En İyi Birleşimi)

### A. 4 Adımlı Aday Profili (Sana Özel Eşleştirme Temeli)
1. **Kişisel Bilgiler:** Takma ad, Doğum tarihi (otomatik yaş hesabı), Boy (cm), Kilo (kg), Cinsiyet, Yaşadığı İl.
2. **Eğitim & KPSS:** En yüksek mezuniyet (`Lise`, `Önlisans`, `Lisans`, `Yüksek Lisans`) + `+ Başka Eğitim Ekle` (çift diploma desteği), KPSS Puan Türü (`P94`, `P93`, `P3`, `P10`, `P121` vb.) ve puanı (veya `Puanım Yok`).
3. **Ek Bilgiler & Özel Durumlar:** Ehliyet sınıfları (`A, B, C, D, E, F, G, M, T` çoklu seçim), Engelli/EKPSS durumu, Özel Güvenlik Kartı (Silahlı/Silahsız), Aktif Öğrencilik Durumu, SGK'lı çalışma geçmişi (gün sayısı).
4. **Sertifika & Belgeler:** Sık kullanılan belgeler (`SRC 1-5`, `A/B/C İş Güvenliği`, `İlk Yardım`, `Hijyen`, `Bilgisayar İşletmenliği`, `Forklift / İş Makinesi`, `Aşçılık`, `Kaynakçılık`, `Yabancı Dil`).

### B. "Sana Özel" Akıllı Eşleştirme Motoru (Ücretsiz)
Her ilan profil kriterleriyle karşılaştırılır ve 3 sekmede sunulur:
- **Uygun:** Tüm şartlar (yaş, boy/kilo, mezuniyet, KPSS taban puanı, ehliyet, belge, cinsiyet, askerlik/öğrencilik) sağlanıyor.
- **Tek Eksik:** Sadece 1 belge/şart eksik (ör. *"İlk Yardım belgen olsa +1 ilana daha başvurabilirsin"* öneri bandı ile birlikte).
- **Uygun Değil:** Neden uygun olmadığı açık etiketle gösterilir (ör. `Yaş sınırı: max 30`, `Puan: P94 70+`).

### C. Temiz İlan Akışı, Harita ve Kayıtlı Filtre Bildirimi
- `Tüm İlanlar` | `Sana Özel` üst geçişi.
- Kategori çipleri: `Tümü`, `Memur (4-A)`, `Sözleşmeli (4-B)`, `İşçi (İŞKUR)`, `KPSS'siz`, `Polis / Asker`, `Akademik`.
- İlan kartı: Kurum rozeti, başlık, kurum adı, il / Türkiye geneli, kadro sayısı, son başvuru tarihi + kalan gün, aranan mezuniyet/KPSS şartı, resmî kaynak bağlantısı, kaydet/yer imi.
- **Harita Görünümü:** Türkiye il haritası üzerinde illerdeki aktif ilan/kadro yoğunluğu ve il seçimi.
- **Kayıtlı Filtre Bildirimi:** Kullanıcının seçtiği il/kategori/unvana uygun yeni ilan düştüğünde anlık bildirim.

### D. Günlük Takvim & Başvuru Takip Listem
- Yatay 5 günlük takvim şeridi: Kırmızı nokta (son başvuru günü gelenler) + Yeşil nokta (yeni yayımlananlar).
- Merkezi Atama geri sayım kartı (ör. `KPSS Merkezi Atama - Tercihlere X gün kaldı`).
- `Kayıtlı / Başvurduklarım`: Başvuru durumu (`İncelendi`, `Başvuruldu`, `Evrak Hazır`) ve son gün yerel hatırlatma alarmı.

## 4. Supabase (PostgreSQL) Veri Modeli Taslağı
- `profiles`: `id (uuid)`, `nickname`, `birth_date`, `height_cm`, `weight_kg`, `gender`, `city_code`, `education_levels (jsonb)`, `kpss_scores (jsonb)`, `driver_licenses (text[])`, `is_disabled`, `has_security_card`, `is_active_student`, `sgk_days`, `certificates (text[])`, `updated_at`
- `job_listings`: `id (uuid)`, `title`, `institution_name`, `institution_logo_url`, `category`, `city_codes (int[])`, `is_nationwide`, `quota_count`, `publish_date`, `application_start`, `application_end`, `min_education`, `kpss_type`, `min_kpss_score`, `min_age`, `max_age`, `min_height_cm`, `required_gender`, `required_licenses (text[])`, `required_certificates (text[])`, `requires_student`, `min_sgk_days`, `official_source_url`, `summary_notes`, `is_active`, `created_at`
- `saved_jobs`: `user_id`, `job_id`, `status (saved/applied/interview)`, `remind_at`, `created_at`
- `saved_filter_alerts`: `id`, `user_id`, `filters (jsonb)`, `is_enabled`, `created_at`

# `kamuilan.sbb.gov.tr` Gerçek Veri ve PDF Analiz Raporu

> Bu analiz, 27 Kasım 2026 tarihinde `kamuilan.sbb.gov.tr` üzerinden indirilen 145 ilan başlığı ve 10 farklı kategoriden gerçek PDF'in PyMuPDF (`fitz`) ile incelenmesi sonucu çıkarılmıştır.

## 1. Site Yapısı ve Çekim Akışı (API Limitsiz, %100 Saf Python)
1. **Ana Sayfa (`https://kamuilan.sbb.gov.tr/`):**
   - `curl` / HTTP oturumuyla `ASP.NET_SessionId` çerezi alınır.
   - `<input name="__VIEWSTATE">` gizli alanı temizlendikten sonra `<a>` etiketlerinden **145 adet `ilanDetay.aspx?kod=...`** linki, **kurum adı**, **başlık**, **tarih aralığı (`27 Kasım - 14 Aralık`)**, **kategoriler** (`MEMUR`, `SÖZLEŞMELİ`, `AKADEMİK`, `İŞÇİ`) ve **kurum logo yolu** (`./ilan_dosyalar/logolar/{id}.png`) çıkarılır.
   - Manşet (`#manset`) ile tarih listesi arasındaki tekrar eden ilanlar normalize başlık ile tekilleştirilir.
   - `İPTAL İLANI` ve `Düzeltme İlanı` etiketleri ayrı işaretlenir.
2. **Detay PDF İndirme (`ilanDetay.aspx?kod=...`):**
   - İstek gönderilirken aynı oturum çerezi + `Referer: https://kamuilan.sbb.gov.tr/` başlığı zorunludur (aksi halde sunucu 404 döndürür).
   - Yanıt doğrudan `%PDF-1.x` formatında **seçilebilir metinli dijital PDF** olarak gelir.
   - **Önemli Performans Kuralı:** Büyük ekli PDF'lerde (ör. 32 sayfa İçişleri, 92 sayfa Jandarma) tüm sayfalarda `find_tables()` çalıştırmak yavaştır; tüm sayfalardan hızlı `page.get_text("text")` (0.1 sn), yalnızca ilk 3 sayfada ve özet/kadro sayfalarında `find_tables()` çalıştırılır.

## 2. Gerçek PDF'lerde Tespit Edilen Şart Kalıpları ve Tuzaklar

| Alan | Gerçek PDF İfadeleri | Dikkat Edilecek Tuzak |
|---|---|---|
| **Mülakat / Sözlü** | *"yazılı ve/veya sözlü sınav yapılmaksızın"*, *"KPSS puan üstünlüğü"* (Mülakatsız) vs. *"Sözlü sınav"*, *"Kura + Sözlü Sınav"*, *"Uygulamalı sınav"* | `"sözlü sınav"` kelimesi geçse bile arkasında `"yapılmaksızın"` / `"yapılmadan"` / `"olmaksızın"` varsa **Mülakatsız** olarak işaretlenmeli. |
| **KPSS / Puan Türü** | *"KPSSP3"*, *"KPSS P93"*, *"KPSSP94"*, *"en az 60"*, *"en az (50)"*, *"KPSS şartı aranmamaktadır"*, *"KPSS puanı olmadan"* | Tek bir ilanda aynı anda hem `P3`, hem `P93`, hem `P94` bulunabiliyor. İlan/kadro başına çoklu puan haritası (`{"P94": 60, "P93": 60, "P3": 60}`) tutulmalı. |
| **Boy / Kilo** | *"En az 167 cm ve en fazla 210 cm boyunda"*, *"170 cm"*, *"boy-kilo ölçümleri"* | `"Boyacı-Badanacı"` unvanındaki `"boy"` hecesiyle karışmaması için yalnızca `\b(1\d{2}|2\d{2})\s*cm\b` veya `boy-kilo` kalıbı eşlenmeli. |
| **Yaş** | *"18 yaşını doldurmuş"*, *"20 yaşından gün almış ve 27 yaşını bitirmemiş"*, *"30 yaşını bitirmemiş"*, *"35 yaşını doldurmamış"*, *"35 yaşından gün almamış"* | *"X yaşından gün almamış"* ifadesi matematiksel olarak üst sınır `X - 1` (ya da `< X`) anlamına gelir; *"bitirmemiş / doldurmamış"* ise `<= X`. |
| **Eğitim & Alt Kadrolar** | Tablolarda `Ortaöğretim (Lise)`, `Ön Lisans`, `Lisans` kırılımları (`OMU_Isci`, `AB_Sofor`, `GIB_Tekniker`, `Icisleri_1170`) | Tek ilanda farklı öğrenim ve meslekler olduğu için `job_positions` (alt kadrolar) yapısı veya `positions` JSON dizisi kullanılmalı. |
| **Ehliyet & Belgeler** | *"En az B sınıfı sürücü belgesi"*, *"G sınıfı"*, *"Eski tip E sınıfı"*, *"SRC-2"*, *"Kaynakçılık Ustalık"*, *"MYK"*, *"Özel güvenlik kimlik kartı"*, *"Hijyen"*, *"İlk Yardım"* | `B` varsa `C/D/E` uyumluluğu veya tam sınıf eşlemesi desteklenmeli. |
| **SGK / Deneyim** | *"en az üç yıl (1080 gün) çalışmış"* | `(\d+)\s*gün` ve `(\d+)\s*yıl` (yıl x 365/360) kalıpları taranmalı. |
| **Özel Durumlar** | *"Engelli ve Terörle Mücadelede Malul"*, *"Aktif öğrenci"*, *"Kadın / Erkek"* | `requires_disabled`, `requires_security_card`, `requires_student`, `required_gender` alanlarına ayrıştırılmalı. |
| **Başvuru Adresi** | `https://kariyerkapisi.gov.tr/isealim`, `esube.iskur.gov.tr`, belediye/üniversite adresi | PDF metninden otomatik `application_url` olarak çıkarılıp detay ekranında gösterilmeli. |

## 3. Uygulama İçin Seçilen İyileştirmeler
1. **Onboarding (Tanıtım):** İlk açılışta 3 adımlı şık tanıtım ve doğrudan profil kurulumuna yönlendirme (sonra tek tıkla atlanır).
2. **Ana Sayfa (`Home`):** Üst özet kartının hemen altında doğrudan **"Sana Özel İlanlar"** listesi + eşit yükseklikte Bento kartları (`IntrinsicHeight`).
3. **Alt Kadro & Zengin İlan Kartı:** Kurum logosu, toplam kadro, `KPSS'li / KPSS'siz`, `Mülakatsız / Sözlü Sınav`, alt kadro eğitim rozetleri (`Lise`, `Önlisans`, `Lisans`), detayda tüm alt pozisyonlar ve **"Resmî PDF / Başvuru Aç"** butonları.
4. **Hata Düzeltmeleri:** Takvim koyu mod seçili gün kontrastı (`onPrimary`), Profil 4/4'te sabit alt buton çubuğu, sekme/detay geçişlerinde yumuşak animasyonlar.

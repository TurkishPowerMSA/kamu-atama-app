"""PDF kural motorunun kritik tuzaklar için birim testleri."""

import unittest
from fetch_official_jobs import enrich_short_title, tr_lower, tr_title
from pdf_parser import parse_pdf_requirements


class PdfParserTests(unittest.TestCase):
    def test_no_interview_and_boyaci_trap(self) -> None:
        text = (
            "Sözleşmeli Destek Personeli (Boyacı-Badanacı) alımı.\n"
            "KPSS P94 puan türünden en az 60 puan almış olmak.\n"
            "KPSS puan üstünlüğü esas alınmak suretiyle yazılı ve/veya sözlü sınav yapılmaksızın alım yapılacaktır.\n"
            "35 yaşından gün almamış olmak.\n"
            "En az B sınıfı sürücü belgesi ve SRC-2 sertifikası.\n"
            "1080 gün SGK sigortalı çalışmış olmak."
        )
        res = parse_pdf_requirements(text, [], "Ankara Boyacı Alımı", "https://kamuilan.sbb.gov.tr/")
        self.assertFalse(res["has_interview"])
        self.assertIsNone(res["min_height_cm"])
        self.assertEqual(res["max_age"], 34)
        self.assertEqual(res["kpss_requirements"].get("P94"), 60.0)
        self.assertIn("B", res["required_licenses"])
        self.assertIn("SRC-2", res["required_certificates"])
        self.assertEqual(res["min_sgk_days"], 1080)

    def test_height_interview_and_kpsssiz(self) -> None:
        text = (
            "KPSS şartı aranmamaktadır.\n"
            "Kura + Sözlü Sınav yapılacaktır.\n"
            "En az 170 cm boyunda olmak ve 30 yaşını bitirmemiş olmak.\n"
            "Özel güvenlik kimlik kartına sahip olmak."
        )
        res = parse_pdf_requirements(text, [], "Koruma Güvenlik", "https://kamuilan.sbb.gov.tr/")
        self.assertFalse(res["kpss_required"])
        self.assertTrue(res["has_interview"])
        self.assertEqual(res["min_height_cm"], 170)
        self.assertEqual(res["max_age"], 30)
        self.assertTrue(res["requires_security_card"])

    def test_turkish_iptal_and_short_title_enrichment(self) -> None:
        self.assertIn("iptal ilanı", tr_lower("BOZKÖY BELEDİYE BAŞKANLIĞI İPTAL İLANI"))
        self.assertEqual(tr_title("AVRUPA BİRLİĞİ BAŞKANLIĞI"), "Avrupa Birliği Başkanlığı")
        enriched = enrich_short_title(
            "2 ALACAK",
            2,
            {"summary_notes": "1/5 SELÇUK ÜNİVERSİTESİ SÖZLEŞMELİ BİLİŞİM PERSONELİ ALIM İLANI"},
        )
        self.assertEqual(enriched, "2 SÖZLEŞMELİ BİLİŞİM PERSONELİ ALACAK")

    def test_inspector_not_lise_and_p48_captured(self) -> None:
        text = (
            "Ankara Büyükşehir Belediye Başkanlığından Müfettiş Yardımcısı Alım İlanı.\n"
            "KPSSP48 puan türünden en az 75 puan almış olmak.\n"
            "Başvurular https://kamuilan.sbb.gov.tr/ilanDetay.aspx?kod=123 adresinden incelenir."
        )
        res = parse_pdf_requirements(text, [], "Ankara 5 Müfettiş Yardımcısı Alacak", "https://kamuilan.sbb.gov.tr/ilanDetay.aspx?kod=123")
        self.assertEqual(res["education_levels"], ["lisans"])
        self.assertEqual(res["kpss_requirements"].get("P48"), 75.0)
        self.assertEqual(res["application_url"], "https://kamuilan.sbb.gov.tr/")


if __name__ == "__main__":
    unittest.main()

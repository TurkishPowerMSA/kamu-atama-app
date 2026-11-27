"""kamuilan.sbb.gov.tr PDF metinlerinden yapısal şart çıkaran saf Python kural motoru."""

from __future__ import annotations

import re
from typing import Any

TURKEY_PROVINCES: dict[int, str] = {
    1: "Adana", 2: "Adıyaman", 3: "Afyonkarahisar", 4: "Ağrı", 5: "Amasya",
    6: "Ankara", 7: "Antalya", 8: "Artvin", 9: "Aydın", 10: "Balıkesir",
    11: "Bilecik", 12: "Bingöl", 13: "Bitlis", 14: "Bolu", 15: "Burdur",
    16: "Bursa", 17: "Çanakkale", 18: "Çankırı", 19: "Çorum", 20: "Denizli",
    21: "Diyarbakır", 22: "Edirne", 23: "Elazığ", 24: "Erzincan", 25: "Erzurum",
    26: "Eskişehir", 27: "Gaziantep", 28: "Giresun", 29: "Gümüşhane", 30: "Hakkari",
    31: "Hatay", 32: "Isparta", 33: "Mersin", 34: "İstanbul", 35: "İzmir",
    36: "Kars", 37: "Kastamonu", 38: "Kayseri", 39: "Kırklareli", 40: "Kırşehir",
    41: "Kocaeli", 42: "Konya", 43: "Kütahya", 44: "Malatya", 45: "Manisa",
    46: "Kahramanmaraş", 47: "Mardin", 48: "Muğla", 49: "Muş", 50: "Nevşehir",
    51: "Niğde", 52: "Ordu", 53: "Rize", 54: "Sakarya", 55: "Samsun",
    56: "Siirt", 57: "Sinop", 58: "Sivas", 59: "Tekirdağ", 60: "Tokat",
    61: "Trabzon", 62: "Tunceli", 63: "Şanlıurfa", 64: "Uşak", 65: "Van",
    66: "Yozgat", 67: "Zonguldak", 68: "Aksaray", 69: "Bayburt", 70: "Karaman",
    71: "Kırıkkale", 72: "Batman", 73: "Şırnak", 74: "Bartın", 75: "Ardahan",
    76: "Iğdır", 77: "Yalova", 78: "Karabük", 79: "Kilis", 80: "Osmaniye",
    81: "Düzce",
}

CERT_PATTERNS: list[tuple[str, str]] = [
    ("SRC-1", r"\bSRC[\s\-]*1\b|uluslararası yolcu taşıma"),
    ("SRC-2", r"\bSRC[\s\-]*2\b|yurtiçi yolcu taşıma"),
    ("SRC-3", r"\bSRC[\s\-]*3\b|uluslararası yük"),
    ("SRC-4", r"\bSRC[\s\-]*4\b|yurtiçi yük|eşya ve kargo"),
    ("SRC-5", r"\bSRC[\s\-]*5\b|tehlikeli madde"),
    ("İlk Yardım", r"ilk\s*yardım\s*(?:belge|sertifika)"),
    ("Hijyen Belgesi", r"hijyen\s*(?:eğitimi|belge|sertifika)"),
    ("Bilgisayar İşletmenliği", r"bilgisayar\s*(?:işletmen|sertifika)|meb\s*onaylı\s*bilgisayar"),
    ("Yabancı Dil Belgesi", r"\b(?:YDS|YÖKDİL|e-YDS)\b"),
    ("A Sınıfı İş Güvenliği", r"\bA\s*sınıfı\s*iş\s*güvenliği"),
    ("B Sınıfı İş Güvenliği", r"\bB\s*sınıfı\s*iş\s*güvenliği"),
    ("C Sınıfı İş Güvenliği", r"\bC\s*sınıfı\s*iş\s*güvenliği"),
    ("Mesleki Yeterlilik", r"\bMYK\b|mesleki\s*yeterlilik"),
    ("Forklift Operatörü", r"forklift\s*operatör"),
    ("İş Makineleri Operatörü", r"iş\s*makine(?:leri|si)\s*operatör|beko\s*loder"),
    ("Kaynakçılık", r"kaynakçılık\s*(?:ustalık|kalfalık|belge)"),
    ("Aşçılık", r"aşçılık\s*(?:ustalık|kalfalık|belge|sertifika)"),
]

EDU_PATTERNS: list[tuple[str, str]] = [
    ("ilkokul", r"\b(?:ilköğretim|ilkokul|ortaokul)\b"),
    ("lise", r"\b(?:ortaöğretim|lise\s*ve\s*dengi|lise\s*mezun)\b"),
    ("onlisans", r"\b(?:ön\s*lisans|önlisans)\b"),
    ("lisans", r"\b(?<!ön\s)(?<!ön)lisans\s*(?:mezun|düzey|program|bölüm)"),
    ("yuksek_lisans", r"\byüksek\s*lisans\b"),
    ("doktora", r"\bdoktora\b"),
]


def _norm_tr(text: str) -> str:
    return text.replace("İ", "i").replace("I", "ı").lower()


def extract_interview_flag(lower_text: str) -> bool | None:
    """Olumsuzlama ifadelerini yakalayarak mülakat/sözlü sınav durumunu döndürür."""
    no_interview = re.search(
        r"(?:yazılı\s*(?:ve/?veya)?\s*)?(?:sözlü|mülakat)\s*(?:sınav[ıi]?)?\s*"
        r"(?:yapılmaksızın|yapılmadan|olmaksızın|uygulanmaksızın)",
        lower_text,
    )
    if no_interview:
        return False
    if re.search(r"(?:sözlü\s*sınav|mülakat|uygulamalı\s*sınav|fiziki\s*yeterlilik)", lower_text):
        return True
    if "puan üstünlüğüne göre" in lower_text or "merkezi yerleştirme" in lower_text:
        return False
    return None


def extract_kpss_info(text: str) -> tuple[bool, dict[str, float]]:
    """KPSS gerekliliğini ve puan türü -> taban puan haritasını döndürür."""
    lower = _norm_tr(text)
    if re.search(r"kpss\s*(?:şartı\s*aranmamaktadır|puanı\s*olmadan|aranmaz|gerekmemektedir)", lower):
        return False, {}

    scores: dict[str, float] = {}
    for ptype in ("P3", "P93", "P94", "P10", "P121", "P1", "P2"):
        num_part = ptype[1:]
        pattern = rf"KPSS\s*P\s*0?{num_part}\b[^.\n]{{0,90}}?en\s*az\s*\(?(\d{{2,3}}(?:[.,]\d+)?)\)?"
        matches = re.findall(pattern, text, flags=re.I)
        if matches:
            vals = [float(m.replace(",", ".")) for m in matches if 40 <= float(m.replace(",", ".")) <= 100]
            if vals:
                scores[ptype] = min(vals)
        elif re.search(rf"KPSS\s*P\s*0?{num_part}\b", text, flags=re.I):
            scores[ptype] = 50.0 if ptype in ("P94", "P93", "P3") and "en az (50)" in lower else 60.0

    if not scores:
        generic = re.search(r"KPSS[^.\n]{0,60}?en\s*az\s*\(?(\d{2})\)?\s*puan", text, flags=re.I)
        if generic:
            val = float(generic.group(1))
            if "ortaöğretim" in lower or "lise" in lower:
                scores["P94"] = val
            if "ön lisans" in lower or "önlisans" in lower:
                scores["P93"] = val
            if re.search(r"\blisans\b", lower):
                scores["P3"] = val

    kpss_required = bool(scores) or ("kpss" in lower and "kpss'siz" not in lower)
    return kpss_required, scores


def extract_age_bounds(lower: str) -> tuple[int | None, int | None]:
    min_age = None
    max_age = None

    m_min = re.search(r"(\d{2})\s*(?:\([^)]+\)\s*)?yaşını\s*(?:tamamlamış|doldurmuş)", lower)
    if m_min:
        v = int(m_min.group(1))
        if 15 <= v <= 30:
            min_age = v
    m_min_day = re.search(r"(\d{2})\s*(?:\([^)]+\)\s*)?yaşından\s*gün\s*almış", lower)
    if m_min_day:
        v = int(m_min_day.group(1))
        if 15 <= v <= 30:
            min_age = max(min_age or 0, v - 1)

    m_max_exact = re.search(r"(\d{2})\s*(?:\([^)]+\)\s*)?yaşını\s*(?:bitirmemiş|doldurmamış)", lower)
    if m_max_exact:
        v = int(m_max_exact.group(1))
        if 20 <= v <= 65:
            max_age = v

    m_max_day = re.search(r"(\d{2})\s*(?:\([^)]+\)\s*)?yaşından\s*gün\s*almamış", lower)
    if m_max_day:
        v = int(m_max_day.group(1))
        if 20 <= v <= 65:
            max_age = min(max_age or 99, v - 1)

    return min_age, max_age


def extract_height_cm(lower: str) -> int | None:
    """'Boyacı' gibi kelimeleri eleleyerek sadece gerçek cm boy şartını yakalar."""
    m = re.search(r"(?:en\s*az\s*)?(1\d{2}|20\d)\s*cm(?:\s*(?:ve\s*üzeri|boyunda|uzunluğunda))?", lower)
    if m and ("boy" in lower or "santim" in lower or "cm" in m.group(0)):
        return int(m.group(1))
    return None


def extract_licenses(text: str) -> list[str]:
    found: list[str] = []
    hits = re.findall(
        r"(?:en\s*az\s*|eski\s*tip\s*)?([A-GMT](?:\s*,\s*[A-GMT])*)\s*sınıfı\s*(?:sürücü\s*belge|ehliyet)",
        text,
        flags=re.I,
    )
    for h in hits:
        for ch in re.findall(r"[A-GMT]", h.upper()):
            if ch not in found:
                found.append(ch)
    return found


def extract_certificates(lower: str) -> list[str]:
    return [name for name, pat in CERT_PATTERNS if re.search(pat, lower, flags=re.I)]


def extract_education_levels(lower: str) -> list[str]:
    levels = [key for key, pat in EDU_PATTERNS if re.search(pat, lower, flags=re.I)]
    return levels if levels else ["lise"]


def extract_sgk_days(lower: str) -> int:
    m_days = re.search(r"en\s*az[^.\n]{0,30}?\((\d{3,4})\)\s*gün|\b(\d{3,4})\s*gün\s*(?:sgk|sigortalı|çalışmış)", lower)
    if m_days:
        return int(m_days.group(1) or m_days.group(2))
    m_years = re.search(r"(\d+)\s*yıl\s*(?:sgk|mesleki\s*deneyim|çalışmış)", lower)
    if m_years:
        return int(m_years.group(1)) * 365
    return 0


def extract_cities(title_and_head: str) -> tuple[list[int], list[str], bool]:
    lower = _norm_tr(title_and_head)
    if "türkiye geneli" in lower or "taşra teşkilatı" in lower or "yurt genelinde" in lower:
        return [], [], True
    codes: list[int] = []
    names: list[str] = []
    for code, name in TURKEY_PROVINCES.items():
        if re.search(rf"\b{re.escape(_norm_tr(name))}\b", lower):
            codes.append(code)
            names.append(name)
    return codes[:10], names[:10], len(codes) == 0


def extract_application_url(text: str, fallback_url: str) -> str:
    for pat in (
        r"https?://(?:isealim)?kariyerkapisi\.[a-z.]+[^\s)\"'>]*",
        r"https?://esube\.iskur\.gov\.tr[^\s)\"'>]*",
        r"https?://[a-z0-9.-]+\.(?:gov|edu|bel)\.tr[^\s)\"'>]*",
    ):
        m = re.search(pat, text, flags=re.I)
        if m:
            return m.group(0).rstrip(".,;)")
    return fallback_url


def extract_sub_positions(tables: list[list[list[str | None]]]) -> list[dict[str, Any]]:
    """İlk sayfa tablolarından varsa meslek / öğrenim / kadro satırlarını özetler."""
    positions: list[dict[str, Any]] = []
    for tbl in tables[:3]:
        if len(tbl) < 2:
            continue
        header = " ".join((c or "") for c in tbl[0]).lower()
        if not any(k in header for k in ("unvan", "pozisyon", "kadro", "öğrenim", "görev")):
            continue
        for row in tbl[1:12]:
            cells = [re.sub(r"\s+", " ", (c or "")).strip() for c in row]
            non_empty = [c for c in cells if c]
            if len(non_empty) < 2:
                continue
            row_text = " · ".join(non_empty[:4])
            if len(row_text) < 6 or len(row_text) > 180:
                continue
            quota = 1
            for c in non_empty:
                if c.isdigit() and 1 <= int(c) <= 9999:
                    quota = int(c)
                    break
            positions.append({"title": non_empty[0][:90], "summary": row_text, "quota": quota})
    return positions[:15]


def parse_pdf_requirements(full_text: str, tables: list[list[list[str | None]]], title: str, detail_url: str) -> dict[str, Any]:
    """PDF tam metni ve tablolarından tüm filtre alanlarını üretir."""
    lower = _norm_tr(full_text)
    kpss_required, kpss_reqs = extract_kpss_info(full_text)
    has_interview = extract_interview_flag(lower)
    min_age, max_age = extract_age_bounds(lower)
    min_height = extract_height_cm(lower)
    licenses = extract_licenses(full_text)
    certs = extract_certificates(lower)
    edus = extract_education_levels(lower)
    sgk_days = extract_sgk_days(lower)
    city_codes, city_names, is_nationwide = extract_cities(f"{title}\n{full_text[:2500]}")
    app_url = extract_application_url(full_text, detail_url)
    positions = extract_sub_positions(tables)

    requires_disabled = "engelli" in _norm_tr(title) or "ekpss" in lower
    requires_security = "güvenlik kimlik kartı" in lower or "özel güvenlik" in _norm_tr(title)
    requires_student = True if re.search(r"aktif\s*(?:olarak\s*)?öğrenci\s*(?:olmak|bulunmak)", lower) else None

    gender = None
    if re.search(r"yalnızca\s*erkek|sadece\s*erkek", lower):
        gender = "erkek"
    elif re.search(r"yalnızca\s*kadın|sadece\s*kadın", lower):
        gender = "kadin"

    first_kpss = next(iter(kpss_reqs.items()), (None, None))
    clean_summary = re.sub(r"\s+", " ", full_text[:450]).strip()

    return {
        "kpss_required": kpss_required,
        "kpss_type": first_kpss[0],
        "min_kpss_score": first_kpss[1],
        "kpss_requirements": kpss_reqs,
        "has_interview": has_interview,
        "min_age": min_age,
        "max_age": max_age,
        "min_height_cm": min_height,
        "required_gender": gender,
        "required_licenses": licenses,
        "required_certificates": certs,
        "education_levels": edus,
        "min_education": edus[0],
        "min_sgk_days": sgk_days,
        "requires_disabled": requires_disabled,
        "requires_security_card": requires_security,
        "requires_student": requires_student,
        "city_codes": city_codes,
        "city_names": city_names,
        "is_nationwide": is_nationwide,
        "application_url": app_url,
        "positions": positions,
        "summary_notes": clean_summary,
    }

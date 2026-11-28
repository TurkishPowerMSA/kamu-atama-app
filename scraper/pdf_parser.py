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
    ("onlisans", r"\b(?:ön\s*lisans|önlisans|iki\s*yıllık\s*yüksekokul)\b"),
    ("lisans", r"\b(?<!ön\s)(?<!ön)lisans\b|\b4\s*yıllık\b|\bdört\s*yıllık\b|\bfakülte(?:lerin|lerden|si)?\b|\byükseköğrenim\b"),
    ("yuksek_lisans", r"\byüksek\s*lisans\b|\btezli\s*yüksek\b"),
    ("doktora", r"\bdoktora\b"),
]

DEPT_HINTS: list[tuple[str, str]] = [
    ("Hukuk", r"\bhukuk\s*fakülte|\bhukuk\s*bölüm|\bavukatlık\s*ruhsat"),
    ("İİBF / SBF / İktisat / Maliye", r"\biktisadi\s*ve\s*idari|\bsiyasal\s*bilgiler|\bişletme\b|\bmaliye\b|\biktisat\b|\bkamu\s*yönetimi"),
    ("Mühendislik", r"\bmühendislik\s*fakülte|\bmühendislik\s*bölüm|\bbilgisayar\s*mühendis|\byazılım\s*mühendis|\binşaat\s*mühendis"),
    ("Bilişim / Bilgisayar", r"\bbilgisayar\s*programcılığ|\bbilişim\s*sistem|\byazılım\s*geliştir"),
    ("Sağlık / Hemşirelik", r"\bhemşirelik\b|\bebelik\b|\bsağlık\s*bilimleri|\btıp\s*fakülte|\beczacılık\b"),
]


def _norm_tr(text: str) -> str:
    return text.replace("İ", "i").replace("I", "ı").replace("\u0307", "").lower()


def extract_interview_flag(lower_text: str) -> bool | None:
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


def extract_kpss_info(text: str, edus: list[str]) -> tuple[bool, dict[str, float]]:
    """Tüm KPSS türlerini (P1-P121), ALES ve YDS tabanlarını çıkarır."""
    lower = _norm_tr(text)
    if re.search(r"kpss\s*(?:şartı\s*aranmamaktadır|puanı\s*olmadan|aranmaz|gerekmemektedir)", lower):
        scores: dict[str, float] = {}
        _extract_ales_yds(lower, scores)
        return False, scores

    scores = {}
    for m in re.finditer(r"\bKPSS\s*[-]?\s*P\s*0?(\d{1,3})\b", text, flags=re.I):
        ptype = f"P{int(m.group(1))}"
        tail = text[m.end() : m.end() + 100]
        score_m = re.search(r"en\s*az\s*\(?(\d{2,3}(?:[.,]\d+)?)\)?", tail, flags=re.I)
        if score_m:
            val = float(score_m.group(1).replace(",", "."))
            if 40 <= val <= 100:
                scores[ptype] = min(scores.get(ptype, 100.0), val)
        elif ptype not in scores:
            scores[ptype] = 50.0 if "en az (50)" in lower else (70.0 if int(m.group(1)) >= 4 and int(m.group(1)) <= 90 else 60.0)

    if not scores:
        generic = re.search(r"KPSS[^.\n]{0,60}?en\s*az\s*\(?(\d{2})\)?\s*puan", text, flags=re.I)
        if generic:
            val = float(generic.group(1))
            if "lise" in edus:
                scores["P94"] = val
            if "onlisans" in edus:
                scores["P93"] = val
            if "lisans" in edus:
                scores["P3"] = val

    _extract_ales_yds(lower, scores)
    kpss_required = any(k.startswith("P") for k in scores) or ("kpss" in lower and "kpss'siz" not in lower)
    return kpss_required, scores


def _extract_ales_yds(lower: str, scores: dict[str, float]) -> None:
    ales_m = re.search(r"ales[^.\n]{0,70}?(?:en\s*az\s*\(?(\d{2})\)?|(\d{2})\s*puan)", lower)
    if ales_m:
        val = float(ales_m.group(1) or ales_m.group(2))
        if 50 <= val <= 100:
            scores["_ales"] = val
    yds_m = re.search(r"(?:yds|yökdil|e-yds|yabancı\s*dil)[^.\n]{0,70}?en\s*az\s*\(?(\d{2})\)?", lower)
    if yds_m:
        val = float(yds_m.group(1))
        if 35 <= val <= 100:
            scores["_yds"] = val


def extract_age_bounds(lower: str) -> tuple[int | None, int | None]:
    min_age = None
    max_age = None
    m_min = re.search(r"(\d{2})\s*(?:\([^)]+\)\s*)?yaşını\s*(?:tamamlamış|doldurmuş)", lower)
    if m_min and 15 <= int(m_min.group(1)) <= 30:
        min_age = int(m_min.group(1))
    m_min_day = re.search(r"(\d{2})\s*(?:\([^)]+\)\s*)?yaşından\s*gün\s*almış", lower)
    if m_min_day and 15 <= int(m_min_day.group(1)) <= 30:
        min_age = max(min_age or 0, int(m_min_day.group(1)) - 1)
    m_max_exact = re.search(r"(\d{2})\s*(?:\([^)]+\)\s*)?yaşını\s*(?:bitirmemiş|doldurmamış)", lower)
    if m_max_exact and 20 <= int(m_max_exact.group(1)) <= 65:
        max_age = int(m_max_exact.group(1))
    m_max_day = re.search(r"(\d{2})\s*(?:\([^)]+\)\s*)?yaşından\s*gün\s*almamış", lower)
    if m_max_day and 20 <= int(m_max_day.group(1)) <= 65:
        max_age = min(max_age or 99, int(m_max_day.group(1)) - 1)
    return min_age, max_age


def extract_height_cm(lower: str) -> int | None:
    m = re.search(r"(?:en\s*az\s*)?(1\d{2}|20\d)\s*cm(?:\s*(?:ve\s*üzeri|boyunda|uzunluğunda))?", lower)
    if m and ("boy" in lower or "santim" in lower):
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


def extract_education_levels(lower: str, title_lower: str) -> list[str]:
    levels = [key for key, pat in EDU_PATTERNS if re.search(pat, lower, flags=re.I)]
    if "öğretim üyesi" in title_lower and "doktora" not in levels:
        levels = ["doktora"]
    elif any(k in title_lower for k in ("öğretim elemanı", "öğretim görevlisi", "araştırma görevlisi")):
        if not any(l in levels for l in ("lisans", "yuksek_lisans", "doktora")):
            levels = ["lisans", "yuksek_lisans"]
    elif any(k in title_lower for k in ("müfettiş", "kontrolör", "uzman yardımc", "kaymakam", "avukat", "mühendis", "bilişim")):
        levels = [l for l in levels if l in ("lisans", "yuksek_lisans", "doktora")] or ["lisans"]

    if not levels:
        return ["lisans"] if ("bölüm" in lower or "mezun" in lower) else ["lise"]
    return levels


def extract_departments(lower: str, title_lower: str) -> list[str]:
    depts = [name for name, pat in DEPT_HINTS if re.search(pat, lower, flags=re.I)]
    if "avukat" in title_lower and "Hukuk" not in depts:
        depts.append("Hukuk")
    if ("öğretim üyesi" in title_lower or "öğretim elemanı" in title_lower) and "Akademik / İlgili Anabilim Dalı" not in depts:
        depts.append("Akademik / İlgili Anabilim Dalı")
    if ("müfettiş" in title_lower or "kontrolör" in title_lower) and not depts:
        depts.append("Hukuk / İİBF / SBF / İlgili 4 Yıllık Fakülte")
    return depts


def extract_sgk_days(lower: str) -> int:
    m_days = re.search(r"en\s*az[^.\n]{0,30}?\((\d{3,4})\)\s*gün|\b(\d{3,4})\s*gün\s*(?:sgk|sigortalı|çalışmış)", lower)
    if m_days:
        return int(m_days.group(1) or m_days.group(2))
    m_years = re.search(r"(\d+)\s*yıl\s*(?:sgk|mesleki\s*deneyim|çalışmış)", lower)
    return int(m_years.group(1)) * 365 if m_years else 0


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


def extract_application_url(text: str) -> str:
    """Dışarıdan 404 veren ilanDetay.aspx yerine gerçek başvuru linkini veya SBB ana sayfasını döner."""
    for pat in (
        r"https?://(?:isealim)?kariyerkapisi\.[a-z.]+[^\s)\"'>]*",
        r"https?://esube\.iskur\.gov\.tr[^\s)\"'>]*",
        r"https?://[a-z0-9.-]+\.(?:gov|edu|bel)\.tr[^\s)\"'>]*",
    ):
        for m in re.finditer(pat, text, flags=re.I):
            url = m.group(0).rstrip(".,;)")
            if "ilandetay.aspx" not in url.lower():
                return url
    return "https://kamuilan.sbb.gov.tr/"


def extract_sub_positions(tables: list[list[list[str | None]]]) -> list[dict[str, Any]]:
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
            quota = next((int(c) for c in non_empty if c.isdigit() and 1 <= int(c) <= 9999), 1)
            positions.append({"title": non_empty[0][:90], "summary": row_text, "quota": quota})
    return positions[:15]


def clean_pdf_summary(full_text: str, max_chars: int = 8000) -> str:
    raw = re.sub(r"[ \t]+", " ", full_text)
    raw = re.sub(r"\n{3,}", "\n\n", raw)
    lines = [ln.strip() for ln in raw.splitlines() if ln.strip()]
    merged: list[str] = []
    for ln in lines:
        if merged and len(ln) < 28 and not re.match(r"^(\d+[\.\)]|[IVX]+\s*-|[a-zçğıöşü]\)|-|\*)", ln):
            merged[-1] = f"{merged[-1]} {ln}"
        else:
            merged.append(ln)
    return "\n".join(merged)[:max_chars]


def parse_pdf_requirements(full_text: str, tables: list[list[list[str | None]]], title: str, detail_url: str) -> dict[str, Any]:
    lower = _norm_tr(full_text)
    title_low = _norm_tr(title)
    edus = extract_education_levels(lower, title_low)
    kpss_required, kpss_reqs = extract_kpss_info(full_text, edus)
    min_age, max_age = extract_age_bounds(lower)
    depts = extract_departments(lower, title_low)
    positions = extract_sub_positions(tables)
    city_codes, city_names, is_nationwide = extract_cities(f"{title}\n{full_text[:2500]}")
    requires_residence = bool(re.search(r"ikamet\s*(?:ediyor\s*olmak|şartı|etmek)", lower)) and not is_nationwide
    requires_military = bool(re.search(r"askerlik(?:le|\s*ile)\s*ilişiği\s*(?:bulunmamak|olmamak)", lower))

    meta = {
        "_meta": True,
        "departments": depts,
        "residence": requires_residence,
        "military": requires_military,
        "ai_verified": False,
    }
    numeric_kpss = {k: v for k, v in kpss_reqs.items() if k.startswith("P")}
    rank_order = {"ilkokul": 1, "lise": 2, "onlisans": 3, "lisans": 4, "yuksek_lisans": 5, "doktora": 6}
    min_edu = min(edus, key=lambda x: rank_order.get(x, 4))

    return {
        "kpss_required": kpss_required,
        "kpss_type": next(iter(numeric_kpss), None),
        "min_kpss_score": min(numeric_kpss.values()) if numeric_kpss else None,
        "kpss_requirements": kpss_reqs,
        "has_interview": extract_interview_flag(lower),
        "min_age": min_age,
        "max_age": max_age,
        "min_height_cm": extract_height_cm(lower),
        "required_gender": "erkek" if "yalnızca erkek" in lower else ("kadin" if "yalnızca kadın" in lower else None),
        "required_licenses": extract_licenses(full_text),
        "required_certificates": [name for name, pat in CERT_PATTERNS if re.search(pat, lower, flags=re.I)],
        "education_levels": edus,
        "min_education": min_edu,
        "min_sgk_days": extract_sgk_days(lower),
        "requires_disabled": "engelli" in title_low or "ekpss" in lower,
        "requires_security_card": "güvenlik kimlik kartı" in lower or "özel güvenlik" in title_low,
        "requires_student": True if re.search(r"aktif\s*(?:olarak\s*)?öğrenci\s*(?:olmak|bulunmak)", lower) else None,
        "city_codes": city_codes,
        "city_names": city_names,
        "is_nationwide": is_nationwide,
        "application_url": extract_application_url(full_text),
        "positions": [meta, *positions],
        "summary_notes": clean_pdf_summary(full_text),
    }

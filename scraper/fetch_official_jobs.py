"""kamuilan.sbb.gov.tr canlı kamu ilanlarını ve PDF detaylarını çeken tarayıcı."""

from __future__ import annotations

import hashlib
import html as html_mod
import json
import logging
import os
import re
import subprocess
import tempfile
import urllib.request
from datetime import date, timedelta
from pathlib import Path
from typing import Any

import fitz

from pdf_parser import parse_pdf_requirements

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s | %(levelname)s | %(module)s | %(funcName)s | %(message)s",
)
logger = logging.getLogger("kamuilan_scraper")

BASE_URL = "https://kamuilan.sbb.gov.tr/"
CURL_BIN = "curl.exe" if os.name == "nt" else "curl"
TR_MONTHS = {
    "ocak": 1, "şubat": 2, "mart": 3, "nisan": 4, "mayıs": 5, "haziran": 6,
    "temmuz": 7, "ağustos": 8, "eylül": 9, "ekim": 10, "kasım": 11, "aralık": 12,
}


def parse_tr_date_range(text: str, ref_year: int) -> tuple[date, date]:
    """'27 Kasım - 14 Aralık' metninden başlangıç/bitiş tarihi üretir."""
    matches = re.findall(
        r"(\d{1,2})\s+(ocak|şubat|mart|nisan|mayıs|haziran|temmuz|ağustos|eylül|ekim|kasım|aralık)",
        text.lower(),
    )
    today = date.today()
    if len(matches) >= 2:
        d1, m1 = int(matches[0][0]), TR_MONTHS[matches[0][1]]
        d2, m2 = int(matches[1][0]), TR_MONTHS[matches[1][1]]
        y1 = ref_year
        y2 = ref_year + 1 if m2 < m1 else ref_year
        return date(y1, m1, d1), date(y2, m2, d2)
    if len(matches) == 1:
        d1, m1 = int(matches[0][0]), TR_MONTHS[matches[0][1]]
        return date(ref_year, m1, d1), date(ref_year, m1, d1)
    return today, today + timedelta(days=14)


def infer_category(title: str) -> str:
    low = title.replace("İ", "i").replace("I", "ı").lower()
    if "öğretim" in low or "akademik" in low or "araştırma görevlisi" in low:
        return "akademik"
    if "uzman erbaş" in low or "jandarma" in low or "polis" in low or "astsubay" in low:
        return "polis_asker"
    if "işçi" in low or "operatör" in low:
        return "isci_iskur"
    if "sözleşmeli" in low:
        return "sozlesmeli_4b"
    return "memur_4a"


def extract_quota_from_title(title: str) -> int:
    m = re.search(r"\b(\d{1,5})\s+(?:sözleşmeli|memur|öğretim|uzman|personel|işçi|alacak|adet)", title, flags=re.I)
    if m:
        return max(1, int(m.group(1)))
    m2 = re.search(r"\b(\d{1,4})\b", title)
    return max(1, int(m2.group(1))) if m2 else 1


def split_institution_and_title(raw_text: str) -> tuple[str, str]:
    cleaned = re.sub(r"\(\s*\d{1,2}\s+[A-Za-zÇĞİÖŞÜçğıöşü]+\s*-\s*\d{1,2}\s+[A-Za-zÇĞİÖŞÜçğıöşü]+\s*\)\s*$", "", raw_text).strip()
    cleaned = re.sub(r"\d{1,2}\s+[A-Za-zÇĞİÖŞÜçğıöşü]+\s*-\s*\d{1,2}\s+[A-Za-zÇĞİÖŞÜçğıöşü]+\s*$", "", cleaned).strip()
    m = re.match(r"^(.+?(?:BAŞKANLIĞI|BAKANLIĞI|ÜNİVERSİTESİ|KOMUTANLIĞI|ENSTİTÜSÜ|AJANSI|MÜDÜRLÜĞÜ|REKTÖRLÜĞÜ|KURUMU))\s+(.+)$", cleaned, flags=re.I)
    if m:
        return m.group(1).strip().title(), m.group(2).strip()
    return "Kamu Kurumu", cleaned


def fetch_kamuilan_listings(limit: int = 120) -> list[dict[str, Any]]:
    """kamuilan.sbb.gov.tr ana sayfasını ve her ilanın PDF içeriğini çeker."""
    cj = os.path.join(tempfile.gettempdir(), "kamuilan_cj.txt")
    home_file = cj + ".home.html"
    records: list[dict[str, Any]] = []
    seen_titles: set[str] = set()

    try:
        subprocess.run(
            [CURL_BIN, "-skL", "--max-time", "25", "-c", cj, "-o", home_file, BASE_URL],
            check=True,
        )
        k_html = Path(home_file).read_text(encoding="utf-8", errors="replace")
        clean = re.sub(r'<input[^>]+__VIEWSTATE[^>]*>|<script.*?</script>|<style.*?</style>', "", k_html, flags=re.I | re.S)
        links = re.findall(r'<a[^>]+href=["\']([^"\']*ilanDetay\.aspx\?kod=[^"\']+)["\'][^>]*>(.*?)</a>', clean, flags=re.I | re.S)
        logger.info("[SCRAPER][fetch_kamuilan] ✅ %d ham link bulundu", len(links))

        ref_year = date.today().year
        for href, inner in links:
            raw_txt = html_mod.unescape(re.sub(r"<[^>]+>|\s+", " ", inner)).strip()
            inst, title = split_institution_and_title(raw_txt)
            norm_key = re.sub(r"\s+", " ", f"{inst}|{title}").lower()
            if norm_key in seen_titles or len(title) < 4:
                continue
            seen_titles.add(norm_key)

            is_cancelled = "iptal ilanı" in raw_txt.lower()
            is_correction = "düzeltme ilanı" in raw_txt.lower()
            if is_cancelled:
                continue

            start_dt, end_dt = parse_tr_date_range(raw_txt, ref_year)
            logo_m = re.search(r'src=["\']([^"\']*logolar/[^"\'#]+)', inner, flags=re.I)
            logo_url = BASE_URL + logo_m.group(1).lstrip("./") if logo_m else None
            det_url = BASE_URL + html_mod.unescape(href).lstrip("/")
            ext_key = hashlib.sha256(norm_key.encode("utf-8")).hexdigest()[:24]

            pdf_path = cj + f".{ext_key}.pdf"
            parsed: dict[str, Any] = {}
            try:
                subprocess.run(
                    [CURL_BIN, "-skL", "--max-time", "15", "-b", cj, "-e", BASE_URL, "-o", pdf_path, det_url],
                    check=True,
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                )
                if Path(pdf_path).exists() and Path(pdf_path).read_bytes().startswith(b"%PDF"):
                    with fitz.open(pdf_path) as doc:
                        full_text = "\n".join(p.get_text("text") for p in doc)
                        tables: list[list[list[str | None]]] = []
                        for p in doc[:2]:
                            for tb in p.find_tables().tables:
                                tables.append(tb.extract())
                        parsed = parse_pdf_requirements(full_text, tables, f"{inst} {title}", det_url)
            except Exception as exc:
                logger.warning("[SCRAPER][pdf] ⚠️ PDF okunamadı (%s): %s", inst, exc)
            finally:
                if Path(pdf_path).exists():
                    Path(pdf_path).unlink()

            rec = {
                "id": ext_key,
                "external_key": ext_key,
                "title": title[:140],
                "institution_name": inst[:90],
                "institution_logo_url": logo_url,
                "category": infer_category(f"{inst} {title}"),
                "quota_count": extract_quota_from_title(title),
                "publish_date": start_dt.isoformat(),
                "application_start": start_dt.isoformat(),
                "application_end": end_dt.isoformat(),
                "official_source_url": BASE_URL,
                "source_name": "SBB Kamu İlan",
                "is_correction": is_correction,
                "is_cancelled": False,
                "is_active": True,
                **parsed,
            }
            records.append(rec)
            if len(records) >= limit:
                break

        logger.info("[SCRAPER][fetch_kamuilan] ✅ %d tekil aktif ilan ayrıştırıldı", len(records))
        return records
    finally:
        for p in (cj, home_file):
            if Path(p).exists():
                Path(p).unlink()


def save_outputs(records: list[dict[str, Any]]) -> None:
    snapshot_path = Path(__file__).resolve().parent.parent / "assets" / "data" / "jobs_snapshot.json"
    snapshot_path.parent.mkdir(parents=True, exist_ok=True)
    snapshot_path.write_text(json.dumps(records, ensure_ascii=False, indent=2), encoding="utf-8")
    logger.info("[SCRAPER][save_outputs] ✅ Yerel snapshot yazıldı: %s (%d ilan)", snapshot_path, len(records))

    supabase_url = os.getenv("SUPABASE_URL", "").rstrip("/")
    service_key = os.getenv("SUPABASE_SERVICE_ROLE_KEY", "")
    if not supabase_url or not service_key:
        return

    payload_rows = [{k: v for k, v in r.items() if k not in ("id", "city_names")} for r in records]
    endpoint = f"{supabase_url}/rest/v1/job_listings?on_conflict=external_key"
    req = urllib.request.Request(
        endpoint,
        data=json.dumps(payload_rows).encode("utf-8"),
        method="POST",
        headers={
            "apikey": service_key,
            "Authorization": f"Bearer {service_key}",
            "Content-Type": "application/json",
            "Prefer": "resolution=merge-duplicates",
        },
    )
    with urllib.request.urlopen(req, timeout=20) as resp:
        logger.info("[SCRAPER][save_outputs] ✅ Supabase upsert: %s", resp.status)


if __name__ == "__main__":
    data = fetch_kamuilan_listings(limit=120)
    if data:
        save_outputs(data)

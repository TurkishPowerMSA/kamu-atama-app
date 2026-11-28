"""kamuilan.sbb.gov.tr canlı kamu ilanlarını, PDF şartlarını ve kurum logolarını çeken tarayıcı."""

from __future__ import annotations

import argparse
import base64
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
from logging.handlers import RotatingFileHandler
from pathlib import Path
from typing import Any

import fitz

from ai_parser import enrich_records_with_ai
from pdf_parser import parse_pdf_requirements

LOG_DIR = Path(__file__).resolve().parent / "logs"
LOG_DIR.mkdir(parents=True, exist_ok=True)
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s | %(levelname)s | %(module)s | %(funcName)s | %(message)s",
    handlers=[
        RotatingFileHandler(LOG_DIR / "scraper.log", maxBytes=2 * 1024 * 1024, backupCount=2, encoding="utf-8"),
        logging.StreamHandler(),
    ],
)
logger = logging.getLogger("kamuilan_scraper")

BASE_URL = "https://kamuilan.sbb.gov.tr/"
DEFAULT_JOBS_DB_URL = "https://yudvukfvkakvcxpztyvk.supabase.co"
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


def tr_lower(text: str) -> str:
    """Türkçe İ/I dönüşümlerini combining dot oluşmadan küçültür."""
    return text.replace("İ", "i").replace("I", "ı").replace("\u0307", "").lower()


def tr_title(text: str) -> str:
    """Türkçe karakterlere uygun Title Case üretir."""
    words = tr_lower(text).split()
    out: list[str] = []
    for w in words:
        if not w:
            continue
        first = "İ" if w[0] == "i" else ("I" if w[0] == "ı" else w[0].upper())
        out.append(first + w[1:])
    return " ".join(out)


def split_institution_and_title(raw_text: str) -> tuple[str, str]:
    cleaned = re.sub(r"\(\s*\d{1,2}\s+[A-Za-zÇĞİÖŞÜçğıöşü]+\s*-\s*\d{1,2}\s+[A-Za-zÇĞİÖŞÜçğıöşü]+\s*\)\s*$", "", raw_text).strip()
    cleaned = re.sub(r"\d{1,2}\s+[A-Za-zÇĞİÖŞÜçğıöşü]+\s*-\s*\d{1,2}\s+[A-Za-zÇĞİÖŞÜçğıöşü]+\s*$", "", cleaned).strip()
    m = re.match(r"^(.+?(?:BAŞKANLIĞI|BAKANLIĞI|ÜNİVERSİTESİ|KOMUTANLIĞI|ENSTİTÜSÜ|AJANSI|MÜDÜRLÜĞÜ|REKTÖRLÜĞÜ|KURUMU))\s+(.+)$", cleaned, flags=re.I)
    if m:
        return tr_title(m.group(1).strip()), m.group(2).strip()
    return "Kamu Kurumu", cleaned


def enrich_short_title(title: str, quota: int, parsed: dict[str, Any]) -> str:
    """'2 ALACAK' gibi eksik anons başlıklarını PDF özetinden tamamlar."""
    low = tr_lower(title).strip()
    if not re.match(r"^\d+\s+alacak$", low):
        return title[:140]
    notes = (parsed.get("summary_notes") or "").strip()
    m = re.search(
        r"([A-ZÇĞİÖŞÜ0-9/\-\s]{4,70}?(?:PERSONELİ|MEMURU|UZMANI|MÜHENDİSİ|TEKNİKERİ|ÖĞRETİM\s+ÜYESİ|ÖĞRETİM\s+ELEMANI|İŞÇİ|ADAYI))\s+(?:ALIM|SINAV)\s+İLANI",
        notes,
    )
    if m:
        role_part = re.sub(r"\s+", " ", m.group(1)).strip()
        # Kurum adı başını kırpıp sadece kadro unvanını al
        for kw in ("ÜNİVERSİTESİ", "ENSTİTÜSÜ", "BAKANLIĞI", "BAŞKANLIĞI", "REKTÖRLÜĞÜ"):
            if kw in role_part:
                role_part = role_part.split(kw, 1)[1].strip()
        role_part = re.sub(r"^\([^)]+\)\s*", "", role_part).strip()
        if len(role_part) >= 4:
            return f"{quota} {role_part} ALACAK"[:140]
    return title[:140]


def _download_logo_b64(cj: str, logo_src: str, tmp_dir: str, logos_dir: Path | None) -> tuple[str | None, str | None]:
    """Kurum logosunu oturum çereziyle indirip base64 ve dosya adını döner."""
    filename = Path(logo_src.split("?")[0]).name
    if not re.match(r"^[a-zA-Z0-9_.-]+\.(png|jpg|jpeg|webp)$", filename, flags=re.I):
        return None, None
    remote_url = BASE_URL + logo_src.lstrip("./")
    local_tmp = Path(tmp_dir) / f"logo_{filename}"
    try:
        subprocess.run(
            [CURL_BIN, "-skL", "--max-time", "10", "-b", cj, "-e", BASE_URL, "-o", str(local_tmp), remote_url],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        raw = local_tmp.read_bytes()
        if len(raw) < 100:
            return None, None
        if logos_dir is not None:
            logos_dir.mkdir(parents=True, exist_ok=True)
            (logos_dir / filename).write_bytes(raw)
        return filename, base64.b64encode(raw).decode("ascii")
    except Exception as exc:
        logger.warning("[SCRAPER][logo] ⚠️ Logo indirilemedi (%s): %s", filename, exc)
        return None, None
    finally:
        if local_tmp.exists():
            local_tmp.unlink()


def fetch_kamuilan_listings(
    limit: int = 150,
    logos_dir: Path | None = None,
    supabase_url: str = DEFAULT_JOBS_DB_URL,
) -> tuple[list[dict[str, Any]], dict[str, str]]:
    """kamuilan.sbb.gov.tr ana sayfasını, PDF içeriğini ve logoları çeker."""
    tmp_dir = tempfile.mkdtemp(prefix="kamuilan_")
    cj = os.path.join(tmp_dir, "cookies.txt")
    home_file = os.path.join(tmp_dir, "home.html")
    records: list[dict[str, Any]] = []
    logos_b64: dict[str, str] = {}
    seen_titles: set[str] = set()

    try:
        subprocess.run([CURL_BIN, "-skL", "--max-time", "25", "-c", cj, "-o", home_file, BASE_URL], check=True)
        k_html = Path(home_file).read_text(encoding="utf-8", errors="replace")
        clean = re.sub(r'<input[^>]+__VIEWSTATE[^>]*>|<script.*?</script>|<style.*?</style>', "", k_html, flags=re.I | re.S)
        links = re.findall(r'<a[^>]+href=["\']([^"\']*ilanDetay\.aspx\?kod=[^"\']+)["\'][^>]*>(.*?)</a>', clean, flags=re.I | re.S)
        logger.info("[SCRAPER][fetch_kamuilan] ✅ %d ham link bulundu", len(links))

        ref_year = date.today().year
        for href, inner in links:
            raw_txt = html_mod.unescape(re.sub(r"<[^>]+>|\s+", " ", inner)).strip()
            inst, title = split_institution_and_title(raw_txt)
            norm_key = tr_lower(re.sub(r"\s+", " ", f"{inst}|{title}"))
            if norm_key in seen_titles or len(title) < 4:
                continue
            seen_titles.add(norm_key)

            raw_tr_low = tr_lower(raw_txt)
            if "iptal ilanı" in raw_tr_low or "iptal ilani" in raw_tr_low or tr_lower(title).startswith("iptal"):
                continue
            is_correction = "düzeltme ilanı" in raw_tr_low or "düzeltme ilani" in raw_tr_low
            start_dt, end_dt = parse_tr_date_range(raw_txt, ref_year)
            logo_m = re.search(r'src=["\']([^"\']*logolar/[^"\'#]+)', inner, flags=re.I)

            logo_public_url: str | None = None
            if logo_m:
                fname = Path(logo_m.group(1).split("?")[0]).name
                if fname not in logos_b64:
                    dl_name, b64 = _download_logo_b64(cj, logo_m.group(1), tmp_dir, logos_dir)
                    if dl_name and b64:
                        logos_b64[dl_name] = b64
                if fname in logos_b64:
                    logo_public_url = f"{supabase_url.rstrip('/')}/storage/v1/object/public/logos/{fname}"
                elif logos_dir is not None and (logos_dir / fname).exists():
                    logo_public_url = f"/logos/{fname}"

            det_url = BASE_URL + html_mod.unescape(href).lstrip("/")
            ext_key = hashlib.sha256(norm_key.encode("utf-8")).hexdigest()[:24]
            pdf_path = os.path.join(tmp_dir, f"{ext_key}.pdf")
            parsed: dict[str, Any] = {}
            scan_images: list[str] = []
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
                        for p in doc[:3]:
                            for tb in p.find_tables().tables:
                                tables.append(tb.extract())
                        parsed = parse_pdf_requirements(full_text, tables, f"{inst} {title}", det_url)
                        if len(full_text.strip()) < 80:
                            for p in doc[:3]:
                                pix = p.get_pixmap(dpi=130)
                                scan_images.append(base64.b64encode(pix.tobytes("png")).decode("ascii"))
            except Exception as exc:
                logger.warning("[SCRAPER][pdf] ⚠️ PDF okunamadı (%s): %s", inst, exc)
            finally:
                if Path(pdf_path).exists():
                    Path(pdf_path).unlink()

            quota = extract_quota_from_title(title)
            final_title = enrich_short_title(title, quota, parsed)
            rec = {
                "id": ext_key,
                "external_key": ext_key,
                "title": final_title,
                "institution_name": inst[:90],
                "institution_logo_url": logo_public_url,
                "category": infer_category(f"{inst} {final_title}"),
                "quota_count": quota,
                "publish_date": start_dt.isoformat(),
                "application_start": start_dt.isoformat(),
                "application_end": end_dt.isoformat(),
                "official_source_url": BASE_URL,
                "source_name": "SBB Kamu İlan",
                "is_correction": is_correction,
                "is_cancelled": False,
                "is_active": True,
                **parsed,
                **({"_scan_images": scan_images} if scan_images else {}),
            }
            records.append(rec)
            logger.info("[SCRAPER][%d] ✅ %s — %s", len(records), inst[:30], final_title[:55])
            if len(records) >= limit:
                break

        logger.info("[SCRAPER][fetch_kamuilan] ✅ %d tekil aktif ilan + %d logo çekildi", len(records), len(logos_b64))
        return records, logos_b64
    finally:
        for entry in Path(tmp_dir).glob("*"):
            entry.unlink(missing_ok=True)
        Path(tmp_dir).rmdir()


def _post_json(url: str, payload: dict[str, Any], headers: dict[str, str]) -> dict[str, Any]:
    req = urllib.request.Request(url, data=json.dumps(payload).encode("utf-8"), method="POST", headers=headers)
    with urllib.request.urlopen(req, timeout=45) as resp:
        return json.loads(resp.read().decode("utf-8"))


def save_outputs(records: list[dict[str, Any]], logos_b64: dict[str, str]) -> None:
    snapshot_out = os.getenv("SNAPSHOT_OUT")
    snapshot_path = Path(snapshot_out) if snapshot_out else LOG_DIR / "last_snapshot.json"
    snapshot_path.parent.mkdir(parents=True, exist_ok=True)
    snapshot_path.write_text(json.dumps(records, ensure_ascii=False, indent=2), encoding="utf-8")
    logger.info("[SCRAPER][save_outputs] ✅ Önbellek log yazıldı: %s (%d ilan)", snapshot_path, len(records))

    supabase_url = os.getenv("SUPABASE_URL", DEFAULT_JOBS_DB_URL).rstrip("/")
    sync_key = os.getenv("SCRAPER_SYNC_KEY", "")
    service_key = os.getenv("SUPABASE_SERVICE_ROLE_KEY", "")
    payload_rows = [{k: v for k, v in r.items() if k not in ("id", "city_names", "_scan_images")} for r in records]

    if sync_key:
        fn_url = f"{supabase_url}/functions/v1/sync-jobs"
        hdrs = {"Content-Type": "application/json", "x-sync-key": sync_key}
        logo_items = list(logos_b64.items())
        for i in range(0, len(logo_items), 15):
            chunk_logos = dict(logo_items[i : i + 15])
            _post_json(fn_url, {"jobs": [], "logos": chunk_logos}, hdrs)
        res = _post_json(fn_url, {"jobs": payload_rows, "logos": {}}, hdrs)
        logger.info("[SCRAPER][save_outputs] ✅ Edge sync tamamlandı: %s", res)
        return

    if service_key:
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
            logger.info("[SCRAPER][save_outputs] ✅ Supabase doğrudan upsert: %s", resp.status)


if __name__ == "__main__":
    env_file = Path(__file__).resolve().parent / ".env"
    if env_file.exists():
        for ln in env_file.read_text(encoding="utf-8-sig").splitlines():
            if "=" in ln and not ln.strip().startswith("#"):
                k, v = ln.split("=", 1)
                os.environ.setdefault(k.strip(), v.strip())

    parser = argparse.ArgumentParser()
    parser.add_argument("--sample", type=int, default=0, help="Test amacli yalnizca N ilan cekip ekrana basar")
    parser.add_argument("--force-ai", action="store_true", help="Tum ilanlari yeniden AI ile analiz eder")
    args = parser.parse_args()

    raw_logos = os.getenv("LOGOS_OUT_DIR")
    logos_dir = Path(raw_logos) if raw_logos else None
    sb_url = os.getenv("SUPABASE_URL", DEFAULT_JOBS_DB_URL)
    max_items = args.sample if args.sample > 0 else 150
    data, logos = fetch_kamuilan_listings(limit=max_items, logos_dir=logos_dir, supabase_url=sb_url)
    if data:
        enrich_records_with_ai(data, force_all=args.force_ai)
        if args.sample > 0:
            for item in data:
                print(json.dumps({
                    "title": item["title"],
                    "inst": item["institution_name"],
                    "edu": item["education_levels"],
                    "kpss": item["kpss_requirements"],
                    "app_url": item["application_url"],
                    "meta": item["positions"][0] if item.get("positions") else {},
                }, ensure_ascii=False))
        else:
            save_outputs(data, logos)

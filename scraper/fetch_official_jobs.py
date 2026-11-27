"""Resmî kamu kaynaklarından ilan özetlerini toplayıp Supabase'e aktaran modül."""

from __future__ import annotations

import hashlib
import json
import logging
import os
import re
import urllib.error
import urllib.request
from datetime import date, timedelta
from pathlib import Path
from typing import Any

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s | %(levelname)s | %(module)s | %(funcName)s | %(message)s",
)
logger = logging.getLogger("official_job_scraper")

RESMI_GAZETE_ILAN_URL = "https://www.resmigazete.gov.tr/ilanlar/eskiilanlar/{year}/{month}/{date_str}-4.htm"
REQUEST_TIMEOUT_SEC = 15


def build_resmi_gazete_url(target_date: date) -> str:
    """Belirtilen tarih için Resmî Gazete Çeşitli İlanlar URL'sini üretir."""
    return RESMI_GAZETE_ILAN_URL.format(
        year=target_date.strftime("%Y"),
        month=target_date.strftime("%m"),
        date_str=target_date.strftime("%Y%m%d"),
    )


def fetch_html(url: str) -> str | None:
    """Verilen resmî sayfayı zaman aşımı ve hata yakalama ile indirir."""
    req = urllib.request.Request(
        url,
        headers={"User-Agent": "KamuAtamaAppBot/1.0 (+public-official-announcements)"},
    )
    try:
        with urllib.request.urlopen(req, timeout=REQUEST_TIMEOUT_SEC) as resp:
            raw = resp.read()
            encoding = resp.headers.get_content_charset() or "windows-1254"
            logger.info("[SCRAPER][fetch_html] ✅ başarılı — %s (%d bayt)", url, len(raw))
            return raw.decode(encoding, errors="replace")
    except urllib.error.HTTPError as exc:
        logger.warning("[SCRAPER][fetch_html] ⚠️ HTTP %s — %s", exc.code, url)
        return None
    except Exception as exc:
        logger.error("[SCRAPER][fetch_html] ❌ hata — %s: %s", url, exc)
        return None


def extract_announcements(html: str, source_url: str, publish_day: date) -> list[dict[str, Any]]:
    """HTML içinden personel / memur / sözleşmeli alım başlıklarını ayıklar."""
    text_blocks = re.findall(r"<p[^>]*>(.*?)</p>", html, flags=re.IGNORECASE | re.DOTALL)
    keywords = ("personel alım", "memur alım", "sözleşmeli", "kadro", "akademik", "işçi alım")
    items: list[dict[str, Any]] = []
    seen_keys: set[str] = set()

    for block in text_blocks:
        clean = re.sub(r"<[^>]+>", " ", block)
        clean = re.sub(r"\s+", " ", clean).strip()
        lower = clean.lower()
        if len(clean) < 25 or not any(k in lower for k in keywords):
            continue

        title = clean[:120]
        ext_key = hashlib.sha256(f"{source_url}|{title}".encode("utf-8")).hexdigest()[:24]
        if ext_key in seen_keys:
            continue
        seen_keys.add(ext_key)

        category = "sozlesmeli_4b" if "sözleşmeli" in lower else (
            "akademik" if "akademik" in lower or "üniversite" in lower else "memur_4a"
        )
        items.append({
            "external_key": ext_key,
            "title": title,
            "institution_name": title.split(":")[0][:80] if ":" in title else "Kamu Kurumu",
            "category": category,
            "city_codes": [],
            "is_nationwide": True,
            "quota_count": 1,
            "publish_date": publish_day.isoformat(),
            "application_end": (publish_day + timedelta(days=14)).isoformat(),
            "min_education": "lise",
            "official_source_url": source_url,
            "source_name": "Resmî Gazete",
            "summary_notes": clean[:500],
            "is_active": True,
        })

    logger.info("[SCRAPER][extract_announcements] ✅ %d ilan adayı çıkarıldı", len(items))
    return items


def upsert_to_supabase(records: list[dict[str, Any]]) -> None:
    """Kayıtları Supabase REST API üzerinden external_key ile günceller/ekler."""
    supabase_url = os.getenv("SUPABASE_URL", "").rstrip("/")
    service_key = os.getenv("SUPABASE_SERVICE_ROLE_KEY", "")
    if not supabase_url or not service_key:
        out_path = Path(__file__).with_name("preview_jobs.json")
        out_path.write_text(json.dumps(records, ensure_ascii=False, indent=2), encoding="utf-8")
        logger.info("[SCRAPER][upsert_to_supabase] ⚠️ Env eksik, önizleme yazıldı: %s", out_path)
        return

    endpoint = f"{supabase_url}/rest/v1/job_listings?on_conflict=external_key"
    payload = json.dumps(records).encode("utf-8")
    req = urllib.request.Request(
        endpoint,
        data=payload,
        method="POST",
        headers={
            "apikey": service_key,
            "Authorization": f"Bearer {service_key}",
            "Content-Type": "application/json",
            "Prefer": "resolution=merge-duplicates",
        },
    )
    with urllib.request.urlopen(req, timeout=REQUEST_TIMEOUT_SEC) as resp:
        logger.info("[SCRAPER][upsert_to_supabase] ✅ Supabase yanıtı: %s", resp.status)


def main() -> None:
    today = date.today()
    all_records: list[dict[str, Any]] = []
    for delta in (0, 1):
        day = today - timedelta(days=delta)
        url = build_resmi_gazete_url(day)
        html = fetch_html(url)
        if html:
            all_records.extend(extract_announcements(html, url, day))

    if all_records:
        upsert_to_supabase(all_records)
    else:
        logger.info("[SCRAPER][main] ⚠️ Yeni eşleşen ilan bulunamadı.")


if __name__ == "__main__":
    main()

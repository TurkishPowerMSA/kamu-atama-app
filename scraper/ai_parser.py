"""Ücretsiz Google Gemini Flash API ile tam PDF metnini ve taranmış görselleri analiz eder."""

from __future__ import annotations

import json
import logging
import os
import time
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any

logger = logging.getLogger("kamuilan_scraper")

GEMINI_MODELS = (
    "gemini-3.5-flash-lite",
    "gemini-3.1-flash-lite",
    "gemini-3.5-flash",
    "gemini-flash-lite-latest",
    "gemini-3.6-flash",
)
CACHE_PATH = Path(__file__).resolve().parent / "logs" / "ai_cache.json"

PROMPT_HEADER = (
    "Türk kamu ilanı PDF içeriklerini eksiksiz analiz et. SADECE geçerli JSON dizisi döndür.\n"
    "Şema (her eleman):\n"
    "{\n"
    '  "external_key": "string",\n'
    '  "education_levels": ["ilkokul|lise|onlisans|lisans|yuksek_lisans|doktora"],\n'
    '  "departments": ["Özel bölüm/fakülte varsa ekle; tüm bölümlere açıksa []"],\n'
    '  "kpss_required": true/false,\n'
    '  "kpss_requirements": {"P94": 60, "P3": 70, "_ales": 70, "_yds": 70},\n'
    '  "has_interview": true/false/null,\n'
    '  "min_age": int/null,\n'
    '  "max_age": int/null,\n'
    '  "min_height_cm": int/null,\n'
    '  "required_gender": "erkek|kadin|null",\n'
    '  "required_licenses": ["B","C","D"],\n'
    '  "required_certificates": ["SRC-2","İlk Yardım","Hijyen Belgesi","Yabancı Dil Belgesi"],\n'
    '  "min_sgk_days": int,\n'
    '  "requires_disabled": true/false,\n'
    '  "requires_security_card": true/false,\n'
    '  "requires_residence": true/false,\n'
    '  "highlights": ["Gereksiz kanun terimleri olmadan 5-7 kısa Türkçe önemli şart maddesi (KPSS, eğitim, yaş, başvuru tarihi/yeri vb.)"],\n'
    '  "extracted_text": "Görsel PDF ise okunan özet/tam metin, metin zaten verilmişse boş bırak",\n'
    '  "positions": [{"title":"Kadro","quota":1,"education":"lise|onlisans|lisans|yuksek_lisans|doktora","kpss_type":"P94|null","min_kpss":60,"departments":[]}]\n'
    "}\n"
    "Kurallar: Askerlik şartını dikkate alma. Öğretim Üyesi/Elemanı/Akademik ilanlara KPSS'siz gibi davranma (kpss_required=false olsa bile _ales/_yds ekle). "
    "Müfettiş/Kontrolör/Kaymakam/Uzman Yrd./Avukat kesinlikle lisans; Öğretim Üyesi doktora. Çok kadrolu ilanlarda Lise/Önlisans/Lisans kadrolarının TÜMÜNÜ positions dizisine yaz.\n\n"
)


def load_ai_cache() -> dict[str, Any]:
    if not CACHE_PATH.exists():
        return {}
    try:
        return json.loads(CACHE_PATH.read_text(encoding="utf-8"))
    except Exception:
        return {}


def save_ai_cache(cache: dict[str, Any]) -> None:
    CACHE_PATH.parent.mkdir(parents=True, exist_ok=True)
    CACHE_PATH.write_text(json.dumps(cache, ensure_ascii=False, indent=2), encoding="utf-8")


def _call_gemini(parts: list[dict[str, Any]], api_keys: list[str]) -> list[dict[str, Any]] | None:
    body = json.dumps({
        "contents": [{"parts": parts}],
        "generationConfig": {"responseMimeType": "application/json", "temperature": 0.1},
    }).encode("utf-8")

    for key_idx, api_key in enumerate(api_keys, start=1):
        for model in GEMINI_MODELS:
            url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"
            req = urllib.request.Request(
                url,
                data=body,
                method="POST",
                headers={"Content-Type": "application/json", "x-goog-api-key": api_key},
            )
            try:
                with urllib.request.urlopen(req, timeout=50) as resp:
                    res = json.loads(resp.read().decode("utf-8"))
                txt = res["candidates"][0]["content"]["parts"][0]["text"]
                parsed = json.loads(txt)
                if isinstance(parsed, list):
                    return parsed
                if isinstance(parsed, dict):
                    return [parsed]
            except urllib.error.HTTPError as err:
                if err.code in (429, 403, 503):
                    logger.warning("[AI][gemini] ⚠️ Key#%d %s limiti/yoğun (%s), sonraki modele geçiliyor...", key_idx, model, err.code)
                    continue
                if err.code == 404:
                    continue
                logger.warning("[AI][gemini] ⚠️ HTTP %s (%s)", err.code, model)
                continue
            except Exception as exc:
                logger.warning("[AI][gemini] ⚠️ AI okuma hatası (%s), sonraki modele geçiliyor: %s", model, exc)
                continue
    return None


def _merge_ai_record(rec: dict[str, Any], ai: dict[str, Any]) -> None:
    valid_edus = {"ilkokul", "lise", "onlisans", "lisans", "yuksek_lisans", "doktora"}
    edus = [e for e in (ai.get("education_levels") or []) if e in valid_edus]
    if edus:
        rec["education_levels"] = edus
        rank = {"ilkokul": 1, "lise": 2, "onlisans": 3, "lisans": 4, "yuksek_lisans": 5, "doktora": 6}
        rec["min_education"] = min(edus, key=lambda x: rank.get(x, 4))

    if isinstance(ai.get("kpss_required"), bool):
        rec["kpss_required"] = ai["kpss_required"]
    kpss_raw = ai.get("kpss_requirements") or {}
    if isinstance(kpss_raw, dict):
        cleaned = {
            str(k): float(v)
            for k, v in kpss_raw.items()
            if isinstance(v, (int, float)) and 30 <= float(v) <= 100
        }
        if cleaned:
            rec["kpss_requirements"] = cleaned
            nums = {k: v for k, v in cleaned.items() if k.startswith("P")}
            rec["kpss_type"] = next(iter(nums), None)
            rec["min_kpss_score"] = min(nums.values()) if nums else None

    for key in ("has_interview", "min_age", "max_age", "min_height_cm", "required_gender"):
        if ai.get(key) is not None:
            rec[key] = ai[key]
    for key in ("required_licenses", "required_certificates"):
        if isinstance(ai.get(key), list):
            rec[key] = [str(x) for x in ai[key]]
    if isinstance(ai.get("min_sgk_days"), int):
        rec["min_sgk_days"] = max(0, ai["min_sgk_days"])
    if isinstance(ai.get("requires_disabled"), bool):
        rec["requires_disabled"] = ai["requires_disabled"]
    if isinstance(ai.get("requires_security_card"), bool):
        rec["requires_security_card"] = ai["requires_security_card"]

    ext_txt = str(ai.get("extracted_text") or "").strip()
    if ext_txt and len((rec.get("summary_notes") or "").strip()) < 80:
        rec["summary_notes"] = ext_txt

    highlights = [str(h).strip() for h in (ai.get("highlights") or []) if str(h).strip()][:8]
    meta = {
        "_meta": True,
        "departments": [str(d) for d in (ai.get("departments") or []) if str(d).strip()],
        "residence": bool(ai.get("requires_residence", False)),
        "highlights": highlights,
        "ai_verified": True,
    }
    raw_pos = ai.get("positions")
    if isinstance(raw_pos, list) and raw_pos:
        pos_list = []
        for p in raw_pos[:25]:
            if not isinstance(p, dict):
                continue
            pos_list.append({
                "title": str(p.get("title", "Kadro"))[:90],
                "summary": f"{p.get('title', 'Kadro')} · {p.get('education', '')} · {p.get('kpss_type') or 'KPSS'}",
                "quota": int(p.get("quota") or 1),
                "education": p.get("education"),
                "kpss_type": p.get("kpss_type"),
                "min_kpss": p.get("min_kpss"),
                "departments": p.get("departments") or [],
            })
        rec["positions"] = [meta, *pos_list]
    else:
        old_pos = [p for p in (rec.get("positions") or []) if isinstance(p, dict) and not p.get("_meta")]
        rec["positions"] = [meta, *old_pos]


def _collect_api_keys() -> list[str]:
    raw_items: list[str] = []
    for var in ("GEMINI_API_KEY", "GEMINI_API_KEY_2", "GEMINI_API_KEY_3"):
        val = os.getenv(var, "").strip()
        if val:
            raw_items.extend(part.strip() for part in val.split(",") if part.strip())
    seen: set[str] = set()
    return [k for k in raw_items if not (k in seen or seen.add(k))]


def _build_batches(pending: list[dict[str, Any]]) -> list[list[dict[str, Any]]]:
    """Taranmış görsel PDF'ler ve büyük (>8000 kar) PDF'ler tekli, küçükler 4'erli paketlenir."""
    batches: list[list[dict[str, Any]]] = []
    cur: list[dict[str, Any]] = []
    cur_chars = 0
    for rec in pending:
        txt_len = len(rec.get("summary_notes") or "")
        has_img = bool(rec.get("_scan_images"))
        if has_img or txt_len > 8000:
            if cur:
                batches.append(cur)
                cur, cur_chars = [], 0
            batches.append([rec])
        else:
            if len(cur) >= 4 or cur_chars + txt_len > 24000:
                batches.append(cur)
                cur, cur_chars = [], 0
            cur.append(rec)
            cur_chars += txt_len
    if cur:
        batches.append(cur)
    return batches


def enrich_records_with_ai(records: list[dict[str, Any]], force_all: bool = False) -> int:
    api_keys = _collect_api_keys()
    if not api_keys:
        logger.info("[AI][enrich] ℹ️ GEMINI_API_KEY yok; güçlendirilmiş kural motoru ile devam ediliyor.")
        return 0

    cache = load_ai_cache()
    pending: list[dict[str, Any]] = []
    cached_applied = 0

    for rec in records:
        key = rec["external_key"]
        if not force_all and key in cache:
            _merge_ai_record(rec, cache[key])
            cached_applied += 1
        else:
            pending.append(rec)

    if cached_applied:
        logger.info("[AI][enrich] ✅ %d ilan önbellekten uygulandı", cached_applied)
    if not pending:
        return cached_applied

    batches = _build_batches(pending)
    logger.info("[AI][enrich] 🤖 %d ilan (%d paket) tam metin/görsel olarak Gemini Flash ile analiz ediliyor...", len(pending), len(batches))
    solved = 0
    for b_idx, batch in enumerate(batches):
        parts: list[dict[str, Any]] = [{"text": PROMPT_HEADER}]
        for r in batch:
            full_txt = (r.get("summary_notes") or "").strip()
            parts.append({"text": f"\n---\nKEY: {r['external_key']}\nBASLIK: {r['institution_name']} - {r['title']}\nMETIN:\n{full_txt or '(Taranmış görsel PDF aşağıda)'}"})
            for img_b64 in r.get("_scan_images") or []:
                parts.append({"inline_data": {"mime_type": "image/png", "data": img_b64}})

        res_list = _call_gemini(parts, api_keys)
        if res_list:
            by_key = {str(item.get("external_key")): item for item in res_list if isinstance(item, dict)}
            for r in batch:
                ai_item = by_key.get(r["external_key"])
                if ai_item:
                    _merge_ai_record(r, ai_item)
                    cache[r["external_key"]] = ai_item
                    solved += 1
            save_ai_cache(cache)
        if b_idx + 1 < len(batches):
            time.sleep(2.5)

    logger.info("[AI][enrich] ✅ %d yeni ilan AI ile doğrulandı", solved)
    return cached_applied + solved

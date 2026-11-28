"""Ücretsiz Google Gemini Flash API ile kamu ilanı PDF metinlerini yapısal JSON'a çevirir."""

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
    "gemini-3.6-flash",
    "gemini-3.5-flash",
    "gemini-3.5-flash-lite",
    "gemini-3.1-flash-lite",
    "gemini-flash-lite-latest",
)
CACHE_PATH = Path(__file__).resolve().parent / "logs" / "ai_cache.json"

PROMPT_HEADER = (
    "Aşağıdaki Türk kamu personeli alım ilanlarını analiz et. Her ilan için SADECE geçerli JSON dizisi döndür.\n"
    "Şema (her eleman):\n"
    "{\n"
    '  "external_key": "string",\n'
    '  "education_levels": ["ilkokul|lise|onlisans|lisans|yuksek_lisans|doktora"],\n'
    '  "departments": ["Özel bölüm/fakülte adı varsa listele; tüm bölümlere açıksa []"],\n'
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
    '  "requires_military": true/false,\n'
    '  "positions": [{"title":"Kadro","quota":1,"education":"lise|onlisans|lisans|yuksek_lisans|doktora","kpss_type":"P94|null","min_kpss":60,"departments":[]}]\n'
    "}\n"
    "Kurallar: Müfettiş/Kontrolör/Kaymakam/Uzman Yrd./Avukat kesinlikle lisans; Öğretim Üyesi doktora; "
    "Öğretim Elemanı/Görevlisi lisans/yuksek_lisans. Bölüm şartı yoksa departments=[].\n\n"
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


def _call_gemini(prompt: str, api_keys: list[str]) -> list[dict[str, Any]] | None:
    body = json.dumps({
        "contents": [{"parts": [{"text": prompt}]}],
        "generationConfig": {"responseMimeType": "application/json", "temperature": 0.1},
    }).encode("utf-8")

    for key_idx, api_key in enumerate(api_keys, start=1):
        for model in GEMINI_MODELS:
            url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"
            for attempt in range(2):
                req = urllib.request.Request(
                    url,
                    data=body,
                    method="POST",
                    headers={"Content-Type": "application/json", "x-goog-api-key": api_key},
                )
                try:
                    with urllib.request.urlopen(req, timeout=60) as resp:
                        res = json.loads(resp.read().decode("utf-8"))
                    txt = res["candidates"][0]["content"]["parts"][0]["text"]
                    parsed = json.loads(txt)
                    if isinstance(parsed, list):
                        return parsed
                    if isinstance(parsed, dict):
                        return [parsed]
                except urllib.error.HTTPError as err:
                    if err.code in (429, 403) and attempt == 0:
                        logger.warning("[AI][gemini] ⚠️ Key#%d %s limiti (%s), bekleniyor...", key_idx, model, err.code)
                        time.sleep(6)
                        continue
                    if err.code in (429, 403):
                        logger.warning("[AI][gemini] ⚠️ Key#%d limiti doldu, yedek anahtara geçiliyor...", key_idx)
                        break
                    if err.code == 404:
                        break
                    logger.warning("[AI][gemini] ⚠️ HTTP %s (%s)", err.code, model)
                    return None
                except Exception as exc:
                    logger.warning("[AI][gemini] ⚠️ AI okuma hatası (%s): %s", model, exc)
                    return None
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

    meta = {
        "_meta": True,
        "departments": [str(d) for d in (ai.get("departments") or []) if str(d).strip()],
        "residence": bool(ai.get("requires_residence", False)),
        "military": bool(ai.get("requires_military", False)),
        "ai_verified": True,
    }
    raw_pos = ai.get("positions")
    if isinstance(raw_pos, list) and raw_pos:
        pos_list = []
        for p in raw_pos[:15]:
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


def enrich_records_with_ai(records: list[dict[str, Any]], force_all: bool = False) -> int:
    """Yeni/güncellenmemiş ilanları 4'lü batchler halinde Gemini Flash'a okutur."""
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

    logger.info("[AI][enrich] 🤖 %d yeni ilan Gemini Flash ile analiz ediliyor...", len(pending))
    solved = 0
    for idx in range(0, len(pending), 4):
        batch = pending[idx : idx + 4]
        items_text = "\n---\n".join(
            f"KEY: {r['external_key']}\nBASLIK: {r['institution_name']} - {r['title']}\nMETIN:\n{(r.get('summary_notes') or '')[:4200]}"
            for r in batch
        )
        res_list = _call_gemini(PROMPT_HEADER + items_text, api_keys)
        if res_list:
            by_key = {str(item.get("external_key")): item for item in res_list if isinstance(item, dict)}
            for r in batch:
                ai_item = by_key.get(r["external_key"])
                if ai_item:
                    _merge_ai_record(r, ai_item)
                    cache[r["external_key"]] = ai_item
                    solved += 1
            save_ai_cache(cache)
        if idx + 4 < len(pending):
            time.sleep(3.5)

    logger.info("[AI][enrich] ✅ %d yeni ilan AI ile doğrulandı", solved)
    return cached_applied + solved

#!/usr/bin/env python3
"""Resolve Wowhead iconName for every recipe itemId/spellId and reagent itemId in
data.json (schema v2 or v1) and save into icon_map.json.
Keys:
  "<itemId>"        -> "inv_..."
  "spell:<spellId>" -> "inv_..."
Run `python push.py --convert-only` afterward to enrich data.json.
"""
import json
import re
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent
DATA = ROOT / "data.json"
OUT = ROOT / "icon_map.json"
UA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"


def fetch_wowhead_icon(kind: str, id_: int):
    """Try classic Wowhead first, then retail Wowhead, for item or spell."""
    urls = [
        f"https://www.wowhead.com/classic/{kind}={id_}",
        f"https://www.wowhead.com/{kind}={id_}",
    ]
    for url in urls:
        try:
            html = subprocess.run(
                ["curl", "-sL", "-H", f"User-Agent: {UA}", "--max-time", "15", url],
                capture_output=True, text=True, encoding="utf-8", errors="replace",
            ).stdout
            # Primary: og:image / image_src meta tag
            m = re.search(
                r'https://wow\.zamimg\.com/images/wow/icons/large/([a-z0-9_]+)\.jpg',
                html,
                re.IGNORECASE,
            )
            if m:
                icon = m.group(1).lower()
                if icon not in ("inv_misc_questionmark",):
                    return icon
            # Secondary: g_spells / g_items JSON icon field
            m2 = re.search(r'"icon"\s*:\s*"([a-z0-9_]+)"', html, re.IGNORECASE)
            if m2:
                icon = m2.group(1).lower()
                if icon not in ("inv_misc_questionmark",):
                    return icon
        except Exception as e:
            print(f"  ! {kind} {id_} failed: {e}", file=sys.stderr)
    return None


def iter_characters(d):
    if isinstance(d.get("characters"), list):
        return d["characters"]
    return [d]


def main():
    d = json.load(open(DATA, encoding="utf-8"))
    out = {}
    if OUT.exists():
        out = json.load(open(OUT, encoding="utf-8"))

    recipe_targets = []  # (key, kind, id, name)
    reagent_ids = set()

    for ch in iter_characters(d):
        for p in ch.get("professions", []):
            for r in p.get("recipes", []):
                if r.get("icon"):
                    continue
                iid = r.get("itemId")
                sid = r.get("spellId")
                rname = r.get("name", "?")
                if iid and str(iid) not in out:
                    recipe_targets.append((str(iid), "item", int(iid), rname, sid))
                elif sid and f"spell:{sid}" not in out and (not iid or str(iid) not in out):
                    recipe_targets.append((f"spell:{sid}", "spell", int(sid), rname, None))

                for g in r.get("reagents", []):
                    if g.get("itemId") and str(g["itemId"]) not in out:
                        reagent_ids.add(int(g["itemId"]))

    # Deduplicate recipe_targets by key
    seen = set()
    todo_recipes = []
    for t in recipe_targets:
        if t[0] not in seen:
            seen.add(t[0])
            todo_recipes.append(t)

    print(f"Recipes needing icon resolution: {len(todo_recipes)}")
    resolved = 0
    still_missing = []

    for idx, (key, kind, id_, rname, fallback_sid) in enumerate(todo_recipes, 1):
        icon = fetch_wowhead_icon(kind, id_)
        if not icon and fallback_sid:
            icon = fetch_wowhead_icon("spell", int(fallback_sid))
            if icon:
                key = f"spell:{fallback_sid}"
        if icon:
            out[key] = icon
            resolved += 1
            print(f"  [{idx}/{len(todo_recipes)}] {rname} ({key}) -> {icon}")
        else:
            still_missing.append((rname, key))
            print(f"  [{idx}/{len(todo_recipes)}] {rname} ({key}) -> (none)")
        time.sleep(0.25)

    OUT.write_text(json.dumps(out, indent=1, sort_keys=True), encoding="utf-8")
    print(f"\nResolved {resolved} recipe icon(s). Total icon_map entries: {len(out)}")
    if still_missing:
        print(f"Still missing ({len(still_missing)} — likely custom WoW Forever IDs):")
        for rname, key in still_missing:
            print(f"  - {rname} ({key})")


if __name__ == "__main__":
    main()

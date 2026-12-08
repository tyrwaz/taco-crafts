#!/usr/bin/env python3
"""TacoCrafts converter v2: read all characters' SavedVariables Lua -> data.json.

Scans every SavedVariables/TacoCrafts.lua under WoW Forever's WTF/Account tree,
parses each character's TacoCraftsDB (supporting both v1.0 multi-profession and
legacy v0.3 single-profession layouts), enriches item icons from forever_cache.json
and icon_map.json, and writes a clean schema v2 data.json for tyrwaz.online.
"""
import json
import re
import sys
from pathlib import Path

GAME_ROOT = Path(r"C:\Program Files (x86)\World of Warcraft\_forever_")
WTF_ACCOUNT = GAME_ROOT / "WTF" / "Account"
ROOT = Path(__file__).resolve().parent
OUTPUT = ROOT / "data.json"
ICON_CACHE_PATH = ROOT / "forever_cache.json"
ICON_MAP_PATH = ROOT / "icon_map.json"
PRIMARY_CHARACTER = "Kinato"


class LuaParseError(ValueError):
    pass


def parse_lua_literal(text: str):
    text = text.strip()
    pos = [0]
    n = len(text)

    def err(msg):
        raise LuaParseError(f"{msg} at offset {pos[0]}: ...{text[pos[0]:pos[0]+30]}")

    def skip_ws():
        while pos[0] < n:
            ch = text[pos[0]]
            if ch.isspace():
                pos[0] += 1
            elif text[pos[0]:pos[0] + 2] == "--":
                nl = text.find("\n", pos[0])
                pos[0] = n if nl == -1 else nl + 1
            else:
                break

    def parse_string():
        quote = text[pos[0]]
        pos[0] += 1
        out = []
        while True:
            if pos[0] >= n:
                err("unterminated string")
            ch = text[pos[0]]
            if ch == quote:
                pos[0] += 1
                return "".join(out)
            if ch == "\\" and pos[0] + 1 < n:
                nxt = text[pos[0] + 1]
                esc = {"n": "\n", "r": "\r", "t": "\t", "\\": "\\", '"': '"', "'": "'"}
                if nxt in esc:
                    out.append(esc[nxt])
                    pos[0] += 2
                elif nxt == "z":
                    pos[0] += 2
                    while pos[0] < n and text[pos[0]].isspace():
                        pos[0] += 1
                else:
                    out.append(nxt)
                    pos[0] += 2
                continue
            out.append(ch)
            pos[0] += 1

    def parse_number():
        m = re.match(r"-?[\d.eE+]+", text[pos[0]:])
        if not m:
            err("expected number")
        s = m.group(0)
        pos[0] += len(s)
        return float(s) if ("." in s or "e" in s.lower()) else int(s)

    def parse_table():
        pos[0] += 1  # {
        result = {}
        array_len = 0
        next_index = 1
        while True:
            skip_ws()
            if pos[0] >= n:
                err("unterminated table")
            if text[pos[0]] == "}":
                pos[0] += 1
                break
            skip_ws()
            if text[pos[0]] == "[":
                pos[0] += 1
                skip_ws()
                if text[pos[0]] in ('"', "'"):
                    key = parse_string()
                else:
                    key = parse_number()
                skip_ws()
                if pos[0] >= n or text[pos[0]] != "]":
                    err("expected ] after key")
                pos[0] += 1
                skip_ws()
                if pos[0] >= n or text[pos[0]] != "=":
                    err("expected = after key")
                pos[0] += 1
                skip_ws()
                val = parse_value()
            else:
                key = next_index
                val = parse_value()
            result[key] = val
            next_index += 1
            if isinstance(key, int) and key == array_len + 1:
                array_len = key
            skip_ws()
            if pos[0] < n and text[pos[0]] == ",":
                pos[0] += 1
            elif pos[0] < n and text[pos[0]] == "}":
                continue
        if array_len == len(result):
            return [result[i + 1] for i in range(array_len)]
        return result

    def parse_value():
        skip_ws()
        if pos[0] >= n:
            err("unexpected end")
        ch = text[pos[0]]
        if ch == "{":
            return parse_table()
        if ch in ('"', "'"):
            return parse_string()
        if ch.isdigit() or ch == "-":
            return parse_number()
        m = re.match(r"[A-Za-z_]+", text[pos[0]:])
        if m:
            w = m.group(0)
            pos[0] += len(w)
            if w == "nil":
                return None
            if w == "true":
                return True
            if w == "false":
                return False
            err(f"unsupported bare word {w!r}")
        err("unexpected char")

    return parse_value()


def primitive(v):
    if v is None:
        return None
    if isinstance(v, dict):
        return {str(k): primitive(x) for k, x in v.items() if x is not None}
    if isinstance(v, list):
        return [primitive(x) for x in v]
    return v


def infer_char_realm_from_path(path: Path):
    """Extract (character, realm) from .../<Char>-<Realm>/SavedVariables/TacoCrafts.lua."""
    try:
        folder = path.parent.parent.name
        if "-" in folder:
            char, realm = folder.split("-", 1)
            return char.strip(), realm.strip()
        return folder.strip(), ""
    except Exception:
        return None, ""


def parse_savedvar_file(path: Path):
    raw = path.read_text(encoding="utf-8", errors="replace")
    m = re.search(r"TacoCraftsDB\s*=\s*", raw)
    if not m:
        return None
    return parse_lua_literal(raw[m.end():])


def build_character_export(db, src_path: Path):
    if not isinstance(db, dict):
        return None

    meta = db.get("meta") or {}
    path_char, path_realm = infer_char_realm_from_path(src_path)
    character = meta.get("character") or path_char
    realm = meta.get("realm") or path_realm or ""
    prof_skill = db.get("professionSkill") or {}
    mats = db.get("materialsList") or []

    # Collect professions from v1.0 db.professions OR legacy v0.3 db.profession
    raw_profs = {}
    if isinstance(db.get("professions"), dict):
        for pname, p in db["professions"].items():
            if isinstance(p, dict) and p.get("recipes"):
                raw_profs[p.get("name") or pname] = p
    legacy_prof = db.get("profession")
    if isinstance(legacy_prof, dict) and legacy_prof.get("recipes"):
        pname = legacy_prof.get("name") or "Unknown"
        if pname not in raw_profs:
            raw_profs[pname] = legacy_prof

    professions = []
    for pname, prof in raw_profs.items():
        level = prof.get("level")
        max_level = prof.get("maxLevel")
        if (level is None or max_level is None) and pname in prof_skill:
            level = prof_skill[pname].get("level") or level
            max_level = prof_skill[pname].get("maxLevel") or max_level
        professions.append({
            "name": pname,
            "skillId": prof.get("skillId"),
            "level": level,
            "maxLevel": max_level,
            "secondary": bool(prof.get("isSecondary")),
            "scannedAt": prof.get("scannedAt") or meta.get("updated"),
            "recipes": [primitive(r) for r in (prof.get("recipes") or []) if isinstance(r, dict)],
        })

    # Sort primary professions first, then alphabetically
    professions.sort(key=lambda p: (p["secondary"], p["name"] or ""))

    if not professions:
        return None

    return {
        "character": character,
        "realm": realm,
        "faction": meta.get("faction"),
        "classKey": meta.get("classKey"),
        "updated": meta.get("updated"),
        "bagsUpdated": meta.get("bagsUpdated"),
        "bankUpdated": meta.get("bankUpdated"),
        "addonVersion": meta.get("addonVersion"),
        "professions": professions,
        "materials": [primitive(m) for m in mats if isinstance(m, dict) and m.get("count")],
        "professionSkill": primitive(prof_skill),
    }


_ICON_MAP = None


def _icon_map():
    global _ICON_MAP
    if _ICON_MAP is None:
        _ICON_MAP = {}
        try:
            if ICON_CACHE_PATH.exists():
                with open(ICON_CACHE_PATH, encoding="utf-8") as f:
                    for item in json.load(f):
                        if item.get("iconName") and item.get("itemId"):
                            _ICON_MAP[str(int(item["itemId"]))] = item["iconName"]
        except Exception:
            pass
        try:
            if ICON_MAP_PATH.exists():
                with open(ICON_MAP_PATH, encoding="utf-8") as f:
                    for k, v in json.load(f).items():
                        _ICON_MAP[str(k)] = v
        except Exception:
            pass
    return _ICON_MAP


def enrich_character_icons(char_data):
    imap = _icon_map()
    if not imap:
        return 0
    assigned = 0
    for p in char_data.get("professions", []):
        for r in p.get("recipes", []):
            if not r.get("icon"):
                iid = r.get("itemId")
                sid = r.get("spellId")
                found = None
                if iid is not None and str(iid) in imap:
                    found = imap[str(iid)]
                elif sid is not None and f"spell:{sid}" in imap:
                    found = imap[f"spell:{sid}"]
                if found:
                    r["icon"] = found
                    assigned += 1
            for g in r.get("reagents", []):
                if not g.get("icon") and g.get("itemId") is not None and str(g["itemId"]) in imap:
                    g["icon"] = imap[str(g["itemId"])]
                    assigned += 1
    for m in char_data.get("materials", []):
        if not m.get("icon") and m.get("itemId") is not None and str(m["itemId"]) in imap:
            m["icon"] = imap[str(m["itemId"])]
            assigned += 1
    return assigned


def discover_savedvars():
    if not WTF_ACCOUNT.exists():
        return []
    return sorted(WTF_ACCOUNT.rglob("TacoCrafts.lua"), key=lambda p: p.stat().st_mtime, reverse=True)


def convert_all():
    candidates = discover_savedvars()
    if not candidates:
        raise FileNotFoundError(
            f"No TacoCrafts.lua found under {WTF_ACCOUNT}. "
            "Open a profession in WoW Forever, then /reload or log out."
        )

    characters = []
    seen_keys = set()
    total_icons = 0

    for path in candidates:
        try:
            db = parse_savedvar_file(path)
            char_export = build_character_export(db, path)
        except Exception as e:
            print(f"Skipping {path}: {e}", file=sys.stderr)
            continue
        if not char_export:
            continue
        dedupe_key = (char_export["character"], char_export["realm"])
        if dedupe_key in seen_keys:
            continue
        seen_keys.add(dedupe_key)
        total_icons += enrich_character_icons(char_export)
        characters.append(char_export)

    if not characters:
        raise RuntimeError(
            "Found TacoCrafts SavedVariables, but none contain scanned recipes yet. "
            "Open a profession window in-game, then /reload or log out."
        )

    # Sort so primary character (Kinato) is first, then most recently updated
    characters.sort(
        key=lambda c: (
            0 if (c.get("character") or "").lower() == PRIMARY_CHARACTER.lower() else 1,
            -(c.get("updated") or 0),
            c.get("character") or "",
        )
    )

    primary = characters[0]
    latest_updated = max((c.get("updated") or 0) for c in characters)

    export = {
        "schema": 2,
        "updated": latest_updated,
        "primaryCharacter": primary["character"],
        "characters": characters,
        # Backward-compatible top-level mirror of primary character
        "character": primary["character"],
        "realm": primary["realm"],
        "faction": primary["faction"],
        "classKey": primary["classKey"],
        "professions": primary["professions"],
        "materials": primary["materials"],
        "professionSkill": primary["professionSkill"],
    }

    OUTPUT.write_text(json.dumps(export, indent=2), encoding="utf-8")
    return export, total_icons


def main():
    try:
        export, total_icons = convert_all()
    except Exception as e:
        print(f"ERROR: {e}", file=sys.stderr)
        sys.exit(2)

    print(f"Written {OUTPUT}")
    print(f"  Characters exported: {len(export['characters'])}")
    for c in export["characters"]:
        profs = ", ".join(
            f"{p['name']} ({p.get('level') or '?'}/{p.get('maxLevel') or '?'}, {len(p['recipes'])} recipes)"
            for p in c["professions"]
        )
        print(f"  - {c['character']} ({c['realm'] or 'Forever'}): {profs} | {len(c['materials'])} materials")
    print(f"  Icons enriched from cache: {total_icons}")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Unified schema check for data/gear_affixes.final.json, data/combat_balance.json,
and data/telegraph_cues.json under jam_30m / endless_reuse scope tags.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path
from typing import Any

VALID_SCOPES = {"jam_30m", "endless_reuse"}
EXPECTED_CORE_STATS = ["atk", "matk", "armor", "magic_resist"]
EXPECTED_ATTACK_TIME = {"warrior": 2.0, "archer": 0.8, "mage": 1.0, "thief": 0.5}


def _load_json(path: Path) -> dict[str, Any]:
    with path.open("r", encoding="utf-8") as handle:
        data = json.load(handle)
    if not isinstance(data, dict):
        raise ValueError(f"{path.name}: top-level JSON must be an object.")
    return data


def _check_scopes_recursive(obj: Any, source: str, errors: list[str], path: str = "") -> None:
    if isinstance(obj, dict):
        if "scope" in obj and obj["scope"] not in VALID_SCOPES:
            errors.append(f"[{source}{path}] Invalid scope '{obj['scope']}'.")
        for key, val in obj.items():
            _check_scopes_recursive(val, source, errors, f"{path}.{key}")
    elif isinstance(obj, list):
        for idx, val in enumerate(obj):
            _check_scopes_recursive(val, source, errors, f"{path}[{idx}]")


def validate_all(data_dir: Path) -> list[str]:
    errors: list[str] = []
    files = {
        "gear": data_dir / "gear_affixes.final.json",
        "combat": data_dir / "combat_balance.json",
        "telegraph": data_dir / "telegraph_cues.json",
    }
    loaded: dict[str, dict[str, Any]] = {}
    for key, path in files.items():
        if not path.is_file():
            errors.append(f"Missing required JSON file: {path}")
            continue
        try:
            loaded[key] = _load_json(path)
        except Exception as exc:  # noqa: BLE001
            errors.append(f"Failed to parse {path.name}: {exc}")

    if len(loaded) != 3:
        return errors

    gear = loaded["gear"]
    combat = loaded["combat"]
    telegraph = loaded["telegraph"]

    # 1. Shared 4-stat contract & scope tags across all 3 files
    for name, doc in (
        ("gear_affixes.final.json", gear),
        ("combat_balance.json", combat),
        ("telegraph_cues.json", telegraph),
    ):
        val_meta = doc.get("_validation", {})
        if val_meta.get("core_stats") != EXPECTED_CORE_STATS:
            errors.append(f"[{name}] _validation.core_stats must equal {EXPECTED_CORE_STATS}.")
        if set(val_meta.get("valid_scopes", [])) != VALID_SCOPES:
            errors.append(f"[{name}] _validation.valid_scopes must equal {sorted(VALID_SCOPES)}.")
        _check_scopes_recursive(doc, name, errors)

    # 2. 2-affix rules + color-coded Ring/Amulet + 4-stat coverage in gear_affixes.final.json
    rules = gear.get("affix_rules", {})
    if (
        rules.get("total_affixes") != 2
        or rules.get("fixed_baseline_count") != 1
        or rules.get("random_pool_count") != 1
    ):
        errors.append("[gear_affixes.final.json] affix_rules must enforce 2 affixes (1 fixed baseline + 1 random pool).")

    acc = gear.get("accessory_baselines", {})
    for acc_type in ("ring", "amulet"):
        colors = acc.get(acc_type, {})
        if not isinstance(colors, dict) or not colors:
            errors.append(f"[gear_affixes.final.json] Missing color-coded accessory_baselines.{acc_type}.")
        else:
            for color_key, entry in colors.items():
                if not entry.get("color_hex") or not entry.get("stat"):
                    errors.append(f"[gear_affixes.final.json] accessory_baselines.{acc_type}.{color_key} missing color_hex/stat.")

    pool_stats = {str(entry.get("stat", "")) for entry in gear.get("random_affix_pool", [])}
    missing_core = [s for s in EXPECTED_CORE_STATS if s not in pool_stats]
    if missing_core:
        errors.append(f"[gear_affixes.final.json] random_affix_pool missing core stats: {missing_core}.")

    # 3. DPS normalization & attack_time parity
    if gear.get("attack_time") != EXPECTED_ATTACK_TIME:
        errors.append(f"[gear_affixes.final.json] attack_time must equal {EXPECTED_ATTACK_TIME}.")
    dps = combat.get("dps_normalization", {})
    if dps.get("formula") != "weapon_dmg = target_dps * attack_time":
        errors.append("[combat_balance.json] dps_normalization.formula mismatch.")
    if dps.get("class_attack_time_defaults") != EXPECTED_ATTACK_TIME:
        errors.append("[combat_balance.json] dps_normalization.class_attack_time_defaults must match gear_affixes.final.json.")

    # 4. Class passives & caps
    merc = combat.get("mercenary", {})
    if float(merc.get("passive_heavy_stance", {}).get("splash_ratio", 0.0)) <= 0.0:
        errors.append("[combat_balance.json] mercenary.passive_heavy_stance.splash_ratio must be > 0.")
    if not merc.get("charged_spin"):
        errors.append("[combat_balance.json] Missing mercenary.charged_spin parameters.")
    if combat.get("thief", {}).get("base_dodge") != 0.2 or combat.get("defense_caps", {}).get("dodge_cap") != 0.6:
        errors.append("[combat_balance.json] Thief base_dodge must be 0.20 and defense_caps.dodge_cap must be 0.60.")
    if combat.get("archer", {}).get("move_speed_mult") != 1.2:
        errors.append("[combat_balance.json] Archer move_speed_mult must be 1.20.")
    if not combat.get("mage", {}).get("mana_shield", {}).get("unconditional_regen"):
        errors.append("[combat_balance.json] Mage mana_shield.unconditional_regen must be true.")

    # 5. Sustain, stage escalation & boss one-shots
    vit = combat.get("vitality", {})
    if vit.get("hp_regen_pct") != 0.01 or int(vit.get("hp_per_level_flat", 0)) <= 0:
        errors.append("[combat_balance.json] vitality must define hp_regen_pct=0.01 and hp_per_level_flat > 0.")
    if float(combat.get("stage_escalation", {}).get("dmg_ramp_per_stage", 0.0)) <= 0.0:
        errors.append("[combat_balance.json] stage_escalation.dmg_ramp_per_stage must be > 0.")
    bosses = combat.get("boss_one_shot_rules", {}).get("bosses", [])
    if not bosses or int(combat.get("boss_one_shot_rules", {}).get("min_telegraphed_lethal_per_boss", 0)) < 1:
        errors.append("[combat_balance.json] boss_one_shot_rules must define >= 1 telegraphed lethal mechanic per boss.")

    # 6. Telegraphs & boss cue parity
    ms_range = telegraph.get("normal_monster_special", {}).get("telegraph_ms", {})
    if ms_range.get("min") != 1000 or ms_range.get("max") != 2000:
        errors.append("[telegraph_cues.json] normal_monster_special.telegraph_ms must be min=1000, max=2000.")
    if telegraph.get("boss_skill_cancel_move_sec") != 3.0:
        errors.append("[telegraph_cues.json] boss_skill_cancel_move_sec must be 3.0.")
    sev = telegraph.get("severity_colors", {})
    if sev.get("heavy", {}).get("color_name") != "amber" or sev.get("lethal", {}).get("color_name") != "red":
        errors.append("[telegraph_cues.json] severity_colors must specify amber (heavy) and red (lethal).")

    cue_by_boss = {
        (c.get("boss_id"), c.get("mechanic_id")): c
        for c in telegraph.get("cues", [])
        if c.get("owner_type") == "boss"
    }
    for boss in bosses:
        pair = (boss.get("boss_id"), boss.get("mechanic_id"))
        cue = cue_by_boss.get(pair)
        if cue is None or cue.get("severity") != "lethal" or not cue.get("sfx_id"):
            errors.append(f"[telegraph_cues.json] Missing lethal audio cue for boss mechanic {pair}.")

    return errors


def main() -> int:
    repo_root = Path(__file__).resolve().parent.parent
    errors = validate_all(repo_root / "data")
    if errors:
        for err in errors:
            print(f"ERR {err}", file=sys.stderr)
        return 1
    print("OK  gear_affixes.final.json + combat_balance.json + telegraph_cues.json reconciled.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

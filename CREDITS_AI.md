# AI Tools & Asset Disclosure — Animal Shopkeeper & Dungeon Crawler (Jam 2027)

- **Project**: `animal_shop_crawler_jam2027`
- **Repository**: `https://github.com/fernandoemh/1` (`main`)
- **License Posture**: All Rights Reserved
- **Jam Window**: 2027-01-01 to 2027-01-28

This document discloses all AI-assisted tools used during development for jam compliance and submission transparency.

## Declared Tools & Roles

| Category | Tool / Model | Scope of Use | Human Authoring & Review |
| --- | --- | --- | --- |
| Sprite Generation | PixelLab (Tier 1 Apprentice) | Generating pixel-art sprite candidates from original Krita colored lineart sketches (`sketches/`). | Base poses/expressions hand-drawn in Krita; all outputs cleaned, repivoted, and packed manually in Aseprite v1.3.18.7. |
| Coding & Orchestration | Google Antigravity | Modular Godot 4 GDScript scaffolding, data schema stubs, and repository hygiene under hub-and-spoke batch direction. | Architecture, design contracts (`DESIGN.md`, `manifest.json`), review, and integration owned by project author. |
| Local LLM Fallback | `qwen2.5-coder-7b-instruct-q4_k_m.gguf` (`llama.cpp` b13880, CUDA 12.4) | Cooldown-only bounded one-shot coding/text assistance (local RTX 3070 8 GB). | Outputs reviewed and integrated manually by project author. |

## Non-AI Production Tools

- **Engine**: Godot 4
- **Sketching**: Krita (colored lineart)
- **Sprite Cleanup & Atlases**: Aseprite v1.3.18.7

## Attribution Log (Update Per Batch)

| Batch / Date | Asset or Module Path | Scope (`jam_30m` \| `endless_reuse`) | AI Tool Used | Human Review / Cleanup |
| --- | --- | --- | --- | --- |
| Batch 1 (2027-01-01) | `.gitignore`, `data/*.csv`, `src/core/csv_registry.gd`, `CREDITS_AI.md` | `jam_30m`, `endless_reuse` | Google Antigravity | Pending author review |
| Batches 2–4 (2027-01-01) | `project.godot`, `src/greybox/main.gd`, `src/greybox/main.tscn`, `src/core/csv_registry.gd`, `data/deadlines.csv` (greybox shop loop & CSV economy/quota/item cycling wiring) | `jam_30m` | Google Antigravity | Pending author review |
| Batch 5 (2027-01-01) | `data/characters.csv`, `data/characters.csv.import`, `src/core/csv_registry.gd`, `src/greybox/main.gd` (customer archetypes & preferred-tag sale multiplier) | `jam_30m` | Google Antigravity | Pending author review |
| Batch 6 (2027-01-01) | `data/haggle_rules.csv.import`, `data/characters.csv`, `data/events.csv`, `data/events.csv.import`, `src/core/csv_registry.gd`, `src/greybox/main.gd` (haggle pitch flow, character identity fields, events stub & extension hooks) | `jam_30m`, `endless_reuse` | Google Antigravity | Pending author review |
| Batch 7 (2027-01-01) | `src/greybox/main.gd`, `CREDITS_AI.md` (1152x648 HUD/panel layout fixes & F9 quick demo reset) | `jam_30m` | Google Antigravity | Pending author review |
| Batch 8 (2027-01-01) | `src/greybox/main.gd` (fixed misplaced F9 blocks & added F8 debug-events tick toggle) | `jam_30m` | Google Antigravity | Pending author review |
| Batch 9 (2027-01-01) | `tools/check_csvs.py`, `CREDITS_AI.md` (lightweight CSV & scope-tag validator for `items`, `characters`, `events`, `deadlines`) | `jam_30m`, `endless_reuse` | Google Antigravity | Pending author review |
| Batches 10–12 (2027-01-01) | `src/vfx/chameleon_lens.gdshader`, `src/core/chameleon_pet_rig.gd`, `manifest.json`, `src/greybox/dungeon.gd`, `src/greybox/dungeon.tscn`, `src/greybox/main.gd` (chameleon lens shader/rig, dungeon greybox probe, grounded pet z-order, auto-pickup loot, Space attack & Q/E/R skill stubs) | `jam_30m` | Google Antigravity | Pending author review |
| Batch 13 (2027-01-01) | `src/greybox/dungeon.gd`, `CREDITS_AI.md` (wandering swappable greybox cube monsters with HP, knockback/flash, loot cube drops & respawn cooldown) | `jam_30m` | Google Antigravity | Pending author review |
| Batch 14 (2027-01-01) | `src/core/chameleon_pet_rig.gd`, `src/greybox/dungeon.gd`, `CREDITS_AI.md` (homing/magnet loot pull toward chameleon pet rig with arrival collection) | `jam_30m` | Google Antigravity | Pending author review |
| Batch 15 (2027-01-01) | `src/core/chameleon_pet_rig.gd`, `src/greybox/dungeon.gd`, `CREDITS_AI.md` (switched loot collection to pet-gremlin homing toward stationary/bobbing drops with leash return) | `jam_30m` | Google Antigravity | Pending author review |
| Batch 16 (2027-01-01) | `src/greybox/dungeon.gd`, `CREDITS_AI.md` (chameleon treasure-detection toast pool with single-target debounce and auto-clear/fade) | `jam_30m` | Google Antigravity | Pending author review |
| Batch 17 (2027-01-01) | `src/greybox/dungeon.gd`, `CREDITS_AI.md` (Thief passive, Dash Cut [Q], Tease & Sidestep [E] shade decoy with max 1 / 3 hits / 3.0s / synced attack cadence, and Curtain Call [R] steal/damage) | `jam_30m` | Google Antigravity | Pending author review |
| Batch 18 (2027-01-01) | `data/gear_affixes.final.json`, `CREDITS_AI.md` (2-affix table with 1 baseline + 1 random pool, color-coded Ring/Amulet baselines, and class `attack_time` values) | `jam_30m`, `endless_reuse` | Google Antigravity | Pending author review |
| Batch 19 (2027-01-01) | `data/combat_balance.json`, `CREDITS_AI.md` (combat balance stub with `target_dps` normalization, Mercenary passive splash ratio, and `charged_spin` parameters) | `jam_30m`, `endless_reuse` | Google Antigravity | Pending author review |
| Batch 20 (2027-01-01) | `data/combat_balance.json`, `CREDITS_AI.md` (added `defense_caps.dodge_cap`, Thief `base_dodge=0.20`, Archer `move_speed_mult=1.20`, and Mage unconditional `mana_shield` regen fields) | `jam_30m` | Google Antigravity | Pending author review |
| Batch 21 (2027-01-01) | `data/combat_balance.json`, `CREDITS_AI.md` (added `vitality` block with `hp_per_level_flat`, `hp_regen_pct=0.01`, and `regen_mode` `"continuous"` \| `"out_of_combat"`) | `jam_30m` | Google Antigravity | Pending author review |
| Batch 22 (2027-01-01) | `data/gear_affixes.final.json`, `data/combat_balance.json`, `CREDITS_AI.md` (added `_validation` contract block confirming shared 4-stat model `atk`/`matk`/`armor`/`magic_resist` and `jam_30m`/`endless_reuse` scope tags) | `jam_30m`, `endless_reuse` | Google Antigravity | Pending author review |
| Batch 23 (2027-01-01) | `data/combat_balance.json`, `CREDITS_AI.md` (added `stage_escalation` enemy damage ramp and `boss_one_shot_rules` telegraphed lethal mechanics with counterplay tags) | `jam_30m`, `endless_reuse` | Google Antigravity | Pending author review |
| Batch 24 (2027-01-01) | `data/telegraph_cues.json`, `CREDITS_AI.md` (added telegraph cue stub with `line`/`circle`/`cone`/`ring` schemas, `heavy` vs `lethal` color rules, `lock_ratio` defaults, and monster/boss `sfx_id` slots) | `jam_30m`, `endless_reuse` | Google Antigravity | Pending author review |
| Batch 25 (2027-01-01) | `data/telegraph_cues.json`, `CREDITS_AI.md` (added `normal_monster_special.telegraph_ms` 1000–2000 ms range and `boss_skill_cancel_move_sec: 3.0`) | `jam_30m` | Google Antigravity | Pending author review |
| Batch 28 (2027-01-01) | `data/telegraph_cues.json`, `CREDITS_AI.md` (updated `_validation` schema-consistency note referencing `combat_balance.json` and `gear_affixes.final.json` under `jam_30m` / `endless_reuse`) | `jam_30m`, `endless_reuse` | Google Antigravity | Pending author review |
| Batch 29 (2027-01-01) | `data/gear_affixes.final.json`, `data/combat_balance.json`, `data/telegraph_cues.json`, `tools/check_data_schemas.py`, `CREDITS_AI.md` (reconciled 4-stat model, 2-affix/DPS/class/sustain/telegraph contracts under unified schema check) | `jam_30m`, `endless_reuse` | Google Antigravity | Pending author review |
| Batch 30 (2027-01-01) | `manifest.json`, `CREDITS_AI.md` (registered 5 `sketches/` turnaround/combined sheets under `jam_30m` with `endless_reuse: true`) | `jam_30m`, `endless_reuse` | Google Antigravity | Pending author review |
| Batch 31 (2027-01-01) | `manifest.json`, `CREDITS_AI.md` (verified all 5 `sketches/` PNGs on disk and aligned 4 turnaround `manifest.json` paths to actual `.png.png` filenames) | `jam_30m`, `endless_reuse` | Google Antigravity | Pending author review |
| Batch 32 (2027-01-01) | `DESIGN.md`, `CREDITS_AI.md` (recorded 4-hero `jam_30m` roster cap — Mercenary Lion, Archer Rabbit, Mage Squirrel, Thief Cat — deferring remaining 8 heroes to `endless_reuse`) | `jam_30m`, `endless_reuse` | Google Antigravity | Pending author review |
| Batch 34 (2027-01-01) | `docs/MONSTERS_AND_BOSSES.md`, `DESIGN.md`, `CREDITS_AI.md` (authored reconciled 10-boss / 10-mob draft roster, rows 7–10 mapping, procedural telegraph notes, `jam_30m` 4-of-each cut flag, and `DESIGN.md` draft roster note) | `jam_30m`, `endless_reuse` | Google Antigravity | Pending author review |
| Batch 35 (2027-01-01) | `data/telegraph_cues.json`, `CREDITS_AI.md` (added `jam_30m` heavy/lethal telegraph cue entries for Big Slime, Wendigo, Lord Death, and Cerberus using `line`/`circle`/`cone`/`ring` schemas and `lock_ratio_defaults`) | `jam_30m` | Google Antigravity | Pending author review |
| Batch 36 (2027-01-01) | `docs/MONSTERS_AND_BOSSES.md`, `CREDITS_AI.md` (added draft `jam_30m` 4+4 core boss/mob section linking to `data/telegraph_cues.json` IDs and flagging remaining 12 roster entries as `endless_reuse`) | `jam_30m`, `endless_reuse` | Google Antigravity | Pending author review |
| Batch 37 (2027-01-01) | `src/dungeon/telegraph_loader.gd`, `CREDITS_AI.md` (added draft `TelegraphLoader` cue-lookup helper stub reading `data/telegraph_cues.json` and wiring the 4 `jam_30m` core boss IDs) | `jam_30m`, `endless_reuse` | Google Antigravity | Pending author review |
| Batch 38 (2027-01-01) | `DESIGN.md`, `CREDITS_AI.md` (added consolidated Items & Temporary Effects schema note, dual-role examples, `jam_30m` cut rule, and pending Drive tab sync note without modifying `data/*.csv`) | `jam_30m`, `endless_reuse` | Google Antigravity | Pending author review |
| Batch 39 (2027-01-02) | `src/dungeon/telegraph_loader.gd`, `CREDITS_AI.md` (verified existing draft `TelegraphLoader` cue-lookup stub reading `data/telegraph_cues.json` for `boss_big_slime`, `boss_wendigo`, `boss_lord_death`, and `boss_cerberus`; no code diff needed) | `jam_30m`, `endless_reuse` | Google Antigravity | Pending author review |
| Batch 40 (2027-01-02) | `docs/ITEMS_AND_EFFECTS.md`, `DESIGN.md`, `CREDITS_AI.md` (authored spreadsheet-aligned item catalog, temporary effects TBD stubs, click-inspect tooltips with exact Chilli Bowl punchline, `endless_reuse` deferral flags, and `DESIGN.md` reference) | `jam_30m`, `endless_reuse` | Google Antigravity | Pending author review |
| Batch 41 (2027-01-02) | `docs/ITEMS_AND_EFFECTS.md`, `docs/DATA_HYGIENE.md`, `CREDITS_AI.md` (added `spreadsheet_audit_notes` block in `ITEMS_AND_EFFECTS.md` and brief `DATA_HYGIENE.md` rulebook for required columns, ID formats, `scope_flag` values, and CSV-safe tooltip rules) | `jam_30m`, `endless_reuse` | Google Antigravity | Pending author review |
| _TBD_ | `assets/vfx/chameleon_lens_mask.png` | `jam_30m` | _TBD_ | _TBD_ |

## Compliance Notes

- Keep API keys, secrets, `.ase`/`.aseprite` staging files, and local model weights out of Git (enforced via `.gitignore`).
- Update the Attribution Log above before packaging the final itch.io submission and >=60s gameplay trailer.

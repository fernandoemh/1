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
| _TBD_ | `assets/vfx/chameleon_lens_mask.png` | `jam_30m` | _TBD_ | _TBD_ |

## Compliance Notes

- Keep API keys, secrets, `.ase`/`.aseprite` staging files, and local model weights out of Git (enforced via `.gitignore`).
- Update the Attribution Log above before packaging the final itch.io submission and >=60s gameplay trailer.

# Monsters & Bosses Roster — Draft & Scope Reconciliation

- **Status**: Draft roster specification (reconciles `DESIGN.md`, `data/combat_balance.json`, and `data/telegraph_cues.json`; does not modify `data/*.csv`, `*.import`, or hero sprite locks)
- **Scope Tags**: `jam_30m` | `endless_reuse`
- **`jam_30m` Cut Flag**: `jam_30m_monster_cut_flag = 4_bosses_4_mobs` (4-of-each minimum shippable slice)

## `jam_30m` 4-of-Each Cut Flag

To protect the ~866 estimated (~1,000 ceiling) sprite budget and keep the 30–40 minute jam arc shippable without modifying the 4-hero deferral (`DESIGN.md` §4), monster and boss production is gated by a **4-of-each cut flag** for `jam_30m`:

- **4 Core `jam_30m` Bosses (`CORE`)** — locked to the 4 canonical story/contract gates in `DESIGN.md` and `data/combat_balance.json`:
  1. Stage 1 (Intro / Week 1): `boss_giant_slime` (Giant Slime)
  2. Stage 6 (Week 2 Mage Gate): `boss_arcane_warden` (Arcane Warden — guaranteed Mage staff drop)
  3. Stage 9 (Week 3 Thief Gate): `boss_vault_colossus` (Vault Colossus — 3rd arc boss)
  4. Stage 10 (Week 4 Finale / Bonus Room): `boss_rival_trapmaster` (Rival Trapmaster — back-hole trap boss, drops `key_rival_contract`)
- **4 Core `jam_30m` Mobs (`CORE`)** — one foundational combat archetype per tier:
  1. Row 1: `mob_puddle_slime` (melee blob / `circle` slam)
  2. Row 2: `mob_cavern_gnawer` (fast rush / `line` lunge)
  3. Row 4: `mob_runic_wisp` (ranged caster / `line` bolt)
  4. Row 7: `mob_vault_mimic` (heavy bruiser / `cone` chomp)
- **Deferred / Cut Entries (`CUT -> endless_reuse`)**:
  - The remaining **6 bosses** (Rows 2, 3, 4, 5, 7, 8) and **6 mobs** (Rows 3, 5, 6, 8, 9, 10) are cut from mandatory `jam_30m` art production.
  - Intermediate stages in `jam_30m` reuse the 4 core mob rigs via shader tints/scale and `stage_escalation` math; `boss_endless_rival_rematch` (Stage 11+, `endless_reuse`) reuses the `boss_rival_trapmaster` rig with zero new art.

## Reconciled 10-Boss / 10-Mob Table (Stages 1–10)

| Row / Stage | Week / Arc | Mob ID & Name | Mob Special Telegraph (`heavy`, 1000–2000 ms) | Mob Cut Flag | Boss ID & Name | Boss Lethal Mechanic (`lethal`) | Boss Cut Flag |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Intro / W1 | `mob_puddle_slime` — Puddle Slime | `circle` slam (`cue_monster_heavy_slam`, `r=72`, lock `0.70`) | `CORE (jam_30m)` | `boss_giant_slime` — Giant Slime | `slime_titan_slam` (`circle`, `r=124`, `1.50s`, lock `0.80`; plus 3-tick swallow/spit) | `CORE (jam_30m)` |
| 2 | W1 | `mob_cavern_gnawer` — Cavern Gnawer | `line` lunge (`cue_monster_heavy_lunge`, `180x36`, lock `0.70`) | `CORE (jam_30m)` | `boss_moss_boar` — Mossback Boar | `tusk_stampede` (`line`, `320x48`, `1.35s`, lock `0.80`) | `CUT -> endless_reuse` |
| 3 | W1 | `mob_spore_hopper` — Spore Hopper | `circle` spore burst (`r=84`, lock `0.70`) | `CUT -> endless_reuse` | `boss_mycelium_matriarch` — Mycelium Matriarch | `toxic_bloom_ring` (`ring`, `56..160`, `1.35s`, lock `0.80`) | `CUT -> endless_reuse` |
| 4 | W2 | `mob_runic_wisp` — Runic Wisp | `line` arcane lance (`220x32`, lock `0.70`) | `CORE (jam_30m)` | `boss_crystal_golem` — Crystal Golem | `prism_shatter_cone` (`cone`, `r=150`, `75°`, `1.35s`, lock `0.80`) | `CUT -> endless_reuse` |
| 5 | W2 | `mob_cinder_imp` — Cinder Imp | `cone` ember puff (`r=120`, `65°`, lock `0.70`) | `CUT -> endless_reuse` | `boss_tome_sentinel` — Tome Sentinel | `glyph_barrage_ring` (`ring`, `60..172`, `1.35s`, lock `0.80`) | `CUT -> endless_reuse` |
| 6 | W2 (Mage Gate) | `mob_aether_hound` — Aether Hound | `line` blink lunge (`200x36`, lock `0.70`) | `CUT -> endless_reuse` | `boss_arcane_warden` — Arcane Warden | `prismatic_obliteration_beam` (`line`, `420x54`, `1.40s`, lock `0.80`) | `CORE (jam_30m)` |
| 7 | W3 | `mob_vault_mimic` — Vault Mimic | `cone` latch chomp (`r=110`, `70°`, lock `0.70`) | `CORE (jam_30m)` | `boss_coin_chimera` — Coin Chimera | `bullion_barrage_cone` (`cone`, `r=165`, `85°`, `1.30s`, lock `0.80`) | `CUT -> endless_reuse` |
| 8 | W3 | `mob_clockwork_beetle` — Clockwork Beetle | `line` piston ram (`210x40`, lock `0.70`) | `CUT -> endless_reuse` | `boss_ledger_automaton` — Ledger Automaton | `audit_laser_sweep` (`line`, `380x48`, `1.30s`, lock `0.80`) | `CUT -> endless_reuse` |
| 9 | W3 (Thief Gate) | `mob_gilded_sentry` — Gilded Sentry | `circle` halberd drop (`r=84`, lock `0.70`) | `CUT -> endless_reuse` | `boss_vault_colossus` — Vault Colossus | `gilded_guillotine_cleave` (`cone`, `r=175`, `95°`, `1.25s`, lock `0.80`) | `CORE (jam_30m)` |
| 10 | W4 (Finale / Bonus Room) | `mob_contraband_goon` — Rival Smuggler Goon | `line` sack toss (`190x36`, lock `0.70`) | `CUT -> endless_reuse` | `boss_rival_trapmaster` — Rival Trapmaster | `back_hole_collapse` (`ring`, `64..190`, `1.20s`, lock `0.80`) | `CORE (jam_30m)` |

> **Post-Credits (`endless_reuse`, Stage 11+)**: `boss_endless_rival_rematch` uses `debt_collectors_verdict` (`ring`, `56..210`, `1.05s`, lock `0.82`) on the `boss_rival_trapmaster` rig with `endless_extra_dmg_ramp_per_stage: 0.20` and floor multipliers (`1.18x` HP, `1.12x` dmg).

## Rows 7–10 Mapping (Week 3–4 Vault & Rival Arc)

Rows 7–10 reconcile the Week 3 Thief unlock (`floors 7–9 + 3rd boss`) and Week 4 Rival wager (`"BET!" -> Stage 10 bonus room + Rival back-hole trap boss`) from `DESIGN.md` with `data/combat_balance.json` and `data/telegraph_cues.json`:

- **Row 7 (Stage 7 — Week 3 Vault Antechamber)**:
  - Unlocks alongside Thief recruitment (food Market Craze / discount-or-refusal beat).
  - Introduces the 4th core mob (`mob_vault_mimic`, `CORE (jam_30m)`) to reward Thief loot/dodge play (`base_dodge: 0.20`, `dodge_cap: 0.60`).
  - `stage_escalation` damage multiplier: `1.0 + (7 - 1) * 0.15 = 1.90x`.
  - `boss_coin_chimera` is deferred under the 4-of-each cut flag; Stage 7 clears directly into Stage 8 in `jam_30m`.
- **Row 8 (Stage 8 — Week 3 Treasury Mechanisms)**:
  - Escalates encounter density (`2.05x` damage multiplier).
  - Both `mob_clockwork_beetle` and `boss_ledger_automaton` are `CUT -> endless_reuse`; `jam_30m` populates Stage 8 with shader-tinted `mob_vault_mimic` + `mob_runic_wisp` + `mob_cavern_gnawer` packs.
- **Row 9 (Stage 9 — Week 3 Boss Gate / Vault Sanctum)**:
  - Canonical 3rd arc boss: `boss_vault_colossus` (`CORE (jam_30m)`, `2.20x * 1.25` boss stage bonus).
  - Signature lethal cue: `cue_gilded_guillotine_cleave` (`cone`, `r=175`, `arc=95°`, `1.25s`, lock `0.80`; counterplay: `dash_behind`, `shade_decoy_bait`, `iron_guard_block`).
  - Trash encounters reuse core mobs (`mob_gilded_sentry` cut under 4-of-each flag).
- **Row 10 (Stage 10 — Week 4 Bonus Room & Rival Back-Hole Trap)**:
  - Triggered by the Week 4 Market Crash + Craze combo and Rival wager (`"BET!"`).
  - Canonical finale boss: `boss_rival_trapmaster` (`CORE (jam_30m)`, `2.35x * 1.25` boss stage bonus).
  - Signature lethal cue: `cue_back_hole_collapse` (`ring`, `64..190`, `1.20s`, lock `0.80`; counterplay: `safe_tile_read`, `dash_iframe`, `interrupt_lever`).
  - Victory awards `key_rival_contract` (Forged Debt Contract) to arrest the Rival & Landlord and roll credits; `mob_contraband_goon` is cut in `jam_30m` so the bonus room transitions straight into the Rival trap encounter.

## Procedural Telegraph Notes

All combat telegraphs are rendered **procedurally** in Godot 4 (`CanvasItem` draw primitives + lightweight ground shader) rather than baked sprite frames, adding **0 sprites** to the 866 / 1,000 sprite budget while obeying `data/telegraph_cues.json` and `data/combat_balance.json`:

1. **Primitive Shapes (`shapes`)**:
   - `line` (`length_px`, `width_px`; default `220 x 40`, lock `0.75`) — charges, beams, lunges.
   - `circle` (`radius_px`; default `84`, lock `0.70`) — slams, AoE drops.
   - `cone` (`radius_px`, `arc_deg`; default `140`, `70°`, lock `0.75`) — cleaves, chomps, breaths.
   - `ring` (`inner_radius_px`, `outer_radius_px`; default `56..132`, lock `0.80`) — donut safe-zone traps and boss collapses.
2. **Severity Colors (`severity_colors`)**:
   - `heavy`: **Amber** (`#F5A62344` fill, `#F5A623EE` outline, `#FFD166FF` lock flash, `2.5 Hz` pulse) — normal monster specials and non-lethal boss heavies.
   - `lethal`: **Red** (`#E0243C55` fill, `#FF1E42FF` outline, `#FFFFFFEE` lock flash, `6.0 Hz` pulse) — mandatory >=1 telegraphed one-shot (`lethal_damage_pct_max_hp: 1.0`) per boss with iframe/shield/positioning counterplay (`allow_iframe_or_shield_counterplay: true`).
3. **Timing, Lock-In & Cancel Rules**:
   - **Normal monster specials**: `telegraph_ms` in `1000–2000 ms`, `lock_ratio: 0.70` (tracks target until 70% progress, then freezes geometry with lock flash + `sfx_telegraph_lock_tick`).
   - **Boss heavies / lethals**: `lock_ratio: 0.75` (heavy) / `0.80` (lethal; `0.82` endless rematch), default `1.35 s` (`1.20–1.50 s` across core `jam_30m` bosses).
   - **Boss move-cancel timer**: `boss_skill_cancel_move_sec: 3.0` — if a boss must chase/reposition for >=3.0 s before entering cast range, it cancels the queued windup cleanly instead of snapping into an unfair hit.
4. **Audio Cue Slots (`sfx_slots`)**:
   - Monsters: `sfx_telegraph_monster_heavy`, `sfx_telegraph_lock_tick`, `sfx_impact_monster_heavy`.
   - Bosses: `sfx_telegraph_boss_heavy`, `sfx_telegraph_boss_lethal_alarm`, `sfx_telegraph_boss_lock_chime`, `sfx_impact_boss_lethal`.
5. **Escalation Formula (`stage_escalation`)**:
   - `enemy_dmg = base_enemy_dmg * (1.0 + (stage - 1) * 0.15)` across `jam_30m` Stages 1–10 (`* 1.25` on boss stages); `endless_reuse` adds `endless_extra_dmg_ramp_per_stage: 0.20` plus `endless_scaling` per-floor multipliers.

## Draft `jam_30m` 4+4 Core Roster & `data/telegraph_cues.json` Links

Draft cut linking the **4 `jam_30m` core bosses** and **4 `jam_30m` core mobs** directly to cue IDs in `data/telegraph_cues.json`, while flagging the **remaining 12** roster entries (6 bosses + 6 mobs) as `endless_reuse`.

### 4 `jam_30m` Core Bosses

| Slot | Boss ID & Name | Scope | Heavy Cue ID (`lock_ratio: 0.75`) | Lethal Cue ID (`lock_ratio: 0.80`) |
| --- | --- | --- | --- | --- |
| 1 | `boss_big_slime` — Big Slime | `jam_30m` | `cue_big_slime_belly_drop` (`circle`) | `cue_big_slime_swallow_crush` (`circle`) |
| 2 | `boss_wendigo` — Wendigo | `jam_30m` | `cue_wendigo_frost_howl` (`cone`) | `cue_wendigo_antler_charge` (`line`) |
| 3 | `boss_lord_death` — Lord Death | `jam_30m` | `cue_lord_death_scythe_reap` (`cone`) | `cue_lord_death_soul_collapse` (`ring`) |
| 4 | `boss_cerberus` — Cerberus | `jam_30m` | `cue_cerberus_hellhound_lunge` (`line`) | `cue_cerberus_tri_flame_breath` (`cone`) |

> Note: Existing story-contract cues (`cue_slime_titan_slam`, `cue_prismatic_obliteration_beam`, `cue_gilded_guillotine_cleave`, `cue_back_hole_collapse`, and `endless_reuse` `cue_debt_collectors_verdict`) remain preserved in `data/telegraph_cues.json` for schema parity with `data/combat_balance.json`.

### 4 `jam_30m` Core Mobs

| Slot | Mob ID & Name | Scope | Monster Heavy Cue ID (`lock_ratio: 0.70`, `1000–2000 ms`) |
| --- | --- | --- | --- |
| 1 | `mob_puddle_slime` — Puddle Slime | `jam_30m` | `cue_monster_heavy_slam` (`circle`) |
| 2 | `mob_cavern_gnawer` — Cavern Gnawer | `jam_30m` | `cue_monster_heavy_lunge` (`line`) |
| 3 | `mob_runic_wisp` — Runic Wisp | `jam_30m` | `cue_monster_heavy_lunge` (`line`) |
| 4 | `mob_vault_mimic` — Vault Mimic | `jam_30m` | `cue_monster_heavy_slam` (`circle`) |

### Remaining 12 Roster Entries (`endless_reuse`)

- **6 Deferred Bosses (`endless_reuse`)**: `boss_moss_boar`, `boss_mycelium_matriarch`, `boss_crystal_golem`, `boss_tome_sentinel`, `boss_coin_chimera`, `boss_ledger_automaton` (post-credits `boss_endless_rival_rematch` also runs under `endless_reuse` via `cue_debt_collectors_verdict`).
- **6 Deferred Mobs (`endless_reuse`)**: `mob_spore_hopper`, `mob_cinder_imp`, `mob_aether_hound`, `mob_clockwork_beetle`, `mob_gilded_sentry`, `mob_contraband_goon`.

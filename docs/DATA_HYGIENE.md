# Data Hygiene Rulebook — Drive Export & Schema Guardrails

Brief rulebook governing future Google Drive spreadsheet exports into `data/*.csv` and `data/*.json` so `src/core/csv_registry.gd`, `tools/check_csvs.py`, and `tools/check_data_schemas.py` remain green (leaves existing `data/*.csv` and `*.import` untouched until an explicit sync batch).

## 1. Required Columns

- **Universal**: Every exported row must carry a non-empty unique identifier (`id` or `effect_id`) and an explicit scope column (`scope` in `data/*.csv`; `scope_flag` in Drive draft sheets, mapped to `scope` on export).
- **Existing `data/*.csv` Contracts (`CsvRegistry.REQUIRED_COLUMNS`)**: Never drop or rename required headers in `items.csv`, `characters.csv`, `haggle_rules.csv`, `events.csv`, `deadlines.csv`, `skills.csv`, or `recipes.csv` without updating `src/core/csv_registry.gd` and `tools/check_csvs.py` in the same batch.
- **Items Drive Export (`docs/ITEMS_AND_EFFECTS.md`)**: `id`, `name`, `category`, `sub_category`, `food_sub_category` (blank unless `food`), `sub_tags`, `rarity`, `buy_price`, `sell_price`, `stack_max`, `weight_size`, `spoilage_ticks`, `display_slot_type`, `restore_hp`, `restore_mp`, `status_effect_id`, `scope_flag`.
- **Temporary Effects Drive Export (`data/statuses.csv` target)**: `effect_id`, `name`, `kind`, `icon_path`, `duration_sec_or_ticks`, `tick_interval`, `max_stacks`, `stack_rule`, `stat_deltas`, `immunity_grace_sec`, `vfx_cue_id`, `sfx_id`, `scope_flag`.

## 2. ID Formats

- **Pattern**: Lowercase ASCII `snake_case` only (`^[a-z][a-z0-9_]*$`) — no spaces, uppercase, accents, punctuation, or leading digits.
- **Uniqueness & Stability**: IDs must be unique per table and treated as immutable foreign keys once referenced by recipes, cues, loot tables, or tooltips.
- **Canonical Prefixes**:
  - Items: `food_`, `pot_`, `quest_`, `mat_`, `lux_`, `wpn_`, `garment_`, `key_`
  - Effects & Combat: `fx_`, `mob_`, `boss_`, `cue_`, `sfx_`
  - Shop & World: `char_`, `evt_`, `dl_`, `rcp_`
- **Multi-Value Cells**: Use `;` (existing CSVs) or `|` (`sub_tags` in Drive sheets) as list delimiters — never raw commas inside a cell.

## 3. `scope_flag` / `scope` Values

- **Allowed Enum**: Strictly `jam_30m` or `endless_reuse` (exact lowercase match; no blanks, no `TBD`, no plural/variant spellings).
- **Cut Discipline**: Any entry outside the locked `jam_30m` budget caps (4 heroes, 4 core bosses + 4 core mobs, 1–2 potions/foods/rares/luxuries, 4–6 core effects) must be tagged `endless_reuse` so jam builds can filter cleanly without extra sprite spend.

## 4. CSV-Safe Tooltip & Copy Rules

- **Separate Prose from Tables**: Do not store click-inspect tooltips or narrative copy inline in `data/*.csv`. Keep flavor text in a separate `id`-keyed JSON (e.g., `data/tooltips.json`) or RFC 4180-quoted localization file so commas, apostrophes, and quotes (such as `food_chilli_bowl`: `"When these are hot, it's nuts."`) cannot break CSV parsing.
- **Encoding & Formatting**: Export UTF-8 without BOM, LF (`\n`) line endings, no embedded newlines inside cells, no stray leading/trailing whitespace, and explicit empty cells rather than placeholder prose (`N/A`, `-`) in numeric columns.
- **Godot Import Safety**: Never delete or hand-edit `data/*.csv.import` files during Drive CSV refreshes.

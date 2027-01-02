# Items & Temporary Effects Catalog — Spreadsheet-Aligned Draft

- **Source Alignment**: `Comprehensive Item List.pdf` and Group / Sub-Group / Sub-Sub-Group spreadsheet tabs (reconciled with `DESIGN.md` §6; leaves `data/*.csv`, `*.import`, and hero sprite locks untouched).
- **Schema Columns (Items)**: `id`, `name`, `category` (`consumable`, `potion`, `quest`, `rare`, `food`, `candy`, `produce`, `luxury`, `gear`), `sub_category` (`potion`, `buff`, `debuff`, `food`), `food_sub_category` (`produce`, `candy`, `salty`, or blank), `sub_tags` (pipe-delimited), `rarity`, `buy_price`, `sell_price`, `stack_max`, `weight_size`, `spoilage_ticks`, `display_slot_type`, `restore_hp`, `restore_mp`, `status_effect_id`, `scope_flag` (`jam_30m` | `endless_reuse`).
- **Schema Columns (Temporary Effects)**: `effect_id`, `name`, `kind` (`buff`, `debuff`, `dot`, `cc`, `charm`, `mark`), `icon_path`, `duration_sec_or_ticks`, `tick_interval`, `max_stacks`, `stack_rule` (`refresh` | `cap` | `replace`), `stat_deltas`, `immunity_grace_sec`, `vfx_cue_id`, `sfx_id`, `scope_flag`.
- **`jam_30m` Cut Rule**: 1–2 potions, 1–2 food/produce items, 1 quest item, 1–2 luxury/rare pieces, and 4–6 core effects (heal/regen, burn, freeze + grace, mark, charm); non-core items and effects are flagged `endless_reuse`.

## 1. Consumables

### 1A. Food (`category: consumable`, `sub_category: food`)

| ID | Name | Group | Sub-Group | Sub-Sub-Group (`food_sub_category`) | Role / Restore | Click-Inspect Tooltip | `scope_flag` |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `food_potato` | Potato | Consumables | Food | Produce (`produce`) | `restore_hp` (light) | "Dirt-dusted starch with endless culinary potential." | `jam_30m` |
| `food_onyo` | Onyo | Consumables | Food | Produce (`produce`) | `restore_hp` (light) | "A hefty onyo. Peel carefully unless you want to cry." | `endless_reuse` |
| `food_carrot` | Carrot | Consumables | Food | Produce (`produce`) | `restore_hp` (light) | "Crisp, bright, and fiercely defended by local rabbits." | `endless_reuse` |
| `food_lettuce` | Lettuce | Consumables | Food | Produce (`produce`) | `restore_hp` (light) | "Crunchy leafy greens—mostly water, zero regrets." | `endless_reuse` |
| `food_chilli_bowl` | Chilli Bowl | Consumables | Food | Salty (`salty`) | `restore_hp` (medium) / `fx_well_fed` | "When these are hot, it's nuts." | `jam_30m` |
| `food_burrito` | Burrito | Consumables | Food | Salty (`salty`) | `restore_hp` (medium) / `fx_well_fed` | "Tightly wrapped dungeon fuel that holds together under pressure." | `endless_reuse` |
| `food_steak` | Steak | Consumables | Food | Salty (`salty`) | `restore_hp` (high) / `fx_well_fed` | "Seared thick cut prized by heavy-hitting mercenaries." | `endless_reuse` |
| `food_beef_jerky` | Beef Jerky | Consumables | Food | Salty (`salty`) | `restore_hp` (medium) | "Salty, chewy trail strips that outlast most adventuring parties." | `endless_reuse` |
| `food_gummy_bears` | Gummy Bears | Consumables | Food | Sweet (`candy`) | `restore_mp` (light) / `fx_sugar_rush` | "Suspiciously bouncy bear-shaped sweets." | `endless_reuse` |
| `food_cake` | Cake | Consumables | Food | Sweet (`candy`) | `restore_mp` (high) / `fx_sugar_rush` | "Frosted celebration slice—fragile in a backpack, lethal to diets." | `endless_reuse` |
| `food_orange` | Orange | Consumables | Food | Sweet (`candy`) | `restore_mp` (light) | "Sunny citrus wedge bursting with sweet juice." | `endless_reuse` |
| `food_chocolate_bar` | Chocolate Bar | Consumables | Food | Sweet (`candy`) | `restore_mp` (medium) / `fx_sugar_rush` | "Rich snap-square bar; classic dual-role sweet for quick MP." | `endless_reuse` |

### 1B. Potions (`category: consumable`, `sub_category: potion`)

| ID | Name | Group | Sub-Group | Sub-Sub-Group | Role / Restore | Click-Inspect Tooltip | `scope_flag` |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `pot_life_potion` | Life Potion | Consumables | Potions | — | `restore_hp` / `fx_life_spring` | "Ruby alchemical draught that patches bruises in a gulp." | `jam_30m` |
| `pot_mana_potion` | Mana Potion | Consumables | Potions | — | `restore_mp` / `fx_mana_spring` | "Cobalt tonic tingling with bottled arcane fizz." | `jam_30m` |

## 2. Rare

### 2A. Quest Item (`category: rare`, `sub_category: quest`)

| ID | Name | Group | Sub-Group | Sub-Sub-Group | Click-Inspect Tooltip | `scope_flag` |
| --- | --- | --- | --- | --- | --- | --- |
| `quest_item_tbd` | Quest Item (TBD) | Rare | Quest Item | — | "TBD — story progression / contract key item slot (`no_sell`)." | `jam_30m` |

### 2B. Crafting Materials (`category: rare`, `sub_category: crafting_material`)

| ID | Name | Group | Sub-Group | Sub-Sub-Group | Click-Inspect Tooltip | `scope_flag` |
| --- | --- | --- | --- | --- | --- | --- |
| `mat_fluff` | Fluff | Rare | Crafting Materials | — | "Cloud-soft tuft shed by low-floor critters." | `endless_reuse` |
| `mat_gel` | Gel | Rare | Crafting Materials | — | "Wobbly translucent slime residue useful in basic alchemy." | `jam_30m` |
| `mat_spore` | Spore | Rare | Crafting Materials | — | "Dusty fungal pod that tingles when shaken." | `endless_reuse` |
| `mat_butterfly_wing` | Butterfly Wing | Rare | Crafting Materials | — | "Iridescent wing scales favored by trinket crafters." | `endless_reuse` |
| `mat_grey_fur` | Grey Fur | Rare | Crafting Materials | — | "Coarse cavern pelt suited for sturdy linings." | `endless_reuse` |
| `mat_white_fur` | White Fur | Rare | Crafting Materials | — | "Frost-bleached fur coveted by tailors and nobles." | `endless_reuse` |
| `mat_piercing` | Piercing | Rare | Crafting Materials | — | "Tarnished trophy stud pried from a dungeon brute." | `endless_reuse` |
| `mat_black_cloth` | Black Cloth | Rare | Crafting Materials | — | "Shadow-dyed weave that absorbs stray lantern light." | `endless_reuse` |
| `mat_scarlet_hide` | Scarlet Hide | Rare | Crafting Materials | — | "Crimson-scaled leather warm to the touch." | `endless_reuse` |
| `mat_vampire_fangs` | Vampire Fangs | Rare | Crafting Materials | — | "Razor-sharp twin fangs—handle carefully when pricing." | `endless_reuse` |
| `mat_solid_gel` | Solid Gel | Rare | Crafting Materials | — | "Dense, bouncy core compressed inside elder slimes." | `endless_reuse` |
| `mat_silver_fluff` | Silver Fluff | Rare | Crafting Materials | — | "Metallic-sheen down spun by deep-floor beasts." | `endless_reuse` |
| `mat_poison_spore` | Poison Spore | Rare | Crafting Materials | — | "Acrid purple spore sac sealed in a corked vial." | `endless_reuse` |
| `mat_star_piece` | Star Piece | Rare | Crafting Materials | — | "Crystalline shard humming with faint starry-sky light." | `endless_reuse` |
| `mat_thick_leather_hide` | Thick Leather Hide | Rare | Crafting Materials | — | "Heavy layered hide prized by bear blacksmiths." | `endless_reuse` |
| `mat_sapphire` | Sapphire | Rare | Crafting Materials | — | "Deep-blue gemstone ready for ring or staff inlays." | `endless_reuse` |
| `mat_lace_panties` | Lace Panties | Rare | Crafting Materials | — | "Delicate silk lace mysteriously dropped in a dungeon chest—don't ask." | `endless_reuse` |
| `mat_soul_stone` | Soul Stone | Rare | Crafting Materials | — | "Cold, whispering gem pulsing with trapped spirit essence." | `endless_reuse` |
| `mat_living_flame` | Living Flame | Rare | Crafting Materials | — | "Captive ember that refuses to go out even underwater." | `jam_30m` |
| `mat_demon_horns` | Demon Horns | Rare | Crafting Materials | — | "Curved obsidian horns radiating oppressive heat." | `endless_reuse` |

## 3. Luxury (`category: luxury`)

| ID | Name | Group | Sub-Group | Sub-Sub-Group | Click-Inspect Tooltip | `scope_flag` |
| --- | --- | --- | --- | --- | --- | --- |
| `lux_golden_statue` | Golden Statue | Luxury | — | — | "Gleaming solid-gold figurine that makes noble customers swoon." | `jam_30m` |
| `lux_lucky_cat_statue` | Lucky Cat Statue | Luxury | — | — | "Beckoning porcelain cat rumored to boost shop foot traffic." | `jam_30m` |
| `lux_grandpa_clock` | Grandpa Clock | Luxury | — | — | "Ornate mahogany pendulum clock—takes serious display space." | `endless_reuse` |
| `lux_giant_fluffy_bear` | Giant Fluffy Bear | Luxury | — | — | "Absurdly huggable oversized plush centerpiece." | `endless_reuse` |

## 4. Temporary Effects Stubs (Details TBD)

> All numeric parameters (`duration_sec_or_ticks`, `tick_interval`, `max_stacks`, `stack_rule`, `stat_deltas`, `immunity_grace_sec`, `icon_path`, `vfx_cue_id`, `sfx_id`) are **TBD** pending spreadsheet balance lock (`data/statuses.csv` untouched).

### 4A. Buffs (`kind: buff`)

| `effect_id` | Name | Kind | Details Status | `scope_flag` |
| --- | --- | --- | --- | --- |
| `fx_invulnerable` | Invulnerable | `buff` | TBD (blocks incoming damage for short window) | `endless_reuse` |
| `fx_berserk` | Berserk | `buff` | TBD (offense surge / defense trade-off) | `endless_reuse` |
| `fx_life_spring` | Life Spring | `buff` | TBD (periodic HP regeneration) | `jam_30m` |
| `fx_mana_spring` | Mana Spring | `buff` | TBD (periodic MP regeneration) | `jam_30m` |
| `fx_ice_imbued` | Ice Imbued | `buff` | TBD (attacks apply chill / frost proc) | `endless_reuse` |
| `fx_fire_imbued` | Fire Imbued | `buff` | TBD (attacks apply burn proc) | `endless_reuse` |
| `fx_blessing_of_hermes` | Blessing of Hermes | `buff` | TBD (move/attack haste boost) | `endless_reuse` |
| `fx_well_fed` | Well Fed | `buff` | TBD (salty meal sustain/vitality buff) | `endless_reuse` |
| `fx_sugar_rush` | Sugar Rush | `buff` | TBD (sweet snack burst speed/MP tempo) | `endless_reuse` |

### 4B. Debuffs (`kind: debuff` / `dot` / `cc` / `mark` / `charm`)

| `effect_id` | Name | Kind | Details Status | `scope_flag` |
| --- | --- | --- | --- | --- |
| `fx_frozen` | Frozen | `cc` | TBD (immobilize + post-thaw `immunity_grace_sec`) | `jam_30m` |
| `fx_burning` | Burning | `dot` | TBD (fire damage over time ticks) | `jam_30m` |
| `fx_marked_for_death` | Marked for Death | `mark` | TBD (amplified incoming damage / focus target) | `jam_30m` |
| `fx_charmed` | Charmed | `charm` | TBD (pacifies/redirects target briefly) | `jam_30m` |

## 5. Click-Inspect Tooltip Guardrails

- Clicking any displayed shop item or backpack slot opens a compact click-inspect tooltip displaying `name`, `category`/`sub_category`, restore/effect tags, and flavor text.
- **Locked Copy**: `food_chilli_bowl` (**Chilli Bowl**) must use the exact punchline: `"When these are hot, it's nuts."` — do not rewrite or substitute alternate jokes.
- Non-core `endless_reuse` entries remain documented here for spreadsheet parity without expanding the `jam_30m` icon/sprite budget.

## `spreadsheet_audit_notes`

- **ID & `scope_flag` columns**: Ensure every spreadsheet row carries a stable snake_case `id` (`food_*`, `pot_*`, `quest_*`, `mat_*`, `lux_*`, `fx_*`) and an explicit `scope_flag` (`jam_30m` | `endless_reuse`) prior to CSV sync so `CsvRegistry` / `tools/check_csvs.py` validation stays strict.
- **Food cooldown & balance review**: Review `restore_hp`/`restore_mp`, `spoilage_ticks`, consumption cooldowns, and `Well Fed` / `Sugar Rush` durations across Produce, Salty, and Sweet tiers so food does not undercut `Life Potion`, `Mana Potion`, or `vitality.hp_regen_pct`.
- **CSV-safe tooltip separation**: Store click-inspect tooltip copy (especially strings containing commas, apostrophes, or quotes such as Chilli Bowl's `"When these are hot, it's nuts."`) in a separate `id`-keyed tooltip JSON or quoted localization table rather than inline in `data/items.csv`.

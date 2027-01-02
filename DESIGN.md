Design & Technical Document — 2.5D Animal Shopkeeper & Dungeon Crawler (Jam 2027)
1. Pitch, Scope & Compliance
* Format: 2.5D animal shopkeeper + dungeon crawler (Recettear / Moonlighter / Ragnarok Online sensibilities).
* Jam Window: Jan 1–28, 2027 (voting Jan 29–31; showcase Feb 1).
* Primary Slice (jam_30m): 30–40 minute complete arc from intro to resolution.
* Continue Mode (endless_reuse): Post-credits infinite debt scaling, open dungeon crawling, rival rematches; zero new art/content.
* Leaderboard (Optional/Late): Minimal-payload cloud entry (highest cleared stage); never blocks offline/ZIP builds.
* Submission & Trailer: Windows PC or self-contained browser ZIP on itch.io (<=512 MiB compressed, <=2 GiB unpacked, <=10,000 entries). Trailer >=60s with >=30s unedited real Godot 4 gameplay; no CTAs/links/QR codes. Disclose AI tools in CREDITS_AI.md.
* Repo & License: https://github.com/fernandoemh/1 (main), All Rights Reserved (no open-source LICENSE file). Keep secrets and heavy binaries out of Git.
2. Narrative & 4-Week Arc
* Opening: Pygmy Leaf Chameleon splashes into a dungeon puddle, revives dehydrated Adventurer 1 (Mercenary), blends with the lens rig while player controls Mercenary through 1 intro stage + Giant Slime boss, gifts a branded garment, transitions straight into the shop (5-tick clock: early morning, late morning, early afternoon, late afternoon, night).
* Shop Onboarding: 4-slot square display table (pinch/drag hand UI), patience/haggle meter, debt collector warning on Day 2, stubborn Archer bow sale at late afternoon, optional starry-sky night dive.
* Week 1: Mercenary + Archer; Friday debt check (fail state: Chavo del 8 stick-bundle exit).
* Week 2: Discount customer buy-offers; Mage visits for a staff -> deeper floors (4–6) + guaranteed mage boss drop -> starry-sky dive.
* Week 3: Clumsy Thief + Wario/Blackbeard Rival wallet gag; Market Craze introduced; food discount/refusal unlocks Thief + floors 7–9 + 3rd boss.
* Week 4: Market Crash + Craze combo; Rival wager ("BET!") -> Stage 10 bonus room + Rival back-hole trap boss -> contract evidence arrests Rival & Landlord -> credits.
3. Core Systems (Decoupled Godot 4 Modules)
1. Chameleon Inventory (src/core/inventory_chameleon.gd): Waddled loot + unplaced stock; bridges to Store Tetris and Adventurer Gear.
2. Store Editing Tetris (src/shop/store_grid.gd): Starts at 4-slot wooden box centerpiece; expands via upgrades.csv; computes attractiveness and mood_tag affecting spawn rate and patience.
3. Adventurer Inventory & Gear (src/dungeon/adventurer_gear.gd): Weapon, Armor, Helmet, Greaves, Shield/Offhand, Garment; tracks durability/repair state.
4. Enchanting (src/shop/enchanter.gd): Binary merge 2 x (+N) + gold -> +(N+1) (capped at +3 in jam_30m, uncapped in endless_reuse).
5. Crafting / Alchemy (src/shop/crafting.gd): recipes.csv-driven conversions into potions, food, and gear copies.
4. Leveling & Skill System (Lv 1–30+)
* Roster Cap (jam_30m): 4 playable heroes only — Mercenary Lion, Archer Rabbit, Mage Squirrel, and Thief Cat; remaining 8 heroes deferred to endless_reuse.
* Mercenary (brooding giant-sword tank): Passive Heavy Stance -> Lv 10 Cleave -> Lv 20 Iron Guard -> Lv 30 Eclipse Breaker.
* Archer (cute bow kiter): Passive Quick Step -> Lv 10 Piercing Shot -> Lv 20 Volley -> Lv 30 Starfall.
* Mage (deadpan staff glass cannon): Passive Mana Flow -> Lv 10 Ice Shard -> Lv 20 Arcane Sigil -> Lv 30 EXPLOSION (screen-shake AoE + burn/shatter + post-cast mana drain/stagger).
* Thief (feisty dagger loot/speed): Passive Sticky Fingers -> Lv 10 Dash Cut -> Lv 20 Smoke Bomb -> Lv 30 Mug & Flurry.
* Post-Lv 30 (endless_reuse): stat scaling only, no new skills.
5. Customer Archetypes
* Rabbit merchant: Frugal, aggressive haggler (cap spend/patience; clarify vs. player role).
* Fox adventurer: Opportunistic, buys rare/dungeon-tagged goods on clock ticks.
* Bear blacksmith: Practical, bulk/material demand, ignores cosmetics.
* Cat noble: Discerning, high-rarity multiplier, tight patience.
* Dog guard: Loyal, frequent returns, steady safety net.
6. Visual Rig, Asset Budget & Data Contracts
* Chameleon Lens Rig: Single mask (chameleon_lens_mask, scope: "jam_30m") with chameleon_lens.gdshader (BackBufferCopy viewport refraction) + tint/alpha-feather fallback for web/low-spec GPUs. No opaque combat sheet.
* Sprite Budget: ~866 estimated (~1,000 ceiling before re-rolls). Reuse body/cast frames across skills; use portrait expression stamps; use shader tints for +1/+2/+3 tiers.
* Manifest & CSVs: manifest.json is the single asset registry (scope: "jam_30m" | "endless_reuse"). CSVs under data/: items.csv, vendors.csv, characters.csv, haggle_rules.csv, events.csv, deadlines.csv, atmosphere_weather.csv, units.csv, monsters.csv, floors.csv, rooms.csv, loot_tables.csv, hazards.csv, skills.csv, statuses.csv, dungeon_rules.csv, clock_ticks.csv, recipes.csv, dialogue.csv, endings.csv, assets.csv.
* Draft Monster & Boss Roster: See docs/MONSTERS_AND_BOSSES.md for the reconciled 10-boss / 10-mob draft table, rows 7–10 mapping, procedural telegraph notes, and the jam_30m 4-of-each cut flag (draft roster note; does not alter the 4-hero deferral in Section 4).
* Items & Temporary Effects Schema (Draft): See docs/ITEMS_AND_EFFECTS.md for the spreadsheet-aligned item catalog, temporary effects stubs, click-inspect tooltips, and jam_30m / endless_reuse scope flags. Items columns: id, name, category (consumable, potion, quest, rare, food, candy, produce, luxury, gear), sub_category (for consumable: potion, buff, debuff, food), food_sub_category (for food: produce, candy, salty; blank otherwise), sub_tags (pipe-delimited), rarity, buy_price, sell_price, stack_max, weight_size, spoilage_ticks, display_slot_type, restore_hp, restore_mp, status_effect_id, scope_flag (jam_30m | endless_reuse). Dual-role example: bread (consumable | food | salty -> restore_hp), chocolate (consumable | food | candy -> restore_mp). Temporary Effects columns: effect_id, name, kind (buff, debuff, dot, cc, charm, mark), icon_path, duration_sec_or_ticks, tick_interval, max_stacks, stack_rule (refresh | cap | replace), stat_deltas, immunity_grace_sec, vfx_cue_id, sfx_id, scope_flag. jam_30m cut rule: 1–2 potions, 1–2 food/produce items, 1 quest item, 1–2 luxury/rare pieces, and 4–6 core effects (heal, regen, burn, freeze + grace, mark, charm); defer extras (candy variants, luxury tiers, duplicate buff icons) to endless_reuse. Remaining Drive spreadsheet tabs (NPCs, Backgrounds/Environments/Tiles, MC, VN panels, Events) remain pending sync (data/statuses.csv untouched).
7. Active Toolchain & Guardrails
* Engine: Godot 4 (thin shell + modular src/).
* Art Pipeline: Krita colored lineart (no fill, 1–2 poses/expressions in sketches/) -> PixelLab Tier 1 (2,000/mo, resets Feb 1; Map Workshop locked; rotate exposed secret) -> Aseprite v1.3.18.7 cleanup/pivots/atlases.
* Orchestrator: Google Antigravity (hub-and-spoke, single branch per batch, no recursive loops).
* Local LLM Cooldown Fallback: G:\models\llm\qwen2.5-coder-7b-instruct-q4_k_m.gguf via llama.cpp b13880 (CUDA 12.4, RTX 3070 8 GB). Bounded one-shot tasks only; unload before ComfyUI, heavy Godot scenes, or games.
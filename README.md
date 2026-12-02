# Rage & Fury (18+)

A 2.5D side-scrolling dark-fantasy beat 'em up built with **Godot 4.3** (GDScript, GL Compatibility renderer), exported for the web and served by GitHub Pages from the root of `main`.

**Play:** https://wanwancompany.github.io

> Adults only. Graphic violence, blood, gore and mature relationship themes. All characters are adults.
> Art status: anime sprite sheets (8 frames x 8 actions, transparent) for the 4 heroes, 9 soldiers (5 male, 4 female), General Kravan and 8 villagers;
> hero portraits; painted parallax backgrounds (sky / mid / transparent foreground / ground) for Stages 1-3; painted opening story slides; Private Evening backgrounds and separate male/female
> layers for 5 clothed, non-sexual poses. Still drawn in code: backdrops of other areas,
> story slides, the stub bosses (Mae Naga etc.) and enemy/boss portraits. Previews: `preview/`. Art pipeline notes: see "Art pipeline" below.

## Repo layout

| Path | What |
|---|---|
| `index.html`, `index.js`, `index.wasm`, `index.pck`, ... | Web export (what Pages serves). Re-export, don't edit. |
| `game/` | Godot project (open `game/project.godot` in Godot 4.3+) |
| `game/scenes/` | One `.tscn` per screen: AgeGate, Preload, Story, Title, HeroSelect, WorldMap, Stage, Village, ScenePlayer |
| `game/scripts/autoload/` | `game_data.gd` (loads JSON), `game_state.gd` (party, progress, relationships, save/load, input map) |
| `game/scripts/stage/` | `stage.gd` (waves, camera lock, specials, blood, gibs), `fighter.gd` (hero/enemy/boss/AI), `char_painter.gd` (placeholder art), `backdrop.gd` (parallax), `hud.gd`, `fx.gd` |
| `game/scripts/ui/` | menus, pause menu, portraits, scene player |
| `game/scripts/world/`, `game/scripts/village/` | world map, village / relationship system |
| `game/data/*.json` | All tunable content: heroes, enemies, bosses, stages, world map, NPCs, story, activities |
| `game/assets/` | Drop owner art here (see below). |
| `tools/` | `check.sh` (editor parse check), `shot.sh` (headless screenshot autotest via xvfb) |

## Controls

| Action | Keys |
|---|---|
| Move (left/right + up/down depth lane) | WASD / Arrow keys |
| Punch (tap twice for combo) | J or Z |
| Kick | K or X |
| Jump | Space |
| Special (costs mana) | L or C |
| Ultimate (100 mana) | U or V |
| Switch controlled hero | Tab, or click a support portrait (top-right) |
| Talk / recruit a yielded foe / enter | E or Enter |
| Pause menu (Party, Companions, Relationships, Activities, Save/Load) | Esc or P |
| World map | walk with WASD or click a location; click again / E to enter |

## Game flow

Age gate (18+) -> preload -> full-screen story slides -> title (New / Load) -> choose leader -> world map ->
stage / village. Saves go to `user://rage_and_fury_save.json` (IndexedDB in the browser). Stage clears auto-save; resting at the Lotus Inn saves.

## Content status

- **Playable:** Stage 1 "The Burning Rice Road" (4 waves + boss General Kravan), Lotus Village, world map, raid on Lotus Village (triggers on your 3rd village visit after clearing Stage 1, then 15% per visit).
- **Heroes (all playable):** Khem Rattana (Muay Thai; Elbow Storm dash / Garuda Knee leap slam), Sethra the Pale (mage; Ghost Lantern projectile / Moonfall screen-wide), Baran Chainborn (chained brawler; Chain Whip wide arc / Shackle Quake slam), Brother Anan (priest; Bead Halo heal ring / Thousand Prayers beams). One is controlled, three are AI support.
- **Enemies:** 5 male soldier variants (grey/green armour, shirtless raider), 4 female soldier variants (ponytail, bob, twin braids, long hair). Hits spray blood; enemies killed by a special/ultimate burst apart.
- **Bosses:** Kravan implemented. Lady Naga and Warlord Zhao Yan are data stubs (`implemented: false`).
- **Stage 2 "Moat of the Naga" and Stage 3 "Pagoda of Ash":** playable with their own backgrounds, but they reuse Stage 1's waves and boss (Kravan) until their own designs are ready. Unlock chain: Stage 1 -> 2 -> 3.
- **Stage 4:** data stub in `data/stages.json`; the map shows it as "coming soon". Set `"implemented": true` once its art/waves are ready.
- **Companions:** defeated soldiers sometimes yield, and bosses always do. Press E (or use the buttons on the Stage Clear panel) to invite them to join as AI helpers (2 deployed per stage). Companions are support fighters only.
- **Relationships:** 4 male + 4 female villagers. Talk, gifts, flirting (female villagers), dating (affection 40), marriage (affection 80, 3 dates, 100 gold ring), break-up/divorce. Status and affection are shown in Pause > Relationships.
- **Activities (adult scene framework):** only for a dating/married villager who **agreed** when asked ("Ask: a private evening?" needs affection 60, and she can say no). Pause > Activities lists locations (inn room, forest spring, shrine garden) with silhouette icons; clicking opens the layered scene player. Captives, companions and prisoners are never eligible. No explicit content ships here; every layer is an empty slot for your own art.

## Art slots

Anything without a file is drawn in code (`char_painter.gd`, `backdrop.gd`). When a file below exists, the game uses it automatically. `CharPainter.paint()` itself uses `assets/sprites/<id>.png` when present, so sheets show up everywhere (stage, village, world map, title, story, portraits, Private Evening fallback).

Villager sheets only have real idle and walk rows; other rows repeat idle. Normal enemies' jump/special rows repeat idle/punch (they never use those states).

**Private Evening layers:** lookup per layer is `scenes/<loc>/<pose>/<hero_id>+<partner_id>/<layer>.png`, then `scenes/<loc>/<pose>/<layer>.png`, then `scenes/_shared/<pose>/<layer>.png`, then the location background `scenes/<loc>/bg.jpg`. The shipped shared layers show Khem with Malai (hero_body = man, partner_body = woman, hero_outfit = the man's arm/hand parts that sit in front of her). Add per-couple folders to give other pairs their own art.

### Art pipeline

Generated on magenta, keyed to alpha with Pillow/scipy, sliced into 8 frames per action and packed to 128x160 cells (feet bottom-centre, facing right), then quantised to 256 colours. Full-quality sheets and scripts live outside the repo in the build box at `/workspace/rage-and-fury-art`.

### Character sprite sheets (8 frames)

`game/assets/sprites/<id>.png`, where `<id>` is the `id` in `heroes.json` / `enemies.json` / `bosses.json` (e.g. `khem.png`, `grey_soldier.png`, `kravan.png`).

- **Grid:** 8 columns x 8 rows. Every cell has the same size; recommended **128 x 160 px** per cell, which makes the sheet 1024 x 1280. On stage, fighters are drawn at 1.2x and bosses at 1.5x.
- **Columns:** frames 0-7, played at 12 fps (attacks run 0-7 across about 0.4 s).
- **Rows:** 0 idle, 1 walk, 2 punch, 3 kick, 4 jump, 5 special/cast, 6 hurt, 7 knocked down (lying).
- **Walk row:** 4 key poses (contact, passing, opposite contact, passing), each held for 2 frames. The walk is a modest, grounded side-scroller step — feet stay close to the ground, a short left-right weight shift, no high knees or kicks. Walk frames are anchored on the torso. Check with `preview/walk_cycles.png`.
- **Pivot:** feet at the bottom-centre of each cell. Draw facing **right**; the game mirrors for left.
- **Style:** anime fighting-game look, dark-brown outlines (`#2b160c`) rather than black.

### Other art

| What | Path | Size |
|---|---|---|
| Portraits (HUD, menus, dialogue) | `assets/portraits/<id>.png` | square, e.g. 256x256 |
| Parallax layers (per stage) | `assets/backgrounds/<stage_id>_<layer>.png` or `.jpg`, e.g. `stage2_sky.jpg`, `stage2_mid.png`, `stage2_fore.png`, `stage2_ground.jpg`; used before the theme files. When a stage has its own sky, the theme's `far` layer is hidden. A painted `ground` tiles along the walkable lane (280 px tall, drawn from y=440). | sky/mid/fore: any width (tiles horizontally; mirroring = texture width), 720 tall, transparent except sky. Ground: 280 tall, opaque |
| Parallax layers (per theme) | `assets/backgrounds/<theme>_<layer>.png`, theme = `thai`/`myanmar`/`chinese`, layer = `sky`/`far`/`mid`/`fore` | 1600 px wide (tiles horizontally), 720 tall, transparent except sky |
| Story slides | `assets/story/slide_1.png` ... `slide_4.png` (painted cinematic stills; titles and captions are drawn over the bottom bar) | 1280x720 |
| Activity scene layers | `assets/scenes/<location>/<pose>/<layer>.png`, location = `inn_room`/`forest_spring`/`shrine_garden`, pose = `pose1`...`pose5`, layer = `bg, partner_back, hero_body, partner_body, hero_outfit, partner_outfit, fx, fore` (draw order) | 1280x720 transparent PNG |

After adding files, open the project in Godot once so it imports them, then re-export.

## Build / export

```bash
# Godot 4.3 + export templates (official releases)
cd game
godot --headless --export-release "Web" ../index.html
```

The web preset has **thread support OFF** (`variant/thread_support=false`), so it runs on GitHub Pages without SharedArrayBuffer / COOP-COEP headers. `.nojekyll` keeps Pages from touching the files.

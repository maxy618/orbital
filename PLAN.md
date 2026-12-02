# ORBITAL — Master Rework Plan

Goal: transform the current playable demo into a huge, polished, commercial-quality
mobile space-exploration game. Portrait-first, Material 3 / Material You UI, rich
procedural worlds, real CC0 audio, strong lighting, juicy feedback, deep progression
and a full narrative arc. Ship tested, versioned releases with fresh APKs throughout.

## 0. Non-negotiables
- Every visual change is rendered to PNG and judged by visual-critic (strictness 10)
  until APPROVED. No self-judging.
- Every release: bump version -> `build_apk.ps1` (monotonic versionCode) -> verify aapt
  -> push -> GitHub Release with APK. Never ship stale APK.
- All audio is real CC0 / Public Domain (Kenney, OpenGameArt, freesound CC0) with a
  CREDITS.md. No AI-synthesized SFX.
- English only. No emoji icons — professional vector icons only.

## 1. Architecture (data-driven, extensible)
- `autoload/`: Game (state+universe+story), SaveManager, AudioManager, SceneRouter, Events.
- `data/` (new): JSON/`.gd` data tables — ships, weapons, enemies, fauna, flora, recipes,
  story beats, biomes, palettes. Content is data, not hardcoded constants.
- `scenes/`: boot, title, hangar, settings, space, surface, codex, map.
- `ui/` (new): reusable Material 3 components (Button, Card, Slider, Sheet, TopBar, Icon).
- World gen: seeded, deterministic; each planet reproducible from (seed, biome).

## 2. Material 3 / Material You UI (full)
- Design tokens: color roles (primary/secondary/surface/outline), elevation, radii,
  typography scale (display/headline/title/body/label), spacing grid (4dp).
- Components: filled/tonal/outlined/text buttons with 5 states (normal/hover/pressed/
  focus/disabled) + ripple; cards; switches; sliders with value bubble; nav bar;
  top app bar; bottom sheets; dialogs; snackbars/toasts; FAB.
- Dynamic color: derive accent palette per planet biome (Material You "dynamic color").
- Every screen rebuilt with tokens; verified on multiple aspect ratios + critic APPROVED.

## 3. Vector icon set
- Single consistent 24dp icon family drawn as SVG (Feather/Lucide-style, custom ORBITAL
  twist): play, pause, settings, hangar/ship, codex/book, craft/wrench, fire/crosshair,
  scan/radar, brake, close, back, sound, music, home, map, warning, check.
- No text-as-icon anywhere.

## 4. Audio (real CC0)
- Source CC0 packs (Kenney, OpenGameArt): UI clicks, engine loop, thrust, brake, atmos
  entry, landing, scan, collect, discover, weapon fire, hit, enemy, ambient loops,
  music themes (space/planet/landing/story).
- AudioManager: buses Music/SFX/Ambience, crossfade between states, positional SFX,
  volume sliders + mute. CREDITS.md lists every file + license + source URL.

## 5. Lighting & rendering (best on mobile GL)
- 2D dynamic lighting: PointLight2D on ship engine, projectiles, crystals, anomalies;
  CanvasModulate for night side; additive glow via WorldEnvironment (glow) where supported.
- Pseudo-3D: layered parallax, drop shadows, rim lights, vignette, subtle bloom.
- RTX not available on mobile GL Compatibility; use SDFGI only on desktop preview builds.
  Optimize: max lights, batch particles, nearest-filter pixel terrain.

## 6. Space
- Inertial flight (fixed ship-facing), gravity wells, multiple planets/star per system,
  asteroid belts, anomalies, derelicts, trade signals.
- Multiple ships with distinct handling; upgrades affect flight.
- Warp/FTL between systems with a star map.

## 7. Landing (full sequence)
- Approach -> atmospheric entry (angle/speed/heat) -> glide -> vertical -> touchdown.
- Terrain-aware, ship-stats-aware, forgiving but skill-based; juicy effects + audio.

## 8. Surface exploration
- Biomes (grass/desert/ice/volcanic/crystal/ocean) with palettes + hazards + weather.
- Procedural ecosystems: many flora types (swaying, reactive) and fauna (graze/skitter/
  flock/predator) that interact; day/night.
- Ruins, relics, anomalies, abandoned bases; scanning + codex.
- Hostiles with behaviors (chaser/spitter/tank/splitter) + boss; weapons tiers with
  distinct fire modes; shield/health; juice (flash, particles, damage text, shake).

## 9. Progression & story
- Resources, crafting tiers, ship loadout, robot upgrades, weapon tiers.
- 6-stage story arc + side events; codex; map completion.
- Economy: credits, trading signals.

## 10. Performance & stability
- Object pools for bullets/particles; cull offscreen; clamp counts; 60fps target.
- Save/load robust; no crashes; headless smoke tests each iteration.

## 11. Delivery
- GitHub Actions: build APK + Web (HTML5) on tag; publish Web to GitHub Pages.
- Releases v0.7.0, v0.8.0, ... each with changelog, features, fixes, known issues, APK.
- CREDITS.md for all third-party assets.

## Execution order (iterative, tested, released)
1. Design tokens + Material component library + icon set (critic APPROVED on a showcase).
2. Rebuild title/hangar/settings/codex with Material 3 (critic APPROVED each).
3. Real CC0 audio integration + CREDITS.
4. Lighting pass (engine/projectiles/crystals/anomalies + glow).
5. Space: starfield fix, multiple planets, map, warp.
6. Landing full sequence.
7. Surface: biomes, ecosystems, hostiles variety + boss, weapons juice.
8. Progression/story completion.
9. Performance pass + GitHub Actions + Web/Pages.
10. Continuous polish + releases.
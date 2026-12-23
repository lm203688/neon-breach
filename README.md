# NEON BREACH

A premium, offline, single-player cyberpunk roguelike deckbuilder for iPhone and iPad, built with Godot 4.8.

- **Hook:** SYNC LINK — chain Breach (red), Veil (cyan) and Flux (amber) cards for up to x2.00 damage and Block.
- **Content:** 41 protocols, 3 operators, 16 ICE enemies, 11 relic modules, 3 acts × 4 nodes (12 battles), 3 bosses.
- **Modes:** Standard run with 3 operators and Threat 0–4, Daily Breach with a fixed daily seed.
- **Monetisation:** Paid download. No ads, no IAP, no accounts, no analytics, fully offline.
- **Languages:** English only.

## Repository layout

```
project.godot               Godot project (360x640 base, canvas_items/expand, GL Compatibility)
export_presets.cfg          iOS preset (com.lixing.neonbreach, min iOS 16.0, team 98KA35Y747)
scenes/NeonBreach.tscn      Main scene
scripts/                    data, engine, run_state, game_state, main, custom-drawn widgets, audio
assets/                     icon.png (1024 RGB), Lato fonts (OFL)
tests/                      test_rules.gd, test_state.gd, test_playthrough.gd
tools/                      make_store_shots.py, check_pages.py
shots/, shots_tall/, shots_wide/   360x640, 1320x2868, 2064x2752 captures (17 each)
store/                      8 iPhone 6.9" + 8 iPad 13" App Store frames
docs/                       GDD.md, APP_STORE_METADATA_DRAFT.md
index.html, privacy.html, support.html   GitHub Pages bundle
.github/workflows/ci.yml    Tests, captures, store frames and Pages validation
```

## Local verification

```bash
GODOT=/path/to/Godot_v4.8-stable_linux.x86_64
$GODOT --headless --path . --import
$GODOT --headless --path . --script tests/test_rules.gd        # 586 passed
$GODOT --headless --path . --script tests/test_state.gd        # 138 passed
$GODOT --headless --path . --script tests/test_playthrough.gd  # 137 passed
```

Screenshots and store frames:

```bash
xvfb-run -a -s "-screen 0 1200x1200x24" $GODOT --path . --resolution 1024x1024 --audio-driver Dummy --script scripts/render_icon.gd
NEON_SHOT_DIR=$PWD/shots xvfb-run -a -s "-screen 0 800x1400x24" $GODOT --path . --resolution 360x640 --audio-driver Dummy --script scripts/capture_shots.gd
NEON_SHOT_DIR=$PWD/shots_tall xvfb-run -a -s "-screen 0 1400x3000x24" $GODOT --path . --resolution 1320x2868 --audio-driver Dummy --script scripts/capture_shots.gd
NEON_SHOT_DIR=$PWD/shots_wide xvfb-run -a -s "-screen 0 2400x3200x24" $GODOT --path . --resolution 2064x2752 --audio-driver Dummy --script scripts/capture_shots.gd
python3 tools/make_store_shots.py shots_tall shots_wide store
python3 tools/check_pages.py
```

## Release

- iOS archive: Godot 4.8 iOS export → Xcode 27 archive → TestFlight/App Store Connect upload via the private release repository's `ios-archive` workflow.
- Bundle: `com.lixing.neonbreach` · Version 1.0 · Build 1
- Pages: https://lm203688.github.io/neon-breach/ · `/privacy.html` · `/support.html`
- App Store availability excludes mainland China; all other regions enabled.
- Privacy: Data Not Collected. Age rating: 9+ (cartoon/fantasy violence, no gambling, no web access).

## Design docs

See `docs/GDD.md` for rules, content tables, progression and technical architecture, and `docs/APP_STORE_METADATA_DRAFT.md` for store copy.
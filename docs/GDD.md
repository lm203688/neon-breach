# NEON BREACH — Game Design Document

## 1. High concept

**NEON BREACH** is a premium, offline, single-player roguelike deckbuilder for iPhone and iPad, built in Godot 4.8. The player controls one of three "ghosts" breaching the Aurora-9 arcology across three acts and twelve encounters. The hook is **SYNC LINK**: every card carries one of three colour families, and playing cards of the same colour consecutively escalates a shared multiplier (up to x2.00 at four links) that scales both damage and Block. Switching colour resets the chain.

Pillars:
1. **Chain as a verb** — every turn is a sequencing puzzle, not just an energy-spend puzzle.
2. **Readable escalation** — enemy intents are always visible; bosses and elites change the rhythm, not the rules.
3. **Short runs, deep meta** — 12 encounters per run, 20–30 minutes; unlocks, Threat and Daily Breach bring players back.
4. **Premium and private** — one purchase, no ads, no IAP, no accounts, no analytics, fully offline.

## 2. Setting and tone

2089, Aurora-9: a sealed megastructure with a synthwave horizon, neon skyline, holographic ICE and three automated wardens guarding the Core. Visual language: deep indigo backgrounds, pink (#ff3b81) for Breach, cyan (#2ee6ff) for Veil, amber (#ffd23f) for Flux, violet accents, scanlines and perspective grids. All UI and store text is English.

## 3. Core combat rules

- Turn-based combat. Default 3 energy per turn; draw to 5 cards at end of turn unless modified.
- **Block** absorbs damage and clears at the start of that character's next turn.
- **Vulnerable** increases incoming attack damage by 50%.
- **Weaken** reduces outgoing attack damage by 25%.
- **Burn X (Y)** deals X damage per turn for Y turns, ignoring Block. Enemy Burn ticks before the enemy acts (and can prevent an attack); player Burn ticks at end of player turn.
- **Amplify** adds damage per attack hit. **Exhaust** removes a card from the combat. **Power** lasts the whole combat.
- **SYNC LINK**: first card sets colour at 1 link (x1.00). Same-colour cards increment to 2/3/4 links (x1.25 / x1.50 / x2.00). Different colour resets to 1 link of the new colour. Damage and Block gain are both multiplied. Zero Latency and Echo Shard add +25% multiplier each (stacking). Link Stabilizer starts every combat with +1 link.
- Enemy actions are displayed as intent text derived from their current move cycle and modified stats.

## 4. Content

### Cards — 41 protocols
13 Breach (red), 13 Veil (cyan), 14 Flux (amber). Rarities: starter, common, uncommon, rare. Every card has a real upgrade value and descriptions are generated from data (`Data.card_description(id, upgraded)`).

Representative cards: Spike, Double Tap, Breach, Chain Blade, Fracture, Razor, Execution, Blood Code, Combust, Core Overload, Ghost Strike, Red Room, Firewall, Veil, Pulse, Mirror, Encrypt, Ghost Wall, Icebreak, Decoy, Packet Sniffer, Reverse Trace, Zero Trust, Cold Storage, Ghost Echo, Overclock, Surge, Flow, Arc, Charge, Relay, Capacitor, Short Circuit, Feedback, Chain React, Sync Spike, Infinite Loop, Zero Latency, Omega Burst.

### Operators — 3
| Operator | HP | Passive | Starter deck |
| --- | --- | --- | --- |
| VEX (Switchblade) | 72 | Draw +1 on first turn | 5 Spike, 4 Firewall, 1 Overclock |
| MIRA (Chain Artist) | 64 | Start combat with +2 Amplify | 4 Spike, 4 Firewall, 1 Overclock, 1 Flow |
| HEX (Firewall Saint) | 62 | Enemy starts with Burn 4 for 3 turns | 4 Arc, 3 Firewall, 2 Spark, 1 Overclock |

Unlock: Vex by default; Mira after completing any run; Hex after first win (also opens Threat).

### Relic modules — 11
mirror_cache (6 starting Block), surge_cell (+1 energy on first turn), red_lens (+2 attack damage), cyan_lens (+2 Block on Block cards), amber_lens (+1 card on first turn), link_stabilizer (+1 link on first card each combat), thorn_protocol (3 damage back when attacked), vital_core (heal 8 after combat), credit_chip (+20 credits after combat), battery_core (+1 energy each turn), echo_shard (+25% Link multiplier).

### Enemies — 16
- Act I ("The Edge"): probe, drone, runner, turret; elite riot_frame; boss warden (104 HP).
- Act II ("Mid Arcology / Data Tenements"): hunter, mimic, weaver; elite censor; boss oracle (154 HP).
- Act III ("The Spire / Core"): shade, seraph, executor; elite herald; boss archon (214 HP).
Each enemy has a 2–4 move cycle with intent text. Threat adds +16% enemy HP and +1 damage per level (up to 4).

## 5. Run structure and economy

- 3 acts × 4 nodes: normal, normal, elite, boss = 12 combats.
- Win: credits and a 3-card choice (or skip). Elite/boss: also a 2-module choice.
- Safehouse after Act I and Act II boss: choose one of Patch Shell (heal 25% max HP), Salvage Cache (+35 credits), Upgrade a Protocol (permanent upgrade of one card; already-upgraded cards dimmed).
- Final score = credits + combat rewards + progress bonuses (`RunState.final_score`).
- Seeds: deterministic from `seed_text` + counter, allowing exact replay and fair Daily Breach.

## 6. Meta progression

- Unlocked operators, runs completed, wins, best score, best act, best Threat.
- Daily Breach: `DAILY-YYYY-MM-DD` seed, fixed Vex, Threat 0; tracks daily best, date, streak.
- Threat 0..min(4, wins), selectable on operator screen.
- Settings: Sound, Reduce Motion, High Contrast, Larger Text, Reset All Progress (double confirmation).
- Local save in `user://neon_breach_save.json`; corrupt saves fall back cleanly.

## 7. UX and screens

Title → Operator Select → Route Map → Combat → Reward → Relic → Safehouse → Safehouse Upgrade → Victory/Defeat; plus Deck overlay, How To Play, Settings, Daily Breach. All screens use the procedural synthwave backdrop (three act moods), custom-drawn cards, enemy holograms, link meter and relic widgets. A lightweight procedural synth generates tap/select/card/hit/block/coin/heal/link/win/lose/warning sounds without audio assets.

## 8. Accessibility

High Contrast (brighter outlines and accents), Larger Text (scaled fonts), Reduce Motion (stops backdrop/hologram/scan animation), Sound toggle. Touch targets ≥ 38 logical px for primary controls.

## 9. Technical

- Godot 4.8, GL Compatibility renderer, 360×640 base viewport, `canvas_items/expand` stretch, portrait.
- Main scene `res://scenes/NeonBreach.tscn`; scripts in `scripts/`; fonts Lato (OFL) in `assets/fonts/`; icon rendered from in-game emblem.
- Deterministic `CombatEngine` and `RunState`, `GameState` persistence.
- Tests: `tests/test_rules.gd` (586 assertions), `tests/test_state.gd` (138), `tests/test_playthrough.gd` (137, drives real UI buttons).
- Release: iOS export preset bundle `com.lixing.neonbreach`, min iOS 16.0, Xcode 27 / iOS 27 SDK archive via GitHub Actions; support/privacy pages on GitHub Pages.
# Another Battle — Project Structure & Architecture

This document describes the post-refactor layout, module responsibilities, and runtime code flow across the **Godot 4.7.2 client** and **Node.js WebSocket multiplayer server**.

---

## 1. Directory Tree

```text
another-battle/
├── .github/workflows/
│   └── deploy-pages.yml            # Automated Godot Web (HTML5) export & GitHub Pages deploy
├── context.md                      # Game design rules, ammo types, and 6-commander roster
├── README.md                       # Local, LAN, Render.com, and GitHub Pages setup guide
├── PROJECT_STRUCTURE.md            # This architecture & structure reference
├── package.json                    # Node.js scripts (`start`, `dev:server`, `test`)
├── render.yaml                     # Render.com Blueprint for WebSocket server deployment
│
├── server/                         # Authoritative Online / LAN PvP WebSocket Server
│   ├── index.js                    # HTTP `/health` endpoint, WS heartbeat & message dispatch map
│   ├── roomManager.js              # Room lifecycle, matchmaking, turn timers & battle handlers
│   └── boardSerializer.js          # Board compaction & Fog-of-War sanitization
│
├── src/shared/                     # Shared JS game logic (used by server & Node unit tests)
│   ├── constants.js                # Grid size, unit templates, Phantom decoy, commander metadata
│   ├── BoardEngine.js              # Unit factory, placement validation, auto-place, HP & defeat checks
│   ├── AmmoSystem.js               # Shot resolution (Standard, Cluster 3x3, Ricochet +2, Fog deflection)
│   └── CommanderSkills.js          # All 6 commander skills, Flare Recon, and Command Base reward
│
├── tests/
│   └── game-logic.test.js          # Node.js test suite (core rules + Fog-of-War serializer + RoomManager)
│
├── scripts/
│   └── generate_commander_voices.py # Offline TTS generation script for commander voice lines
│
└── godot/                          # Godot 4.7.2 3D Stylized Naval War-Room Diorama Client
    ├── project.godot               # Project config, autoloads, GL Compatibility renderer settings
    ├── export_presets.cfg          # Desktop & Web (HTML5) export presets
    ├── assets/                     # Portraits, unit icons, UI steel textures, fonts, BGM, SFX, voices
    ├── scenes/                     # Thin scene entrypoints (each mounts its matching script)
    │   ├── splash_scene.tscn
    │   ├── menu_scene.tscn
    │   ├── lobby_scene.tscn
    │   ├── commander_scene.tscn
    │   ├── deploy_scene.tscn
    │   ├── battle_scene.tscn
    │   └── result_scene.tscn
    ├── shaders/                    # Custom GLSL spatial shaders
    │   ├── ocean_diorama.gdshader
    │   ├── naval_steel.gdshader
    │   ├── weathered_prop.gdshader
    │   ├── fog_cloud.gdshader
    │   └── phantom_spectral.gdshader
    ├── scripts/
    │   ├── autoload/               # Global singletons registered in `project.godot`
    │   │   ├── game_state.gd       # Match state, stats, scene cache & centralized navigation helpers
    │   │   ├── audio_manager.gd    # Crossfading BGM decks, SFX pool, countdown tick, voice cache
    │   │   └── network_manager.gd  # WebSocketPeer lifecycle, ping/pong keepalive & signal bridge
    │   ├── core/                   # Pure GDScript rules engine (1:1 parity with `src/shared/`)
    │   │   ├── game_constants.gd   # Scene paths, grid/unit/ammo/commander constants & phase helpers
    │   │   ├── board_engine.gd     # Unit factory, grid placement, auto-placement & normalization
    │   │   ├── ammo_system.gd      # Shot resolution, fog deflection, Command Base skill restore
    │   │   ├── commander_skills.gd # Deploy & battle commander skills + universal Flare Recon
    │   │   └── tactical_ai.gd      # PvE AI board setup, skill selection & hunt/target firing logic
    │   ├── diorama/                # Modular 3D War-Room stage, board, meshes & VFX
    │   │   ├── diorama_stage_3d.gd      # Stage layouts, lighting, camera/parallax/shake & VFX facade
    │   │   ├── diorama_desk_props_3d.gd # Menu showcase desk props (compass, chart, lamp, dust motes)
    │   │   ├── diorama_vfx_3d.gd        # Cached VFX meshes/materials & projectile/AWACS/flare VFX
    │   │   ├── diorama_board_3d.gd      # 10×10 3D ocean basin, markers, reticles, ghost units & fog
    │   │   └── naval_unit_mesh.gd       # Procedural 3D faction-styled ships, base & Phantom decoy
    │   ├── scenes/                 # Scene controllers & battle presentation coordinator
    │   │   ├── splash_scene.gd          # Boot splash & staged asset/shader/scene pre-warming
    │   │   ├── menu_scene.gd            # Main menu, audio toggle & showcase ambient effects
    │   │   ├── lobby_scene.gd           # Online PvP room browser, create/join, password & Quick Match
    │   │   ├── commander_scene.gd       # Commander roster carousel, spotlight dossier & lock-in
    │   │   ├── deploy_scene.gd          # 3D ship placement, lift/drop interactions & deploy skills
    │   │   ├── battle_scene.gd          # Match turn state machine, input routing, AI & network sync
    │   │   ├── battle_effects_presenter.gd # Async shot & skill VFX/SFX choreography
    │   │   └── result_scene.gd          # Victory/defeat summary, match stats & rematch flow
    │   └── ui/                     # Reusable 2D CanvasLayer & custom-drawn Control widgets
    │       ├── battle_hud.gd            # Battle HUD, arsenal bar, chat bubbles, streaks & overlays
    │       ├── theme_helper.gd          # Cached naval steel StyleBoxes, fonts & icon/portrait loaders
    │       ├── fleet_health_bar.gd      # Animated segmented HP bar with delayed damage trail
    │       ├── stopwatch_widget.gd      # Animated 15s turn countdown stopwatch with urgent pulse
    │       ├── coin_toss_widget.gd      # Opening 3D-projected bronze medallion coin toss
    │       ├── versus_banner_widget.gd  # Animated lobby VS clash banner
    │       └── radar_overlay_widget.gd  # Live sweeping radar disc for Main Menu
    └── tests/
        └── run_logic_tests.gd      # Godot headless SceneTree test suite & scene load verification
```

---

## 2. Architecture & Code Flow

### Scene & Match Lifecycle

```mermaid
flowchart LR
    Splash["splash_scene.gd\n(Pre-warm assets & scenes)"] --> Menu["menu_scene.gd"]
    Splash -- "?room=CODE\n(Web Invite)" --> Lobby["lobby_scene.gd"]
    Menu -- "PvE AI / Local PvP" --> Commander["commander_scene.gd"]
    Menu -- "Online PvP" --> Lobby
    Lobby -- "MATCH_STARTED" --> Commander
    Commander --> Deploy["deploy_scene.gd"]
    Deploy -- "PvE / Local PvP\nor BATTLE_START" --> Battle["battle_scene.gd"]
    Battle --> Result["result_scene.gd"]
    Result -- "Rematch" --> Commander
    Result -- "Main Menu" --> Menu
```

### Battle Scene Separation of Concerns

```mermaid
flowchart TD
    BS["battle_scene.gd\n(Turn state, input, timer, AI, WS sync)"]
    HUD["BattleHUD\n(Top bar, arsenal, banners, chat, streaks, privacy)"]
    FX["BattleEffectsPresenter\n(Shot & skill VFX/SFX choreography)"]
    Stage["DioramaStage3D\n(Camera, lighting, raycast, focus)"]
    VFX["DioramaVFX3D\n(Shells, missiles, torpedoes, flare, AWACS)"]
    Board["DioramaBoard3D\n(Allied & Enemy 10×10 3D boards)"]

    HUD -- "UI signals\n(ammo, skill, chat, menu)" --> BS
    BS -- "sync_hud / banners / timer" --> HUD
    BS -- "animate_shot / skill_feedback" --> FX
    FX --> Stage
    FX --> HUD
    BS -- "raycast / sync_from_board" --> Stage
    Stage --> VFX
    Stage --> Board
```

### Online PvP Server Message Flow

```mermaid
flowchart LR
    Client["Godot Client\n(NetworkManager)"] <-- "JSON over WebSocket" --> Entry["server/index.js\n(HTTP /health, heartbeat, MESSAGE_HANDLERS)"]
    Entry --> RM["server/roomManager.js\n(Rooms, Quick Match, Turn Timers, Battle)"]
    RM --> Shared["src/shared/\n(BoardEngine, AmmoSystem, CommanderSkills)"]
    RM --> Ser["server/boardSerializer.js\n(Compaction & Fog-of-War Sanitization)"]
```

---

## 3. Key Post-Refactor Module Splits

| Area | Before | After |
| :--- | :--- | :--- |
| **WebSocket Server** | Single 688-line `server/index.js` with a 370-line `if/else` message handler | Split into `server/index.js` (108 lines), `server/roomManager.js` (486 lines), and `server/boardSerializer.js` (70 lines) |
| **3D Diorama Stage** | Single 1,874-line `diorama_stage_3d.gd` mixing stage setup, desk props, and all VFX | Split into `diorama_stage_3d.gd` (302 lines), `diorama_desk_props_3d.gd` (336 lines), and `diorama_vfx_3d.gd` (1,027 lines) |
| **Battle Controller** | Single 1,557-line `battle_scene.gd` mixing UI layout, VFX timing, input, AI, and networking | Split into `battle_scene.gd` (638 lines), `battle_hud.gd` (627 lines), and `battle_effects_presenter.gd` (207 lines) |
| **Core Rules (JS & GDScript)** | Duplicated 18-field unit literals and monolithic `resolve_fire_shot` | Shared unit factory (`create_unit_from_template` / `createUnitFromTemplate`), `is_command_base_id`, and focused shot helpers |
| **Scene Navigation** | Hardcoded `"res://scenes/..."` paths and repeated disconnect logic | Centralized `GameConstants.SCENE_*` constants and `GameState.return_to_menu()` |

---

## 4. Verification Commands

- **Node.js Core & Server Suite (6 suites):**
  ```bash
  npm test
  ```
- **Godot 4 Headless Logic & Scene-Load Suite:**
  ```bash
  godot --headless --path godot --script res://tests/run_logic_tests.gd
  ```

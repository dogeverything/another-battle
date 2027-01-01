## Title: Another Battle

## Overview
- Battleship-inspired turn-based naval warfare gameplay.
- Deploy ships and a command base onto a 10×10 grid, then take turns firing at the opponent's grid; the objective is to destroy all enemy units.

## Mechanics

### Core Rules
- 10×10 grid map.
- 22 total unit cells per side.
- Turn-based firing: landing a hit grants a bonus shot (keep turn).
- The first side to lose all real unit cells loses the match.
- Units:
  - 1 Command Base: `+` cross shape, 5 cells (sinking it restores 1 random universal ammo/recon charge — Cluster, Ricochet, or Flare — for the attacker)
  - 1 Aircraft Carrier: 5 cells long
  - 1 Battleship: 4 cells long
  - 2 Cruisers: 3 cells long each
  - 1 Scout Ship: 2 cells long

### Ammunition & Tactical Recon
- **Standard Shell (1×1):** Unlimited charges.
- **Cluster Missile (3×3):** Strikes up to 9 cells in a 3×3 area; 1 use per match.
- **Ricochet Torpedo (+2):** Strikes the target cell plus 2 random unshot cells; 1 use per match.
- **Flare Recon (3×3):** Universal tactical recon skill that checks whether any enemy unit is present in a 3×3 area without revealing exact cell positions; 1 use per match.

### Commanders
- Each commander has a unique name, portrait/faction styling, voice lines, and 1 signature skill that assists with deployment, offense, or defense.
- Roster of 6 Commanders & Skills:
  - **Kael Vance (Fleet Architect)** — *Split (Deploy)*: Splits a unit larger than 1 cell into 2 smaller independent units.
  - **Vespera Noctis (Deep-Sea Phantom)** — *Phantom Ship (Deploy)*: Adds a 3-cell decoy ship; hits register as normal hits, and destroying all 3 cells reveals the decoy and forces the opponent to lose their turn.
  - **Trần Đại Nghĩa (Ordnance Master)** — *Sensor Traps (Deploy)*: Places up to 6 1×1 sensor traps on the opponent's grid during deployment; any trap overlapping an enemy unit (including units relocated via Evacuate) lights up to reveal it.
  - **Akira Sato (Master of Mobility)** — *Evacuate (Battle)*: Relocates an unsunk friendly unit (even if damaged) to unshot cells, clearing previous shot traces and hiding prior hit marks until the unit is struck again.
  - **Zi Feiling / Tử Phi Linh (紫菲灵, Sonar Oracle)** — *Sonar Scan (Battle)*: Calls an AWACS flyby to scan a 3×3 area and pinpoint every unshot enemy unit cell inside it without spending your shot.
  - **Viktor Krane (Arctic Night)** — *Arctic Fog (Battle)*: Shrouds the opponent's radar for 2 turns (blocking Flare Recon and deflecting enemy shots into misses) while wiping shot and recon traces inside a chosen 4×4 zone on your own board.

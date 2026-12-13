# Escape the Underground

A 3D first-person stealth escape game set in the dim stone maze beneath Ape Church. Play as a chunky Gimboz frog, recover three hidden relics, and slip past the Warden patrols to the Narthex gate.

## Run

Open this folder in Summer Engine and press Play, or launch `main.tscn`. Everything is procedural, so the game needs no external assets.

## Controls

| Input | Action |
| --- | --- |
| WASD | Move |
| Mouse | Look |
| Ctrl | Crouch (quiet, slower) |
| Shift | Sprint (loud) |
| Space | Jump |
| E | Collect a nearby relic |
| Esc | Pause / resume |

## Goal

Find the Midas Pendant, Missionary Runestone, and Ape Church Token. All three spawn in random themed rooms each run. Once they are recovered, the sealed Narthex gate opens. Step into the green light to escape. If a Warden spots you and closes the distance, the run ends.

Pick one of the nine core Gimboz members on the menu, or type any Gimboz ID from 1-4444 for a procedurally generated body and outfit.

## Included Systems

- 46x46 connected stone maze with eight themed rooms: Narthex, Poker Pit, One-Armed Choir, Reliquary Storage, Underground Crossing, Ape Chapel, Velvet Lounge, and Midas Vault
- Procedural chunky Gimboz character models, first-person body and hands, portraits, and guard variants
- Random relic placement, inventory HUD, compass, live minimap, and run timer
- Guard patrol routes with hearing, line-of-sight, suspicion, chase, and catch states
- Procedural footsteps, pickup, alert, portal, caught, and escape audio
- Menu, pause, caught, and escape-success screens

## Structure

- `scripts/main.gd` - run orchestration, relic collection, portal, win/lose flow
- `scripts/world_builder.gd` - maze, rooms, props, lighting, navigation, patrol routes
- `scripts/player_controller.gd` - first-person movement, crouch, jump, noise
- `scripts/guard.gd` - patrol and detection
- `scripts/gimboz_model.gd` - 3D Gimboz bodies and first-person view model
- `scripts/game_ui.gd` - menu, HUD, inventory, minimap, end screens

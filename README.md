# TCG - Holodred
We are creating a TCG simulator to get and flip cards.

Fully situated in a bedroom, FPV.

Style guide is in /concept

## Phase 1: bedroom prototype

Open `project.godot` with the standard Godot 4.8 editor and press **F5**.
The portable Windows editor is installed under
`%LOCALAPPDATA%\Programs\Godot\4.8-stable`.

- **WASD**: walk; **mouse**: look.
- **Escape**: release the cursor; **left click**: capture it again.
- The bedroom and exterior are a visual, walk-only prototype. The PC, door,
  lamp, cards, and marketplace do not interact yet. Music will be added later.
- The window's distant buildings, trees, fog, glass sheen, and street lighting
  are in `scenes/window_view.tscn` and use the shaders in `shaders/`.
  The fog uses exterior depth through the window, leaving the bedroom clear.

The bedroom uses selected models from
[KayKit Furniture Bits](https://github.com/KayKit-Game-Assets/KayKit-Furniture-Bits-1.0)
and the exterior uses selected models from
[KayKit City Builder Bits](https://github.com/KayKit-Game-Assets/KayKit-City-Builder-Bits-1.0),
both by Kay Lousberg and released under CC0. Their licenses are included with the assets.

To run the movement and collision smoke test from PowerShell after importing the
project in Godot:

```powershell
& "$env:LOCALAPPDATA\Programs\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe" --headless --path . --fixed-fps 60 --script res://tests/bedroom_smoke.gd
```




## Tech Stack
Recommended tech stack
Component	Technology	Purpose
Game engine	Godot 4	3D world, physics, rendering, UI
Primary language	GDScript	Gameplay, trading, inventory, events
3D modelling	Blender	Bedroom, cards, custom props
Materials	Godot Shaders	Holographic foil, PS1 effects
UI	Godot Control nodes	Marketplace, PC, messages
Data	JSON / Resources	Card definitions, prices, events
Save system	Godot FileAccess	Save/load game progress
Audio	FL Studio	Music, ambience, effects
Version control	Git + GitHub	Source management
Development	VS Code + Copilot	Agent-assisted coding
Distribution	Steamworks	Steam release, achievements
Optional	C++ / GDExtension	Performance-critical systems

## Systems

1. World system

First-person movement.
Bedroom interactions.
Door, window and lighting.
Object inspection.
Delivery spawning.

2. Trading simulation

Card database.
Rarity and condition.
Market prices.
Listings and auctions.
Buying and selling.
Financial simulation.

3. Computer interface

Marketplace.
Messaging.
Banking.
News.
Order management.

4. Horror director

Event triggers.
Foil contamination.
Environmental changes.
Audio cues.
Story progression.

5. Presentation

Global visual styling.
Holographic shaders.
Card rendering.
Audio.
UI transitions.

## Phases:

My suggested development sequence
Phase	Deliverable
1	First-person bedroom
2	Interactive PC and marketplace
3	Card database and trading
4	Deliveries and card inspection
5	Holographic rendering
6	Financial survival
7	Horror events and progression
8	Polish, testing and Steam release

## Assets:

Bedroom:
https://kaylousberg.itch.io/furniture-bits
Walls other structures:
https://rgsdev.itch.io/free-3d-modular-low-poly-assets-for-prototyping-by-rgsdev
Outside:
https://quaternius.itch.io/150-lowpoly-nature-models
https://brokenvector.itch.io/low-poly-brick-houses




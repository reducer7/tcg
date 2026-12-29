# TCG - Holodred
We are creating a TCG simulator to get and flip cards.

Fully situated in a bedroom, FPV.

Style guide is in /concept

## Phase 1: bedroom prototype

Open `project.godot` with the standard Godot 4.8 editor and press **F5**.
The portable Windows editor is installed under
`%LOCALAPPDATA%\Programs\Godot\4.8-stable`.

- **WASD**: walk; **mouse**: look.
- **E**: interact with what you are looking at, continue/close dialogue, or go
  back from a poster or the window.
- **Wardrobe**: once it is open, look inside and press **E** to hide, or look at
  a door to close it. While hidden you can look around a little; **E** or
  **Escape** gets you out.
- **Bed**: look at it and press **E** to hide underneath; **E** or **Escape**
  gets you back out.
- **Computer**: press **E** to sit down at the desktop. Use the mouse (or Tab,
  the arrows and Enter) to open an app. **Escape** returns to Home and then
  stands you up, as does the **Stand up** button.
- **Escape**: leave a view or the computer, close dialogue, or release the
  cursor; **left click**: capture it again.
- All three phases of `BEDROOM_INTERACTIONS.md` are in, without the optional
  sounds: the door (stays closed), both posters, the window (leaving it fogs the
  glass briefly), the computer, the wardrobe and the boxes, which are all empty.
  Cards and the marketplace do not interact yet. Music will be added later.
- Phase 1 of `COMPUTER_INTERFACE.md` is in: the desktop shell and transition,
  with placeholder app pages. Its colours and button states are in
  `scenes/holo_desktop_theme.tres`.
- The window looks across a public road and parking lot to a retail complex,
  surrounded by forest, bare trees, and a stream. The visual-only
  exterior is assembled by `scripts/exterior.gd` in `scenes/window_view.tscn`;
  exterior depth fog and glass use the shaders in `shaders/`. The fog leaves
  the bedroom clear. The sky uses Rabbit Hole Studio's Before the Storm panorama
  with a teal tint. The outside is not currently accessible to the player.

The bedroom uses selected models from
[KayKit Furniture Bits](https://github.com/KayKit-Game-Assets/KayKit-Furniture-Bits-1.0)
and the exterior uses selected models from
[KayKit City Builder Bits](https://github.com/KayKit-Game-Assets/KayKit-City-Builder-Bits-1.0),
both by Kay Lousberg, and trees and car-park bushes from
[Ultimate Nature Pack](https://quaternius.itch.io/150-lowpoly-nature-models) by
Quaternius. All are released under CC0; their licenses are included with the assets.
See `CREDITS.md` for sources and asset credits.
The full Quaternius source pack in `assets/quaternius_nature/full` is excluded
from Godot imports; selected models are copied into `assets/quaternius_nature`.

To run the movement, exterior, and interaction smoke tests from PowerShell after
importing the project in Godot:

```powershell
& "$env:LOCALAPPDATA\Programs\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe" --headless --path . --fixed-fps 60 --script res://tests/bedroom_smoke.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tests/exterior_smoke.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe" --headless --path . --fixed-fps 60 --script res://tests/interaction_smoke.gd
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
rocks
https://ithappystudios.com/free/inferno-world-free/
side walk + curb kit
https://sketchfab.com/3d-models/modular-sidewalk-curb-kit-c762ff5b7d294f36b8349f8ca3662eaa
https://sketchfab.com/3d-models/curb-sidewalk-walkway-3d-asset-kit-7263c73f719d45adb9e84bb4963d955d
https://sketchfab.com/3d-models/sidewalks-367535935e694b84a539216b5b474074
roads
https://sketchfab.com/3d-models/regular-road-modules-revamped-9d7434d1f22748fe80d80c0c70c09212

supermarket
https://sketchfab.com/3d-models/ussr-supermarket-34162e071e444e92b7f09003246ae87b

skybox
https://www.fab.com/listings/6f681b98-97ed-49db-a8fd-3d2642396b26






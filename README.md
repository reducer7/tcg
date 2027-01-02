# TCG - Holodred
We are creating a TCG simulator to get and flip cards.

Fully situated in a bedroom, FPV.

Style guide is in /concept

## Phase 1: bedroom prototype

Open `project.godot` with the standard Godot 4.8 editor and press **F5**.
The portable Windows editor is installed under
`%LOCALAPPDATA%\Programs\Godot\4.8-stable`.

- **Main menu**: **F5** starts here, with **New Game**, **Load Game**,
  **Settings** and **Quit** (`scenes/main_menu.tscn`). Running
  `scenes/bedroom.tscn` on its own (**F6**) still works, but saves nothing.
  **New Game** and **Load Game** show a loading screen while the bedroom loads
  (`scripts/game/loading_screen.gd`).
- **Pause menu**: **Escape** while walking about offers **Resume**,
  **Settings**, **Quit to Menu** and **Quit Game**.
- **Settings**: mouse sensitivity and invert X/Y, shared by all saves and kept
  in `user://settings.cfg`. Both menus use `MenuPanel`
  (`scripts/game/menu_panel.gd`), where graphics settings can be added.
- **Saving**: three slots in `user://saves`. A game is saved when it is started
  and each time you wake up; anything since then is lost on quitting. A save
  holds the day, cash, where you stand, the front door, the shelf, binder,
  pickups already taken, the delivery boxes and the whole card universe
  (`scripts/game/game_state.gd`). Anything new which changes during play needs
  adding there. Saves made before boosters had a series cannot be read. On Windows
  `user://` is `%APPDATA%\Godot\app_userdata\Holo Dread`.
- **Card universe**: each new game makes every physical card once, as described
  in `CARD_GUIDE.md`: series A–M, types 1–13 and 16 finishes, about 59,000
  cards (`CardUniverse`, `scripts/cards/card_universe.gd`). After choosing a
  slot you can type a **seed**, or leave it blank for a random one; the pause
  menu shows it. The same seed gives the same cards, rarities and packs.
  Rarity comes from how many copies of a card and finish exist: a lone copy is
  **Single issue**, and the rest are ranked scarcest first (ties broken by the
  seed), filling each rarity to its "1 in N" share of all cards. So equal counts
  can fall either side of a boundary, and a scarcer finish is not always a
  rarer card. **Unknown** is unused. Cards are never made again: packs and
  pickups only change who owns them. A card's face is the template frame with its
  name, such as `A-01`, printed at runtime (`scripts/cards/card_face.gd`).
- **Collector market**: ten NPCs buy from the same unopened supply you draw
  from (`CollectorMarket`, `scripts/market/collector_market.gd`). Each starts
  with $50, is paid daily for 100 days, and each night either saves or buys one
  pack, by the purchase profiles in `CARD_VALUES.md`. They trade with one
  another and with you on the open market (`TRADING.md`). **Market research** on
  the computer shows the supply, last night's totals, news of the rarest cards,
  the cards each NPC has been seen to get and the latest sales.
- **WASD**: walk; **mouse**: look. A faint crosshair marks what you are aiming
  at; it is hidden while you are looking at or using something.
- **E** or **left click**: interact with what you are looking at,
  continue/close dialogue, or go back from a poster or the window. Wherever
  **E** is mentioned below, a left click does the same, except at the computer
  and in the binder, where clicks work what is on screen.
- **Wardrobe**: once it is open, look inside and press **E** to hide, or look at
  a door to close it. While hidden you can look around a little; **E** or
  **Escape** opens the doors and steps you out, facing into the room.
- **Bed**: look at it and press **E** for a choice; **Cancel** or **Escape**
  closes it. **Sleep** lies you down, closes your eyes and starts the next day
  once you are up again; it cannot be interrupted. It first warns you if
  boosters are still in the buys box (they may be stolen) or the front door is
  open, though nothing is stolen yet. The room lights drop to 20% after the
  first blink and come back on waking. **Hide** gets you under the bed, and
  **E** or **Escape** gets you back out.
- **Computer**: press **E** to sit down at **CardOS**. Use the mouse (or Tab,
  the arrows and Enter) to open an app from its desktop icon or the **CardOS**
  Start menu. The taskbar shows unread mail, your funds and the day. **Escape**
  closes the Start menu, then returns to Home, then stands you up; the **Stand
  up** button does too. The **Garbage bin** is always empty for now.
- **Card binder**: look at the books on the desk and **left click** (or press
  **E**) to sit down with it. Click a card to take it out, move the mouse to tilt
  it and catch the light, and click it to flip it. Clicking away, **E** or
  **Escape** puts it back; **E** or **Escape** again stands you up.
  Click the arrows, press **A**/**D** or the arrow keys, or scroll to turn the
  page. **Series tabs** run along the bottom (A–M) and the open series' **card
  tabs** down the right, with `+` for a card's good versions and `-` for its bad
  ones. Series, cards and versions not yet seen are not shown: each version has
  its own pocket, which stays blank until then, and counts any spare copies.
  The good versions are Standard, Foil, Holo, Reverse holo, Cosmos, Cracked
  ice, Rainbow and Gold; the bad ones B&W, Misprint, Cursed, Mascara rain, Black
  mould, Dot matrix, Double cursed and Deep black. The binder starts empty. The
  finishes, card back and glow are drawn by `shaders/card.gdshader`, and the
  cursed cards' 3D tentacles, which drift towards the mouse, by
  `shaders/tentacles.gdshaderinc`.
- **Card pickups**: cards are lying on the side table and the desk, and their
  edge glows while the crosshair is on them. **Left click** or press **E** to
  pick one up and look at it. A third is found by searching the small box (**E**
  on "Check boxes"). A card is then held up: click it to flip it, then **Add to
  Collection** (or **E**) to file it in the binder, or **Drop** (or **Escape**)
  to leave it where it was. Each is a `CardPickup` node under `CardPickups` in
  `scenes/bedroom.tscn`, and is given a random Common or Rare from the universe.
  To stash one in something with dialogue, hide it, clear its collision layer
  and set it as that node's `hidden_card`.
- **Booster packs**: kept in three open boxes on the wall shelf; aim at them and
  press **E** ("Check boxes") for a close-up, then click any pack you can see to
  take it out (**Put back**, **E** or **Esc** returns it). A loose pack on the
  desk can be picked up, which holds it up like a card (`BoosterViewer`,
  `scripts/booster/booster_viewer.gd`): click it to flip it, then **Add to
  Collection** (or **E**) to send it to the shelf, or **Drop** (or **Esc**) to
  leave it where it was. The `BoosterShelf` node
  (`scripts/booster/booster_shelf.gd`) starts empty. Every pack is of one series
  (`Booster`), named when it is held up; the loose pack is series A. Each pickup
  is a `BoosterPickup` (`scripts/booster/booster_pickup.gd`) with its `pack`
  scene and `series`. The pack designs are in `assets/ours/packs`. Each wrapper
  has its type and series printed on the front
  (`scripts/dev/booster_pack_frame.gd`); artwork is still to come.
- **Opening packs**: whenever a pack is held up (from the shelf, the desk or a
  parcel), choose **Shuffle open** (**1**: the front two cards go to the back),
  **Open** (**2**: as packed), **Reverse open** (**3**: back card first) or
  **Fast open** (**4**). For the first three the top is sliced off, the cards are
  drawn out face down, the sleeve is destroyed and each card is turned over
  (click or **E** for the next). A fast open skips that. All four end with the
  cards laid out in a grid with their rarity and floor value, where a card
  wobbles and tilts under the mouse; **Done**, **E** or
  **Escape** closes it. There is no backing out; every card goes into the binder. A pack is ten cards taken from
  its series' unopened supply when it is opened, at least one of them Rare
  or better, packed with the rarest at the back (`PackOpener`,
  `scripts/booster/pack_opener.gd`).
- **Trade boxes**: two open boxes by the door, with handwritten "Buys" and
  "Selling" notes (`assets/ours/trade_box.tscn`).
- **Deliveries**: sleeping puts both boxes outside the door (`Delivery`,
  `scripts/delivery.gd`). The selling box is emptied, and every pack on order
  arrives in the buys box, up to five to a parcel. Open the door and press **E**
  on either box to bring both in.
- **Selling**: Card - S - Mart buys any card at its floor price. Mark cards in
  **Card - S - Mart (Buy/Sell) → Sell** on the computer (`SalePanel`,
  `scripts/interaction/sale_panel.gd`),
  which sorts by floor price, name or series, or take a card out of the binder.
  **Sell duplicates**, in both places, keeps one of each card and finish. A
  bundle waits in the selling box until it is collected overnight, before the
  landlord calls. Payment is in whole dollars; leftover cents are kept as credit
  towards the next sale. Sold cards return to the unopened supply, and a binder
  pocket left empty by a sale says "Sold".
- **Sales slip**: each parcel of bought packs has a dot-matrix slip from
  Card - S - Mart, read when the parcel is opened (`PackingSlip`,
  `scripts/packing_slip.gd`, laid out as in `PACKING_SLIPS.md`).
- **Landlord notes**: the notes on the door are dot-matrix printouts too
  (`LandlordSheet`, `scripts/landlord_sheet.gd`, laid out as in
  `LANDLORD_NOTES.md`). Both share their paper and print head in
  `scripts/dot_matrix_sheet.gd`. Rent rules are in `RENT.md`.
- **Card - S - Mart**: **Card - S - Mart (Buy/Sell) → Buy** on the computer
  sells booster packs by series and
  pack type (`PackStore`, `scripts/interaction/pack_store.gd`), delivered the
  next day. Prices, draw rules and days on sale for each type are in
  `CARD_VALUES.md` and `PackRules` (`scripts/cards/pack_rules.gd`). Rare gold
  and Noir are locked until their triggers are designed.
- **Open market**: **Market (Buy/Sell)** (`MarketPanel`,
  `scripts/interaction/market_panel.gd`) trades single cards with the other
  collectors, settled overnight. Each card has a price chart (`PriceChart`,
  `scripts/interaction/price_chart.gd`). Rules, personalities, charts and the
  balance simulation are in `TRADING.md`.
- **Orders and Trades**: a computer app (`OrdersPanel`,
  `scripts/interaction/orders_panel.gd`) listing packs on the way and past
  orders. An order can be cancelled only on the day it was made, which refunds
  its price and returns its cards to the supply. The Sales tab lists what has
  been sold to Card - S - Mart; the Trades tab lists open market deals.
- **Parcels**: pick one up from the buys box, then **Open** (or **E**) or
  **Drop** (or **Esc**). Opening lifts the packs out one at a time: **Add to
  Collection** sends one to the shelf and **Drop** returns it to the parcel. An
  emptied parcel is destroyed; otherwise it goes back in the buys box.
- **Day start**: "Monday, Day 1" fades in and out in the middle of the screen,
  swaying and shimmering like foil, whenever a day starts
  (`scripts/day_announcement.gd`).
  The HUD, crosshair and prompts are hidden and interaction is paused for those
  four seconds; walking and looking still work.
- **Desk calendar**: on top of the PC, showing the weekday and day number. The
  game starts on `MON 1`, with a seven-day week. Set `day` on `DeskCalendar`
  (`scripts/desk_calendar.gd`) to change it, which announces the new day;
  sleeping adds a day. There are no years.
- **Cash**: floating foil text top right, swaying like the cards, in whole dollars,
  starting at $37. It is hidden
    along with the controls line at the computer and in the card screens; the
    terminal shows the same amount as **Funds** in its header. Set
  `cash` on `HUD/Cash` (`scripts/cash_label.gd`) to change it. Overnight sale
  proceeds (`+$X`) and cash the landlord seizes (`-$X`) float up beneath it once
  the new day has been announced.
- **Escape**: leave a view or the computer, close dialogue, or open the pause
  menu; **left click**: capture the cursor if it has been released.
- All three phases of `BEDROOM_INTERACTIONS.md` are in, without the optional
  sounds: the door, both posters, the window (leaving it fogs the
  glass briefly), the computer, the wardrobe and the boxes, which are all empty
  apart from the booster boxes on the shelf.
  Music will be added later.
- **Front door**: swings into the room; **E** on it opens and closes it, first
  stepping you back if you are in the way, as the wardrobe doors do
  (`scripts/interaction/door_interactable.gd`). Outside, a plain corridor under
  fluorescent tubes runs 22 m each way before turning, with no other doors
  (`scripts/hallway.gd`). It has a stencilled "LG" floor marker and hanging
  exit sign to the left, arrows to the kitchen and lobby to the right (and to the
  facilities, right and then up), and a few
  flickering tubes (`FLICKERING`). You can walk a few steps out before feeling
  unwell (`HallBounds`, `scripts/hall_bounds.gd`), and **Fast sleep** is not
  offered while you are out there. Deliveries are left there. Room lights
  leave render layer 2 out of their cull mask so they do not tint the corridor;
  do the same for any new one.
- Phase 1 of `COMPUTER_INTERFACE.md` is in: the desktop shell and transition,
  with placeholder app pages. The computer now runs CardOS, a full-screen
  1990s-style desktop: `scripts/interaction/cardos_art.gd` draws its icons,
  wallpaper and bevels over `scenes/holo_desktop_theme.tres`, and its
  `DotGothic16` font is under the SIL Open Font License
  (`assets/fonts/DotGothic16-OFL.txt`).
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
& "$env:LOCALAPPDATA\Programs\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe" --headless --path . --fixed-fps 60 --script res://tests/menu_smoke.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tests/universe_smoke.gd
```

To preview the eviction end screen without playing through the story, open
`tests/eviction_preview.tscn` in Godot and press **F6** (Run Current Scene).
Alternatively, run this in PowerShell from the project folder. The game window
stays open; close it to exit. This preview does not load or overwrite a save:

```powershell
& "$env:LOCALAPPDATA\Programs\Godot\4.8-stable\Godot_v4.8-stable_win64.exe" --path . --scene res://tests/eviction_preview.tscn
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






# Holo Dread: Monitor Interface

> **Superseded look:** the terminal is now **CardOS**, a full-screen 1990s-style
> desktop in the plum palette. It replaces the visual direction below (teal and
> cyan holographic panel, bedroom visible around the edges, original font). The
> interaction, input and transition rules still apply.

## Purpose

The bedroom PC is the gateway to the main trading gameplay. The player approaches the physical monitor, presses **E**, sits down, and enters an expanded, holographic-style desktop that fills most of the screen. The workspace should feel anchored to the monitor, not like an unrelated full-screen menu.

This is a **high-frequency, long-session interface**. Prioritise legibility, responsiveness, navigation, and comfort over visual effects.

## Established context

- Engine: Godot 4, GDScript, Compatibility renderer.
- Game: *Holo Dread*, a TCG buying/selling simulator with story and endless modes.
- Bedroom: first-person, fixed principal location; existing PC interaction and seated camera view.
- Current terminal: Card-S-Mart Terminal with **Buy**, **Sell**, **Messages**, and **Market research**.
- Existing UI typography and warm cream / amber / teal palette should be retained.
- Existing Escape-to-stand interaction should remain reliable.

## Experience goal

1. In walking mode, the physical monitor is visible on the desk.
2. Looking at the PC within interaction range shows **[E] Use computer**.
3. Pressing E moves the camera smoothly to the seated view and disables walking/mouselook.
4. The physical screen brightens briefly; a UI panel visually expands from its screen position into a large, near-full-screen workspace over **0.3–0.5 seconds**.
5. The bedroom remains subtly visible around the workspace perimeter, reinforcing that the player is still sitting at the PC.
6. The interface supports long sessions with mouse-driven navigation, readable content, and persistent navigation between apps.
7. Pressing Escape closes the active subview first where appropriate, then closes the desktop and returns to the standing first-person view. Never trap the player in the UI.

## Visual direction

**Theme:** restrained holographic desktop, not a flashy futuristic HUD.

- Central workspace: very dark teal, approximately **90–95% opaque**.
- Outer frame: restrained translucency, allowing hints of the bedroom.
- Borders: thin cyan; amber for occasional emphasis and continuity with dialogue UI.
- Text: warm off-white, high contrast, retaining the existing font style.
- Buttons and panels: dark, flat surfaces with clear hover, focus, selected, and disabled states.
- Cards: subtle elevation, depth, and restrained cyan selection highlights.
- Glow: low intensity, decorative only; never behind dense text.
- Motion: smooth expansion and fade, no constant pulsing or distracting distortion.
- Avoid heavy transparency behind prices, card descriptions, and buttons.

The main workspace should occupy most of the viewport, with safe margins. Scale gracefully across common PC resolutions and aspect ratios. Avoid hardcoded pixel positions for primary content.

## Navigation and information architecture

Keep the four existing primary apps:

| App | Initial purpose | Later expansion |
| --- | --- | --- |
| Buy | Browse products and inspect listings | Filters, search, pack purchases, availability |
| Sell | View owned cards and list items | Pricing, listing management, completed sales |
| Messages | Read contacts and notifications | Offers, deliveries, narrative messages |
| Market research | View sample card market data | Price history, rarity, trends, comparisons |

Provide a consistent desktop shell with:

- A visible app switcher or persistent navigation.
- Clear current-app heading and a way back to the home view.
- Consistent content padding and text hierarchy.
- Scrollable content areas for large inventories.
- Reusable card/listing components rather than bespoke UI per screen.
- Clearly distinguish selected cards, owned inventory, and available listings.
- Placeholder data must be labelled as placeholder; do not invent a functioning economy yet.

### Initial screen

Retain the four app choices, but present them as part of the expanded desktop rather than text confined to the physical monitor. Use the existing labels: **Buy**, **Sell**, **Messages**, **Market research**.

## Interaction and input rules

- PC interaction uses the existing player interaction manager; do not add a competing E-raycast system.
- Entering the desktop disables player movement and mouse-look, releases the cursor, and gives keyboard/mouse focus to the UI.
- Leaving restores mouse capture and the exact movement/camera state expected by the bedroom controller.
- **Escape priority:** dismiss modal/expanded card → return from subview if applicable → close desktop and stand up. Make the current action understandable.
- Support mouse click, scroll, and keyboard focus; avoid hover-only controls.
- Prevent repeated E presses or rapid Escape presses from stacking transitions.
- Keep an obvious **Stand up** action in the UI in addition to Escape.
- Allow users to reduce or skip transitions later; avoid motion that slows frequent visits.

## Recommended Godot architecture

Use standard Godot UI, **not actual 3D holographic geometry**, for the primary workspace:

- `CanvasLayer`: desktop overlay above the 3D world.
- `Control` containers: responsive layout and app panels.
- `Tween` / `AnimationPlayer`: open and close transitions.
- Existing `Camera3D` and seated `Marker3D`: camera placement.
- Reusable app scenes for Buy, Sell, Messages, and Market research.
- A desktop controller responsible for navigation and UI lifecycle.
- Shared UI theme/resources for colours, typography, spacing, and button states.

Suggested separation of concerns:

- **Player/interaction controller:** detects PC and requests seated mode.
- **Desktop controller:** owns overlay visibility, transitions, navigation, focus, and exit.
- **App views:** render their own content and emit actions; do not control player movement.
- **Data services/models:** eventually supply cards, inventory, market listings, and messages independently of the UI.

Do not move trading rules into UI scripts. Use signals or clearly defined methods to connect UI actions to gameplay services.

## Transition design

### Enter

1. Validate the PC interaction and enter the seated state.
2. Move camera to the existing seated view.
3. Briefly brighten the physical screen (optional, subtle).
4. Reveal the overlay, scaling/fading from the projected monitor area into the final workspace.
5. Enable UI input only when the transition is ready.

### Exit

1. Dismiss any transient UI and request desktop close.
2. Animate the workspace back toward the physical monitor.
3. Hide the overlay, restore the room camera/player state, and recapture the mouse.

If projected screen coordinates are awkward, a carefully aligned 2D scale/fade is acceptable. **Do not build an expensive 3D UI just for the effect.**

## Accessibility and usability

- Keep essential text readable at normal desktop resolutions; provide scalable UI sizing.
- Maintain sufficient contrast; don't rely on colour alone for selection or status.
- Show clear hover and keyboard focus states.
- Support large inventories through scrolling, filtering, and consistent navigation patterns.
- Avoid animations that interrupt repeated buying/selling workflows.
- Preserve app state when switching between apps where practical (e.g., selected filters and scroll position).
- Ensure all UI remains within safe screen bounds at different aspect ratios.

## Implementation phases

### Phase 1: Desktop shell and transition

**Build only:**

- Hook into the existing seated PC interaction.
- Expand from monitor to large desktop overlay.
- Preserve existing typography and palette.
- Show the four existing app buttons.
- Make Escape / Stand up reliably close the UI and restore control.
- Handle rapid input without stuck camera or cursor.

**Acceptance:** enter, view desktop, click each app placeholder, return home, exit, and repeat ten times without state errors. Test at two viewport sizes.

**Stop and report before Phase 2.**

### Phase 2: Reusable app navigation

- Create separate views for Buy, Sell, Messages, and Market research.
- Add persistent navigation, reusable listing/card UI, scrolling, and empty states.
- Use explicitly labelled placeholder content.
- Ensure mouse and keyboard focus work correctly.

**Acceptance:** navigate among all four apps without re-entering the PC; layouts remain readable at different resolutions.

**Stop and report before Phase 3.**

### Phase 3: Trading-ready foundations

- Define clean data interfaces for cards, listings, inventory, messages, and market research.
- Add reusable card detail and confirmation panels.
- Wire UI to test data or existing gameplay services, clearly distinguishing mock from real behaviour.
- Add loading, empty, error, and confirmation states.

**Acceptance:** demonstrate a representative browse → inspect → action → feedback flow without coupling business logic to UI nodes.

**Stop and report before adding the economy.**

### Phase 4: Polish (later)

- Subtle holographic opening/closing sound and restrained glow.
- Optional UI motion settings.
- Story-mode anomalies appearing gradually in otherwise normal apps.
- Consistent card visual motif across trading UI, dialogue, and inventory.

These are future enhancements, **not blockers** for the initial desktop.

## Constraints

- Preserve bedroom geometry, exterior, existing lighting, shaders, and working interaction prompts.
- Preserve Compatibility renderer support and avoid unnecessary plugins.
- Do not implement the full economy, trading backend, or apocalypse narrative in this task.
- Do not replace the established UI font and colour identity.
- Reuse existing scene structure and scripts where practical; inspect before refactoring.
- Make small, testable changes and report files changed and any assumptions.

## Definition of done for initial milestone

The player can walk to the PC, press E, sit, see a polished expanded Card-S-Mart desktop with four functional navigation placeholders, and stand up again. The interface is readable, consistent with *Holo Dread*, works at common screen sizes, and never breaks player movement, camera orientation, or cursor capture.

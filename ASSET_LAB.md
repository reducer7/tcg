# Holo Dread: Developer Asset Lab

## Objective
Build a reusable, developer-only 3D asset inspection scene inside the existing Holo Dread Godot project. The first use case is inspecting trading-card booster pack models produced or modified by coding agents. This is a development tool, not a player-facing feature.

## Core principles
- Keep the Asset Lab in the same Godot project so it uses real game assets and materials.
- Keep it isolated from gameplay scenes and production UI.
- Inspect existing project conventions before adding files or changing structure.
- Implement incrementally; prioritize a working v0.1 over an elaborate editor.
- Avoid adding third-party plugins unless absolutely necessary.
- Never modify an asset merely to make it look better in the Lab; fix the source asset or its shared material instead.

## Suggested structure (adapt to existing project)
```text
scenes/dev/asset_lab.tscn
scripts/dev/asset_lab.gd
assets/packs/
```
Do not reorganize existing assets simply to match this example. Asset discovery should use an explicitly configured root directory, with a simple extension allowlist for supported Godot scene/model resources. Prefer `.tscn`, `.scn`, `.glb` and `.gltf` as appropriate to the current import workflow. Do not assume every file in the directory is a loadable model.

## v0.1 requirements

### Asset browser
- List supported assets under a configurable root directory, including relevant subfolders.
- Show clear, human-readable names; distinguish duplicate filenames by relative path.
- Selecting an asset instantiates it into a dedicated preview container.
- Free the previously instantiated preview before loading another.
- Handle missing, invalid, or incompatible assets gracefully with an on-screen error.
- Avoid executing arbitrary asset scripts from untrusted sources; only preview project-controlled resources.

### 3D inspection
- Neutral floor and background, with studio lighting.
- Orbit camera around the selected model using mouse drag.
- Zoom with mouse wheel; clamp distance to safe limits.
- Frame the model using its visible bounds so differently sized assets remain inspectable.
- Provide a Reset View button.
- Display a simple scale reference, with a toggle to hide it.

### Lighting presets
- Studio: clear, neutral lighting for geometry and material inspection.
- Bedroom: approximate the current game's bedroom lighting using shared lighting settings where practical; label this as an approximation if not identical.
- Switching presets must not change the underlying asset materials.

### Reload
- Provide a Reload Asset button to discard the current preview instance and load the selected asset again.
- Explain in the UI if an external file change requires Godot's importer to finish before the updated model can appear.
- Do not promise live filesystem hot-reload or automatic reimport in v0.1.

### Screenshot
- Provide a Capture Screenshot button that saves the preview viewport to a clearly named PNG in a writable development output location.
- Include the asset name and timestamp in the filename; sanitize filenames.
- Show the saved location or a useful error message.
- Do not save generated screenshots into the production asset tree by default.

## UI layout
- Left: searchable/scrollable asset list (simple scrollable list is sufficient for v0.1).
- Center: large 3D preview viewport.
- Right or bottom: selected asset name, lighting preset, reset, reload, screenshot, scale-reference toggle, and short control hints.
- UI must remain usable at the project's normal development window size.

## Implementation phases

### Phase 1: Minimal inspection scene
1. Inspect Godot version, existing project structure, asset import conventions, and input bindings.
2. Create a standalone `asset_lab.tscn` with a preview container, camera, lighting, floor, and minimal UI.
3. Load one known-good booster pack asset.
4. Implement orbit, zoom, framing, and reset.
5. Confirm the normal game startup scene remains unchanged.

**Acceptance:** A developer can open the Lab scene directly in Godot, see a pack, rotate it, zoom it, and reset the view.

### Phase 2: Asset selection and reload
1. Discover supported project-controlled model resources under the configured root.
2. Add a selection list and clear error states.
3. Replace the preview instance safely on selection.
4. Add Reload Asset and document Godot import limitations.

**Acceptance:** A newly imported pack appears in the list after refresh/reopen as appropriate; selecting it displays the correct model without accumulating old instances.

### Phase 3: Lighting and screenshots
1. Add Studio and Bedroom lighting presets.
2. Add a visible scale reference toggle.
3. Add screenshot capture and user-facing success/error feedback.
4. Verify screenshots reflect the currently selected model and lighting.

**Acceptance:** The same pack can be compared under both lighting presets, and a screenshot can be saved for agent feedback.

## Deferred features (not v0.1)
- Wireframe and UV inspection.
- Animation selection and playback for pack opening.
- Opened/closed pack state previews.
- Material property editing.
- Automated screenshot comparison or annotation.
- Runtime developer menu integration.
- In-game inventory or card pack opening logic.

## Asset creation and review loop
1. Developer provides an asset brief: dimensions, silhouette, palette, material properties, seams/crimps, and desired visual style.
2. Agent creates or updates the source asset and imports it using existing project conventions.
3. Developer opens Asset Lab, inspects all sides, checks scale and both lighting presets.
4. Developer captures a screenshot and provides concrete feedback.
5. Agent changes the source asset, not a Lab-only copy.
6. Developer reloads/reimports as needed and repeats until approved.

## Agent operating instructions
- Before implementation, inspect the existing repository. Do not assume Godot version, renderer, directory layout, or available model files.
- Report the actual entry point for launching the Asset Lab scene.
- Prefer built-in Godot nodes and GDScript unless the project has a compelling established alternative.
- Keep changes scoped to the Lab and its supporting resources.
- Do not change `project.godot` main scene or game controls without explicit approval.
- Preserve existing asset import settings and material consistency.
- If no usable pack model exists, create a clearly labelled temporary test primitive solely for verifying the viewer; do not present it as final pack art.
- Implement one phase at a time and test before advancing.
- After each phase, report changed files, test results, known limitations, and the next recommended step.

## Definition of done for v0.1
- [x] Asset Lab opens independently of gameplay.
- [x] Existing game entry point is unchanged.
- [x] The existing PC tower asset loads successfully by default.
- [x] Orbit, zoom, frame, and reset work.
- [x] Asset list can switch between supported models.
- [x] Reload works within documented import constraints.
- [x] Studio and Bedroom lighting presets work.
- [x] Scale reference can be toggled.
- [x] Screenshot capture saves a PNG and reports its location.
- [x] Invalid assets fail gracefully without breaking the scene.
- [x] No unrelated gameplay systems are modified.

## Opening and using v0.1

Open `project.godot` in Godot, open `scenes/dev/asset_lab.tscn` from the
FileSystem dock, then press **F6** to run that scene independently. The normal
game still starts from `scenes/bedroom.tscn`; do not change the project's main
scene to use the Lab.

The browser scans `res://assets` recursively for supported 3D resources:
`.tscn`, `.scn`, `.glb`, `.gltf`, `.fbx`, and `.obj`. Source-only folders marked
with `.gdignore` are skipped. Change the exported **Asset Root** on the
AssetLab scene to browse another project-controlled directory under
`res://assets`. The booster pack frame is selected on startup. Drag in the preview to
orbit, scroll to zoom, and use **Reset View** to restore the model framing.
Choose **Bedroom (approx.)** for the bedroom-inspired lighting preset.

Put new first-party or mod assets in `res://assets/ours`. The Lab already scans
this folder as part of `res://assets`; use **Refresh Asset List** to discover
newly added supported model files. Existing assets and procedural game content
are intentionally left in place.

Screenshots are saved under `user://asset_lab_captures`; the UI reports the
resolved location. Godot must be running with a graphical preview to capture
screenshots. If an external model was edited, wait for the Godot importer to
finish before using **Reload Asset**; the Lab does not automatically reimport
or live-reload files.

Run the Asset Lab smoke checks from PowerShell after importing the project:

```powershell
& "$env:LOCALAPPDATA\Programs\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tests/asset_lab_smoke.gd
```

The headless test checks scene loading, model selection, orbit/zoom/reset,
lighting, reload, search, incompatible-resource handling, and headless
screenshot feedback. Running the same command without `--headless` also
verifies PNG capture and its reported location.

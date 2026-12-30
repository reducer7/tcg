### World Scale and Proportions

All 3D environments must use consistent real-world proportions.

**Fundamental rule: 1 Godot unit = 1 metre.**

#### Reference dimensions
- Player height: 1.75 m (camera)
- Eye level: 1.65 m
- Standard door: 2.0 m
- Residential ceiling: 2.5 m
- Passenger car: 4.5 m long
- Streetlight: 7 m
- Small tree: 5 m
- Mature tree: 10 m
- Large retail building: 8 m

#### Mandatory rules
1. Every generated object must have explicitly defined dimensions.
2. All objects must be scaled relative to the player.
3. Trees must not exceed 15 m unless specifically requested.
4. Background objects must use physically plausible dimensions.
5. Distance must not be simulated by arbitrarily enlarging objects.
6. Imported assets must be checked for unit-scale consistency.
7. Validate object proportions against nearby reference objects before considering a scene complete.
8. Prefer correcting mesh dimensions and source assets over applying arbitrary node scaling.

#### Visual validation
Before completing any environment changes, check:
- Player-to-building proportions.
- Tree-to-building proportions.
- Car-to-road proportions.
- Door-to-player proportions.
- Streetlight-to-building proportions.

If proportions look incorrect, fix the underlying dimensions rather than adjusting the camera to disguise the problem.

#### Exterior audit
- The `WindowView` parent has an identity transform. Imported bare-tree meshes
  are approximately 2.2-3.0 m tall before placement; their world-space heights
  and those of the pines are 8-12 m. Bare trees are at world Z positions
  -140 to -185 m, rooted on the terrain rather than enlarged for distance.
- The store body is 8 m tall, streetlight poles are 7 m tall, and the 11 m
  public road accommodates cars approximately 2 m wide and 3.9-4.5 m long.
  Parking bays are 2.5 m wide and 5.5 m deep.
- The bedroom has since been brought to these references; see the results below.

## Bedroom Proportionality Audit

Perform a complete proportionality audit of the bedroom environment.

The project uses a consistent scale of **1 Godot unit = 1 metre**.

### Reference dimensions

**Room**
- Bedroom: 5.5 × 5.5 × 2.5 m (enlarged by choice from 4.0 × 3.5)
- Door: 0.82 × 0.04 × 2.04 m
- Hallway outside: 1.6 m wide × 2.5 m high, 22 m each way to a turn
- Player height: 1.75 m
- Player eye level: 1.65 m

**Furniture**
- Desk: 1.80 × 0.65 × 0.75 m (widened by choice from 1.40)
- Office chair: 0.60 × 0.60 × 0.90 m
- Single bed: 1.00 × 2.00 × 0.50 m
- Sideboard: 1.20 × 0.45 × 0.80 m
- Wall shelf: 0.90 × 0.25 × 0.04 m
- Built-in wardrobe: 1.80 wide × 2.20 m high, two doors, on the right wall

**Computer**
- Monitor: 0.61 × 0.20 × 0.48 m including stand
- Keyboard: 0.44 × 0.14 × 0.03 m
- Mouse: 0.065 × 0.12 × 0.04 m
- PC tower: 0.22 × 0.45 × 0.45 m

**Decorations**
- Paperback: 0.13 × 0.03 × 0.20 m
- Hardcover: 0.16 × 0.04 × 0.24 m
- Picture frame: 0.20 × 0.03 × 0.25 m
- Trading card: 0.063 × 0.001 × 0.088 m

### Implementation requirements

1. Inspect the actual world-space dimensions of all existing bedroom objects.
2. Compare their dimensions against the reference values.
3. Correct disproportionate objects without changing the established visual style.
4. Preserve the existing room layout where practical.
5. Ensure furniture rests correctly on the floor.
6. Ensure objects placed on furniture have appropriate relative dimensions.
7. Check that shelves are mounted at realistic heights.
8. Ensure adequate walking clearance around furniture.
9. Do not modify camera FOV to compensate for incorrect geometry.
10. Do not change lighting, colours, materials or the low-poly art direction.

### Validation

After making corrections, report the measured dimensions of each major object before and after modification.

Check the scene from the player's normal eye height, ensuring that the room feels believable in first-person perspective.

### Audit results

Sizes are world-space width (X) × depth (Z) × height (Y) in metres.

| Object | Before | After | Note |
|---|---|---|---|
| Room (interior) | 6.6 × 6.2 × 3.0 | 5.5 × 5.5 × 2.5 | audited at 4.0 × 3.5, then enlarged |
| Door | 1.05 × 0.12 × 2.30 | 0.82 × 0.04 × 2.04 | |
| Player capsule height | 1.70 | 1.75 | radius 0.30 |
| Eye level | 1.52 | 1.65 | FOV unchanged |
| Desk | 2.16 × 1.40 × 0.75 | 1.40 × 0.65 × 0.75 | |
| Office chair | 0.53 × 0.59 × 0.88 | 0.60 × 0.60 × 0.90 | |
| Single bed | 1.25 × 2.91 × 0.78 | 1.00 × 2.00 × 0.72 | 0.72 is the headboard; mattress about 0.5 |
| Bedside cabinet | 0.65 × 0.65 × 0.65 | 0.45 × 0.45 × 0.55 | no reference; not a sideboard |
| Table lamp | 0.46 × 0.46 × 0.47 | 0.35 × 0.35 × 0.36 | no reference |
| Wall shelf | 1.50 × 0.38 × 0.61 | 0.90 × 0.25 × 0.04 | plain board with brackets and three open booster boxes (0.25 wide), top at 1.54; booster packs are 0.097 × 0.173 × 0.006 |
| Monitor with stand | 0.75 × 0.17 × 0.72 | 0.61 × 0.20 × 0.48 | |
| Keyboard | 0.58 × 0.20 × 0.04 | 0.44 × 0.14 × 0.03 | |
| Book set (3 books) | 0.48 × 0.24 × 0.30 | 0.38 × 0.19 × 0.24 | hardcover height |
| Rug | 2.70 × 1.80 | 1.80 × 1.20 | no reference; centred on the desk |
| Poster | 0.90 × 1.15 | 0.60 × 0.80 | no reference |
| Window opening (w × h) | 4.2 × 1.8 | 2.4 × 1.2 | sill 0.9, head 2.1 |

- Not in the scene, so not added: sideboard, picture frame and trading cards.
- The chair is pulled out from the desk and turned 23°. Cardboard boxes are
  stacked in the window-side right corner and the back-left area.
- Desk setup added later: desk 1.80 wide, keyboard 0.44 × 0.14 × 0.03, mouse
  0.065 × 0.12 × 0.038, mouse mat 0.25 × 0.21 × 0.004, PC tower
  0.22 × 0.45 × 0.45 (on the desk), can 0.065 × 0.065 × 0.10, pencil 0.19 long.
- Light colours and energies are unchanged; light positions moved with the room.

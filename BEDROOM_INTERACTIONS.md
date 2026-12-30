# Bedroom Interaction System
## Godot 4 Implementation Specification

### 1. Objective

Implement a reusable first-person interaction system for the bedroom environment.

The player must be able to approach objects, look at them, and press **E** to interact.

The system must support dialogue, object inspection, camera transitions, animations and future gameplay interactions.

**Design principle:** Build one reusable interaction framework rather than implementing independent interaction logic for every object.

### 2. Technical Requirements

**Engine:** Godot 4  
**Language:** GDScript  
**Renderer:** Compatibility  
**Perspective:** First-person  
**Primary interaction key:** E  
**Exit interaction:** Escape  

Use Godot's native nodes and systems wherever practical.

#### Core components

- `RayCast3D`: Detect objects the player is looking at.
- `CollisionShape3D`: Provide detectable collision surfaces.
- `Area3D`: Optional proximity detection.
- `CanvasLayer`: Interaction prompts and dialogue.
- `AnimationPlayer` or `Tween`: Object and camera animations.
- `Camera3D`: First-person and inspection views.

### 3. Interaction Framework

Create a reusable interaction system.

Each interactable object should expose:

- An interaction prompt.
- An interaction type.
- An interaction method.
- Optional interaction conditions.
- Optional inspection camera target.

Suggested interface:

- `get_interaction_prompt()`
- `can_interact()`
- `interact()`

The player controller should not contain object-specific behaviour.

#### Detection

1. Cast a ray from the centre of the player's camera.
2. Detect the first eligible interactive object.
3. Confirm the object is within interaction distance.
4. Display the appropriate prompt.
5. When E is pressed, invoke the object's interaction.
6. Hide the prompt when the player looks away or moves out of range.

**Suggested maximum interaction distance:** 2.5 metres.

The system must not allow interactions through walls or other solid objects.

### 4. Player Interaction States

Implement the following states:

| State | Description |
|---|---|
| WALKING | Normal WASD movement and mouse look |
| INSPECTING | Camera focused on an object |
| SEATED | Player using the computer |
| DIALOGUE | Dialogue displayed with movement restricted |

#### State requirements

- Only one interaction state may be active at a time.
- Player movement must be disabled during inspection and seated interactions.
- Mouse input must be handled appropriately for each state.
- Escape should return the player to normal movement where appropriate.
- Camera transitions must be smooth.
- Repeated E presses must not trigger duplicate interactions.

### 5. Required Interactions

#### 5.1 Bedroom Door

> Superseded: the door now opens onto a hallway (see `README.md`). The player
> still cannot leave the bedroom.

**Prompt:** `[E] Open door`

**Behaviour:**

When the player interacts with the door, display:

"Not sure I want to go out there..."

The door must remain closed.

The player can dismiss the dialogue and continue exploring.

Do not implement travel outside the bedroom.

#### 5.2 Posters

**Prompt:** `[E] Examine poster`

**Behaviour:**

- Smoothly move or zoom the camera toward the poster.
- Centre the poster in the player's view.
- Disable player movement during inspection.
- Allow the player to return using Escape.
- Restore the original camera position and orientation.

The system should support multiple posters without requiring separate inspection implementations.

#### 5.3 Computer

**Prompt:** `[E] Use computer`

**Behaviour:**

- Transition the camera to a seated viewing position.
- Frame the monitor naturally.
- Disable normal player movement.
- Display a temporary computer interface or placeholder.
- Make the mouse available for future UI interaction.
- Press Escape to exit the computer and return to walking.

Do not implement the full TCG trading interface yet.

The computer interaction must be designed to support future interfaces for buying, selling, messaging and market research.

#### 5.4 Wardrobe

**Prompt:** `[E] Open wardrobe`

**Behaviour:**

- Animate the wardrobe doors opening.
- Allow the player to examine the interior.
- Press E again to close the wardrobe.
- Prevent overlapping animations.

Use an `AnimationPlayer` or Tween.

The wardrobe must remain in its current state until the player interacts again.

#### 5.5 Bedroom Window

**Prompt:** `[E] Look outside`

**Behaviour:**

- Smoothly move the camera toward the window.
- Frame the exterior shopping centre.
- Disable normal movement.
- Allow the player to exit inspection using Escape.
- Restore the previous camera position and orientation.

**Condensation effect:**

When leaving window inspection:

1. Display a faint breath mark on the inside of the glass.
2. Use a transparent texture or shader.
3. Fade the condensation gradually over approximately 6 seconds.
4. Ensure the effect does not permanently obscure the exterior.

The effect should be subtle and atmospheric.

#### 5.6 Cardboard Boxes

**Prompt:** `[E] Check boxes`

**Behaviour:**

- Allow the player to inspect nearby boxes.
- Display a short description or placeholder contents.
- Support future inventory and delivery mechanics.
- Return to normal movement when inspection ends.

The system should allow individual boxes to have different contents and descriptions.

### 6. User Interface

Implement a minimal interaction UI.

#### Interaction prompt

Display a small prompt near the centre or lower centre of the screen.

Example:

**[E] Examine poster**

Requirements:

- Readable against dark backgrounds.
- Consistent styling across all interactions.
- Hidden when no valid object is targeted.
- Must not obstruct the player's view unnecessarily.

#### Dialogue

Create a reusable dialogue component supporting:

- Short text messages.
- Manual dismissal.
- Future multi-line dialogue.
- Future dialogue sequences.

Use a `CanvasLayer` so dialogue remains independent of the 3D camera.

### 7. Camera System

Implement reusable camera transitions.

Requirements:

- Smooth interpolation between walking and inspection views.
- Configurable transition duration.
- Configurable target position and orientation.
- Preserve the player's original viewpoint.
- Restore the original viewpoint when exiting.
- Prevent camera movement conflicts.

**Suggested transition duration:** 0.4–0.7 seconds.

Avoid hardcoded camera coordinates inside individual interaction scripts.

Prefer dedicated `Marker3D` nodes defining inspection viewpoints.

### 8. Project Architecture

Use modular GDScript components.

Suggested responsibilities:

| Component | Responsibility |
|---|---|
| Interaction detector | Raycast targeting and interaction distance |
| Interactable base | Common interaction contract |
| Interaction manager | State transitions and interaction lifecycle |
| Interaction UI | Prompts and dialogue |
| Camera controller | Inspection transitions |
| Object scripts | Individual interaction behaviours |

Adapt the implementation to the existing project architecture.

Do not duplicate functionality already present.

### 9. Implementation Phases

#### Phase 1: Core Framework

Implement:

- Raycast detection.
- Interaction prompts.
- E key handling.
- Reusable interaction interface.
- Basic dialogue.
- Interaction state management.

**First test object: Bedroom door.**

Acceptance criteria:

- Player approaches the door.
- Looking at it displays `[E] Open door`.
- Pressing E displays the specified dialogue.
- The door remains closed.
- Dialogue can be dismissed.
- Normal movement resumes.
- Looking away removes the interaction prompt.

**Stop after Phase 1 and report results before proceeding.**

#### Phase 2: Camera Interactions

Implement:

- Poster inspection.
- Computer seating.
- Window inspection.
- Smooth camera transitions.
- Escape handling.

Acceptance criteria:

- Camera moves smoothly into inspection positions.
- Player movement is disabled during inspection.
- Escape returns the player to the previous walking view.
- Repeated interactions do not break camera positioning.
- The computer placeholder is usable with the mouse.

**Stop after Phase 2 and report results.**

#### Phase 3: Physical Interactions

Implement:

- Wardrobe opening and closing.
- Box inspection.
- Window condensation.
- Optional interaction sound effects.

Acceptance criteria:

- Wardrobe animation plays correctly.
- Boxes can display individual descriptions.
- Window condensation appears and fades naturally.
- No interaction causes player movement or camera state to become stuck.

### 10. Constraints

- Preserve the existing bedroom layout.
- Preserve all current lighting and shaders.
- Preserve the existing first-person movement system.
- Do not modify the exterior environment.
- Do not introduce unnecessary third-party dependencies.
- Maintain compatibility with the Godot Compatibility renderer.
- Prefer reusable components over object-specific implementations.
- Do not implement unrelated gameplay features.

### 11. Definition of Done

The interaction system is complete when:

- All six interaction types work.
- Interaction prompts appear consistently.
- E activates the targeted object.
- Escape exits inspection and computer modes.
- Player movement and mouse capture are restored correctly.
- Camera transitions are smooth.
- Interactions cannot be triggered through walls.
- Repeated interactions do not cause state errors.
- No existing bedroom functionality is broken.

### 12. Future Extensions

The architecture should accommodate:

- TCG inventory management.
- Pack opening.
- Card inspection.
- Deliveries.
- Computer-based trading.
- Story events.
- Environmental changes.
- Conditional dialogue.
- Item collection and storage.

These features are outside the current implementation scope.
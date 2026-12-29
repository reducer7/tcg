Before the Storm - painted stylized sky (free single sky)
Rabbit Hole Studio

FILES
  before_the_storm_4k.png        4096x2048 equirectangular panorama, sRGB, 8-bit
  before_the_storm_4k.exr        4096x2048 equirectangular, scene-linear, 16-bit half float (ZIP, lossless).
                      No boosted sun disk in this sky (the sun is soft or behind clouds); peak value 0.72.
                      This is a stylized EXR, not a captured HDRI: use it for the background and soft ambient light,
                      and light the scene with a directional light from the preset below.
  before_the_storm_light.json    light preset: direction to the sun, colour, intensity, ambient colour/intensity, fog colour
  before_the_storm_godot.tscn    ready-made Godot 4 scene (WorldEnvironment + DirectionalLight3D)

LIGHT
  sun azimuth 75.0 deg, elevation 16.0 deg (azimuth 0 = image centre, positive = to the right)
  direction to light, Y-up: [0.9285, 0.2756, 0.2488]
  colour #FFF4D0 (sRGB), intensity 0.55

GODOT 4
  1. Copy this whole folder anywhere inside your project (paths in the .tscn are relative).
  2. Open before_the_storm_godot.tscn, or instance it in your level. Delete any other WorldEnvironment / DirectionalLight3D.
  Orientation note: Godot shows the panorama centre at +Z. The light in the .tscn already accounts for this:
  the Y-up direction (x, y, z) from the JSON becomes (-x, y, z) in Godot.
  If you build your own setup, use that conversion, or the sun in the sky and the shadows will not match.

BLENDER
  A plain Environment Texture node puts the panorama centre at +X, but the JSON uses centre = +Y (Z up).
  Add Texture Coordinate (Generated) -> Mapping (type Vector, Rotation Z = -90 deg) -> Environment Texture Vector.
  Then point a Sun lamp along direction_to_light_blender_zup from the JSON; the sun in the sky and the shadows will match.

OTHER ENGINES
  Use the PNG or EXR as an equirectangular (latitude-longitude) panorama.
  Point a directional light along the JSON direction (convert axes to your engine's convention).

The full Stylized Skies pack has all 15 painted skies (this free sky included), with Unity and Godot setups.

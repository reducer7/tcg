class_name WindowInteractable
extends InspectInteractable
## Leaves a breath mark on the glass after the player looks outside.

const APPEAR := 0.5
const FADE := 5.5

## Its material needs a "strength" shader parameter.
@export var breath: MeshInstance3D

var _tween: Tween


func leaving() -> float:
	if _tween:
		_tween.kill()
	var material: ShaderMaterial = breath.material_override
	material.set_shader_parameter("strength", 0.0)
	breath.show()
	_tween = create_tween()
	_tween.tween_property(material, "shader_parameter/strength", 1.0, APPEAR)
	_tween.tween_property(material, "shader_parameter/strength", 0.0, FADE)
	_tween.tween_callback(breath.hide)
	return 0.0

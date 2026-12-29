class_name CameraController
extends Node
## Glides a separate camera between the player's view and a viewpoint, so the
## player's own camera is never moved.

@export var player_camera: Camera3D
@export_range(0.4, 0.7) var duration := 0.5

var camera := Camera3D.new()
var _tween: Tween
var _from: Transform3D
var _from_fov: float


func _ready() -> void:
	add_child(camera)


func focus(target: Transform3D, fov: float) -> Tween:
	if not camera.current:
		camera.global_transform = player_camera.global_transform
		camera.fov = player_camera.fov
		camera.near = player_camera.near
		camera.far = player_camera.far
		camera.make_current()
	return _move(target, fov)


func release(delay := 0.0) -> Tween:
	var tween := _move(player_camera.global_transform, player_camera.fov, delay)
	tween.tween_callback(player_camera.make_current)
	return tween


func _move(target: Transform3D, fov: float, delay := 0.0) -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if delay > 0.0:
		_tween.tween_interval(delay)
	# Read the start late: a hiding place may move the camera during the delay.
	_tween.tween_callback(func() -> void:
		_from = camera.global_transform
		_from_fov = camera.fov)
	_tween.tween_method(func(weight: float) -> void:
		camera.global_transform = _from.interpolate_with(target, weight)
		camera.fov = lerpf(_from_fov, fov, weight),
		0.0, 1.0, duration)
	return _tween

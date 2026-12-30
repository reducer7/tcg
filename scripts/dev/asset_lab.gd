class_name AssetLab
extends Control

const DEFAULT_ASSET_PATH := "res://assets/ours/booster_pack_frame.tscn"
const SUPPORTED_EXTENSIONS := ["tscn", "scn", "glb", "gltf", "fbx", "obj"]
const SCREENSHOT_DIRECTORY := "user://asset_lab_captures"
const MIN_CAMERA_DISTANCE := 0.15
const MAX_CAMERA_DISTANCE := 100.0

@export_dir var asset_root := "res://assets"

var _asset_records: Array[Dictionary] = []
var _selected_path := ""
var _asset_instance: Node
var _asset_pivot: Node3D
var _preview_root: Node3D
var _preview_viewport: SubViewport
var _preview_container: SubViewportContainer
var _camera: Camera3D
var _world_environment: WorldEnvironment
var _key_light: DirectionalLight3D
var _fill_light: DirectionalLight3D
var _scale_reference: Node3D
var _asset_list: VBoxContainer
var _search: LineEdit
var _selected_name: Label
var _selected_path_label: Label
var _status: Label
var _lighting: OptionButton

var _target := Vector3.ZERO
var _yaw := 0.55
var _pitch := 0.25
var _distance := 3.0
var _framed_distance := 3.0
var _orbiting := false


func _ready() -> void:
	_build_preview()
	_build_interface()
	_apply_lighting_preset(0)
	call_deferred("_refresh_assets")


func _build_preview() -> void:
	_preview_viewport = SubViewport.new()
	_preview_viewport.size = Vector2i(900, 600)
	_preview_viewport.own_world_3d = true
	_preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	_preview_root = Node3D.new()
	_preview_viewport.add_child(_preview_root)

	_world_environment = WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_world_environment.environment = environment
	_preview_root.add_child(_world_environment)

	_camera = Camera3D.new()
	_camera.fov = 38.0
	_camera.near = 0.01
	_camera.far = 1000.0
	_camera.current = true
	_preview_root.add_child(_camera)

	_key_light = DirectionalLight3D.new()
	_key_light.rotation_degrees = Vector3(-35.0, -35.0, 0.0)
	_key_light.shadow_enabled = true
	_preview_root.add_child(_key_light)

	_fill_light = DirectionalLight3D.new()
	_fill_light.rotation_degrees = Vector3(-15.0, 145.0, 0.0)
	_preview_root.add_child(_fill_light)

	var floor := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(200.0, 200.0)
	floor.mesh = floor_mesh
	floor.position.y = -0.015
	floor.material_override = _make_material(Color("#343944"))
	_preview_root.add_child(floor)

	_scale_reference = Node3D.new()
	_scale_reference.name = "OneMeterScaleReference"
	_scale_reference.visible = false
	_preview_root.add_child(_scale_reference)
	_build_scale_reference()


func _build_scale_reference() -> void:
	var reference_material := _make_material(Color("#82c9c4"))
	var rod := MeshInstance3D.new()
	var rod_mesh := CylinderMesh.new()
	rod_mesh.top_radius = 0.008
	rod_mesh.bottom_radius = 0.008
	rod_mesh.height = 1.0
	rod.mesh = rod_mesh
	rod.position.y = 0.5
	rod.material_override = reference_material
	_scale_reference.add_child(rod)

	for mark in range(5):
		var tick := MeshInstance3D.new()
		var tick_mesh := BoxMesh.new()
		tick_mesh.size = Vector3(0.1, 0.012, 0.018)
		tick.mesh = tick_mesh
		tick.position = Vector3(0.045, 0.25 * (mark + 1), 0.0)
		tick.material_override = reference_material
		_scale_reference.add_child(tick)

	var base := MeshInstance3D.new()
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 0.08
	base_mesh.bottom_radius = 0.08
	base_mesh.height = 0.02
	base.mesh = base_mesh
	base.position.y = 0.01
	base.material_override = reference_material
	_scale_reference.add_child(base)


func _build_interface() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color("#11151c")
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 12)
	margin.add_child(columns)

	var browser_panel := _make_panel(Color("#1b212b"))
	browser_panel.custom_minimum_size.x = 250.0
	columns.add_child(browser_panel)
	var browser := VBoxContainer.new()
	browser.add_theme_constant_override("separation", 9)
	browser_panel.add_child(browser)

	browser.add_child(_make_heading("ASSET LIBRARY"))
	_search = LineEdit.new()
	_search.placeholder_text = "Search assets"
	_search.clear_button_enabled = true
	_search.text_changed.connect(_rebuild_asset_list)
	browser.add_child(_search)

	var root_label := Label.new()
	root_label.text = "Root: %s" % asset_root
	root_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_label.add_theme_color_override("font_color", Color("#aab5c4"))
	browser.add_child(root_label)

	var refresh_button := Button.new()
	refresh_button.text = "Refresh Asset List"
	refresh_button.pressed.connect(_refresh_assets)
	browser.add_child(refresh_button)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	browser.add_child(scroll)
	_asset_list = VBoxContainer.new()
	_asset_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_asset_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_asset_list)

	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 8)
	columns.add_child(center)
	center.add_child(_make_heading("ASSET LAB"))

	var preview_frame := _make_panel(Color("#1b212b"))
	preview_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(preview_frame)
	_preview_container = SubViewportContainer.new()
	_preview_container.stretch = true
	_preview_container.custom_minimum_size = Vector2(420.0, 360.0)
	_preview_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview_container.mouse_filter = Control.MOUSE_FILTER_STOP
	_preview_container.gui_input.connect(_on_preview_input)
	preview_frame.add_child(_preview_container)
	_preview_container.add_child(_preview_viewport)

	var hints := Label.new()
	hints.text = "Drag to orbit  |  Scroll to zoom  |  Reset View restores framing"
	hints.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hints.add_theme_color_override("font_color", Color("#aab5c4"))
	center.add_child(hints)

	var details_panel := _make_panel(Color("#1b212b"))
	details_panel.custom_minimum_size.x = 250.0
	columns.add_child(details_panel)
	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 10)
	details_panel.add_child(details)
	details.add_child(_make_heading("INSPECTION"))

	_selected_name = Label.new()
	_selected_name.text = "No asset selected"
	_selected_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_selected_name.add_theme_font_size_override("font_size", 18)
	details.add_child(_selected_name)

	_selected_path_label = Label.new()
	_selected_path_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_selected_path_label.add_theme_color_override("font_color", Color("#aab5c4"))
	details.add_child(_selected_path_label)

	var lighting_label := Label.new()
	lighting_label.text = "Lighting preset"
	details.add_child(lighting_label)
	_lighting = OptionButton.new()
	_lighting.add_item("Studio")
	_lighting.add_item("Bedroom (approx.)")
	_lighting.item_selected.connect(_apply_lighting_preset)
	details.add_child(_lighting)

	var reset_button := Button.new()
	reset_button.text = "Reset View"
	reset_button.pressed.connect(_reset_view)
	details.add_child(reset_button)

	var reload_button := Button.new()
	reload_button.text = "Reload Asset"
	reload_button.pressed.connect(_reload_selected)
	details.add_child(reload_button)

	var screenshot_button := Button.new()
	screenshot_button.text = "Capture Screenshot"
	screenshot_button.pressed.connect(_capture_screenshot)
	details.add_child(screenshot_button)

	var scale_toggle := CheckButton.new()
	scale_toggle.text = "Show 1 m scale reference"
	scale_toggle.toggled.connect(_set_scale_reference_visible)
	details.add_child(scale_toggle)

	_status = Label.new()
	_status.text = "Choose an asset to inspect."
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size.y = 54.0
	details.add_child(_status)

	var import_note := Label.new()
	import_note.text = "After external edits, wait for Godot's importer before reloading. Live hot-reload and automatic reimport are not supported."
	import_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	import_note.add_theme_color_override("font_color", Color("#aab5c4"))
	details.add_child(import_note)


func _make_panel(background: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = Color("#303a49")
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10.0)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _make_heading(value: String) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", Color("#82c9c4"))
	return label


func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	return material


func _scan_asset_files(path: String, files: Array[String]) -> bool:
	if FileAccess.file_exists(path.path_join(".gdignore")):
		return true
	var directory := DirAccess.open(path)
	if directory == null:
		push_error("Asset Lab could not open asset directory: " + path)
		_set_status("Cannot open asset directory: %s" % path)
		return false

	var result := directory.list_dir_begin()
	if result != OK:
		push_error("Asset Lab could not list asset directory: " + path)
		_set_status("Cannot list asset directory: %s" % path)
		directory.list_dir_end()
		return false

	var entry := directory.get_next()
	while not entry.is_empty():
		if directory.current_is_dir():
			if not entry.begins_with(".") and not _scan_asset_files(path.path_join(entry), files):
				directory.list_dir_end()
				return false
		elif SUPPORTED_EXTENSIONS.has(entry.get_extension().to_lower()):
			files.append(path.path_join(entry))
		entry = directory.get_next()
	directory.list_dir_end()
	return true


func _refresh_assets() -> void:
	var normalized_root := asset_root.simplify_path().trim_suffix("/")
	if normalized_root != "res://assets" and not normalized_root.begins_with("res://assets/"):
		_asset_records.clear()
		_rebuild_asset_list("")
		_set_status("Asset root must be inside res://assets to keep previews project-controlled.")
		return

	var previous_path := _selected_path
	var files: Array[String] = []
	if not _scan_asset_files(normalized_root, files):
		_asset_records.clear()
		_rebuild_asset_list("")
		return
	files.sort()
	_asset_records.clear()
	for path in files:
		_asset_records.append({
			"path": path,
			"name": path.get_file().get_basename(),
			"relative_path": path.trim_prefix(normalized_root + "/"),
		})
	_rebuild_asset_list("")

	var target_path := ""
	for record in _asset_records:
		if record["path"] == previous_path:
			target_path = previous_path
			break
	if target_path.is_empty():
		for record in _asset_records:
			if record["path"] == DEFAULT_ASSET_PATH:
				target_path = DEFAULT_ASSET_PATH
				break
	if target_path.is_empty() and not _asset_records.is_empty():
		target_path = _asset_records[0]["path"]
	if not target_path.is_empty() and (target_path != previous_path or _asset_instance == null):
		_load_asset(target_path)
	elif _asset_records.is_empty():
		_selected_path = ""
		_clear_preview()
		_selected_name.text = "No supported assets found"
		_selected_path_label.text = normalized_root
		_set_status("Supported formats: .tscn, .scn, .glb, .gltf, .fbx, .obj")


func _rebuild_asset_list(_query: String) -> void:
	for child in _asset_list.get_children():
		child.free()

	var query := _search.text.strip_edges().to_lower() if _search != null else ""
	var name_counts: Dictionary = {}
	for record in _asset_records:
		var name: String = record["name"]
		name_counts[name] = int(name_counts.get(name, 0)) + 1

	var shown := 0
	for record in _asset_records:
		var path: String = record["path"]
		var name: String = record["name"]
		var relative_path: String = record["relative_path"]
		if not query.is_empty() and not (name.to_lower().contains(query) or relative_path.to_lower().contains(query)):
			continue
		var button := Button.new()
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = _humanize_name(name)
		if int(name_counts[name]) > 1:
			button.text += "\n" + relative_path
		button.tooltip_text = relative_path
		button.pressed.connect(_load_asset.bind(path))
		_asset_list.add_child(button)
		shown += 1

	if shown == 0:
		var empty_label := Label.new()
		empty_label.text = "No matching assets"
		empty_label.add_theme_color_override("font_color", Color("#aab5c4"))
		_asset_list.add_child(empty_label)


func _humanize_name(value: String) -> String:
	return value.trim_prefix("Mesh_").replace("_", " ")


func _load_asset(path: String, force_reload := false) -> void:
	_clear_preview()
	_selected_path = path
	_selected_name.text = _humanize_name(path.get_file().get_basename())
	_selected_path_label.text = path
	_set_status("Loading asset...")

	var resource: Resource
	if force_reload:
		resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE)
	else:
		resource = ResourceLoader.load(path)
	if resource == null:
		_set_status("Could not load this asset. Check its file and let Godot finish importing it.")
		push_error("Asset Lab could not load: " + path)
		return
	var instance: Node
	if resource is PackedScene:
		instance = (resource as PackedScene).instantiate()
	elif resource is Mesh:
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.mesh = resource as Mesh
		instance = mesh_instance
	else:
		_set_status("This resource is not a supported 3D scene or mesh.")
		return
	if instance == null:
		_set_status("Godot could not instantiate this asset scene.")
		push_error("Asset Lab could not instantiate: " + path)
		return
	_asset_pivot = Node3D.new()
	_preview_root.add_child(_asset_pivot)
	_asset_pivot.add_child(instance)
	_asset_instance = instance
	await get_tree().process_frame

	var result := _get_visual_bounds(instance)
	if not result["valid"]:
		_clear_preview()
		_set_status("No visible 3D geometry was found in this asset.")
		return
	var bounds: AABB = result["bounds"]
	var center := bounds.get_center()
	_asset_pivot.position = Vector3(-center.x, -bounds.position.y, -center.z)
	_target = Vector3(0.0, bounds.size.y * 0.5, 0.0)
	var half_width := maxf(absf(bounds.position.x - center.x), absf(bounds.end.x - center.x))
	_scale_reference.position = Vector3(half_width + 0.18, 0.0, 0.0)
	var radius := maxf(bounds.size.length() * 0.5, 0.05)
	_framed_distance = clampf(radius / tan(deg_to_rad(_camera.fov * 0.5)) * 1.18,
			MIN_CAMERA_DISTANCE, MAX_CAMERA_DISTANCE)
	_reset_view()
	_set_status("Asset loaded. Drag in the preview to inspect all sides.")


func _get_visual_bounds(node: Node) -> Dictionary:
	var visuals := node.find_children("*", "VisualInstance3D", true, false)
	if node is VisualInstance3D:
		visuals.push_front(node)
	var valid := false
	var combined := AABB()
	for child in visuals:
		var visual := child as VisualInstance3D
		if visual == null or not visual.is_visible_in_tree():
			continue
		var visual_bounds := visual.global_transform * visual.get_aabb()
		if visual_bounds.size.length_squared() <= 0.000001:
			continue
		if not valid:
			combined = visual_bounds
			valid = true
		else:
			combined = combined.merge(visual_bounds)
	return {"valid": valid, "bounds": combined}


func _clear_preview() -> void:
	if is_instance_valid(_asset_pivot):
		_asset_pivot.free()
	_asset_pivot = null
	_asset_instance = null


func _reload_selected() -> void:
	if _selected_path.is_empty():
		_set_status("Select an asset before reloading.")
		return
	_load_asset(_selected_path, true)


func _reset_view() -> void:
	_yaw = 0.55
	_pitch = 0.25
	_distance = _framed_distance
	_update_camera()


func _update_camera() -> void:
	var horizontal := cos(_pitch) * _distance
	_camera.position = _target + Vector3(sin(_yaw) * horizontal, sin(_pitch) * _distance,
			cos(_yaw) * horizontal)
	_camera.look_at(_target, Vector3.UP)


func _on_preview_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			_orbiting = button.pressed
			_preview_container.accept_event()
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(0.85)
			_preview_container.accept_event()
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(1.0 / 0.85)
			_preview_container.accept_event()
	elif event is InputEventMouseMotion and _orbiting:
		var motion := event as InputEventMouseMotion
		_yaw -= motion.relative.x * 0.01
		_pitch = clampf(_pitch - motion.relative.y * 0.01, -1.35, 1.35)
		_update_camera()
		_preview_container.accept_event()


func _zoom(factor: float) -> void:
	_distance = clampf(_distance * factor, MIN_CAMERA_DISTANCE, MAX_CAMERA_DISTANCE)
	_update_camera()


func _apply_lighting_preset(index: int) -> void:
	var environment := _world_environment.environment
	if index == 1:
		environment.background_color = Color("#031f26")
		environment.ambient_light_color = Color("#7340a6")
		environment.ambient_light_energy = 0.7
		_key_light.light_color = Color("#ffb05c")
		_key_light.light_energy = 0.75
		_fill_light.light_color = Color("#35bfc7")
		_fill_light.light_energy = 0.45
	else:
		environment.background_color = Color("#252a34")
		environment.ambient_light_color = Color("#d5dce8")
		environment.ambient_light_energy = 0.8
		_key_light.light_color = Color("#fff1dc")
		_key_light.light_energy = 1.35
		_fill_light.light_color = Color("#a9c5ff")
		_fill_light.light_energy = 0.35


func _set_scale_reference_visible(is_visible: bool) -> void:
	_scale_reference.visible = is_visible


func _capture_screenshot() -> void:
	if _asset_instance == null:
		_set_status("Select a valid asset before capturing a screenshot.")
		return
	if DisplayServer.get_name() == "headless":
		_set_status("Screenshot capture requires a running graphical preview.")
		return
	var image := _preview_viewport.get_texture().get_image()
	if image == null or image.is_empty():
		_set_status("The preview image is not ready yet. Try capturing again.")
		return

	var output_directory := ProjectSettings.globalize_path(SCREENSHOT_DIRECTORY)
	var directory_error := DirAccess.make_dir_recursive_absolute(output_directory)
	if directory_error != OK:
		_set_status("Could not create screenshot directory: %s" % output_directory)
		push_error("Asset Lab could not create screenshot directory: " + output_directory)
		return

	var date := Time.get_datetime_dict_from_system()
	var timestamp := "%04d%02d%02d_%02d%02d%02d" % [
		date["year"], date["month"], date["day"], date["hour"], date["minute"], date["second"],
	]
	var filename := "%s_%s.png" % [_sanitize_filename(_selected_name.text), timestamp]
	var path := SCREENSHOT_DIRECTORY.path_join(filename)
	var save_error := image.save_png(path)
	if save_error != OK:
		_set_status("Could not save screenshot: %s" % ProjectSettings.globalize_path(path))
		push_error("Asset Lab could not save screenshot: " + path)
		return
	_set_status("Screenshot saved:\n%s" % ProjectSettings.globalize_path(path))


func _sanitize_filename(value: String) -> String:
	var safe := ""
	for character in value:
		if "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_".contains(character):
			safe += character
		elif character == " ":
			safe += "_"
	if safe.is_empty():
		return "asset"
	return safe


func _set_status(message: String) -> void:
	if _status != null:
		_status.text = message

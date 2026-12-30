extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var lab: Control = load("res://scenes/dev/asset_lab.tscn").instantiate()
	root.add_child(lab)
	await process_frame
	await process_frame

	if lab.get("_selected_path") != "res://assets/ours/booster_pack_frame.tscn" \
			or lab.get("_asset_instance") == null:
		_fail("The Asset Lab did not load the booster pack frame by default")
		return
	var frame_result: Dictionary = lab.call("_get_visual_bounds", lab.get("_asset_instance"))
	var frame_bounds: AABB = frame_result["bounds"]
	var frame: Node3D = lab.get("_asset_instance")
	if not frame_result["valid"] \
			or not is_equal_approx(frame_bounds.size.x, 0.097) \
			or not is_equal_approx(frame_bounds.size.y, 0.173) \
			or not is_equal_approx(frame_bounds.size.z, 0.006):
		_fail("The booster pack frame does not match the requested dimensions")
		return
	var end_half_width: float = frame.call("_half_width_at_y", 0.0865)
	var body_half_width: float = frame.call("_half_width_at_y", 0.0)
	if end_half_width <= body_half_width:
		_fail("The heat-sealed ends do not flare outward")
		return
	var upper_puff := float(frame.call("_face_bulge_at", 0.5, 0.055, 0.5))
	var center_bulge := float(frame.call("_face_bulge_at", 0.5, 0.0, 0.5))
	if upper_puff <= center_bulge:
		_fail("The foil shoulders do not puff outward near the seals")
		return
	var crimp: MeshInstance3D = frame.get_node("TopCrimp00")
	var tip_depth := 0.0
	var inner_depth := 0.0
	for vertex: Vector3 in crimp.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if vertex.y > 0.0:
			tip_depth = maxf(tip_depth, absf(vertex.z))
		else:
			inner_depth = maxf(inner_depth, absf(vertex.z))
	if tip_depth >= inner_depth \
			or not is_equal_approx(float(frame.call("_end_half_depth", 0.0865)), 0.0007 * 0.75) \
			or float(frame.call("_face_half_depth", 0.5, 0.0865, 1.0)) \
					>= float(frame.call("_face_half_depth", 0.5, 0.065, 0.9)):
		_fail("The sealed ends do not pinch to 75% of the neighbouring foil")
		return
	var belly_half := float(frame.call("_face_half_depth", 0.5, 0.0, 0.5))
	var shoulder_half := float(frame.call("_face_half_depth", 0.5, 0.055, 0.96))
	if not is_equal_approx(belly_half, 0.003) or absf(shoulder_half - 0.0015) > 0.0001:
		_fail("The middle belly is not twice as thick as the shoulder puffs")
		return
	var foil_material: StandardMaterial3D = frame.get("body_material")
	if foil_material.cull_mode != BaseMaterial3D.CULL_DISABLED:
		_fail("The foil material is not explicitly two-sided")
		return
	var top_ridge_count := 0
	for child in frame.get_children():
		if child.name.begins_with("TopCrimp") and child is MeshInstance3D:
			top_ridge_count += 1
	if top_ridge_count != 49:
		_fail("The top heat seal does not have the requested denser ruffles")
		return
	var child_count := frame.get_child_count()
	frame.set("ridge_count", 10)
	frame.set("body_width", 0.09)
	await process_frame
	if frame.get_child_count() != 21 or not frame.has_node("TopCrimp00"):
		_fail("Changing a parameter did not regenerate the pack without duplicates")
		return
	frame.set("ridge_count", 49)
	frame.set("body_width", 0.093)
	await process_frame
	if frame.get_child_count() != child_count:
		_fail("Restoring a parameter did not restore the generated nodes")
		return
	var records: Array = lab.get("_asset_records")
	if records.size() < 2:
		_fail("The Asset Lab did not discover models under its asset root")
		return
	var pine_tree_found := false
	for record in records:
		if record["path"] == "res://assets/quaternius_nature/PineTree_1.obj":
			pine_tree_found = true
		if String(record["path"]).contains("/full/") \
				or String(record["path"]).contains("LowPolyAssetPack_Free"):
			_fail("The browser included a source-only .gdignore directory")
			return
	if not pine_tree_found:
		_fail("The Asset Lab did not discover a model outside lowpoly_props")
		return
	var first_instance: Object = lab.get("_asset_instance")

	var yaw_before := float(lab.get("_yaw"))
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	lab.call("_on_preview_input", press)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(12.0, -8.0)
	lab.call("_on_preview_input", motion)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	lab.call("_on_preview_input", release)
	if is_equal_approx(float(lab.get("_yaw")), yaw_before):
		_fail("Mouse dragging did not orbit the preview")
		return

	lab.call("_zoom", 0.85)
	if is_equal_approx(lab.get("_distance"), lab.get("_framed_distance")):
		_fail("Zoom did not change the preview camera distance")
		return
	lab.call("_reset_view")
	if not is_equal_approx(lab.get("_distance"), lab.get("_framed_distance")):
		_fail("Reset View did not restore the framed distance")
		return

	lab.call("_set_scale_reference_visible", true)
	if not (lab.get("_scale_reference") as Node3D).visible:
		_fail("The scale reference toggle did not show the reference")
		return
	lab.call("_apply_lighting_preset", 1)
	var environment := (lab.get("_world_environment") as WorldEnvironment).environment
	if environment.ambient_light_color != Color("#7340a6"):
		_fail("The Bedroom lighting preset did not update the preview environment")
		return
	lab.call("_apply_lighting_preset", 0)

	var search: LineEdit = lab.get("_search")
	search.text = "packaging"
	lab.call("_rebuild_asset_list", "packaging")
	var asset_list: VBoxContainer = lab.get("_asset_list")
	if asset_list.get_child_count() == 0 \
			or not (asset_list.get_child(0) as Button).text.to_lower().contains("packaging"):
		_fail("Searching did not filter the asset list")
		return
	search.text = ""
	lab.call("_rebuild_asset_list", "")

	lab.call("_load_asset", "res://assets/lowpoly_props/Mesh_Packaging_01.fbx")
	await process_frame
	await process_frame
	if not String(lab.get("_selected_path")).ends_with("Mesh_Packaging_01.fbx") \
			or lab.get("_asset_instance") == null:
		_fail("Selecting another model did not replace the preview")
		return
	if is_instance_valid(first_instance):
		_fail("The previous preview instance was not freed")
		return

	lab.call("_load_asset", "res://assets/quaternius_nature/PineTree_1.obj")
	await process_frame
	await process_frame
	if not lab.get("_asset_instance") is MeshInstance3D:
		_fail("A standalone OBJ mesh did not load into the preview")
		return

	lab.call("_load_asset", "res://assets/lowpoly_props/MasterMaterial1px.png")
	var status: String = (lab.get("_status") as Label).text
	if lab.get("_asset_instance") != null or not status.contains("not a supported 3D scene or mesh"):
		_fail("An incompatible resource did not produce a clear error state")
		return

	lab.call("_load_asset", "res://assets/lowpoly_props/Mesh_PC_Tower_01.fbx", true)
	await process_frame
	await process_frame
	if lab.get("_asset_instance") == null:
		_fail("Reload Asset did not recreate the selected preview")
		return
	lab.call("_capture_screenshot")
	status = (lab.get("_status") as Label).text
	if DisplayServer.get_name() == "headless":
		if not status.contains("requires a running graphical preview"):
			_fail("Headless screenshot capture did not report its limitation")
			return
	else:
		if not status.contains("Screenshot saved:"):
			_fail("Screenshot capture did not report a saved file")
			return
		var screenshot_path := status.trim_prefix("Screenshot saved:\n")
		var absolute_path := ProjectSettings.globalize_path(screenshot_path)
		if not FileAccess.file_exists(screenshot_path):
			_fail("Screenshot capture did not create its PNG")
			return
		var remove_error := DirAccess.remove_absolute(absolute_path)
		if remove_error != OK:
			_fail("Could not clean up the test screenshot")
			return

	print("Asset Lab checks passed.")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)

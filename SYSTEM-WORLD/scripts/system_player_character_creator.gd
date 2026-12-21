extends Node3D
class_name SYSTEMPlayerCharacterCreator

## Spatial 3D appearance controls for the canonical SYSTEM WORLD player.
## The selected profile is applied through main.gd's shared GLB character loader.

var runtime: Node
var profile: Dictionary = {}
var selectors: Dictionary = {}
var creator_panel: Node3D
var status_label: Label3D
var _camera: Camera3D
var _panel_visible := false

func setup(runtime_node: Node) -> void:
	runtime = runtime_node
	var current_profile: Variant = runtime.get("player_appearance_profile")
	if current_profile is Dictionary:
		profile = current_profile.duplicate(true)
	call_deferred("_build_spatial_interface")

func _build_spatial_interface() -> void:
	_camera = get_viewport().get_camera_3d()
	if not is_instance_valid(_camera):
		push_warning("SYSTEM: 3D character creator is waiting for the gameplay camera.")
		return
	var root := Node3D.new()
	root.name = "SYSTEMCharacterCreatorSpatialInterface"
	root.position = Vector3(0.0, 0.42, -1.55)
	_camera.add_child(root)
	_make_button(root, "تعديل الشخصية", Vector3(0, 0.48, 0), Vector2(0.72, 0.14), _toggle_panel)
	creator_panel = Node3D.new()
	creator_panel.name = "CharacterCreatorSpatialPanel"
	creator_panel.position = Vector3(0, -0.38, -0.015)
	root.add_child(creator_panel)
	_plate(creator_panel, Vector3(1.48, 1.58, 0.035), Color(0.025, 0.045, 0.075, 0.97))
	_text(creator_panel, "هوية شخصيتك", Vector3(0, 0.69, -0.025), 21, Color(0.94, 0.78, 0.43))

	_add_selector("الجنس", "gender", ["male", "female"], ["ذكر", "أنثى"], 0.53)
	_add_selector("قصة الشعر", "hair_style", ["short", "medium", "long", "curly", "braided", "ponytail", "bun", "bob", "pixie", "spiky"], ["قصير", "متوسط", "طويل", "مجعد", "ضفائر", "ذيل حصان", "كعكة", "بوب", "قصير جداً", "شائك"], 0.39)
	_add_selector("لون الشعر", "hair_color", ["black", "brown", "blonde", "white", "silver", "red", "blue", "purple", "green"], ["أسود", "بني", "أشقر", "أبيض", "فضي", "أحمر", "أزرق", "بنفسجي", "أخضر"], 0.25)
	_add_selector("لون البشرة", "skin_tone", ["fair", "olive", "tan", "dark"], ["فاتح", "قمحي", "برونزي", "داكن"], 0.11)
	_add_selector("لون العينين", "eye_color", ["brown", "green", "gray", "hazel", "blue"], ["بني", "أخضر", "رمادي", "عسلي", "أزرق"], -0.03)
	_add_selector("شكل الوجه", "face_shape", ["balanced", "sharp", "soft", "wide", "long", "round", "heart"], ["متوازن", "حاد", "ناعم", "عريض", "طويل", "مستدير", "قلبي"], -0.17)
	_add_selector("بنية الجسم", "body_type", ["slim", "average", "athletic", "heavy", "muscular"], ["نحيف", "متوسط", "رياضي", "ممتلئ", "عضلي"], -0.31)
	_add_selector("الطول", "height_type", ["short", "average", "tall"], ["قصير", "متوسط", "طويل"], -0.45)

	status_label = _text(creator_panel, "اختر المظهر ثم احفظ التغييرات", Vector3(0, -0.60, -0.03), 10, Color(0.82, 0.90, 0.98))
	_make_button(creator_panel, "حفظ وتطبيق", Vector3(-0.28, -0.70, -0.04), Vector2(0.62, 0.10), _apply_profile)
	_make_button(creator_panel, "إغلاق", Vector3(0.40, -0.70, -0.04), Vector2(0.38, 0.10), _toggle_panel)
	creator_panel.visible = false

func _add_selector(title: String, profile_key: String, values: Array, labels: Array, y: float) -> void:
	var current_value := str(profile.get(profile_key, values[0]))
	var selected_index := 0
	for index in range(values.size()):
		if str(values[index]) == current_value:
			selected_index = index
			break
	var row := Node3D.new()
	row.position = Vector3(0, y, -0.035)
	creator_panel.add_child(row)
	_text(row, title, Vector3(-0.43, 0, 0), 10, Color(0.88, 0.92, 0.98))
	var value_label := _text(row, str(labels[selected_index]), Vector3(0.05, 0, -0.005), 10, Color(0.94, 0.78, 0.43))
	selectors[profile_key] = {"values": values.duplicate(), "labels": labels.duplicate(), "index": selected_index, "label": value_label}
	_make_button(row, "‹", Vector3(0.46, 0, -0.01), Vector2(0.12, 0.09), func(): _cycle_selector(profile_key, -1))
	_make_button(row, "›", Vector3(0.62, 0, -0.01), Vector2(0.12, 0.09), func(): _cycle_selector(profile_key, 1))

func _cycle_selector(profile_key: String, direction: int) -> void:
	if not selectors.has(profile_key):
		return
	var selector: Dictionary = selectors[profile_key]
	var values: Array = selector["values"]
	var labels: Array = selector["labels"]
	var index := posmod(int(selector["index"]) + direction, values.size())
	selector["index"] = index
	selectors[profile_key] = selector
	var value_label: Label3D = selector["label"]
	value_label.text = str(labels[index])

func _plate(parent: Node3D, size: Vector3, color: Color) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	node.material_override = material
	parent.add_child(node)

func _text(parent: Node3D, value: String, at: Vector3, font_size: int, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = value
	label.position = at
	label.font_size = font_size
	label.pixel_size = 0.0017
	label.modulate = color
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label

func _make_button(parent: Node3D, value: String, at: Vector3, size: Vector2, action: Callable) -> Area3D:
	var button := Area3D.new()
	button.position = at
	button.input_ray_pickable = true
	parent.add_child(button)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, size.y, 0.10)
	collision.shape = shape
	button.add_child(collision)
	_plate(button, Vector3(size.x, size.y, 0.018), Color(0.10, 0.15, 0.22, 0.98))
	var label := Label3D.new()
	label.text = value
	label.position = Vector3(0, 0, -0.014)
	label.font_size = 14
	label.pixel_size = 0.0017
	label.modulate = Color(0.94, 0.95, 0.98)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(label)
	button.input_event.connect(func(_cam: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _idx: int):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			action.call()
		elif event is InputEventScreenTouch and event.pressed:
			action.call())
	return button

func _toggle_panel() -> void:
	_panel_visible = not _panel_visible
	if is_instance_valid(creator_panel):
		creator_panel.visible = _panel_visible

func _apply_profile() -> void:
	if not is_instance_valid(runtime):
		return
	for profile_key in selectors.keys():
		var selector: Dictionary = selectors[profile_key]
		var values: Array = selector["values"]
		profile[profile_key] = values[int(selector["index"])]
	profile["age_group"] = "adult"
	profile["age"] = maxi(18, int(profile.get("age", 25)))
	profile["job"] = "hunter"
	profile["is_player_character"] = true
	runtime.call("apply_player_appearance", profile, true)
	if is_instance_valid(status_label):
		status_label.text = "تم تطبيق المظهر وحفظه على هذا الجهاز"

extends Node3D
class_name SYSTEMInventoryPanel

var progression: Node
var panel: Node3D
var item_list: Label3D
var _camera: Camera3D
var _panel_visible := false

func setup(player_progression: Node) -> void:
	progression = player_progression

func _ready() -> void:
	call_deferred("_build_spatial_interface")

func _build_spatial_interface() -> void:
	_camera = get_viewport().get_camera_3d()
	if not is_instance_valid(_camera):
		push_warning("SYSTEM: Inventory 3D panel is waiting for the gameplay camera.")
		return
	var root := Node3D.new()
	root.name = "SYSTEMInventorySpatialInterface"
	root.position = Vector3(0.58, 0.34, -1.55)
	_camera.add_child(root)
	_make_button(root, "الحقيبة", Vector3.ZERO, Vector2(0.48, 0.14), _toggle_panel)
	panel = Node3D.new()
	panel.name = "InventorySpatialPanel"
	panel.position = Vector3(0, -0.80, -0.015)
	root.add_child(panel)
	_plate(panel, Vector3(1.42, 1.50, 0.035), Color(0.025, 0.045, 0.075, 0.97))
	_text(panel, "حقيبة اللاعب", Vector3(0, 0.67, -0.025), 22, Color(0.94, 0.78, 0.43))
	item_list = _text(panel, "الحقيبة فارغة", Vector3(0, -0.02, -0.03), 11, Color(0.90, 0.94, 0.98))
	item_list.width = 1.30
	item_list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_make_button(panel, "تحديث الحقيبة", Vector3(-0.28, -0.65, -0.04), Vector2(0.64, 0.11), refresh_inventory)
	_make_button(panel, "إغلاق", Vector3(0.39, -0.65, -0.04), Vector2(0.40, 0.11), _toggle_panel)
	panel.visible = false
	refresh_inventory()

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
	label.pixel_size = 0.0018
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
	_text(button, value, Vector3(0, 0, -0.014), 13, Color(0.94, 0.95, 0.98))
	button.input_event.connect(func(_cam: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _idx: int):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			action.call()
		elif event is InputEventScreenTouch and event.pressed:
			action.call())
	return button

func _toggle_panel() -> void:
	_panel_visible = not _panel_visible
	if is_instance_valid(panel):
		panel.visible = _panel_visible
	if _panel_visible:
		refresh_inventory()

func refresh_inventory() -> void:
	if not is_instance_valid(progression) or not is_instance_valid(item_list):
		return
	var data: Dictionary = progression.call("get_progress_data")
	var items: Dictionary = data.get("inventory_items", {})
	var equipment: Dictionary = data.get("equipment_slots", {})
	var effects: Dictionary = data.get("active_elixir_effects", {})
	var upgrade_levels: Dictionary = data.get("equipment_upgrade_levels", {})
	var durability: Dictionary = data.get("equipment_durability", {})
	var rank_data: Dictionary = data.get("hunter_rank_progress", {})
	var lines := PackedStringArray()
	lines.append("رتبة الصياد: " + str(rank_data.get("rank", data.get("hunter_rank", "F"))))
	lines.append("نقاط المهمات الموثقة: %d" % int(rank_data.get("verified_mission_points", 0)))
	lines.append("مهارات النِن المستخدمة: %d | مهارات مختلفة: %d" % [int(rank_data.get("nen_skill_uses", 0)), int(rank_data.get("distinct_nen_abilities", 0))])
	lines.append("الموافقة الخاصة لرتبة SSS: " + ("معتمدة" if bool(rank_data.get("sss_board_approved", false)) else "غير معتمدة"))
	lines.append("")
	lines.append("المعدات المجهزة")
	for slot in equipment.keys():
		var item_id := str(equipment[slot])
		lines.append("%s: %s" % [str(slot), "غير مجهز" if item_id.is_empty() else item_id])
		if not item_id.is_empty():
			lines.append("ترقية +%d | متانة %.0f/100" % [int(upgrade_levels.get(item_id, 0)), float(durability.get(item_id, 100.0))])
	lines.append("Nen: " + ("مفتوح — رتبة التحكم %d/5" % int(data.get("nen_control_rank", 0)) if bool(data.get("nen_unlocked", false)) else "غير مستيقظ"))
	if bool(data.get("nen_unlocked", false)):
		lines.append("تبريد ضربة النِن: %d ثانية" % int(ceil(float(data.get("nen_burst_cooldown_remaining", 0.0)))))
	lines.append("")
	lines.append("التأثيرات النشطة")
	if effects.is_empty():
		lines.append("لا توجد تأثيرات إكسير نشطة")
	else:
		for effect_id in effects.keys():
			var effect: Dictionary = effects[effect_id]
			lines.append("%s — %d ثانية" % [str(effect_id), int(ceil(float(effect.get("remaining_seconds", 0.0))))])
	lines.append("")
	lines.append("محتويات الحقيبة")
	if items.is_empty():
		lines.append("الحقيبة فارغة حالياً")
	else:
		for item_id in items.keys():
			lines.append("%s  × %d" % [str(item_id), int(items[item_id])])
	item_list.text = "\n".join(lines)

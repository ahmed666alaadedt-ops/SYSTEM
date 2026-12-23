extends Node3D
class_name SystemVehicleDealershipUI

const CatalogScript = preload("res://scripts/system_vehicle_catalog.gd")
const VISIBLE_VEHICLES_PER_PAGE := 4

var garage_manager: Variant
var runtime_manager: Variant
var selected_vehicle_id := ""
var preview_body: MeshInstance3D
var preview_cabin: MeshInstance3D
var preview_body_material: StandardMaterial3D
var preview_cabin_material: StandardMaterial3D
var preview_status: Label3D
var balance_label: Label3D
var status_label: Label3D
var list_root: Node3D
var page_label: Label3D
var _camera: Camera3D
var _ui_root: Node3D
var _preview_viewport: SubViewport
var _page_index := 0
var _catalog_ids: Array[String] = []
var _built := false
var _pending_open := false
var _paint_colors: Array[Dictionary] = [
	{"name":"أزرق","color":Color("#1479C8")},
	{"name":"أحمر","color":Color("#B83232")},
	{"name":"أسود","color":Color("#20252B")},
	{"name":"أبيض","color":Color("#E7E9EC")},
	{"name":"ذهبي","color":Color("#C69A42")}
]

func setup(garage: Variant, runtime: Variant) -> void:
	garage_manager = garage
	runtime_manager = runtime
	visible = true
	_pending_open = false
	call_deferred("_build_interface")

func _process(_delta: float) -> void:
	if not _built:
		_build_interface()
		return
	if is_instance_valid(_camera) and is_instance_valid(_ui_root):
		_ui_root.global_transform = _camera.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -1.62))

func _build_interface() -> void:
	if _built or garage_manager == null:
		return
	_camera = get_viewport().get_camera_3d()
	if not is_instance_valid(_camera):
		return
	_ui_root = Node3D.new()
	_ui_root.name = "VehicleDealershipSpatialInterface"
	_ui_root.top_level = true
	add_child(_ui_root)
	_ui_root.global_transform = _camera.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -1.62))
	_plate(_ui_root, Vector3(1.82, 1.88, 0.045), Color(0.018, 0.032, 0.055, 0.97), Vector3(0.0, 0.0, -0.06))
	_text(_ui_root, "SYSTEM | معرض المركبات", Vector3(0.0, 0.82, -0.09), 20, Color(0.94, 0.78, 0.43), 1.65)
	balance_label = _text(_ui_root, "الرصيد: --", Vector3(0.0, 0.68, -0.09), 12, Color(0.72, 0.88, 1.0), 1.65)
	_make_button(_ui_root, "إغلاق", Vector3(0.70, 0.82, -0.12), Vector2(0.25, 0.085), close)
	_build_3d_preview()
	_text(_ui_root, "اختر مركبة للشراء أو الاستلام", Vector3(0.0, 0.39, -0.10), 11, Color(0.86, 0.91, 0.98), 1.5)
	list_root = Node3D.new()
	list_root.name = "VehicleCatalog3D"
	_ui_root.add_child(list_root)
	page_label = _text(_ui_root, "1 / 1", Vector3(0.0, -0.43, -0.11), 10, Color(0.83, 0.88, 0.96), 0.6)
	_make_button(_ui_root, "◀", Vector3(-0.48, -0.43, -0.12), Vector2(0.20, 0.075), _previous_page)
	_make_button(_ui_root, "▶", Vector3(0.48, -0.43, -0.12), Vector2(0.20, 0.075), _next_page)
	_text(_ui_root, "لون الطلاء", Vector3(0.0, -0.57, -0.10), 10, Color(0.94, 0.78, 0.43), 0.8)
	for index in range(_paint_colors.size()):
		var paint: Dictionary = _paint_colors[index]
		var x := -0.58 + float(index) * 0.29
		_make_button(_ui_root, str(paint.name), Vector3(x, -0.68, -0.12), Vector2(0.25, 0.075), _on_paint_selected.bind(paint.color), paint.color)
	status_label = _text(_ui_root, "اختر مركبة من القائمة.", Vector3(0.0, -0.80, -0.10), 9, Color(0.58, 0.88, 1.0), 1.58)
	_make_button(_ui_root, "قيادة", Vector3(-0.57, -0.91, -0.12), Vector2(0.34, 0.075), _on_drive_pressed)
	_make_button(_ui_root, "بيع", Vector3(-0.18, -0.91, -0.12), Vector2(0.28, 0.075), _on_sell_pressed)
	_make_button(_ui_root, "إرجاع", Vector3(0.18, -0.91, -0.12), Vector2(0.28, 0.075), _on_store_pressed)
	_make_button(_ui_root, "إغلاق", Vector3(0.57, -0.91, -0.12), Vector2(0.34, 0.075), close)
	_refresh_catalog()
	_built = true
	_ui_root.visible = _pending_open

func _plate(parent: Node3D, size: Vector3, color: Color, at: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	node.material_override = material
	parent.add_child(node)
	return node

func _text(parent: Node3D, value: String, at: Vector3, font_size: int, tint: Color, width: float = 1.2) -> Label3D:
	var label := Label3D.new()
	label.text = value
	label.position = at
	label.font_size = font_size
	label.pixel_size = 0.0016
	label.width = width
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.modulate = tint
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label

func _make_button(parent: Node3D, value: String, at: Vector3, size: Vector2, action: Callable, tint: Color = Color(0.10, 0.16, 0.24)) -> Area3D:
	var button := Area3D.new()
	button.name = "Button3D_" + str(parent.get_child_count())
	button.position = at
	button.input_ray_pickable = true
	parent.add_child(button)
	var collision := CollisionShape3D.new()
	collision.name = "TouchTarget3D"
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, size.y, 0.12)
	collision.shape = shape
	button.add_child(collision)
	_plate(button, Vector3(size.x, size.y, 0.025), tint, Vector3(0.0, 0.0, -0.018))
	_text(button, value, Vector3(0.0, 0.0, -0.035), 10, Color(0.96, 0.97, 1.0), size.x * 0.94)
	button.input_event.connect(func(_cam: Node, event: InputEvent, _position: Vector3, _normal: Vector3, _shape_index: int):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			action.call()
		elif event is InputEventScreenTouch and event.pressed:
			action.call())
	return button

func _build_3d_preview() -> void:
	_text(_ui_root, "معاينة ثلاثية الأبعاد", Vector3(0.0, 0.55, -0.11), 10, Color(0.88, 0.92, 0.98), 1.0)
	_preview_viewport = SubViewport.new()
	_preview_viewport.name = "VehiclePreviewSubViewport3D"
	_preview_viewport.size = Vector2i(640, 220)
	_preview_viewport.own_world_3d = true
	_preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_preview_viewport)
	var world := Node3D.new()
	_preview_viewport.add_child(world)
	var camera_3d := Camera3D.new()
	camera_3d.position = Vector3(4.2, 2.8, 5.6)
	camera_3d.look_at_from_position(camera_3d.position, Vector3(0.0, 0.25, 0.0), Vector3.UP)
	camera_3d.current = true
	world.add_child(camera_3d)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	light.light_energy = 1.5
	world.add_child(light)
	var floor := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(12.0, 9.0)
	floor.mesh = floor_mesh
	floor.position.y = -0.48
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.055, 0.075, 0.095)
	floor_material.metallic = 0.35
	floor.material_override = floor_material
	world.add_child(floor)
	var model := Node3D.new()
	world.add_child(model)
	preview_body = MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(1.9, 0.62, 4.0)
	preview_body.mesh = body_mesh
	preview_body_material = StandardMaterial3D.new()
	preview_body_material.metallic = 0.62
	preview_body_material.roughness = 0.25
	preview_body.material_override = preview_body_material
	model.add_child(preview_body)
	preview_cabin = MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.48, 0.72, 1.85)
	preview_cabin.mesh = cabin_mesh
	preview_cabin.position = Vector3(0.0, 0.62, -0.25)
	preview_cabin_material = StandardMaterial3D.new()
	preview_cabin_material.albedo_color = Color(0.045, 0.075, 0.095)
	preview_cabin_material.metallic = 0.48
	preview_cabin_material.roughness = 0.2
	preview_cabin.material_override = preview_cabin_material
	model.add_child(preview_cabin)
	for x in [-0.98, 0.98]:
		for z in [-1.28, 1.28]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.34
			wheel_mesh.bottom_radius = 0.34
			wheel_mesh.height = 0.22
			wheel.mesh = wheel_mesh
			wheel.rotation.z = PI * 0.5
			wheel.position = Vector3(x, -0.28, z)
			var rubber := StandardMaterial3D.new()
			rubber.albedo_color = Color(0.025, 0.028, 0.032)
			wheel.material_override = rubber
			model.add_child(wheel)
	var preview_surface := MeshInstance3D.new()
	preview_surface.name = "VehiclePreviewSurface3D"
	var preview_plane := PlaneMesh.new()
	preview_plane.size = Vector2(1.22, 0.40)
	preview_surface.mesh = preview_plane
	preview_surface.rotation.x = PI * 0.5
	preview_surface.position = Vector3(0.0, 0.27, -0.12)
	var preview_material := StandardMaterial3D.new()
	preview_material.albedo_texture = _preview_viewport.get_texture()
	preview_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	preview_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	preview_surface.material_override = preview_material
	_ui_root.add_child(preview_surface)
	preview_status = _text(_ui_root, "نموذج عرض إجرائي أولي؛ ليس موديل المركبة النهائي.", Vector3(0.0, 0.045, -0.11), 8, Color(0.74, 0.82, 0.90), 1.55)

func open_showroom() -> void:
	if garage_manager == null:
		return
	_pending_open = true
	if not _built:
		_build_interface()
		return
	_refresh_catalog()
	status_label.text = "اختر مركبتك. الشراء والحفظ محليان على هذا الجهاز."
	_update_vehicle_preview()
	_ui_root.visible = true

func close() -> void:
	_pending_open = false
	if is_instance_valid(_ui_root):
		_ui_root.visible = false

func _refresh_catalog() -> void:
	if garage_manager == null or not is_instance_valid(list_root):
		return
	for child in list_root.get_children():
		child.queue_free()
	_catalog_ids.clear()
	var catalog: Dictionary = CatalogScript.get_catalog()
	var keys: Array = catalog.keys()
	keys.sort()
	for key in keys:
		_catalog_ids.append(str(key))
	var owned: Array = garage_manager.get_garage()
	balance_label.text = "الرصيد: %s SYSTEM Credits" % _format_number(garage_manager.get_balance())
	if not owned.has(selected_vehicle_id):
		selected_vehicle_id = str(garage_manager.active_vehicle_id) if owned.has(garage_manager.active_vehicle_id) else (str(owned[0]) if not owned.is_empty() else "")
	var page_count := maxi(1, ceili(float(_catalog_ids.size()) / float(VISIBLE_VEHICLES_PER_PAGE)))
	_page_index = clampi(_page_index, 0, page_count - 1)
	page_label.text = "%d / %d" % [_page_index + 1, page_count]
	for offset in range(VISIBLE_VEHICLES_PER_PAGE):
		var index := _page_index * VISIBLE_VEHICLES_PER_PAGE + offset
		if index >= _catalog_ids.size():
			break
		var vehicle_id := _catalog_ids[index]
		var data: Dictionary = catalog[vehicle_id]
		var price := int(data.get("price", 0))
		var owned_vehicle := owned.has(vehicle_id)
		var y := -0.02 - float(offset) * 0.105
		var name := str(data.get("name", vehicle_id))
		var model_class := str(data.get("model_class", data.get("category", "car")))
		var price_text := "غير متاح" if price <= 0 else _format_number(price) + " Credits"
		var state_text := "مملوكة" if owned_vehicle else price_text
		var row_text := "%s | %s | %s" % [name, model_class, state_text]
		_text(list_root, row_text, Vector3(-0.02, y, -0.11), 8, Color(0.90, 0.93, 0.98), 1.18)
		var action_label := ("محدد" if selected_vehicle_id == vehicle_id else "اختيار") if owned_vehicle else ("شراء" if price > 0 else "مقيدة")
		var action := _make_button(list_root, action_label, Vector3(0.70, y, -0.12), Vector2(0.27, 0.072), _on_vehicle_action.bind(vehicle_id), Color(0.12, 0.22, 0.34))
		action.set_meta("vehicle_id", vehicle_id)
		if not owned_vehicle and price <= 0:
			action.input_ray_pickable = false
	_update_vehicle_preview()

func _on_vehicle_action(vehicle_id: String) -> void:
	var owned: Array = garage_manager.get_garage()
	if owned.has(vehicle_id):
		_on_select_vehicle(vehicle_id)
	else:
		_on_purchase_vehicle(vehicle_id)

func _previous_page() -> void:
	_page_index = maxi(0, _page_index - 1)
	_refresh_catalog()

func _next_page() -> void:
	var page_count := maxi(1, ceili(float(_catalog_ids.size()) / float(VISIBLE_VEHICLES_PER_PAGE)))
	_page_index = mini(page_count - 1, _page_index + 1)
	_refresh_catalog()

func _on_select_vehicle(vehicle_id: String) -> void:
	var result: Dictionary = garage_manager.set_active_vehicle(vehicle_id)
	if bool(result.get("success", false)):
		selected_vehicle_id = vehicle_id
		status_label.text = "تم تحديد المركبة. اضغط قيادة لاستلامها."
		_refresh_catalog()

func _on_purchase_vehicle(vehicle_id: String) -> void:
	var result: Dictionary = garage_manager.purchase_vehicle(vehicle_id)
	if bool(result.get("success", false)):
		garage_manager.set_active_vehicle(vehicle_id)
		selected_vehicle_id = vehicle_id
		status_label.text = "تم الشراء وحفظ الملكية محلياً. يمكنك استلام المركبة."
	else:
		var reason := str(result.get("reason", "PURCHASE_FAILED"))
		if reason == "INSUFFICIENT_CURRENCY":
			status_label.text = "الرصيد غير كافٍ. تحتاج %s Credits." % _format_number(int(result.get("required", 0)))
		elif reason == "ALREADY_OWNED":
			status_label.text = "هذه المركبة مملوكة لك بالفعل."
		else:
			status_label.text = "تعذر إتمام الشراء: " + reason
	_refresh_catalog()

func _on_drive_pressed() -> void:
	if selected_vehicle_id.is_empty():
		status_label.text = "اختر أو اشترِ مركبة أولاً."
		return
	var result: Dictionary = runtime_manager.spawn_selected_vehicle_and_enter(selected_vehicle_id)
	if bool(result.get("success", false)):
		close()
	else:
		status_label.text = _reason_text(str(result.get("reason", "UNKNOWN")))

func _on_sell_pressed() -> void:
	if selected_vehicle_id.is_empty():
		status_label.text = "حدد مركبة تملكها حتى تبيعها."
		return
	var result: Dictionary = garage_manager.sell_vehicle(selected_vehicle_id)
	if bool(result.get("success", false)):
		status_label.text = "تم بيع المركبة واسترجاع %s Credits." % _format_number(int(result.get("received", 0)))
		selected_vehicle_id = ""
	else:
		var reason := str(result.get("reason", "SALE_FAILED"))
		if reason == "RETURN_VEHICLE_TO_GARAGE_FIRST":
			status_label.text = "أرجع المركبة إلى المرآب قبل بيعها."
		elif reason == "NOT_OWNED":
			status_label.text = "هذه المركبة ليست ضمن ملكيتك."
		else:
			status_label.text = "تعذر بيع المركبة: " + reason
	_refresh_catalog()

func _on_store_pressed() -> void:
	var result: Dictionary = runtime_manager.store_parked_vehicle()
	if bool(result.get("success", false)):
		status_label.text = "تم إرجاع المركبة إلى المرآب."
		_refresh_catalog()
	else:
		status_label.text = _reason_text(str(result.get("reason", "UNKNOWN")))

func _reason_text(reason: String) -> String:
	match reason:
		"VEHICLE_ALREADY_SPAWNED":
			return "هناك مركبة مستلمة بالفعل. أرجعها إلى المرآب أولاً إذا تريد تبديلها."
		"VEHICLE_NOT_OWNED":
			return "لا تملك هذه المركبة."
		"UNKNOWN_VEHICLE":
			return "المركبة غير موجودة في الكتالوج."
		"VEHICLE_IN_USE":
			return "اخرج من المركبة قبل إرجاعها."
		"TOO_FAR_FROM_DEALERSHIP":
			return "اقترب من المعرض لإرجاع المركبة."
		_:
			return "تعذر تنفيذ الطلب: " + reason

func _on_paint_selected(color: Color) -> void:
	if selected_vehicle_id.is_empty():
		status_label.text = "حدد مركبة أولاً حتى تحفظ لونها."
		return
	garage_manager.set_vehicle_color(selected_vehicle_id, color)
	runtime_manager.apply_vehicle_paint(selected_vehicle_id, color)
	_update_vehicle_preview()
	status_label.text = "تم حفظ لون المركبة محلياً: " + color.to_html(false).to_upper()

func _update_vehicle_preview() -> void:
	if preview_body_material == null or garage_manager == null:
		return
	var color: Color = garage_manager.get_vehicle_color(selected_vehicle_id) if not selected_vehicle_id.is_empty() else Color(0.08, 0.28, 0.48)
	preview_body_material.albedo_color = color
	if preview_status != null:
		preview_status.text = "المركبة المحددة: " + (selected_vehicle_id if not selected_vehicle_id.is_empty() else "لم يتم التحديد") + " | معاينة إجرائية"

func _format_number(value: int) -> String:
	return str(value)

extends SceneTree

const DealershipUIScript = preload("res://scripts/system_vehicle_dealership_ui.gd")
const CatalogScript = preload("res://scripts/system_vehicle_catalog.gd")

class FakeGarage:
	extends RefCounted
	var active_vehicle_id := ""
	var owned: Array = []
	var balance := 500000
	var colors: Dictionary = {}

	func get_garage() -> Array:
		return owned.duplicate()

	func get_balance() -> int:
		return balance

	func purchase_vehicle(vehicle_id: String) -> Dictionary:
		if owned.has(vehicle_id):
			return {"success": false, "reason": "ALREADY_OWNED"}
		var catalog: Dictionary = CatalogScript.get_catalog()
		var data: Dictionary = catalog.get(vehicle_id, {})
		var price := int(data.get("price", 0))
		if price <= 0 or balance < price:
			return {"success": false, "reason": "INSUFFICIENT_CURRENCY"}
		balance -= price
		owned.append(vehicle_id)
		return {"success": true}

	func set_active_vehicle(vehicle_id: String) -> Dictionary:
		if not owned.has(vehicle_id):
			return {"success": false, "reason": "NOT_OWNED"}
		active_vehicle_id = vehicle_id
		return {"success": true}

	func sell_vehicle(vehicle_id: String) -> Dictionary:
		if not owned.has(vehicle_id):
			return {"success": false, "reason": "NOT_OWNED"}
		owned.erase(vehicle_id)
		return {"success": true, "received": 100}

	func get_vehicle_color(vehicle_id: String) -> Color:
		return colors.get(vehicle_id, Color(0.08, 0.28, 0.48))

	func set_vehicle_color(vehicle_id: String, color: Color) -> void:
		colors[vehicle_id] = color

class FakeRuntime:
	extends RefCounted
	func spawn_selected_vehicle_and_enter(_vehicle_id: String) -> Dictionary:
		return {"success": true}

	func apply_vehicle_paint(_vehicle_id: String, _color: Color) -> void:
		pass

	func store_parked_vehicle() -> Dictionary:
		return {"success": true}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene_root := Node3D.new()
	scene_root.name = "DealershipValidationRoot"
	root.add_child(scene_root)
	var camera := Camera3D.new()
	camera.name = "ValidationCamera"
	camera.current = true
	camera.position = Vector3(0.0, 0.0, 3.0)
	scene_root.add_child(camera)
	camera.make_current()

	var garage := FakeGarage.new()
	var runtime := FakeRuntime.new()
	var ui := DealershipUIScript.new() as Node3D
	ui.name = "VehicleDealershipUIUnderTest"
	scene_root.add_child(ui)
	ui.setup(garage, runtime)
	await process_frame
	await process_frame

	var panel := ui.get_node_or_null("VehicleDealershipSpatialInterface") as Node3D
	if panel == null:
		_fail("Spatial dealership panel was not created")
		return
	if panel.find_children("*", "CanvasLayer", true, false).size() > 0 or panel.find_children("*", "Control", true, false).size() > 0:
		_fail("Dealership UI still contains a 2D CanvasLayer or Control")
		return
	var buttons := panel.find_children("*", "Area3D", true, false)
	var labels := panel.find_children("*", "Label3D", true, false)
	if buttons.size() < 12 or labels.size() < 6:
		_fail("Dealership spatial controls or 3D text are missing")
		return
	for button in buttons:
		if button.get_node_or_null("TouchTarget3D") == null:
			_fail("A dealership 3D button is missing its collision touch target")
			return
	var preview := panel.find_child("VehiclePreviewSurface3D", true, false) as MeshInstance3D
	if preview == null or preview.material_override == null:
		_fail("3D vehicle preview surface is missing")
		return

	var catalog: Dictionary = CatalogScript.get_catalog()
	var ids: Array = catalog.keys()
	ids.sort()
	if ids.is_empty():
		_fail("Vehicle catalog is empty")
		return
	var first_id := str(ids[0])
	ui.call("_on_vehicle_action", first_id)
	if not garage.owned.has(first_id) or garage.active_vehicle_id != first_id:
		_fail("3D showroom purchase/selection action did not reach the garage manager")
		return
	ui.call("_on_paint_selected", Color(0.12, 0.48, 0.82))
	if garage.get_vehicle_color(first_id) != Color(0.12, 0.48, 0.82):
		_fail("3D paint selection did not persist through the garage manager")
		return
	ui.open_showroom()
	if not panel.visible:
		_fail("Opening the dealership did not reveal its 3D panel")
		return
	ui.close()
	if panel.visible:
		_fail("Closing the dealership did not hide its 3D panel")
		return

	print("SYSTEM VEHICLE DEALERSHIP 3D QA PASS: spatial panel, 3D touch targets, 3D preview surface, purchase, paint, open and close.")
	quit(0)

func _fail(reason: String) -> void:
	push_error("SYSTEM VEHICLE DEALERSHIP 3D QA FAILED: " + reason)
	quit(1)

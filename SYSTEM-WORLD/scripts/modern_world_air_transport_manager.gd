extends Node3D
class_name ModernWorldAirTransportManager

signal ticket_created(ticket: Dictionary)
signal ticket_status_changed(ticket: Dictionary)
signal passenger_arrived(ticket: Dictionary)
signal route_selection_requested(player_id: String, routes: Array)

const REGION_MANAGER_PATH := NodePath("../ModernWorldRegionManager")
const CITY_AIRPORT_OFFSET := Vector2(185.0, 145.0)
const AIRSHIP_LENGTH_M := 90.0
const AIRSHIP_BALLOON_DIAMETER_M := 28.0
const AIRSHIP_CABIN_LENGTH_M := 45.0
const AIRSHIP_MIN_CAPACITY := 40
const AIRSHIP_MAX_CAPACITY := 60
const AIRSHIP_ROUTE_RADIUS_M := 3000.0
const AIRSHIP_CRUISE_ALTITUDE_M := 190.0
const AIRSHIP_SPEED_MPS := 17.5
const CITY_AIRCRAFT_CAPACITY := 180
const SCHEDULE_INTERVAL_SECONDS := 1800
const BOARD_REFRESH_INTERVAL_SECONDS := 30.0

var city_airports: Dictionary = {}
var routes: Dictionary = {}
var tickets: Dictionary = {}
var route_ticket_counts: Dictionary = {}
var ticket_sequence: int = 0
var _airship_follow: PathFollow3D
var _airship_station: Node3D
var _baghdad_anchor_position: Vector3 = Vector3.ZERO
var _airship_path_length: float = 0.0
var _airship_dwell_remaining: float = 20.0
var _board_refresh_remaining: float = 0.0


func _ready() -> void:
	_register_existing_city_airports()
	_build_baghdad_airship_station()
	_build_baghdad_airship()
	_build_bidirectional_city_routes()
	_register_airship_loop_route()
	_refresh_terminal_route_boards()
	print("SYSTEM WORLD: air transport initialized. City terminals: ", city_airports.size(), " routes: ", routes.size(), " airship capacity: ", AIRSHIP_MIN_CAPACITY, "-", AIRSHIP_MAX_CAPACITY)


func _process(delta: float) -> void:
	if _airship_follow != null:
		if _airship_dwell_remaining > 0.0:
			_airship_dwell_remaining = maxf(0.0, _airship_dwell_remaining - delta)
		else:
			_airship_follow.progress += AIRSHIP_SPEED_MPS * delta
			if _airship_follow.progress >= _airship_path_length:
				_airship_follow.progress = 0.0
				_airship_dwell_remaining = 20.0
	_update_passenger_arrivals()
	_board_refresh_remaining -= delta
	if _board_refresh_remaining <= 0.0:
		_board_refresh_remaining = BOARD_REFRESH_INTERVAL_SECONDS
		_refresh_terminal_route_boards()


func _register_existing_city_airports() -> void:
	var region_manager := get_parent().get_node_or_null("ModernWorldRegionManager")
	if region_manager == null:
		push_warning("SYSTEM WORLD: city airport anchors unavailable; air terminals remain unregistered.")
		return
	var anchors: Dictionary = region_manager.get("city_anchors")
	var terrain = region_manager.get("terrain")
	for city_name in anchors:
		var anchor: Vector2 = anchors[city_name]
		var airport_x := anchor.x + CITY_AIRPORT_OFFSET.x
		var airport_z := anchor.y + CITY_AIRPORT_OFFSET.y
		var airport_y := float(terrain.get_terrain_height(airport_x, airport_z)) if terrain != null else 0.0
		if str(city_name) == "Baghdad":
			var baghdad_y := float(terrain.get_terrain_height(anchor.x, anchor.y)) if terrain != null else 0.0
			_baghdad_anchor_position = Vector3(anchor.x, baghdad_y, anchor.y)
		var terminal_position := Vector3(airport_x, airport_y, airport_z)
		register_city_airport(_city_id(str(city_name)), str(city_name), terminal_position, "prototype_layout_offset" if str(city_name) != "Baghdad" else "authored_gameplay_offset_from_wgs84_city_anchor")


func _city_id(city_name: String) -> String:
	return city_name.to_lower().replace(" ", "_").replace(",", "")


func register_city_airport(city_id: String, city_name: String, world_position: Vector3, coordinate_source: String) -> bool:
	if city_id.strip_edges().is_empty() or city_name.strip_edges().is_empty():
		return false
	if city_airports.has(city_id):
		return false
	var airport_root := Node3D.new()
	airport_root.name = "CivilAirport_" + city_id
	airport_root.position = world_position
	airport_root.set_meta("system_airport_city_id", city_id)
	airport_root.set_meta("system_airport_city_name", city_name)
	airport_root.set_meta("system_coordinate_source", coordinate_source)
	airport_root.set_meta("system_airport_geometry_source", "authored_gameplay_terminal_not_verified_osm_airport")
	airport_root.set_meta("system_public_civil_transport", true)
	add_child(airport_root)
	_build_civil_terminal(airport_root, city_name)
	_build_runway_and_apron(airport_root)
	_build_parked_passenger_aircraft(airport_root)
	if city_id != "baghdad":
		_build_city_airship_gate(airport_root, city_id, city_name)
	city_airports[city_id] = {
		"city_id": city_id,
		"city_name": city_name,
		"position": world_position,
		"coordinate_source": coordinate_source,
		"terminal": airport_root
	}
	return true


func _build_bidirectional_city_routes() -> void:
	var city_ids: Array = city_airports.keys()
	for i in range(city_ids.size()):
		for j in range(i + 1, city_ids.size()):
			var origin_id := str(city_ids[i])
			var destination_id := str(city_ids[j])
			_register_route_pair(origin_id, destination_id, "aircraft")
			_register_route_pair(origin_id, destination_id, "fictional_airship")


func _register_route_pair(origin_id: String, destination_id: String, transport_type: String) -> void:
	if not city_airports.has(origin_id) or not city_airports.has(destination_id):
		return
	var origin: Dictionary = city_airports[origin_id]
	var destination: Dictionary = city_airports[destination_id]
	var origin_position: Vector3 = origin.get("position", Vector3.ZERO)
	var destination_position: Vector3 = destination.get("position", Vector3.ZERO)
	var distance: float = origin_position.distance_to(destination_position)
	var transport_speed := 230.0 if transport_type == "aircraft" else AIRSHIP_SPEED_MPS
	var minimum_duration := 5 if transport_type == "aircraft" else 10
	var route_capacity := CITY_AIRCRAFT_CAPACITY if transport_type == "aircraft" else AIRSHIP_MAX_CAPACITY
	var duration_minutes := maxi(minimum_duration, int(ceil(distance / transport_speed / 60.0)))
	var route_id := origin_id + "__" + destination_id + "__" + transport_type
	var reverse_id := destination_id + "__" + origin_id + "__" + transport_type
	routes[route_id] = {"route_id": route_id, "origin_city_id": origin_id, "destination_city_id": destination_id, "transport_type": transport_type, "duration_minutes": duration_minutes, "capacity": route_capacity, "schedule_interval_seconds": SCHEDULE_INTERVAL_SECONDS, "enabled": true}
	routes[reverse_id] = {"route_id": reverse_id, "origin_city_id": destination_id, "destination_city_id": origin_id, "transport_type": transport_type, "duration_minutes": duration_minutes, "capacity": route_capacity, "schedule_interval_seconds": SCHEDULE_INTERVAL_SECONDS, "enabled": true}


func register_external_city_airport(city_id: String, city_name: String, world_position: Vector3) -> bool:
	return register_city_airport(city_id, city_name, world_position, "authored_external_city_anchor")


func create_ticket(player_id: String, route_id: String, passenger_count: int = 1) -> Dictionary:
	if player_id.strip_edges().is_empty() or not routes.has(route_id):
		return {}
	var route: Dictionary = routes[route_id]
	if not bool(route.get("enabled", false)) or passenger_count < 1 or passenger_count > int(route.capacity):
		return {}
	var origin_city_id := str(route.get("origin_city_id", ""))
	var origin_airport: Dictionary = city_airports.get(origin_city_id, {})
	var player := _find_system_player(player_id)
	# Ticket creation is a physical in-world action. Missing player or origin
	# terminal data must fail closed; never treat an absent player as nearby.
	if player == null or origin_airport.is_empty():
		return {}
	var origin_position: Vector3 = origin_airport.get("position", Vector3.ZERO)
	if player.global_position.distance_to(origin_position) > 350.0:
		return {}
	var occupied := int(route_ticket_counts.get(route_id, 0))
	if occupied + passenger_count > int(route.capacity):
		return {}
	ticket_sequence += 1
	var ticket_id := "AIR-%08d" % ticket_sequence
	var ticket := {
		"ticket_id": ticket_id,
		"player_id": player_id,
		"route_id": route_id,
		"passenger_count": passenger_count,
		"status": "pending_payment",
		"payment_reference": "",
		"created_unix": int(Time.get_unix_time_from_system())
	}
	tickets[ticket_id] = ticket
	route_ticket_counts[route_id] = occupied + passenger_count
	ticket_created.emit(ticket.duplicate(true))
	return ticket.duplicate(true)


func confirm_ticket_payment(_ticket_id: String, _payment_reference: String) -> bool:
	# Fail closed: a non-empty client-supplied receipt string is not proof of
	# payment. This local manager must never promote a ticket to "paid".
	# Re-enable only through a server-authoritative SYSTEM wallet/escrow adapter
	# that verifies the transaction outside this client-side scene.
	return false


func board_ticket(ticket_id: String, player_id: String) -> bool:
	if not tickets.has(ticket_id):
		return false
	var ticket: Dictionary = tickets[ticket_id]
	if str(ticket.player_id) != player_id or str(ticket.status) != "paid":
		return false
	var route: Dictionary = routes.get(str(ticket.route_id), {})
	var origin_city_id := str(route.get("origin_city_id", ""))
	var origin_airport: Dictionary = city_airports.get(origin_city_id, {})
	var player := _find_system_player(player_id)
	# Boarding also requires a live player body and a known origin terminal.
	if player == null or origin_airport.is_empty():
		return false
	var origin_position: Vector3 = origin_airport.get("position", Vector3.ZERO)
	if player.global_position.distance_to(origin_position) > 350.0:
		return false
	ticket.status = "in_transit"
	ticket.departure_unix = int(Time.get_unix_time_from_system())
	ticket.arrival_unix = int(ticket.departure_unix) + int(route.get("duration_minutes", 5)) * 60
	tickets[ticket_id] = ticket
	ticket_status_changed.emit(ticket.duplicate(true))
	return true


func complete_ticket_travel(ticket_id: String, player_id: String, now_unix: int = -1) -> Dictionary:
	if not tickets.has(ticket_id):
		return {}
	var ticket: Dictionary = tickets[ticket_id]
	if str(ticket.player_id) != player_id or str(ticket.status) != "in_transit":
		return {}
	var current_unix := now_unix if now_unix >= 0 else int(Time.get_unix_time_from_system())
	if current_unix < int(ticket.get("arrival_unix", 0)):
		return {}
	var route: Dictionary = routes.get(str(ticket.route_id), {})
	var destination_id := str(route.get("destination_city_id", ""))
	if not city_airports.has(destination_id):
		return {}
	var airport: Dictionary = city_airports[destination_id]
	ticket.status = "arrived"
	var route_id := str(ticket.route_id)
	route_ticket_counts[route_id] = maxi(0, int(route_ticket_counts.get(route_id, 0)) - int(ticket.passenger_count))
	var destination_position: Vector3 = airport.get("position", Vector3.ZERO) + Vector3(0.0, 2.0, 0.0)
	ticket.destination_city_id = destination_id
	ticket.arrival_position = destination_position
	ticket.player_teleported = _try_teleport_player(ticket, destination_position)
	ticket.teleport_pending = not bool(ticket.player_teleported)
	tickets[ticket_id] = ticket
	ticket_status_changed.emit(ticket.duplicate(true))
	passenger_arrived.emit(ticket.duplicate(true))
	return {"ticket": ticket.duplicate(true), "destination_position": destination_position, "destination_city_name": airport.city_name}


func _refresh_terminal_route_boards() -> void:
	for city_id in city_airports:
		var airport: Dictionary = city_airports[city_id]
		var terminal: Node3D = airport.get("terminal")
		if terminal == null:
			continue
		var board := terminal.get_node_or_null("CityDestinationsBoard") as Label3D
		var departure_board := terminal.get_node_or_null("DepartureBoardLabel") as Label3D
		var arrival_board := terminal.get_node_or_null("ArrivalBoardLabel") as Label3D
		var destinations: Array[String] = []
		var departures: Array[String] = []
		var arrivals: Array[String] = []
		for route in routes.values():
			if not bool(route.get("enabled", false)):
				continue
			var destination_id := str(route.get("destination_city_id", ""))
			var origin_id := str(route.get("origin_city_id", ""))
			var transport_type := str(route.get("transport_type", ""))
			var symbol := "✈" if transport_type == "aircraft" else "◉"
			if origin_id == str(city_id) and destination_id != str(city_id) and city_airports.has(destination_id):
				var destination: Dictionary = city_airports[destination_id]
				var destination_line := symbol + " " + str(destination.get("city_name", destination_id))
				if not destinations.has(destination_line):
					destinations.append(destination_line)
				var departure_time := get_next_departure_unix(str(route.get("route_id", "")))
				departures.append("%s %s  %s  %s" % [symbol, str(destination.get("city_name", destination_id)), _format_board_time(departure_time), "مجدولة"])
			elif destination_id == str(city_id) and origin_id != str(city_id) and city_airports.has(origin_id):
				var origin: Dictionary = city_airports[origin_id]
				var arrival_time := get_next_departure_unix(str(route.get("route_id", ""))) + int(route.get("duration_minutes", 5)) * 60
				arrivals.append("%s %s  %s  %s" % [symbol, str(origin.get("city_name", origin_id)), _format_board_time(arrival_time), "متوقعة"])
		if board != null:
			board.text = "وجهات الرحلات | CITY DESTINATIONS\n" + "\n".join(PackedStringArray(destinations.slice(0, 6)))
			terminal.set_meta("system_route_board_destination_count", destinations.size())
		if departure_board != null:
			departure_board.text = "المغادرات | DEPARTURES\n" + "\n".join(PackedStringArray(departures.slice(0, 4)))
			departure_board.set_meta("system_schedule_preview_only", true)
		if arrival_board != null:
			arrival_board.text = "الوصول | ARRIVALS\n" + "\n".join(PackedStringArray(arrivals.slice(0, 4)))
			arrival_board.set_meta("system_schedule_preview_only", true)


func get_next_departure_unix(route_id: String, now_unix: int = -1) -> int:
	if not routes.has(route_id):
		return -1
	var route: Dictionary = routes[route_id]
	var interval := maxi(60, int(route.get("schedule_interval_seconds", SCHEDULE_INTERVAL_SECONDS)))
	var now := now_unix if now_unix >= 0 else int(Time.get_unix_time_from_system())
	return (int(now / interval) + 1) * interval


func _format_board_time(unix_time: int) -> String:
	var timezone: Dictionary = Time.get_time_zone_from_system()
	var local_unix := unix_time + int(timezone.get("bias", 0)) * 60
	var clock: Dictionary = Time.get_datetime_dict_from_unix_time(local_unix)
	return "%02d:%02d" % [int(clock.get("hour", 0)), int(clock.get("minute", 0))]


func request_route_selection(player_id: String, origin_city_id: String) -> Array:
	if player_id.strip_edges().is_empty() or not city_airports.has(origin_city_id):
		return []
	var available := get_available_routes(origin_city_id)
	route_selection_requested.emit(player_id, available.duplicate(true))
	return available



func _find_system_player(player_id: String) -> Node3D:
	var players := get_tree().get_nodes_in_group("system_player")
	for item in players:
		if not item is Node3D:
			continue
		if item.has_meta("system_player_id") and str(item.get_meta("system_player_id")) == player_id:
			return item as Node3D
	if players.size() == 1 and players[0] is Node3D:
		return players[0] as Node3D
	return null


func _try_teleport_player(ticket: Dictionary, destination_position: Vector3) -> bool:
	var player_id := str(ticket.get("player_id", ""))
	var player := _find_system_player(player_id)
	if player == null:
		return false
	if player is CharacterBody3D:
		(player as CharacterBody3D).velocity = Vector3.ZERO
	player.global_position = destination_position
	return true


func _update_passenger_arrivals() -> void:
	var now_unix := int(Time.get_unix_time_from_system())
	for ticket_id_value in tickets.keys():
		var ticket_id := str(ticket_id_value)
		var ticket: Dictionary = tickets[ticket_id]
		if str(ticket.get("status", "")) == "in_transit" and now_unix >= int(ticket.get("arrival_unix", 0)):
			if _find_system_player(str(ticket.get("player_id", ""))) != null:
				complete_ticket_travel(ticket_id, str(ticket.get("player_id", "")), now_unix)
		elif str(ticket.get("status", "")) == "arrived" and bool(ticket.get("teleport_pending", false)):
			var destination_position: Vector3 = ticket.get("arrival_position", Vector3.ZERO)
			if _try_teleport_player(ticket, destination_position):
				ticket.player_teleported = true
				ticket.teleport_pending = false
				tickets[ticket_id] = ticket
				ticket_status_changed.emit(ticket.duplicate(true))


func get_available_routes(origin_city_id: String = "") -> Array:
	var result: Array = []
	for route_id in routes:
		var route: Dictionary = routes[route_id]
		if bool(route.enabled) and (origin_city_id.is_empty() or str(route.origin_city_id) == origin_city_id):
			result.append(route.duplicate(true))
	return result


func get_ticket(ticket_id: String) -> Dictionary:
	return tickets.get(ticket_id, {}).duplicate(true)


func export_travel_state() -> Dictionary:
	return {"ticket_sequence": ticket_sequence, "tickets": tickets.duplicate(true), "route_ticket_counts": route_ticket_counts.duplicate(true)}


func restore_travel_state(state: Dictionary) -> bool:
	if not state.has("tickets") or not state.has("route_ticket_counts"):
		return false
	ticket_sequence = maxi(0, int(state.get("ticket_sequence", 0)))
	tickets = state.tickets.duplicate(true)
	route_ticket_counts = state.route_ticket_counts.duplicate(true)
	return true


func _register_airship_loop_route() -> void:
	routes["baghdad_airship_loop"] = {
		"route_id": "baghdad_airship_loop",
		"origin_city_id": "baghdad",
		"destination_city_id": "baghdad",
		"transport_type": "fictional_airship",
		"duration_minutes": 24,
		"capacity": AIRSHIP_MAX_CAPACITY,
		"enabled": true
	}

func _build_civil_terminal(parent: Node3D, city_name: String) -> void:
	var shell_material := _material(Color(0.58, 0.66, 0.72), 0.34, 0.42)
	var glass_material := _material(Color(0.12, 0.32, 0.42, 0.82), 0.18, 0.52)
	var sign_material := _emissive_material(Color(0.12, 0.68, 0.96))
	_add_box(parent, "TerminalFloorSlab", Vector3(0, 0.5, 0), Vector3(90, 1, 52), shell_material)
	_add_box(parent, "TerminalRearWall", Vector3(0, 7, -25.5), Vector3(90, 14, 1), shell_material)
	_add_box(parent, "TerminalLeftWall", Vector3(-44.5, 7, 0), Vector3(1, 14, 52), shell_material)
	_add_box(parent, "TerminalRightWall", Vector3(44.5, 7, 0), Vector3(1, 14, 52), shell_material)
	_add_box(parent, "TerminalGlassFacadeLeft", Vector3(-21, 6.5, 26.4), Vector3(34, 9, 0.8), glass_material)
	_add_box(parent, "TerminalGlassFacadeRight", Vector3(21, 6.5, 26.4), Vector3(34, 9, 0.8), glass_material)
	_add_box(parent, "TerminalGlassHeader", Vector3(0, 12.5, 26.4), Vector3(8, 1, 0.8), glass_material)
	_add_box(parent, "TerminalAutomaticDoorLeft", Vector3(-1.65, 4.5, 26.9), Vector3(2.2, 8, 0.35), glass_material)
	_add_box(parent, "TerminalAutomaticDoorRight", Vector3(1.65, 4.5, 26.9), Vector3(2.2, 8, 0.35), glass_material)
	_add_box(parent, "TerminalRoofCanopy", Vector3(0, 14.5, 0), Vector3(98, 1.2, 58), shell_material)
	_add_box(parent, "CheckInHallFloor", Vector3(-18, 1.1, 2), Vector3(28, 0.35, 26), glass_material)
	_add_box(parent, "DepartureHallFloor", Vector3(18, 1.1, 2), Vector3(28, 0.35, 26), glass_material)
	_add_box(parent, "BaggageArrivalWing", Vector3(0, 3.5, -30), Vector3(56, 7, 12), shell_material)
	for column_index in range(8):
		var column_x := -38.0 + float(column_index) * 10.8
		_add_box(parent, "TerminalInteriorColumn_%02d" % column_index, Vector3(column_x, 6.8, 0), Vector3(0.8, 12.6, 0.8), shell_material)
	_add_box(parent, "AirportCitySign", Vector3(0, 17, 27), Vector3(32, 2.4, 0.7), sign_material)
	_add_box_collision(parent, "AirportTerminalCollision", Vector3(0, 0.5, 0), Vector3(90, 1, 52))
	_add_box_collision(parent, "TerminalRearWallCollision", Vector3(0, 7, -25.5), Vector3(90, 14, 1))
	_add_box_collision(parent, "TerminalLeftWallCollision", Vector3(-44.5, 7, 0), Vector3(1, 14, 52))
	_add_box_collision(parent, "TerminalRightWallCollision", Vector3(44.5, 7, 0), Vector3(1, 14, 52))
	_add_box_collision(parent, "TerminalGlassLeftCollision", Vector3(-21, 6.5, 26.4), Vector3(34, 9, 0.8))
	_add_box_collision(parent, "TerminalGlassRightCollision", Vector3(21, 6.5, 26.4), Vector3(34, 9, 0.8))
	parent.set_meta("system_terminal_walkable_shell", true)
	for gate_index in range(4):
		var gate_x := -30.0 + float(gate_index) * 20.0
		_add_box(parent, "BoardingGate_%02d" % gate_index, Vector3(gate_x, 2.0, -28), Vector3(10, 4, 8), glass_material)
		_add_box(parent, "GateCanopy_%02d" % gate_index, Vector3(gate_x, 4.2, -28), Vector3(12, 0.6, 10), shell_material)
		_add_label(parent, "GateLabel_%02d" % gate_index, "GATE %02d" % (gate_index + 1), Vector3(gate_x, 6.0, -28), Color(0.65, 0.88, 1.0))
	for seat_index in range(12):
		var row := int(seat_index / 4)
		var col := seat_index % 4
		_add_box(parent, "WaitingSeat_%02d" % seat_index, Vector3(-24.0 + float(col) * 16.0, 1.2, 8.0 + float(row) * 5.0), Vector3(6, 1.1, 2.2), shell_material)
	_add_box(parent, "CheckInCounter", Vector3(-25, 2, 15), Vector3(24, 2, 3), shell_material)
	_add_label(parent, "CheckInCounterLabel", "التذاكر والتسجيل | TICKETS & CHECK-IN", Vector3(-25, 4.0, 17), Color(0.9, 0.88, 0.72))
	_add_box(parent, "BaggageCarousel", Vector3(0, 1.5, -31), Vector3(28, 1.0, 5), shell_material)
	_add_label(parent, "BaggageArrivalLabel", "استلام الأمتعة | BAGGAGE CLAIM", Vector3(0, 5.2, -36), Color(0.8, 0.9, 1.0))
	_add_label(parent, "DepartureBoardLabel", "المغادرات | CITY DEPARTURES", Vector3(18, 10.0, 15), Color(0.3, 0.9, 1.0))
	_add_label(parent, "ArrivalBoardLabel", "الوصول | ARRIVALS", Vector3(-18, 10.0, 15), Color(0.3, 0.9, 1.0))
	_add_label(parent, "TerminalCityLabel", city_name.to_upper() + " CIVIL AIR TERMINAL", Vector3(0, 18.0, 28), Color(0.95, 0.85, 0.55))
	var ticket_area := Area3D.new()
	ticket_area.name = "AirportTicketAndBoardingInteraction"
	ticket_area.add_to_group("system_interactable")
	ticket_area.position = Vector3(0, 3, 12)
	var ticket_shape := CollisionShape3D.new()
	var ticket_box := BoxShape3D.new()
	ticket_box.size = Vector3(72, 6, 28)
	ticket_shape.shape = ticket_box
	ticket_area.add_child(ticket_shape)
	ticket_area.set_meta("system_interaction_prompt", "شراء تذكرة أو الصعود إلى الرحلة")
	ticket_area.set_meta("system_transport_hub_type", "civil_airport")
	ticket_area.set_meta("system_transport_city_id", str(parent.get_meta("system_airport_city_id", "")))
	parent.add_child(ticket_area)
	for passenger_index in range(16):
		var spawn := Marker3D.new()
		spawn.name = "AirportPassengerSpawn_%02d" % passenger_index
		spawn.position = Vector3(-32.0 + float(passenger_index % 8) * 9.0, 0.2, 18.0 + float(int(passenger_index / 8)) * 8.0)
		spawn.set_meta("system_npc_spawn_role", "airport_passenger")
		parent.add_child(spawn)
	_add_label(parent, "CityDestinationsBoard", "وجهات الرحلات | CITY DESTINATIONS", Vector3(0, 9.5, 15), Color(0.25, 0.88, 1.0))
	parent.set_meta("system_terminal_features", ["check_in", "departure_boards", "city_destination_board", "boarding_gates", "waiting_lounge", "baggage_arrivals", "npc_passenger_spawn_points"])
	parent.set_meta("system_passenger_spawn_point_count", 16)
	parent.set_meta("system_terminal_interior_state", "authored_terminal_layout; passenger_ui_and_live_npc_binding_pending")
	parent.set_meta("system_terminal_city_name", city_name)


func _build_parked_passenger_aircraft(parent: Node3D) -> void:
	var aircraft := Node3D.new()
	aircraft.name = "CivilPassengerAircraftDisplay"
	aircraft.position = Vector3(66, 0.0, -118)
	aircraft.set_meta("system_aircraft_class", "civil_passenger_aircraft")
	aircraft.set_meta("system_route_capacity", CITY_AIRCRAFT_CAPACITY)
	parent.add_child(aircraft)
	var fuselage_material := _material(Color(0.78, 0.82, 0.86), 0.32, 0.22)
	var wing_material := _material(Color(0.22, 0.28, 0.34), 0.46, 0.28)
	var window_material := _emissive_material(Color(0.2, 0.72, 1.0))
	var fuselage := MeshInstance3D.new()
	fuselage.name = "PassengerAircraftFuselage"
	var fuselage_mesh := CapsuleMesh.new()
	fuselage_mesh.radius = 2.2
	fuselage_mesh.height = 40.0
	fuselage.mesh = fuselage_mesh
	fuselage.rotation.x = PI * 0.5
	fuselage.position.y = 4.2
	fuselage.material_override = fuselage_material
	aircraft.add_child(fuselage)
	_add_box(aircraft, "PassengerAircraftMainWing", Vector3(0, 3.8, 0), Vector3(32, 0.8, 8), wing_material)
	_add_box(aircraft, "PassengerAircraftTailWing", Vector3(0, 5.0, -18), Vector3(12, 0.6, 4), wing_material)
	_add_box(aircraft, "PassengerAircraftTailFin", Vector3(0, 7.0, -18), Vector3(0.8, 5, 4), wing_material)
	for side in [-1.0, 1.0]:
		_add_box(aircraft, "PassengerAircraftEngine_%s" % str(side), Vector3(side * 9.0, 2.5, 1.0), Vector3(4.2, 3.4, 7.0), wing_material)
		_add_box(aircraft, "PassengerAircraftWindowBand_%s" % str(side), Vector3(side * 2.12, 5.0, 0), Vector3(0.24, 1.0, 27), window_material)
	_add_label(aircraft, "PassengerAircraftBrand", "SYSTEM AIR", Vector3(0, 6.2, 8), Color(0.12, 0.48, 0.82))
	aircraft.set_meta("system_aircraft_visual_state", "parked_terminal_display; route travel uses ticket state manager")


func _build_runway_and_apron(parent: Node3D) -> void:
	var asphalt := _material(Color(0.075, 0.085, 0.095), 0.96)
	var concrete := _material(Color(0.38, 0.40, 0.42), 0.88)
	var marking := _emissive_material(Color(0.92, 0.88, 0.62))
	_add_box(parent, "CivilAirportApron", Vector3(0, 0.1, -115), Vector3(210, 0.25, 110), concrete)
	_add_box(parent, "CivilRunway", Vector3(0, 0.04, -260), Vector3(42, 0.18, 360), asphalt)
	for x in [-16.0, 16.0]:
		_add_box(parent, "RunwayEdgeLight", Vector3(x, 0.3, -260), Vector3(0.4, 0.4, 350), marking)
	_add_box(parent, "RunwayCenterMarking", Vector3(0, 0.16, -260), Vector3(0.7, 0.04, 320), marking)
	for index in range(8):
		var z := -165.0 - float(index) * 23.0
		_add_box(parent, "ApronTaxiLine_%02d" % index, Vector3(0, 0.28, z), Vector3(1.2, 0.04, 9), marking)



func _build_city_airship_gate(parent: Node3D, city_id: String, city_name: String) -> void:
	var gate := Node3D.new()
	gate.name = "CityAirshipPassengerGate"
	gate.position = Vector3(-70, 0, 0)
	gate.set_meta("system_transport_type", "fictional_airship")
	gate.set_meta("system_transport_city_id", city_id)
	gate.set_meta("system_transport_city_name", city_name)
	gate.set_meta("system_airship_gate_capacity", AIRSHIP_MAX_CAPACITY)
	parent.add_child(gate)
	var platform_material := _material(Color(0.28, 0.34, 0.4), 0.52, 0.38)
	var glow := _emissive_material(Color(0.18, 0.72, 1.0))
	_add_box(gate, "CityAirshipGatePlatform", Vector3(0, 1, 0), Vector3(38, 2, 30), platform_material)
	_add_box_collision(gate, "CityAirshipGatePlatformCollision", Vector3(0, 1, 0), Vector3(38, 2, 30))
	_add_box(gate, "CityAirshipMooringTower", Vector3(-17, 95, 0), Vector3(7, 190, 7), platform_material)
	_add_box_collision(gate, "CityAirshipMooringTowerCollision", Vector3(-17, 95, 0), Vector3(7, 190, 7))
	_add_box(gate, "CityAirshipElevatorCabin", Vector3(-17, 92, 0), Vector3(4.5, 12, 4.5), glow)
	_add_box(gate, "CityAirshipPassengerBridge", Vector3(0, 180, 0), Vector3(50, 1.8, 7), glow)
	_add_box_collision(gate, "CityAirshipPassengerBridgeCollision", Vector3(0, 180, 0), Vector3(50, 1.8, 7))
	_add_label(gate, "CityAirshipGateSign", city_name.to_upper() + " AIRSHIP GATE", Vector3(0, 8, 16), Color(0.2, 0.86, 1.0))
	var interaction := Area3D.new()
	interaction.name = "CityAirshipTicketAndBoardingInteraction"
	interaction.add_to_group("system_interactable")
	var interaction_shape := CollisionShape3D.new()
	var interaction_box := BoxShape3D.new()
	interaction_box.size = Vector3(34, 6, 26)
	interaction_shape.shape = interaction_box
	interaction.add_child(interaction_shape)
	interaction.set_meta("system_interaction_prompt", "شراء تذكرة المنطاد والصعود")
	interaction.set_meta("system_transport_type", "fictional_airship")
	interaction.set_meta("system_transport_city_id", city_id)
	gate.add_child(interaction)
	var airship_spawn := Marker3D.new()
	airship_spawn.name = "AirshipArrivalAndDepartureSpawn"
	airship_spawn.position = Vector3(0, 190, 0)
	airship_spawn.set_meta("system_airship_spawn_role", "intercity_airship_docking")
	gate.add_child(airship_spawn)
	gate.set_meta("system_boarding_flow", ["ticket_validation", "ground_lounge", "elevator", "elevated_bridge", "airship_cabin"])


func _build_baghdad_airship_station() -> void:
	_airship_station = Node3D.new()
	_airship_station.name = "BaghdadAirshipPassengerStation"
	_airship_station.position = _baghdad_anchor_position
	_airship_station.set_meta("system_transport_type", "fictional_airship")
	_add_label(_airship_station, "AirshipPortSign", "منطاد بغداد | BAGHDAD AIRSHIP PORT", Vector3(0, 18, 29), Color(0.2, 0.85, 1.0))
	_airship_station.set_meta("system_airship_capacity_min", AIRSHIP_MIN_CAPACITY)
	_airship_station.set_meta("system_airship_capacity_max", AIRSHIP_MAX_CAPACITY)
	add_child(_airship_station)
	var platform_material := _material(Color(0.30, 0.34, 0.39), 0.55, 0.32)
	var glow := _emissive_material(Color(0.18, 0.72, 1.0))
	_add_box(_airship_station, "AirshipBoardingPlatform", Vector3(0, 1, 0), Vector3(86, 2, 54), platform_material)
	_add_box_collision(_airship_station, "AirshipPlatformCollision", Vector3(0, 1, 0), Vector3(86, 2, 54))
	_add_box(_airship_station, "AirshipMooringTower", Vector3(-38, 95, 0), Vector3(8, 190, 8), platform_material)
	_add_box(_airship_station, "AirshipPassengerElevator", Vector3(-38, 92, 0), Vector3(5, 12, 5), glow)
	_add_box(_airship_station, "AirshipPassengerBridge", Vector3(-12, 180, 0), Vector3(48, 1.8, 8), glow)
	_add_box_collision(_airship_station, "AirshipMooringTowerCollision", Vector3(-38, 95, 0), Vector3(8, 190, 8))
	_add_box_collision(_airship_station, "AirshipPassengerBridgeCollision", Vector3(-12, 180, 0), Vector3(48, 1.8, 8))
	_add_box(_airship_station, "AirshipStationSign", Vector3(0, 18, 28), Vector3(34, 3, 0.8), glow)
	for index in range(10):
		_add_box(_airship_station, "AirshipWaitingBench_%02d" % index, Vector3(-32.0 + float(index % 5) * 16.0, 2.2, -16.0 + float(int(index / 5)) * 28.0), Vector3(7, 1.0, 2.0), platform_material)
	var boarding_area := Area3D.new()
	boarding_area.name = "AirshipBoardingInteraction"
	boarding_area.add_to_group("system_interactable")
	var boarding_shape := CollisionShape3D.new()
	var boarding_box := BoxShape3D.new()
	boarding_box.size = Vector3(70, 8, 42)
	boarding_shape.shape = boarding_box
	boarding_area.add_child(boarding_shape)
	boarding_area.set_meta("system_interaction_prompt", "شراء تذكرة المنطاد والصعود")
	boarding_area.set_meta("system_transport_route_id", "baghdad_airship_loop")
	_airship_station.add_child(boarding_area)
	_airship_station.set_meta("system_route_id", "baghdad_airship_loop")
	_airship_station.set_meta("system_boarding_flow", ["ticket_validation", "waiting_lounge", "boarding_bridge", "passenger_cabin", "arrival_platform"])
	_airship_station.set_meta("system_access_state", "fictional_game_transport_hub")


func _build_baghdad_airship() -> void:
	var path := Path3D.new()
	path.name = "BaghdadAirshipCircularRoute"
	path.position = _baghdad_anchor_position
	path.set_meta("system_route_radius_m", AIRSHIP_ROUTE_RADIUS_M)
	path.set_meta("system_cruise_altitude_m", AIRSHIP_CRUISE_ALTITUDE_M)
	path.set_meta("system_cruise_speed_mps", AIRSHIP_SPEED_MPS)
	path.set_meta("system_station_dwell_seconds", 20.0)
	var curve := Curve3D.new()
	curve.add_point(Vector3(0.0, AIRSHIP_CRUISE_ALTITUDE_M, 0.0))
	for index in range(9):
		var angle := TAU * float(index) / 8.0
		curve.add_point(Vector3(cos(angle) * AIRSHIP_ROUTE_RADIUS_M, AIRSHIP_CRUISE_ALTITUDE_M, sin(angle) * AIRSHIP_ROUTE_RADIUS_M))
	curve.add_point(Vector3(0.0, AIRSHIP_CRUISE_ALTITUDE_M, 0.0))
	path.curve = curve
	add_child(path)
	_airship_follow = PathFollow3D.new()
	_airship_follow.name = "HunterInspiredPassengerAirshipRouteFollower"
	_airship_follow.loop = false
	_airship_path_length = curve.get_baked_length()
	_airship_follow.progress = 0.0
	_airship_dwell_remaining = 20.0
	path.add_child(_airship_follow)
	var airship := Node3D.new()
	airship.name = "HunterInspiredBaghdadPassengerAirship"
	_airship_follow.add_child(airship)
	var balloon_material := _material(Color(0.78, 0.82, 0.88), 0.42, 0.16)
	var cabin_material := _material(Color(0.12, 0.18, 0.24), 0.28, 0.58)
	var window_material := _emissive_material(Color(0.18, 0.76, 1.0))
	var balloon := MeshInstance3D.new()
	balloon.name = "90mPassengerAirshipBalloon"
	var balloon_mesh := CapsuleMesh.new()
	balloon_mesh.radius = AIRSHIP_BALLOON_DIAMETER_M * 0.5
	balloon_mesh.height = AIRSHIP_LENGTH_M - AIRSHIP_BALLOON_DIAMETER_M
	balloon.mesh = balloon_mesh
	balloon.rotation.z = PI * 0.5
	balloon.position.y = 14
	balloon.material_override = balloon_material
	balloon.visibility_range_end = 5000.0
	airship.add_child(balloon)
	_add_box(airship, "45mPassengerCabin", Vector3(0, -8, 0), Vector3(AIRSHIP_CABIN_LENGTH_M, 6, 10), cabin_material)
	_add_box(airship, "CabinWindowBandLeft", Vector3(0, -6.5, 5.15), Vector3(38, 1.5, 0.25), window_material)
	_add_box(airship, "CabinWindowBandRight", Vector3(0, -6.5, -5.15), Vector3(38, 1.5, 0.25), window_material)
	_add_box(airship, "AirshipLowerKeel", Vector3(0, -12, 0), Vector3(38, 1.0, 5), cabin_material)
	_add_box(airship, "AirshipTailFin", Vector3(-42, 12, 0), Vector3(9, 12, 2), cabin_material)
	_add_box(airship, "AirshipSideLEDAdvertising", Vector3(0, -9.5, 5.35), Vector3(24, 2.0, 0.35), _emissive_material(Color(0.95, 0.58, 0.12)))
	_add_label(airship, "AirshipLEDAdText", "SYSTEM WORLD • BAGHDAD AIRSHIP", Vector3(0, -9.1, 5.55), Color(1.0, 0.88, 0.55))
	_add_box(airship, "AirshipSYSTEMWorldLogo", Vector3(0, 17, 0), Vector3(12, 1.0, 2.5), _emissive_material(Color(0.95, 0.78, 0.26)))
	for seat_index in range(AIRSHIP_MAX_CAPACITY):
		var row := int(seat_index / 6)
		var column := seat_index % 6
		var x := -18.0 + float(row) * 4.0
		var z := -3.5 + float(column) * 1.4 if column < 3 else 0.8 + float(column - 3) * 1.4
		_add_box(airship, "PassengerSeat_%02d" % seat_index, Vector3(x, -10.7, z), Vector3(1.4, 1.0, 1.2), cabin_material)
	airship.set_meta("system_airship_length_m", AIRSHIP_LENGTH_M)
	airship.set_meta("system_balloon_diameter_m", AIRSHIP_BALLOON_DIAMETER_M)
	airship.set_meta("system_passenger_cabin_length_m", AIRSHIP_CABIN_LENGTH_M)
	airship.set_meta("system_passenger_capacity_min", AIRSHIP_MIN_CAPACITY)
	airship.set_meta("system_passenger_capacity_max", AIRSHIP_MAX_CAPACITY)
	airship.set_meta("system_visible_seat_count", AIRSHIP_MAX_CAPACITY)
	airship.set_meta("system_led_advertising", true)
	airship.set_meta("system_route_id", "baghdad_airship_loop")
	airship.set_meta("system_viewing_cabin", true)


func _add_box_collision(parent: Node3D, node_name: String, position: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.add_to_group("system_world_static_geometry")
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = position
	body.add_child(collision)
	parent.add_child(body)
	return body


func _add_box(parent: Node3D, node_name: String, position: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = position
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	instance.visibility_range_end = 2500.0
	parent.add_child(instance)
	return instance



func _add_label(parent: Node3D, node_name: String, label_text: String, position: Vector3, color: Color) -> Label3D:
	var label := Label3D.new()
	label.name = node_name
	label.text = label_text
	label.position = position
	label.font_size = 38
	label.modulate = color
	label.outline_size = 6
	label.visibility_range_end = 2500.0
	parent.add_child(label)
	return label


func _material(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _emissive_material(color: Color) -> StandardMaterial3D:
	var material := _material(color, 0.28, 0.35)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.8
	return material

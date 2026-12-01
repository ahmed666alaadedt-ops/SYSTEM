@tool
extends Node3D
## Mayar proportions study for Godot 4.3.
## This is a procedural layout prototype, NOT the approved cinematic character.
## Replace the generated forms with the preserved, owner-supplied rigged source mesh
## before facial animation, skinning, clothing simulation, or production use.

@export var rebuild_in_editor := false:
	set(value):
		if value:
			_build_character()

@export var body_height := 1.72
@export var skin_tone := Color(0.72, 0.49, 0.37)
@export var hair_tone := Color(0.075, 0.045, 0.035)
@export var outfit_tone := Color(0.10, 0.12, 0.16)

var _root: Node3D

func _ready() -> void:
	if Engine.is_editor_hint():
		if get_child_count() == 0:
			_build_character()
	else:
		_build_character()

func _build_character() -> void:
	for child in get_children():
		child.queue_free()
	_root = Node3D.new()
	_root.name = "Mayar_Proportions_Study"
	add_child(_root)
	_root.owner = get_tree().edited_scene_root if Engine.is_editor_hint() else null

	var skin := _make_material(skin_tone, 0.72)
	var hair := _make_material(hair_tone, 0.34)
	var cloth := _make_material(outfit_tone, 0.82)
	var dark := _make_material(Color(0.025, 0.022, 0.025), 0.25)

	# Adult female proportions, measured from ground to crown.
	var h := maxf(body_height, 1.55)
	var unit := h / 1.72
	var pelvis_y := 0.91 * unit
	var chest_y := 1.22 * unit
	var shoulder_y := 1.38 * unit
	var neck_y := 1.49 * unit
	var head_y := 1.59 * unit

	_part("Pelvis", Vector3(0, pelvis_y, 0), Vector3(0.19, 0.15, 0.115) * unit, cloth)
	_part("Waist", Vector3(0, 1.04 * unit, 0), Vector3(0.145, 0.16, 0.095) * unit, cloth)
	_part("Torso", Vector3(0, chest_y, 0), Vector3(0.235, 0.235, 0.125) * unit, cloth)
	_part("Shoulder_Form", Vector3(0, shoulder_y, 0), Vector3(0.29, 0.105, 0.12) * unit, cloth)
	_part("Neck", Vector3(0, neck_y, 0), Vector3(0.065, 0.105, 0.065) * unit, skin)
	_part("Head", Vector3(0, head_y, 0), Vector3(0.105, 0.145, 0.105) * unit, skin)
	_part("Jaw", Vector3(0, 1.535 * unit, 0.018 * unit), Vector3(0.078, 0.075, 0.086) * unit, skin)
	_part("Nose", Vector3(0, 1.592 * unit, 0.102 * unit), Vector3(0.018, 0.042, 0.027) * unit, skin)

	# Eye sockets and eyes face toward local +Z.
	for side in [-1.0, 1.0]:
		_part("EyeSocket", Vector3(side * 0.043 * unit, 1.625 * unit, 0.087 * unit), Vector3(0.029, 0.018, 0.012) * unit, skin)
		_part("Eye", Vector3(side * 0.043 * unit, 1.625 * unit, 0.098 * unit), Vector3(0.018, 0.010, 0.008) * unit, dark)
		_part("Ear", Vector3(side * 0.105 * unit, 1.585 * unit, 0), Vector3(0.018, 0.038, 0.025) * unit, skin)
		_part("UpperArm", Vector3(side * 0.315 * unit, 1.245 * unit, 0), Vector3(0.072, 0.19, 0.075) * unit, skin)
		_part("Elbow", Vector3(side * 0.345 * unit, 1.055 * unit, 0.005), Vector3(0.061, 0.06, 0.06) * unit, skin)
		_part("Forearm", Vector3(side * 0.355 * unit, 0.925 * unit, 0.008), Vector3(0.052, 0.145, 0.052) * unit, skin)
		_part("Hand", Vector3(side * 0.36 * unit, 0.785 * unit, 0.02), Vector3(0.047, 0.075, 0.025) * unit, skin)
		_part("Thigh", Vector3(side * 0.105 * unit, 0.69 * unit, 0), Vector3(0.095, 0.235, 0.10) * unit, cloth)
		_part("Knee", Vector3(side * 0.105 * unit, 0.445 * unit, 0.006), Vector3(0.067, 0.075, 0.075) * unit, cloth)
		_part("LowerLeg", Vector3(side * 0.105 * unit, 0.235 * unit, 0), Vector3(0.062, 0.19, 0.067) * unit, cloth)
		_part("Foot", Vector3(side * 0.105 * unit, 0.055 * unit, 0.055 * unit), Vector3(0.07, 0.045, 0.13) * unit, dark)

	# Hair cap and rear mass; temporary forms, to be replaced by groomed hair.
	_part("Hair_Cap", Vector3(0, 1.685 * unit, -0.006 * unit), Vector3(0.112, 0.075, 0.112) * unit, hair)
	_part("Hair_Back", Vector3(0, 1.55 * unit, -0.075 * unit), Vector3(0.108, 0.19, 0.075) * unit, hair)

func _part(label: String, position: Vector3, dimensions: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = label
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 32
	mesh.rings = 20
	mesh_instance.mesh = mesh
	mesh_instance.position = position
	mesh_instance.scale = dimensions
	mesh_instance.material_override = material
	_root.add_child(mesh_instance)
	if Engine.is_editor_hint():
		mesh_instance.owner = get_tree().edited_scene_root

func _make_material(color: Color, roughness_value: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness_value
	material.metallic = 0.0
	return material

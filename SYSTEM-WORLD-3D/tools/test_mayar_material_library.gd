extends SceneTree

const LIBRARY_SCRIPT := preload("res://scripts/mayar_material_library.gd")


func _initialize() -> void:
	var materials: Dictionary = LIBRARY_SCRIPT.build_all()
	var expected := [
		&"skin", &"hair", &"black_cloth", &"gold_trim",
		&"sapphire", &"sheer_cape", &"dark_boot_leather"
	]
	for key in expected:
		if not materials.has(key):
			push_error("Mayar material library missing: %s" % key)
			quit(1)
			return
	if not materials[&"skin"].subsurf_scatter_enabled:
		push_error("Mayar skin material must enable subtle subsurface scattering.")
		quit(1)
		return
	if materials[&"gold_trim"].metallic < 0.7:
		push_error("Mayar gold trim must remain metallic.")
		quit(1)
		return
	if materials[&"sheer_cape"].transparency != BaseMaterial3D.TRANSPARENCY_ALPHA:
		push_error("Mayar cape must use alpha transparency.")
		quit(1)
		return
	if materials[&"sapphire"].emission_energy_multiplier <= 0.0:
		push_error("Mayar sapphire accents must retain subtle emission.")
		quit(1)
		return
	print("Mayar PBR material library validation passed.")
	quit(0)

extends RefCounted
class_name MayarMaterialLibrary

## Reusable PBR materials for Mayar's approved black / antique-gold / sapphire look.
## These are intentionally not assigned to the base-body mesh: the imported GLB
## currently has one clay material and no separated clothing/hair geometry.
## Assign each material only to its matching authored component.

static func build_all() -> Dictionary:
	return {
		&"skin": _skin(),
		&"hair": _hair(),
		&"black_cloth": _black_cloth(),
		&"gold_trim": _gold_trim(),
		&"sapphire": _sapphire(),
		&"sheer_cape": _sheer_cape(),
		&"dark_boot_leather": _boot_leather()
	}


static func _skin() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.resource_name = "Mayar_Skin_Warm_Fair"
	material.albedo_color = Color(0.78, 0.57, 0.49, 1.0)
	material.roughness = 0.48
	material.metallic = 0.0
	material.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	material.subsurf_scatter_enabled = true
	material.subsurf_scatter_strength = 0.16
	return material


static func _hair() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.resource_name = "Mayar_Hair_Dark_Chestnut"
	material.albedo_color = Color(0.075, 0.035, 0.026, 1.0)
	material.roughness = 0.31
	material.metallic = 0.0
	material.specular = 0.48
	return material


static func _black_cloth() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.resource_name = "Mayar_Black_Guild_Couture"
	material.albedo_color = Color(0.018, 0.022, 0.035, 1.0)
	material.roughness = 0.34
	material.metallic = 0.12
	material.clearcoat_enabled = true
	material.clearcoat = 0.28
	material.clearcoat_roughness = 0.24
	return material


static func _gold_trim() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.resource_name = "Mayar_Antique_Gold"
	material.albedo_color = Color(0.72, 0.43, 0.13, 1.0)
	material.metallic = 0.86
	material.roughness = 0.27
	return material


static func _sapphire() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.resource_name = "Mayar_Sapphire_Gem"
	material.albedo_color = Color(0.025, 0.24, 0.78, 1.0)
	material.metallic = 0.34
	material.roughness = 0.12
	material.emission_enabled = true
	material.emission = Color(0.015, 0.10, 0.48, 1.0)
	material.emission_energy_multiplier = 0.22
	return material


static func _sheer_cape() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.resource_name = "Mayar_Sheer_Ivory_Cape"
	material.albedo_color = Color(0.82, 0.88, 0.98, 0.30)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	material.roughness = 0.42
	material.metallic = 0.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return material


static func _boot_leather() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.resource_name = "Mayar_Dark_Boot_Leather"
	material.albedo_color = Color(0.035, 0.025, 0.03, 1.0)
	material.roughness = 0.29
	material.metallic = 0.08
	material.clearcoat_enabled = true
	material.clearcoat = 0.2
	return material

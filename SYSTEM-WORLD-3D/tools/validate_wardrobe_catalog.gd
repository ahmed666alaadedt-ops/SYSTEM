extends SceneTree

const Wardrobe = preload("res://scripts/system_character_wardrobe.gd")
const Leaders = preload("res://scripts/system_leader_character_profiles.gd")

func _initialize() -> void:
	var catalog: Array = Wardrobe.get_outfit_catalog()
	if catalog.size() < 16:
		push_error("WARDROBE QA: expected at least 16 shared outfit entries")
		quit(1)
		return

	var ids := {}
	var categories := {}
	for item in catalog:
		var outfit_id := str(item.get("id", ""))
		if outfit_id.is_empty() or ids.has(outfit_id):
			push_error("WARDROBE QA: missing or duplicate outfit id: " + outfit_id)
			quit(1)
			return
		ids[outfit_id] = true
		categories[str(item.get("category", ""))] = true
		var worlds: Array = item.get("worlds", [])
		if worlds.is_empty():
			push_error("WARDROBE QA: outfit has no world availability: " + outfit_id)
			quit(1)
			return
		for world_id in worlds:
			if not Wardrobe.is_supported_world(str(world_id)):
				push_error("WARDROBE QA: outfit references unsupported world: " + outfit_id)
				quit(1)
				return

	for required_category in ["modern", "school", "combat", "armor", "historical", "fantasy", "adventure"]:
		if not categories.has(required_category):
			push_error("WARDROBE QA: missing outfit category: " + required_category)
			quit(1)
			return

	for world_id in Wardrobe.get_all_world_ids():
		var world_outfits: Array = Wardrobe.get_outfits_for_world(world_id)
		if world_outfits.is_empty():
			push_error("WARDROBE QA: no outfits available in world: " + str(world_id))
			quit(1)
			return

	if Wardrobe.get_miyar_outfit("modern").get("style") != "signature":
		push_error("WARDROBE QA: Miyar signature outfit identity was not preserved")
		quit(1)
		return
	if Wardrobe.get_adam_outfit("modern").get("style") != "signature":
		push_error("WARDROBE QA: Adam signature outfit identity was not preserved")
		quit(1)
		return
	if not Wardrobe.is_outfit_available_in_world("school_uniform", "modern"):
		push_error("WARDROBE QA: school outfit missing from modern world")
		quit(1)
		return
	if Wardrobe.is_outfit_available_in_world("school_uniform", "fantasy"):
		push_error("WARDROBE QA: school outfit leaked into fantasy world availability")
		quit(1)
		return


	var miyar: Dictionary = Leaders.get_miyar_profile()
	var adam: Dictionary = Leaders.get_adam_profile()
	if miyar.get("role") != "قائدة نقابة الصيادين" or adam.get("role") != "قائد برج القوة":
		push_error("LEADER PROFILE QA: role ownership mismatch")
		quit(1)
		return
	if miyar.get("hair_color") != "brown" or miyar.get("hair_style") != "long":
		push_error("LEADER PROFILE QA: Miyar approved hair identity mismatch")
		quit(1)
	if adam.get("hair_color") != "black" or adam.get("hair_style") != "medium":
		push_error("LEADER PROFILE QA: Adam approved hair identity mismatch")
		quit(1)
	if not miyar.get("signature_details", []).has("long_translucent_light_cape"):
		push_error("LEADER PROFILE QA: Miyar translucent cape requirement missing")
		quit(1)
	if not adam.get("signature_details", []).has("blue_glowing_emblems"):
		push_error("LEADER PROFILE QA: Adam blue emblem requirement missing")
		quit(1)

	print("SYSTEM_WARDROBE_AND_LEADER_PROFILE_QA PASS outfits=", catalog.size(), " worlds=4 leaders=2 categories=", categories.keys())
	quit(0)

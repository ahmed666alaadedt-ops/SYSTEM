extends CanvasLayer
class_name SYSTEMPlayerCharacterCreator

## Lightweight mobile-friendly creator for the canonical SYSTEM WORLD player.
## The selected profile is applied through main.gd's shared GLB character loader.

var runtime: Node
var profile: Dictionary = {}
var selectors: Dictionary = {}
var creator_panel: PanelContainer
var status_label: Label
var reference_dialog: FileDialog
var reference_status_label: Label
var visual_status_label: Label


func setup(runtime_node: Node) -> void:
	runtime = runtime_node
	var current_profile: Variant = runtime.get("player_appearance_profile")
	if current_profile is Dictionary:
		profile = current_profile.duplicate(true)
	_build_interface()


func _build_interface() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var open_button := Button.new()
	open_button.text = "تعديل الشخصية"
	open_button.position = Vector2(16, 16)
	open_button.custom_minimum_size = Vector2(170, 46)
	root.add_child(open_button)
	open_button.pressed.connect(_toggle_panel)

	creator_panel = PanelContainer.new()
	creator_panel.position = Vector2(16, 72)
	creator_panel.size = Vector2(350, 560)
	creator_panel.custom_minimum_size = Vector2(320, 460)
	creator_panel.visible = false
	root.add_child(creator_panel)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	creator_panel.add_child(scroll)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	scroll.add_child(column)

	var heading := Label.new()
	heading.text = "هوية شخصيتك"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)

	_add_reference_photo_picker(column)
	_add_selector(column, "الجنس", "gender",
		["male", "female"], ["ذكر", "أنثى"])
	var gender_option: OptionButton = selectors["gender"]
	gender_option.item_selected.connect(_on_gender_selected)

	_add_selector(column, "الفئة العمرية", "age_group",
		["adult", "elder"], ["بالغ", "كبير السن"])
	_add_body_type_selector(column)
	_add_selector(column, "قصة الشعر", "hair_style",
		["short", "medium", "long", "curly", "braided", "ponytail", "bun", "bob", "pixie", "spiky"],
		["قصير", "متوسط", "طويل", "مجعد", "ضفائر", "ذيل حصان", "كعكة", "بوب", "قصير جداً", "شائك"])
	_add_selector(column, "لون الشعر", "hair_color",
		["black", "brown", "blonde", "white", "silver", "red", "blue", "purple", "green"],
		["أسود", "بني", "أشقر", "أبيض", "فضي", "أحمر", "أزرق", "بنفسجي", "أخضر"])
	_add_selector(column, "الزي", "outfit_id",
		["civilian", "modern", "historical", "mythic", "hunter_staff", "royal", "adam_commander"],
		["مدني", "عصري", "تاريخي", "أسطوري", "صياد", "ملكي", "قائد برج القوة"])
	_add_selector(column, "اللحية والشارب", "beard_style",
		["none", "stubble", "short", "full", "goatee", "mustache"],
		["بدون", "لحية خفيفة", "لحية قصيرة", "لحية كاملة", "سكسوكة", "شارب فقط"])
	_add_selector(column, "لون البشرة", "skin_tone",
		["fair", "olive", "tan", "dark"],
		["فاتح", "قمحي", "برونزي", "داكن"])
	_add_selector(column, "لون العينين", "eye_color",
		["brown", "green", "gray", "hazel", "blue"],
		["بني", "أخضر", "رمادي", "عسلي", "أزرق"])
	_add_selector(column, "شكل الوجه", "face_shape",
		["balanced", "sharp", "soft", "wide", "long", "round", "heart"],
		["متوازن", "حاد", "ناعم", "عريض", "طويل", "مستدير", "قلبي"])
	_add_selector(column, "الطول", "height_type",
		["short", "average", "tall"],
		["قصير", "متوسط", "طويل"])
	_refresh_gender_dependent_options()

	status_label = Label.new()
	status_label.text = "اختر المظهر ثم احفظ التغييرات"
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(status_label)

	visual_status_label = Label.new()
	visual_status_label.text = "حالة تفاصيل المجسم ستظهر بعد تطبيق الشخصية."
	visual_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(visual_status_label)

	var apply_button := Button.new()
	apply_button.text = "حفظ وتطبيق المظهر"
	apply_button.custom_minimum_size = Vector2(0, 44)
	column.add_child(apply_button)
	apply_button.pressed.connect(_apply_profile)


func _add_reference_photo_picker(parent: VBoxContainer) -> void:
	var field := VBoxContainer.new()
	parent.add_child(field)
	var label := Label.new()
	label.text = "صورة مرجعية لملامح الشخصية (اختياري)"
	field.add_child(label)
	var choose_button := Button.new()
	choose_button.text = "اختيار صورة من الجهاز"
	choose_button.custom_minimum_size = Vector2(0, 42)
	field.add_child(choose_button)
	choose_button.pressed.connect(_open_reference_photo_picker)
	reference_status_label = Label.new()
	reference_status_label.text = "يمكن اختيار صورة لك أو صورة مرجعية لشخصية تحبها."
	reference_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	field.add_child(reference_status_label)

	reference_dialog = FileDialog.new()
	reference_dialog.title = "اختيار صورة مرجعية"
	reference_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	reference_dialog.access = FileDialog.ACCESS_FILESYSTEM
	reference_dialog.filters = PackedStringArray([
		"*.png ; PNG",
		"*.jpg, *.jpeg ; JPEG",
		"*.webp ; WebP"
	])
	reference_dialog.file_selected.connect(_on_reference_photo_selected)
	add_child(reference_dialog)


func _open_reference_photo_picker() -> void:
	if is_instance_valid(reference_dialog):
		reference_dialog.popup_centered_ratio(0.86)


func _on_reference_photo_selected(source_path: String) -> void:
	var source_image := Image.load_from_file(source_path)
	if source_image == null or source_image.is_empty():
		if is_instance_valid(reference_status_label):
			reference_status_label.text = "تعذر قراءة الصورة؛ اختَر PNG أو JPG أو WebP صالحة."
		return
	if source_image.get_width() < 128 or source_image.get_height() < 128:
		if is_instance_valid(reference_status_label):
			reference_status_label.text = "الصورة صغيرة جداً؛ اختَر صورة أوضح."
		return
	var extension := source_path.get_extension().to_lower()
	if extension not in ["png", "jpg", "jpeg", "webp"]:
		if is_instance_valid(reference_status_label):
			reference_status_label.text = "صيغة الصورة غير مدعومة."
		return
	var directory := "user://character_reference"
	var absolute_directory := ProjectSettings.globalize_path(directory)
	if DirAccess.make_dir_recursive_absolute(absolute_directory) != OK and not DirAccess.dir_exists_absolute(absolute_directory):
		if is_instance_valid(reference_status_label):
			reference_status_label.text = "تعذر إنشاء مجلد الصورة على الجهاز."
		return
	var destination := directory + "/player_reference." + extension
	var bytes := FileAccess.get_file_as_bytes(source_path)
	if bytes.is_empty():
		if is_instance_valid(reference_status_label):
			reference_status_label.text = "تعذر قراءة بيانات الصورة."
		return
	var output := FileAccess.open(destination, FileAccess.WRITE)
	if output == null:
		if is_instance_valid(reference_status_label):
			reference_status_label.text = "تعذر حفظ الصورة داخل ملفات اللعبة."
		return
	output.store_buffer(bytes)
	output.close()
	profile["reference_image_path"] = destination
	profile["reference_image_status"] = "reference_saved_local_reconstruction_pending"
	if is_instance_valid(reference_status_label):
		reference_status_label.text = "حُفظت الصورة محلياً كمرجع. تحويلها إلى ملامح ثلاثية الأبعاد ما زال يحتاج نظام إعادة بناء وربطاً بالمجسم؛ لم نعتبره مكتملاً بعد."


func _add_selector(parent: VBoxContainer, title: String, profile_key: String,
		values: Array, labels: Array) -> void:
	var field := VBoxContainer.new()
	parent.add_child(field)

	var label := Label.new()
	label.text = title
	field.add_child(label)

	var option := OptionButton.new()
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for index in range(values.size()):
		option.add_item(str(labels[index]))
		option.set_item_metadata(index, values[index])
	field.add_child(option)

	var current_value := str(profile.get(profile_key, values[0]))
	for index in range(option.item_count):
		if str(option.get_item_metadata(index)) == current_value:
			option.select(index)
			break
	if option.selected < 0:
		option.select(0)
	selectors[profile_key] = option
	if profile_key != "gender":
		option.item_selected.connect(_on_appearance_option_changed)


func _add_body_type_selector(parent: VBoxContainer) -> void:
	var field := VBoxContainer.new()
	parent.add_child(field)

	var label := Label.new()
	label.text = "نوع الجسم"
	field.add_child(label)

	var option := OptionButton.new()
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_child(option)
	selectors["body_type"] = option
	option.item_selected.connect(_on_appearance_option_changed)
	_refresh_body_type_selector()


func _refresh_body_type_selector() -> void:
	var option := selectors.get("body_type") as OptionButton
	if not is_instance_valid(option):
		return
	var gender_option := selectors.get("gender") as OptionButton
	var gender := "male"
	if is_instance_valid(gender_option) and gender_option.selected >= 0:
		gender = str(gender_option.get_item_metadata(gender_option.selected))
	var values: Array
	var labels: Array
	if gender == "female":
		values = ["athletic", "average", "curvy"]
		labels = ["رياضي", "متوسط", "ممتلئ"]
	else:
		values = ["slim", "muscular", "large"]
		labels = ["نحيف", "عضلي", "ضخم"]
	var current_value := str(profile.get("body_type", values[0]))
	option.clear()
	var selected_index := 0
	for index in range(values.size()):
		option.add_item(str(labels[index]))
		option.set_item_metadata(index, values[index])
		if str(values[index]) == current_value:
			selected_index = index
	option.select(selected_index)


func _on_gender_selected(_index: int) -> void:
	_refresh_body_type_selector()
	_refresh_gender_dependent_options()
	_apply_profile(false)


func _refresh_gender_dependent_options() -> void:
	var gender_option := selectors.get("gender") as OptionButton
	var beard_option := selectors.get("beard_style") as OptionButton
	if not is_instance_valid(gender_option) or not is_instance_valid(beard_option):
		return
	var gender := str(gender_option.get_item_metadata(gender_option.selected)) if gender_option.selected >= 0 else "male"
	var is_female := gender == "female"
	for index in range(beard_option.item_count):
		var value := str(beard_option.get_item_metadata(index))
		beard_option.set_item_disabled(index, is_female and value != "none")
	if is_female:
		beard_option.select(0)
		profile["beard_style"] = "none"


func _on_appearance_option_changed(_index: int) -> void:
	# Apply the selection to the live avatar immediately; structural changes
	# rebuild the rig, while detail changes update the existing GLB in place.
	_apply_profile(false)


func _toggle_panel() -> void:
	if is_instance_valid(creator_panel):
		creator_panel.visible = not creator_panel.visible


func _apply_profile(persist: bool = true) -> void:
	if not is_instance_valid(runtime):
		return
	for profile_key in selectors.keys():
		var option := selectors[profile_key] as OptionButton
		if is_instance_valid(option) and option.selected >= 0:
			profile[profile_key] = option.get_item_metadata(option.selected)

	var selected_age_group := str(profile.get("age_group", "adult"))
	match selected_age_group:
		"child":
			# Child profiles remain NPC-only. The player creator exposes adults
			# and elders, matching the player safety contract.
			profile["age_group"] = "adult"
			profile["age"] = 32
		"elder":
			profile["age_group"] = "elder"
			profile["age"] = clampi(int(profile.get("age", 68)), 60, 100)
		_:
			profile["age_group"] = "adult"
			profile["age"] = clampi(int(profile.get("age", 32)), 18, 59)
	profile["job"] = "hunter"
	if str(profile.get("gender", "male")) == "female":
		profile["beard_style"] = "none"
	profile["is_player_character"] = true
	if persist:
		runtime.call("apply_player_appearance", profile, true)
	elif runtime.has_method("preview_player_appearance"):
		runtime.call("preview_player_appearance", profile)
	else:
		runtime.call("apply_player_appearance", profile, false)
	status_label.text = "تم تحديث معاينة الشخصية مباشرة؛ لم تُحفظ نهائياً بعد." if not persist else "تم تطبيق المظهر وحفظه محلياً؛ تفاصيل الأصول تُعرض أدناه."
	_refresh_visual_status()


func _refresh_visual_status() -> void:
	if not is_instance_valid(visual_status_label) or not is_instance_valid(runtime):
		return
	var model := runtime.get("player_mesh") as Node
	if not is_instance_valid(model) or not model.has_method("get_character_status"):
		visual_status_label.text = "حالة المجسم غير متاحة حالياً."
		return
	var status: Dictionary = model.call("get_character_status")
	var rig_text := "163 عظمة مؤكدة" if str(status.get("rig_status", "")) == "verified_163_bone" else "هيكل 163 عظمة لم يُؤكد بعد"
	var hair_status := str(status.get("hair_asset_status", ""))
	var hair_style_status := str(status.get("hair_style_application_status", ""))
	var beard_status := str(status.get("facial_hair_asset_status", ""))
	var outfit_status := str(status.get("outfit_asset_status", ""))
	var hair_text := "عُثر على Mesh باسم شعر؛ الجودة والربط غير معتمدين" if hair_status.contains("not_quality_verified") else "مجسمات الشعر الواقعية غير متوفرة بعد"
	var hair_style_text := "مجسم التسريحة المختارة موجود؛ يحتاج تحققاً فنياً" if hair_style_status == "authored_style_mesh_found_not_quality_verified" else "اختيار التسريحة محفوظ؛ هندسة التسريحة المحددة غير متوفرة بعد"
	var beard_text := "عُثر على Mesh باسم لحية؛ الجودة والربط غير معتمدين" if beard_status.contains("not_quality_verified") else "مجسمات اللحية والشارب غير متوفرة بعد"
	var outfit_text := "عُثر على Mesh باسم ملابس؛ الجودة والربط غير معتمدين" if outfit_status.contains("not_quality_verified") else "مجسمات الملابس والأزياء غير متوفرة بعد"
	var eye_application := str(status.get("eye_color_application_status", ""))
	var eyes_text := "عُثر على Mesh للقزحية فقط؛ الجودة والربط غير معتمدين" if eye_application == "tinted_named_iris_meshes" else "لون العين محفوظ؛ مجسم القزحية المنفصل غير متوفر بعد"
	var body_text := "قواعد جسم منفصلة مكتملة" if str(status.get("body_variant_status", "")) == "sculpted_163_bone_variant" else "تنويع النسب فقط حالياً؛ القواعد التشريحية الست المنفصلة لم تُعتمد بعد"
	var age_text := "قاعدة عمر مستقلة معتمدة" if str(status.get("age_variant_asset_status", "")) == "artist_verified_163_bone_age_mesh" else "تشكيل العمر الحالي يحتاج مراجعة فنية؛ لا يُعد بديلاً عن قاعدة طفل/كبير سن معتمدة"
	var reference_text := "الصورة محفوظة كمرجع محلي؛ إعادة بناء ملامح الوجه منها غير منفذة" if str(profile.get("reference_image_status", "")) == "reference_saved_local_reconstruction_pending" else "لا توجد صورة مرجعية محفوظة"
	var face_application := str(status.get("face_shape_application_status", ""))
	var face_text := "تم تطبيق وضع عظام الرأس والفك؛ ليس نحتاً أو مورفاً للوجه" if face_application == "bone_pose_applied_not_sculpted_mesh" else "تطبيق شكل الوجه معلّق حتى تتوفر عظام الرأس والفك"
	visual_status_label.text = "حالة الأصول الفعلية:\nالهيكل: %s\nالجسم: %s\nالعمر: %s\nالوجه: %s\nمرجع الوجه: %s\nالشعر: %s\nالتسريحة: %s\nاللحية: %s\nالعيون: %s (%d قزحية فعلية)\nالملابس: %s\nملاحظة: تغيير اللون أو اختيار النمط لا يعني أن مجسم الأصل النهائي اكتمل." % [rig_text, body_text, age_text, face_text, reference_text, hair_text, hair_style_text, beard_text, eyes_text, int(status.get("eye_iris_mesh_count", 0)), outfit_text]

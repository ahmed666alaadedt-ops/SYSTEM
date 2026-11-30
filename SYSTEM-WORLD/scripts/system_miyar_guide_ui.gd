extends CanvasLayer
class_name SYSTEMMiyarGuideUI

## Informational in-world guide for Mayar, leader of the Hunter Association.
## This panel does not grant rewards, change worlds, or act as an AI gameplay agent.

signal guide_opened(section_id: String)

const GOLD := Color(0.92, 0.72, 0.34, 1.0)
const CYAN := Color(0.28, 0.82, 0.88, 1.0)
const PANEL_BG := Color(0.025, 0.045, 0.075, 0.96)
const MUTED := Color(0.72, 0.79, 0.86, 1.0)

var root_ui: Control
var guide_panel: PanelContainer
var body_text: RichTextLabel
var section_title: Label
var rewards_list: VBoxContainer
var guild_menu: Node
var active_section := "welcome"
var welcome_button: Button
var exam_button: Button
var rewards_button: Button
var _section_buttons: Dictionary = {}
var miyar_preview_model: Node3D
var _preview_time := 0.0

const MiyarCharacterScript = preload("res://scripts/npc_character_model.gd")

func _ready() -> void:
    layer = 28
    guild_menu = get_parent().get_node_or_null("HunterGuildMenu")
    _build_interface()
    _apply_responsive_panel_layout()
    get_viewport().size_changed.connect(_apply_responsive_panel_layout)
    _show_section("welcome")

func _build_interface() -> void:
    root_ui = Control.new()
    root_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root_ui.mouse_filter = Control.MOUSE_FILTER_PASS
    add_child(root_ui)

    var open_button := Button.new()
    open_button.name = "MiyarOpenButton"
    open_button.text = "✦ ميار"
    open_button.tooltip_text = "افتح دليل ميار — قائدة جمعية الصيادين"
    open_button.anchor_left = 1.0
    open_button.anchor_right = 1.0
    open_button.anchor_top = 0.0
    open_button.anchor_bottom = 0.0
    open_button.offset_left = -174.0
    open_button.offset_right = -22.0
    open_button.offset_top = 22.0
    open_button.offset_bottom = 76.0
    open_button.add_theme_font_size_override("font_size", 20)
    open_button.add_theme_color_override("font_color", GOLD)
    root_ui.add_child(open_button)
    open_button.pressed.connect(toggle_panel)

    guide_panel = PanelContainer.new()
    guide_panel.name = "MiyarGuidePanel"
    guide_panel.anchor_left = 0.48
    guide_panel.anchor_right = 0.98
    guide_panel.anchor_top = 0.12
    guide_panel.anchor_bottom = 0.90
    guide_panel.offset_left = 0.0
    guide_panel.offset_right = 0.0
    guide_panel.offset_top = 0.0
    guide_panel.offset_bottom = 0.0
    guide_panel.custom_minimum_size = Vector2(0, 380)
    guide_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = PANEL_BG
    panel_style.border_color = Color(GOLD, 0.85)
    panel_style.set_border_width_all(2)
    panel_style.set_corner_radius_all(16)
    panel_style.content_margin_left = 18
    panel_style.content_margin_right = 18
    panel_style.content_margin_top = 16
    panel_style.content_margin_bottom = 16
    guide_panel.add_theme_stylebox_override("panel", panel_style)
    root_ui.add_child(guide_panel)

    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 10)
    guide_panel.add_child(layout)

    var header := HBoxContainer.new()
    layout.add_child(header)

    var emblem := Label.new()
    emblem.text = "✦"
    emblem.add_theme_font_size_override("font_size", 30)
    emblem.add_theme_color_override("font_color", GOLD)
    header.add_child(emblem)

    var heading_box := VBoxContainer.new()
    heading_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(heading_box)

    var heading := Label.new()
    heading.text = "ميار"
    heading.add_theme_font_size_override("font_size", 24)
    heading.add_theme_color_override("font_color", GOLD)
    heading_box.add_child(heading)

    var subtitle := Label.new()
    subtitle.text = "قائدة جمعية الصيادين العالمية"
    subtitle.add_theme_color_override("font_color", CYAN)
    subtitle.add_theme_font_size_override("font_size", 14)
    heading_box.add_child(subtitle)

    _build_miyar_3d_preview(header)

    var close_button := Button.new()
    close_button.name = "MiyarHeaderCloseButton"
    close_button.text = "✕"
    close_button.custom_minimum_size = Vector2(42, 42)
    header.add_child(close_button)
    close_button.pressed.connect(close_guide)

    var separator := HSeparator.new()
    layout.add_child(separator)

    var tabs := GridContainer.new()
    tabs.columns = 3
    tabs.add_theme_constant_override("h_separation", 6)
    tabs.add_theme_constant_override("v_separation", 6)
    layout.add_child(tabs)

    welcome_button = _add_tab(tabs, "التعريف", "welcome")
    exam_button = _add_tab(tabs, "الاختبارات", "exam")
    rewards_button = _add_tab(tabs, "المكافآت", "rewards")

    section_title = Label.new()
    section_title.add_theme_font_size_override("font_size", 19)
    section_title.add_theme_color_override("font_color", GOLD)
    layout.add_child(section_title)

    body_text = RichTextLabel.new()
    body_text.bbcode_enabled = true
    body_text.fit_content = false
    body_text.scroll_active = true
    body_text.custom_minimum_size = Vector2(0, 180)
    body_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
    body_text.add_theme_color_override("default_color", Color(0.92, 0.94, 0.97, 1.0))
    body_text.add_theme_font_size_override("normal_font_size", 16)
    layout.add_child(body_text)

    rewards_list = VBoxContainer.new()
    rewards_list.add_theme_constant_override("separation", 8)
    layout.add_child(rewards_list)

    var footer := HBoxContainer.new()
    layout.add_child(footer)

    var guild_button := Button.new()
    guild_button.text = "فتح لوحة النقابة"
    guild_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    footer.add_child(guild_button)
    guild_button.pressed.connect(_open_existing_guild_menu)

    var close_footer := Button.new()
    close_footer.name = "MiyarFooterCloseButton"
    close_footer.text = "إغلاق"
    footer.add_child(close_footer)
    close_footer.pressed.connect(close_guide)

    guide_panel.hide()


func _apply_responsive_panel_layout(viewport_width: float = -1.0, viewport_height: float = -1.0) -> void:
    if not is_instance_valid(guide_panel):
        return
    var viewport_size := get_viewport().get_visible_rect().size
    var width := viewport_width if viewport_width > 0.0 else viewport_size.x
    var height := viewport_height if viewport_height > 0.0 else viewport_size.y
    var compact_height := height < 520.0
    guide_panel.custom_minimum_size = Vector2.ZERO
    if width < 760.0:
        guide_panel.anchor_left = 0.03
        guide_panel.anchor_right = 0.97
        guide_panel.anchor_top = 0.02 if compact_height else 0.08
        guide_panel.anchor_bottom = 0.98 if compact_height else 0.94
    else:
        guide_panel.anchor_left = 0.48
        guide_panel.anchor_right = 0.98
        guide_panel.anchor_top = 0.04 if compact_height else 0.12
        guide_panel.anchor_bottom = 0.96 if compact_height else 0.90
    body_text.custom_minimum_size.y = 48.0 if compact_height else 180.0
    var layout := guide_panel.get_child(0) as VBoxContainer
    if layout != null:
        layout.add_theme_constant_override("separation", 4 if compact_height else 10)
    for tab_value in _section_buttons.values():
        var tab := tab_value as Button
        if is_instance_valid(tab):
            tab.custom_minimum_size.y = 32.0 if compact_height else 42.0
    var close_button := find_child("MiyarHeaderCloseButton", true, false) as Button
    if close_button != null:
        close_button.custom_minimum_size = Vector2(34.0, 34.0) if compact_height else Vector2(42.0, 42.0)
    var preview := find_child("Miyar3DPreview", true, false) as Control
    if preview != null:
        preview.custom_minimum_size = Vector2(72.0, 54.0) if compact_height else Vector2(112.0, 138.0)
    var panel_style := guide_panel.get_theme_stylebox("panel") as StyleBoxFlat
    if panel_style != null:
        var margin := 8.0 if compact_height else 18.0
        panel_style.content_margin_left = margin
        panel_style.content_margin_right = margin
        panel_style.content_margin_top = 8.0 if compact_height else 16.0
        panel_style.content_margin_bottom = 8.0 if compact_height else 16.0

func _build_miyar_3d_preview(parent: HBoxContainer) -> void:
    var preview_container := SubViewportContainer.new()
    preview_container.name = "Miyar3DPreview"
    preview_container.custom_minimum_size = Vector2(112, 138)
    preview_container.size_flags_horizontal = Control.SIZE_SHRINK_END
    preview_container.stretch = true
    parent.add_child(preview_container)

    var viewport := SubViewport.new()
    viewport.name = "MiyarCharacterViewport"
    viewport.size = Vector2i(256, 320)
    viewport.transparent_bg = true
    viewport.own_world_3d = true
    viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
    preview_container.add_child(viewport)

    var stage := Node3D.new()
    stage.name = "MiyarPreviewStage"
    viewport.add_child(stage)

    var camera := Camera3D.new()
    camera.name = "MiyarPreviewCamera"
    camera.position = Vector3(0.0, 1.22, 3.15)
    camera.fov = 34.0
    stage.add_child(camera)
    camera.look_at_from_position(camera.position, Vector3(0.0, 1.08, 0.0), Vector3.UP)
    camera.current = true

    var key_light := DirectionalLight3D.new()
    key_light.rotation_degrees = Vector3(-24.0, -28.0, 0.0)
    key_light.light_energy = 1.35
    key_light.shadow_enabled = false
    stage.add_child(key_light)

    var fill_light := OmniLight3D.new()
    fill_light.position = Vector3(-1.1, 1.7, 1.8)
    fill_light.light_color = CYAN
    fill_light.light_energy = 0.45
    fill_light.omni_range = 4.0
    stage.add_child(fill_light)

    miyar_preview_model = MiyarCharacterScript.new() as Node3D
    if miyar_preview_model == null:
        push_warning("SYSTEM Miyar: character model script could not be instantiated.")
        return
    miyar_preview_model.name = "Miyar3DCharacter"
    stage.add_child(miyar_preview_model)
    miyar_preview_model.call("configure", {
        "name": "ميار",
        "gender": "female",
        "age": 32,
        "age_group": "adult",
        "body_type": "average",
        "height_type": "average",
        "skin_tone": "olive",
        "hair_style": "long",
        "hair_color": "brown",
        "eye_color": "hazel",
        "face_shape": "soft",
        "job": "hunter_guild_leader",
        "world_id": "modern",
        "is_player_character": false,
        "enable_idle_blink": true,
        "require_dedicated_model": true,
        "model_path": "res://assets/characters/assistants/desktop/SYSTEM_Miyar_Cinematic.glb",
        "model_path_mobile": "res://assets/characters/assistants/mobile/SYSTEM_Miyar_Mobile.glb"
    }, 4)
    miyar_preview_model.rotation.y = PI
    miyar_preview_model.scale = Vector3.ONE * 0.88
    if miyar_preview_model.has_method("set_activity"):
        miyar_preview_model.call("set_activity", "idle")
    if miyar_preview_model.has_method("set_facial_expression"):
        miyar_preview_model.call("set_facial_expression", "happy")


func _process(delta: float) -> void:
    if not is_instance_valid(miyar_preview_model):
        return
    _preview_time += delta
    miyar_preview_model.rotation.y = PI + sin(_preview_time * 0.32) * 0.055


func _add_tab(parent: GridContainer, title: String, section_id: String) -> Button:
    var button := Button.new()
    button.name = "MiyarTab_" + section_id
    button.text = title
    button.custom_minimum_size = Vector2(88, 42)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.toggle_mode = true
    button.add_theme_color_override("font_color", MUTED)
    button.add_theme_color_override("font_pressed_color", GOLD)
    button.pressed.connect(_show_section.bind(section_id))
    parent.add_child(button)
    _section_buttons[section_id] = button
    return button

func toggle_panel() -> void:
    if not is_instance_valid(guide_panel):
        return
    guide_panel.visible = not guide_panel.visible
    if guide_panel.visible:
        var adam_ui := get_parent().get_node_or_null("AdamPowerTowerUI")
        if is_instance_valid(adam_ui) and adam_ui.has_method("close_guide"):
            adam_ui.call("close_guide")
        _show_section(active_section)

func open_guide(section_id: String = "welcome") -> void:
    if not is_instance_valid(guide_panel):
        return
    var adam_ui := get_parent().get_node_or_null("AdamPowerTowerUI")
    if is_instance_valid(adam_ui) and adam_ui.has_method("close_guide"):
        adam_ui.call("close_guide")
    guide_panel.show()
    _show_section(section_id)


func close_guide() -> void:
    if is_instance_valid(guide_panel):
        guide_panel.hide()

func _show_section(section_id: String) -> void:
    active_section = section_id
    if is_instance_valid(miyar_preview_model) and miyar_preview_model.has_method("set_facial_expression"):
        miyar_preview_model.call("set_facial_expression", "happy" if section_id != "exam" else "neutral")
    if not is_instance_valid(body_text) or not is_instance_valid(section_title):
        return
    for key in _section_buttons:
        var tab: Button = _section_buttons[key]
        tab.set_pressed_no_signal(key == section_id)
        tab.add_theme_color_override("font_color", GOLD if key == section_id else MUTED)
    rewards_list.visible = section_id == "rewards"
    body_text.visible = section_id != "rewards"
    match section_id:
        "exam":
            section_title.text = "اختبار الصيادين"
            body_text.text = "[b]مرحباً بك في طريق الصيادين.[/b]\n\nالتسجيل الرسمي يتم في جمعية الصيادين، وبعد قبول الدعوة يقودك المرشد إلى مدخل النفق السري. ستحصل على رقم متسابق ثابت قبل بدء المنافسة.\n\nأنا هنا لشرح التعليمات وحالة الاختبار؛ بدء الاختبار والتسجيل يتمان من نظام النقابة."
        "rewards":
            section_title.text = "مكافآت ومهام النقابة"
            body_text.text = ""
            _refresh_reward_cards()
        _:
            section_title.text = "أهلاً بك في جمعية الصيادين"
            body_text.text = "[b]أنا ميار، قائدة جمعية الصيادين العالمية.[/b]\n\nأعرّفك على رتب الصيادين والاختبارات والمهام والمكافآت، وأشرح لك أنظمة الجمعية. يمكنك الرجوع إليّ في أي وقت لمعرفة التعليمات.\n\n[color=#45d6e8]مهمتي الإرشاد وعرض معلومات النقابة، وليست التحكم باللاعب أو الانتقال بين العوالم.[/color]"
    guide_opened.emit(section_id)

func _refresh_reward_cards() -> void:
    for child in rewards_list.get_children():
        child.queue_free()
    if not is_instance_valid(guild_menu):
        var unavailable := Label.new()
        unavailable.text = "لوحة مهام النقابة غير متاحة حالياً."
        unavailable.add_theme_color_override("font_color", MUTED)
        rewards_list.add_child(unavailable)
        return
    var mission_data: Variant = guild_menu.get("missions")
    if not mission_data is Array or mission_data.is_empty():
        var empty_label := Label.new()
        empty_label.text = "لا توجد مهام مسجلة للعرض حالياً."
        rewards_list.add_child(empty_label)
        return
    for entry in mission_data:
        if not entry is Dictionary:
            continue
        var card := PanelContainer.new()
        var style := StyleBoxFlat.new()
        style.bg_color = Color(0.08, 0.12, 0.18, 0.98)
        style.border_color = Color(CYAN, 0.45)
        style.set_border_width_all(1)
        style.set_corner_radius_all(8)
        style.content_margin_left = 10
        style.content_margin_right = 10
        style.content_margin_top = 8
        style.content_margin_bottom = 8
        card.add_theme_stylebox_override("panel", style)
        rewards_list.add_child(card)
        var label := Label.new()
        label.text = "%s\nالرتبة: %s  |  المكافأة: %s XP" % [
            str(entry.get("title", "مهمة")),
            str(entry.get("rank", "-")),
            str(entry.get("reward", 0))
        ]
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        label.add_theme_color_override("font_color", Color(0.94, 0.95, 0.98, 1.0))
        card.add_child(label)

func _open_existing_guild_menu() -> void:
    if not is_instance_valid(guild_menu):
        return
    var panel: Variant = guild_menu.get("guild_panel")
    if panel is Control:
        panel.show()
    guide_panel.hide()

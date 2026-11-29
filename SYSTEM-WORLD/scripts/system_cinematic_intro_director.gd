extends Node3D
class_name SYSTEMCinematicIntroDirector

## Standalone real-time 3D camera pass for the SYSTEM intro.
## Captures the existing four world managers; it does not replace game scenes.
## Final quality and visual suitability must be reviewed from an exported video.

const WorldManagerScript = preload("res://scripts/world_manager.gd")
const FADE_SECONDS := 0.55

var world_manager: WorldManager
var cinematic_camera: Camera3D
var fade_rect: ColorRect
var title_label: Label
var _is_running := false


func _ready() -> void:
	_create_world_manager()
	_create_camera()
	_create_overlay()
	call_deferred("_run_intro")


func _create_world_manager() -> void:
	world_manager = WorldManagerScript.new()
	world_manager.name = "CinematicWorldManager"
	add_child(world_manager)


func _create_camera() -> void:
	cinematic_camera = Camera3D.new()
	cinematic_camera.name = "SYSTEMCinematicCaptureCamera"
	cinematic_camera.current = true
	cinematic_camera.fov = 52.0
	cinematic_camera.near = 0.1
	cinematic_camera.far = 12000.0
	add_child(cinematic_camera)


func _create_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.name = "CinematicTitles"
	layer.layer = 100
	add_child(layer)

	fade_rect = ColorRect.new()
	fade_rect.name = "CinematicFade"
	fade_rect.color = Color.BLACK
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(fade_rect)

	title_label = Label.new()
	title_label.name = "CinematicTitle"
	title_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 72)
	title_label.add_theme_color_override("font_color", Color(0.96, 0.82, 0.52))
	title_label.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.04, 0.9))
	title_label.add_theme_constant_override("shadow_offset_x", 2)
	title_label.add_theme_constant_override("shadow_offset_y", 3)
	layer.add_child(title_label)


func _run_intro() -> void:
	if _is_running:
		return
	_is_running = true
	await get_tree().process_frame
	await get_tree().process_frame

	await _show_title("SYSTEM", 3.8)
	await _run_world_shot(
		WorldManager.WorldID.REALISTIC,
		"العالم الحديث",
		Vector3(0.0, 235.0, 470.0),
		Vector3(0.0, 105.0, 225.0),
		Vector3(0.0, 18.0, 0.0),
		10.8
	)
	await _run_world_shot(
		WorldManager.WorldID.MYTHOLOGY,
		"العالم التاريخي",
		Vector3(-230.0, 105.0, 255.0),
		Vector3(-105.0, 58.0, 125.0),
		Vector3(-65.0, 12.0, 78.0),
		10.8
	)
	await _run_world_shot(
		WorldManager.WorldID.FANTASY,
		"العالم الخيالي",
		Vector3(245.0, 125.0, 220.0),
		Vector3(115.0, 72.0, 82.0),
		Vector3(65.0, 28.0, -45.0),
		10.8
	)
	await _run_world_shot(
		WorldManager.WorldID.GREED_ISLAND,
		"جزيرة الطمع",
		Vector3(20.0, 145.0, 155.0),
		Vector3(0.0, 72.0, 35.0),
		Vector3(0.0, 12.0, -45.0),
		9.2
	)
	await _show_title("SYSTEM", 4.0)
	await _fade_to_black()
	print("SYSTEM CINEMATIC: four-world camera pass finished; inspect the captured video before approval.")
	await get_tree().create_timer(0.5).timeout
	get_tree().quit()
	_is_running = false


func _run_world_shot(
	world_id: int,
	world_title: String,
	camera_start: Vector3,
	camera_end: Vector3,
	look_target: Vector3,
	duration: float
) -> void:
	await _fade_to_black()
	world_manager.switch_world(world_id)
	await get_tree().process_frame
	await get_tree().process_frame
	title_label.text = world_title
	cinematic_camera.global_position = camera_start
	cinematic_camera.look_at(look_target, Vector3.UP)
	await _fade_from_black()
	await _animate_camera(camera_start, camera_end, look_target, duration)
	await _fade_to_black()


func _animate_camera(
	camera_start: Vector3,
	camera_end: Vector3,
	look_target: Vector3,
	duration: float
) -> void:
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(
		_apply_camera_progress.bind(camera_start, camera_end, look_target),
		0.0,
		1.0,
		duration
	)
	await tween.finished


func _apply_camera_progress(
	progress: float,
	camera_start: Vector3,
	camera_end: Vector3,
	look_target: Vector3
) -> void:
	cinematic_camera.global_position = camera_start.lerp(camera_end, progress)
	cinematic_camera.look_at(look_target, Vector3.UP)


func _show_title(value: String, duration: float) -> void:
	title_label.text = value
	await _fade_from_black()
	await get_tree().create_timer(duration).timeout
	await _fade_to_black()


func _fade_from_black() -> void:
	var tween := create_tween()
	tween.tween_property(fade_rect, "color:a", 0.0, FADE_SECONDS)
	await tween.finished


func _fade_to_black() -> void:
	var tween := create_tween()
	tween.tween_property(fade_rect, "color:a", 1.0, FADE_SECONDS)
	await tween.finished

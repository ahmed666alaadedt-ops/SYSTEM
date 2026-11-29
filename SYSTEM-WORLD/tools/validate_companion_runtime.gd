extends SceneTree

## Runtime check for the interface-only Miyar and Adam leadership panels.

func _initialize() -> void:
	call_deferred("_run_validation")


func _run_validation() -> void:
	var packed := load("res://MainScene.tscn") as PackedScene
	if packed == null:
		_fail("MainScene.tscn could not be loaded")
		return
	var scene := packed.instantiate()
	if scene == null:
		_fail("MainScene.tscn could not be instantiated")
		return
	root.add_child(scene)
	await process_frame
	await process_frame

	var manager := scene.get_node_or_null("SYSTEMCompanionManager")
	if manager == null:
		_fail("SYSTEMCompanionManager assistant interface was not mounted by main.gd")
		return
	if manager.get("miyar") != null or manager.get("adam") != null:
		_fail("Miyar or Adam was instantiated as a world companion")
		return
	if manager.get_node_or_null("SYSTEM_Miyar") != null or manager.get_node_or_null("SYSTEM_Adam") != null:
		_fail("A Miyar/Adam follower model was mounted under the assistant manager")
		return

	var layer := manager.get_node_or_null("SYSTEMCompanionInterface") as CanvasLayer
	if layer == null:
		_fail("The assistant interface layer is missing")
		return
	var miyar_button := layer.find_child("MiyarAssistantButton", true, false) as Button
	var adam_button := layer.find_child("AdamAssistantButton", true, false) as Button
	var dialogue := layer.find_child("AssistantDialogue", true, false) as Label
	var role := layer.find_child("AssistantRole", true, false) as Label
	var minimize := layer.find_child("AssistantMinimizeButton", true, false) as Button
	if miyar_button == null or adam_button == null or dialogue == null or role == null or minimize == null:
		_fail("Assistant buttons, role label, dialogue, or minimize control are missing")
		return

	miyar_button.pressed.emit()
	await process_frame
	if str(manager.get("selected_assistant")) != "miyar":
		_fail("Miyar selection did not update selected_assistant")
		return
	if role.text != "قائدة نقابة الصيادين" or not dialogue.text.begins_with("أهلاً بك"):
		_fail("Miyar role or welcome dialogue is incorrect")
		return
	var miyar_topics := [
		{"id": "guild", "expected": "نقابة الصيادين تنظّم"},
		{"id": "exam", "expected": "اختبار الصياد يبدأ"},
		{"id": "rewards", "expected": "تُمنح المكافآت"},
		{"id": "gates", "expected": "بوابات النجوم"}
	]
	for topic in miyar_topics:
		var topic_button := layer.find_child("AssistantTopicButton_" + topic.id, true, false) as Button
		if topic_button == null:
			_fail("Missing Miyar topic button: " + topic.id)
			return
		topic_button.pressed.emit()
		if not dialogue.text.contains(topic.expected):
			_fail("Miyar topic did not show expected dialogue: " + topic.id)
			return

	adam_button.pressed.emit()
	await process_frame
	if str(manager.get("selected_assistant")) != "adam":
		_fail("Adam selection did not update selected_assistant")
		return
	if role.text != "قائد برج القوة" or not dialogue.text.begins_with("مرحباً"):
		_fail("Adam role or welcome dialogue is incorrect")
		return
	var adam_topics := [
		{"id": "tower", "expected": "منشأة مستقلة عن أبراج بغداد"},
		{"id": "floors", "expected": "لكل طابق تحدٍّ"},
		{"id": "ranks", "expected": "يتدرج التصنيف من F إلى SSS"},
		{"id": "combat", "expected": "راجع أسلحتك"}
	]
	for topic in adam_topics:
		var topic_button := layer.find_child("AssistantTopicButton_" + topic.id, true, false) as Button
		if topic_button == null:
			_fail("Missing Adam topic button: " + topic.id)
			return
		topic_button.pressed.emit()
		if not dialogue.text.contains(topic.expected):
			_fail("Adam topic did not show expected dialogue: " + topic.id)
			return

	minimize.pressed.emit()
	if layer.find_child("AssistantRoot", true, false).visible:
		_fail("Minimize control did not hide the assistant panel")
		return
	minimize.pressed.emit()
	if not layer.find_child("AssistantRoot", true, false).visible:
		_fail("Minimize control did not reopen the assistant panel")
		return

	print("SYSTEM ASSISTANT INTERFACE VALIDATION PASSED: both leaders, eight topic dialogues, minimize/reopen, and no world follower models.")
	quit(0)


func _fail(reason: String) -> void:
	push_error("SYSTEM ASSISTANT INTERFACE VALIDATION FAILED: " + reason)
	quit(1)

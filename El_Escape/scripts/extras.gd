extends Control
const Progress = preload("res://scripts/game_progress.gd")
var unlock_button: Button
const State = preload("res://scripts/gallery_state.gd")
var root_box: VBoxContainer
var art: TextureRect
var art_back: Button
var pose_index := 0
var pose_time := 0.0
var cycling := false
var poses: Array[Texture2D] = []

func _ready() -> void:
	State.preview_return = false
	var black := ColorRect.new()
	black.color = Color("101016")
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art = TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.hide()
	root_box = VBoxContainer.new()
	add_child(root_box)
	root_box.anchor_left = 0.25
	root_box.anchor_right = 0.75
	root_box.anchor_top = 0.07
	root_box.anchor_bottom = 0.95
	root_box.add_theme_constant_override("separation", 10)
	var title := Label.new()
	title.text = "EXTRAS · ZETA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	root_box.add_child(title)
	var names := ["Guantes · Pantalla de desbloqueo", "Guantes · Historia de Zeta", "Skateboard · Pantalla de desbloqueo", "Skateboard · Historia de Zeta", "Zeta · Poses y movimientos", "Walkman · Pantalla de desbloqueo", "Walkman · Levitación de Zeta", "Cómic introductorio", "Desbloquear todos los niveles · Unlock all levels", "Volver al mapa · World map"]
	for i in names.size():
		var button := Button.new()
		button.text = names[i]
		button.custom_minimum_size.y = 44
		button.pressed.connect(_select.bind(i))
		root_box.add_child(button)
		if i == 8:
			unlock_button = button
			_update_unlock_button()
	art_back = Button.new()
	art_back.text = "← Volver a Extras · Back"
	add_child(art_back)
	art_back.anchor_left = 0.3
	art_back.anchor_right = 0.7
	art_back.anchor_top = 0.92
	art_back.anchor_bottom = 0.99
	art_back.pressed.connect(_close_art)
	art_back.hide()

func _select(index: int) -> void:
	match index:
		0, 2, 5:
			art.texture = load("res://assets/backgrounds/" + ({0: "level_completed.png", 2: "skateboard_completed.png", 5: "walkman_completed.png"}[index]))
			_open_art()
		1, 3:
			State.preview_return = true
			get_tree().change_scene_to_file("res://levels/" + ("gloves_story.tscn" if index == 1 else "skate_story.tscn"))
		4:
			poses.clear()
			for pose in ["idle", "jump", "fall", "hang"]:
				poses.append(load("res://assets/zeta/actions/" + pose + ".tres"))
			for pose in ["riding", "ollie", "landing"]:
				poses.append(load("res://assets/zeta/skateboard/" + pose + ".png"))
			pose_index = 0
			pose_time = 0.0
			art.texture = poses[0]
			cycling = true
			_open_art()
		6:
			State.preview_return = true
			get_tree().change_scene_to_file("res://levels/walkman_story.tscn")
		7:
			State.preview_return = true
			get_tree().change_scene_to_file("res://levels/intro_comic.tscn")
		8:
			if Progress.unlock_all():
				_update_unlock_button()
			else:
				unlock_button.text = "No se pudo guardar · Try again"
		9:
			get_tree().change_scene_to_file("res://levels/world_map.tscn")

func _open_art() -> void:
	root_box.hide()
	art.show()
	art_back.show()
	art_back.grab_focus()

func _close_art() -> void:
	cycling = false
	art.hide()
	art_back.hide()
	root_box.show()

func _process(delta: float) -> void:
	if cycling:
		pose_time += delta
		if pose_time >= 1.0:
			pose_time = 0.0
			pose_index = (pose_index + 1) % poses.size()
			art.texture = poses[pose_index]

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if art.visible:
			_close_art()
		else:
			get_tree().change_scene_to_file("res://levels/world_map.tscn")

func _update_unlock_button() -> void:
	if Progress.unlocked() == Progress.LEVELS.size():
		unlock_button.text = "Todos los niveles desbloqueados · All levels unlocked"
		unlock_button.disabled = true

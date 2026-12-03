extends Control

const State = preload("res://scripts/gallery_state.gd")
const Progress = preload("res://scripts/game_progress.gd")
const DIALOGUE := ["Ve, otro objeto...", "", "A ver...", "¿Estoy... flotando?"]
const SUBTITLES := ["Look, another object...", "", "Let's see...", "Am I... floating?"]
var page := 0
var elapsed := 0.0
var ended := false
var picture: TextureRect
var levitating: TextureRect
var dialogue: Label
var subtitle: Label
var rise: Tween
var bob: Tween
var band: ColorRect
var music: AudioStreamPlayer

func _ready() -> void:
	music = AudioStreamPlayer.new()
	var stream: AudioStreamWAV = load("res://audio/zeta-game-music.wav").duplicate()
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	music.stream = stream
	music.volume_db = -28.0
	add_child(music)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture = TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	levitating = TextureRect.new()
	levitating.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	levitating.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	levitating.texture = load("res://assets/comic/walkman/levitate.png")
	levitating.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(levitating)
	levitating.anchor_left = 0.33
	levitating.anchor_right = 0.67
	levitating.anchor_top = 0.16
	levitating.anchor_bottom = 0.78
	levitating.hide()
	band = ColorRect.new()
	band.color = Color(0, 0, 0, 0.94)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(band)
	band.anchor_top = 0.77
	band.anchor_right = 1.0
	band.anchor_bottom = 1.0
	dialogue = _label(0.79, 28, Color("eee4ca"))
	subtitle = _label(0.87, 19, Color("d7d4cb"))
	_show_page()

func _label(top: float, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	add_child(label)
	label.anchor_left = 0.07
	label.anchor_right = 0.93
	label.anchor_top = top
	label.anchor_bottom = top + 0.07
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	return label

func _show_page() -> void:
	elapsed = 0.0
	dialogue.text = DIALOGUE[page]
	subtitle.text = SUBTITLES[page]
	band.visible = page != 1
	if page == 2:
		music.play()
		create_tween().tween_property(music, "volume_db", -14.0, 1.2)
	if page == 1:
		picture.texture = load("res://assets/backgrounds/walkman_completed.png")
	elif page < 3:
		picture.texture = load("res://assets/comic/walkman/" + ("discover.png" if page == 0 else "wear.png"))
	else:
		picture.texture = load("res://assets/backgrounds/rolling_stones.png")
		levitating.show()
		create_tween().tween_property(music, "volume_db", -10.0, 1.6)
		rise = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		rise.tween_property(levitating, "position:y", levitating.position.y - 55.0, 2.4)
		rise.tween_callback(_start_bobbing)
	picture.modulate.a = 0.0
	create_tween().tween_property(picture, "modulate:a", 1.0, 0.35)

func _start_bobbing() -> void:
	bob = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(levitating, "position:y", levitating.position.y - 8.0, 1.2)
	bob.tween_property(levitating, "position:y", levitating.position.y, 1.2)

func _process(delta: float) -> void:
	if ended:
		return
	elapsed += delta
	if elapsed >= (8.0 if page == 3 else 6.0):
		_advance()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and State.preview_return:
		State.preview_return = false
		get_tree().change_scene_to_file("res://levels/extras.tscn")
		return
	if ended or elapsed < 0.65:
		return
	if event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		_advance()

func _advance() -> void:
	if ended:
		return
	if page < 3:
		page += 1
		_show_page()
		return
	ended = true
	if State.preview_return:
		State.preview_return = false
		get_tree().change_scene_to_file("res://levels/extras.tscn")
		return
	dialogue.text = "ROLLING STONES COMPLETED · WALKMAN FOUND"
	subtitle.text = ""
	var choices = preload("res://scripts/level_choices.gd").new()
	add_child(choices)
	choices.show_choices(3, "")

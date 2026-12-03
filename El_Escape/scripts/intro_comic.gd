extends Control
const State = preload("res://scripts/gallery_state.gd")
var video: VideoStreamPlayer
var transitioning := false

func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color.BLACK
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	video = VideoStreamPlayer.new()
	video.expand = true
	video.stream = load("res://assets/comic/intro/el_escape_intro.ogv")
	add_child(video)
	video.finished.connect(_start_game)
	resized.connect(_fit_video)
	_fit_video()
	video.play()
	var skip := Button.new()
	skip.text = "Saltar intro · Skip  [Esc]"
	add_child(skip)
	skip.anchor_left = 0.72
	skip.anchor_right = 0.98
	skip.anchor_top = 0.92
	skip.anchor_bottom = 0.98
	skip.pressed.connect(_start_game)

func _fit_video() -> void:
	var fitted := Vector2(minf(size.x, size.y * 16.0 / 9.0), minf(size.y, size.x * 9.0 / 16.0))
	video.size = fitted
	video.position = (size - fitted) * 0.5

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_start_game()

func _start_game() -> void:
	if transitioning:
		return
	transitioning = true
	var preview := State.preview_return
	State.preview_return = false
	get_tree().change_scene_to_file("res://levels/extras.tscn" if preview else "res://levels/main.tscn")

extends Control

const PAGE_DIRECTORY := "res://assets/comic/intro/"
const NEXT_SCENE := "res://levels/main.tscn"
var pages: Array[String] = []
var page := 0
var elapsed := 0.0
var picture: TextureRect

func _ready() -> void:
	for filename in DirAccess.get_files_at(PAGE_DIRECTORY):
		if filename.get_extension().to_lower() in ["png", "jpg", "jpeg", "webp"]:
			pages.append(filename)
	pages.sort()
	if pages.is_empty():
		push_warning("Original intro comic pages are missing from " + PAGE_DIRECTORY)
		_start_game.call_deferred()
		return
	var background := ColorRect.new()
	background.color = Color.BLACK
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture = TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_show_page()

func _show_page() -> void:
	elapsed = 0.0
	picture.texture = load(PAGE_DIRECTORY + pages[page])

func _process(delta: float) -> void:
	elapsed += delta

func _unhandled_input(event: InputEvent) -> void:
	if pages.is_empty() or elapsed < 0.2:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_start_game()
	elif event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		page += 1
		if page >= pages.size():
			_start_game()
		else:
			_show_page()

func _start_game() -> void:
	set_process_unhandled_input(false)
	get_tree().change_scene_to_file(NEXT_SCENE)

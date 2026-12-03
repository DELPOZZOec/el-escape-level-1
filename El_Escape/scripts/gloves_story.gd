extends Control

const PANELS = ["discover", "wonder", "wonder", "wear"]
const DIALOGUE = [
	"Ve, otro objeto...",
	"Estos humanos no dejan de sorprenderme.",
	"Qué cantidad de cosas que inventaban...",
	""
]
const SUBTITLES = [
	"Hey, another object...",
	"These humans never cease to amaze me.",
	"They used to invent so many things...",
	""
]
var page := 0
var elapsed := 0.0
var picture: TextureRect
var dialogue: Label
var subtitle: Label

func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color.BLACK
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture = TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialogue = _make_label(0.79, 28, Color(0.96, 0.93, 0.85))
	subtitle = _make_label(0.88, 19, Color(0.85, 0.85, 0.85))
	_show_page()

func _make_label(top: float, size: int, color: Color) -> Label:
	var label := Label.new()
	add_child(label)
	label.anchor_left = 0.06
	label.anchor_right = 0.94
	label.anchor_top = top
	label.anchor_bottom = top + 0.08
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _show_page() -> void:
	elapsed = 0.0
	picture.texture = load("res://assets/comic/gloves/" + PANELS[page] + ".png")
	dialogue.text = DIALOGUE[page]
	subtitle.text = SUBTITLES[page]
	picture.modulate.a = 0.0
	create_tween().tween_property(picture, "modulate:a", 1.0, 0.3)

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed > (4.0 if page == 3 else 5.5):
		_advance()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and preload("res://scripts/gallery_state.gd").preview_return:
		preload("res://scripts/gallery_state.gd").preview_return = false
		get_tree().change_scene_to_file("res://levels/extras.tscn")
		return
	if elapsed < 0.65:
		return
	if event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed):
		get_viewport().set_input_as_handled()
		_advance()

func _advance() -> void:
	page += 1
	if page >= PANELS.size():
		set_process(false)
		set_process_unhandled_input(false)
		var preview = preload("res://scripts/gallery_state.gd")
		if preview.preview_return:
			preview.preview_return = false
			get_tree().change_scene_to_file("res://levels/extras.tscn")
		else:
			get_tree().change_scene_to_file("res://levels/relay.tscn")
	else:
		_show_page()

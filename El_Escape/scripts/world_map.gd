extends Control

const Progress = preload("res://scripts/game_progress.gd")
const NODES := [Vector2(0.164, 0.714), Vector2(0.552, 0.247), Vector2(0.876, 0.725)]
var backdrop: TextureRect
var biome_buttons: Array[Button] = []
var back: Button
var extras: Button

class BiomeMarker extends Control:
	var state := 0
	func _draw() -> void:
		var ink := Color("ffe4a4")
		if state == 0:
			draw_arc(Vector2(27, 22), 8, PI, TAU, 16, ink, 2.5, true)
			draw_rect(Rect2(17, 22, 20, 15), ink, false, 2.5)
			draw_circle(Vector2(27, 29), 2.0, ink)
		elif state == 1:
			draw_colored_polygon(PackedVector2Array([Vector2(21, 17), Vector2(37, 27), Vector2(21, 37)]), ink)
		else:
			draw_polyline(PackedVector2Array([Vector2(16, 28), Vector2(24, 35), Vector2(38, 18)]), ink, 3.0, true)


func _ready() -> void:
	var black := ColorRect.new()
	black.color = Color.BLACK
	add_child(black)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop = TextureRect.new()
	backdrop.texture = load("res://assets/menu/world_map.png")
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in range(3):
		var button := Button.new()
		var available := i < Progress.unlocked()
		button.text = ""
		button.disabled = not available
		button.tooltip_text = Progress.NAMES[i] if available else "Completa el bioma anterior · Complete the previous biome"
		button.add_theme_font_size_override("font_size", 25)
		button.add_theme_color_override("font_color", Color("ffe4a4"))
		button.add_theme_color_override("font_disabled_color", Color("c9bfa8"))
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.08, 0.07, 0.06, 0.86)
		style.corner_radius_top_left = 28
		style.corner_radius_top_right = 28
		style.corner_radius_bottom_left = 28
		style.corner_radius_bottom_right = 28
		button.add_theme_stylebox_override("normal", style)
		button.add_theme_stylebox_override("disabled", style)
		button.pressed.connect(_open_biome.bind(i))
		add_child(button)
		var marker := BiomeMarker.new()
		marker.state = 2 if i < Progress.completed() else (1 if available else 0)
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(marker)
		biome_buttons.append(button)
	back = Button.new()
	back.flat = true
	back.tooltip_text = "Menú principal · Main menu"
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://levels/main_menu.tscn"))
	add_child(back)
	extras = Button.new()
	extras.text = "EXTRAS · Historias y recompensas"
	extras.pressed.connect(func(): get_tree().change_scene_to_file("res://levels/extras.tscn"))
	add_child(extras)
	resized.connect(_layout)
	_layout.call_deferred()
	biome_buttons[maxi(0, Progress.unlocked() - 1)].grab_focus.call_deferred()

func _layout() -> void:
	var source := Vector2(1672, 941)
	var factor := minf(size.x / source.x, size.y / source.y)
	var origin := (size - source * factor) * 0.5
	for i in range(3):
		biome_buttons[i].position = origin + NODES[i] * source * factor - Vector2(27, 27)
		biome_buttons[i].size = Vector2(54, 54)
	back.position = origin + Vector2(30, 865) * factor
	back.size = Vector2(240, 65) * factor
	extras.position = origin + Vector2(600, 865) * factor
	extras.size = Vector2(470, 60) * factor

func _open_biome(index: int) -> void:
	if index < Progress.unlocked():
		get_tree().change_scene_to_file(Progress.LEVELS[index])

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file("res://levels/main_menu.tscn")

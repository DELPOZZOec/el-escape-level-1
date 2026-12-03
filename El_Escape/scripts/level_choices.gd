extends CanvasLayer

const Progress = preload("res://scripts/game_progress.gd")
var panel: PanelContainer
var next_path := ""

func show_choices(level: int, next_scene: String) -> void:
	next_path = next_scene
	Progress.complete_level(level)
	layer = 90
	panel = PanelContainer.new()
	add_child(panel)
	panel.anchor_left = 0.08
	panel.anchor_right = 0.92
	panel.anchor_top = 0.91
	panel.anchor_bottom = 0.995
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.02, 0.02, 0.95)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	panel.add_child(row)
	var labels := ["Siguiente nivel · Next", "Repetir · Replay", "Mapa · World map"]
	var paths := [next_scene, Progress.LEVELS[level - 1], "res://levels/world_map.tscn"]
	for i in range(3):
		var button := Button.new()
		button.text = labels[i]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 19)
		button.add_theme_color_override("font_color", Color("eee4ca"))
		button.pressed.connect(_go.bind(paths[i]))
		if i == 0 and next_scene.is_empty():
			button.disabled = true
			button.text = "Aventura completada · Complete"
		row.add_child(button)
	row.get_child(0 if not next_scene.is_empty() else 2).grab_focus.call_deferred()

func _go(path: String) -> void:
	get_tree().change_scene_to_file(path)

func _unhandled_input(event: InputEvent) -> void:
	if not next_path.is_empty() and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_X:
		get_viewport().set_input_as_handled()
		_go(next_path)

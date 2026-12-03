extends Control

var art: Control
var video: VideoStreamPlayer
var notice: AcceptDialog
var selected := 0
var menu_buttons: Array[Button] = []
var cursor: Polygon2D
var translation: Label
var translation_fade: Tween
const TRANSLATIONS := ["Load Game", "New Game", "Multiplayer", "Settings"]

func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color.BLACK
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art = Control.new()
	add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	video = VideoStreamPlayer.new()
	video.stream = preload("res://assets/menu/starboy_loop.ogv")
	video.expand = true
	video.autoplay = true
	video.loop = true
	video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(video)

	cursor = Polygon2D.new()
	cursor.color = Color.WHITE
	cursor.polygon = PackedVector2Array([Vector2(0, -8), Vector2(2, -6), Vector2(9, 0), Vector2(1, 8)])
	art.add_child(cursor)
	translation = Label.new()
	translation.mouse_filter = Control.MOUSE_FILTER_IGNORE
	translation.add_theme_color_override("font_color", Color("eee8d7"))
	translation.add_theme_color_override("font_shadow_color", Color.BLACK)
	translation.add_theme_constant_override("shadow_offset_x", 2)
	translation.add_theme_constant_override("shadow_offset_y", 2)
	translation.modulate.a = 0.0
	art.add_child(translation)
	notice = AcceptDialog.new()
	add_child(notice)
	var actions := ["Cargar partida", "Nueva partida", "Multijugador", "Configuraciones"]
	for i in range(4):
		var button := Button.new()
		button.flat = true
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.mouse_entered.connect(_select.bind(i))
		button.focus_entered.connect(_select.bind(i))
		menu_buttons.append(button)
		button.mouse_exited.connect(_hide_translation)
		button.name = actions[i].replace(" ", "")
		button.set_meta("row", i)
		button.pressed.connect(_choose.bind(i))
		art.add_child(button)
	resized.connect(_layout_buttons)
	_layout_buttons.call_deferred()

func _layout_buttons() -> void:
	var source := Vector2(805, 604)
	var factor := minf(size.x / source.x, size.y / source.y)
	var origin := (size - source * factor) * 0.5
	video.position = origin
	video.size = source * factor
	for child in art.get_children():
		if child is Button:
			child.position = origin + Vector2(45, 414 + int(child.get_meta("row")) * 25) * factor
			child.size = Vector2(365, 25) * factor
	cursor.position = origin + Vector2(49, 419 + selected * 25) * factor
	cursor.scale = Vector2.ONE * factor
	translation.position = origin + Vector2(68, 523) * factor
	translation.add_theme_font_size_override("font_size", maxi(14, roundi(18 * factor)))

func _select(index: int) -> void:
	selected = index
	translation.text = TRANSLATIONS[index]
	if translation_fade:
		translation_fade.kill()
	translation.modulate.a = 0.0
	translation_fade = create_tween()
	translation_fade.tween_property(translation, "modulate:a", 1.0, 0.15)
	_layout_buttons()

func _hide_translation() -> void:
	if translation_fade:
		translation_fade.kill()
	translation_fade = create_tween()
	translation_fade.tween_property(translation, "modulate:a", 0.0, 0.12)

func _input(event: InputEvent) -> void:
	if get_viewport().gui_get_focus_owner() != null and not get_viewport().gui_get_focus_owner() in menu_buttons:
		return
	if event.is_action_pressed("ui_down"):
		_select((selected + 1) % menu_buttons.size())
		menu_buttons[selected].grab_focus()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_up"):
		_select(posmod(selected - 1, menu_buttons.size()))
		menu_buttons[selected].grab_focus()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_choose(selected)

func _choose(index: int) -> void:
	match index:
		0:
			get_tree().change_scene_to_file("res://levels/world_map.tscn")
		1:
			preload("res://scripts/game_progress.gd").reset()
			get_tree().change_scene_to_file("res://levels/intro_comic.tscn")
		2:
			notice.dialog_text = "Multijugador todavía no está disponible."
			notice.popup_centered()
		3:
			var settings := AcceptDialog.new()
			settings.title = "Configuraciones"
			var volume := HSlider.new()
			volume.custom_minimum_size = Vector2(280, 40)
			volume.min_value = 0
			volume.max_value = 100
			volume.value = db_to_linear(AudioServer.get_bus_volume_db(0)) * 100
			volume.tooltip_text = "Volumen general"
			volume.value_changed.connect(func(value: float): AudioServer.set_bus_volume_db(0, linear_to_db(maxf(value / 100.0, 0.001))))
			settings.add_child(volume)
			add_child(settings)
			settings.confirmed.connect(settings.queue_free)
			settings.popup_centered(Vector2i(320, 100))

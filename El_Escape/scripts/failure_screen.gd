extends CanvasLayer

# Shared Quito-style failure cards. This layer keeps running while gameplay pauses.
const CARDS := ["habla_serio", "chuticas", "si_puedes", "vales", "huevada", "para_que", "ya_pues", "no_seas", "que_bestia", "otra_vez", "ahi_no", "campeon", "de_largo", "abuelita", "pilas", "casi", "ahora_que", "tilin", "te_gano", "una_mas"]
var active := false
var elapsed := 0.0
var previous := -1
var retry: Callable
var panel: ColorRect
var card: TextureRect
var restart_button: Button
var map_button: Button

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel = ColorRect.new()
	panel.color = Color.BLACK
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	card = TextureRect.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(card)
	var actions := HBoxContainer.new()
	panel.add_child(actions)
	actions.anchor_left = 0.12
	actions.anchor_right = 0.88
	actions.anchor_top = 0.91
	actions.anchor_bottom = 0.985
	actions.add_theme_constant_override("separation", 24)
	restart_button = Button.new()
	restart_button.text = "Reiniciar nivel · Restart"
	restart_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	restart_button.pressed.connect(_restart_level)
	actions.add_child(restart_button)
	map_button = Button.new()
	map_button.text = "Volver al mapa · World map"
	map_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_button.pressed.connect(_return_to_map)
	actions.add_child(map_button)
	panel.hide()

func show_failure(callback: Callable) -> void:
	if active:
		return
	active = true
	elapsed = 0.0
	retry = callback
	var selected := randi_range(0, CARDS.size() - 1)
	if selected == previous:
		selected = (selected + 1) % CARDS.size()
	previous = selected
	card.texture = load("res://assets/ui/failures/" + CARDS[selected] + ".png")
	panel.show()
	_focus_restart.call_deferred()
	get_tree().paused = true

func _process(delta: float) -> void:
	if not active:
		return
	elapsed += delta


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if elapsed >= 0.15 and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ENTER, KEY_SPACE, KEY_R]:
			get_viewport().set_input_as_handled()
			_restart_level()

func _finish() -> void:
	if not active:
		return
	active = false
	panel.hide()
	get_tree().paused = false
	if retry.is_valid():
		retry.call()

func _restart_level() -> void:
	if not active or elapsed < 0.15:
		return
	active = false
	get_tree().paused = false
	get_tree().reload_current_scene()

func _return_to_map() -> void:
	if not active or elapsed < 0.15:
		return
	active = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://levels/world_map.tscn")

func _focus_restart() -> void:
	if active and is_instance_valid(restart_button) and restart_button.is_inside_tree():
		restart_button.grab_focus()

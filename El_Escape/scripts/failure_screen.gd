extends CanvasLayer

# Shared Quito-style failure cards. This layer keeps running while gameplay pauses.
const CARDS := ["habla_serio", "chuticas", "si_puedes", "vales", "huevada", "para_que", "ya_pues", "no_seas", "que_bestia", "otra_vez", "ahi_no", "campeon", "de_largo", "abuelita", "pilas", "casi", "ahora_que", "tilin", "te_gano", "una_mas"]
var active := false
var elapsed := 0.0
var previous := -1
var retry: Callable
var panel: ColorRect
var card: TextureRect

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
	get_tree().paused = true

func _process(delta: float) -> void:
	if not active:
		return
	elapsed += delta
	if elapsed >= 1.2:
		_finish()

func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if elapsed >= 0.15 and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ENTER, KEY_SPACE, KEY_R]:
			get_viewport().set_input_as_handled()
			_finish()

func _finish() -> void:
	if not active:
		return
	active = false
	panel.hide()
	get_tree().paused = false
	if retry.is_valid():
		retry.call()

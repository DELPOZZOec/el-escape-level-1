@tool
extends Area2D

@export var travel := Vector2(210, 22)
@export var period: float = 5.4
@export var phase: float = 0.0
var origin := Vector2.ZERO
var elapsed: float = 0.0

func _ready() -> void:
	origin = position
	collision_layer = 0
	collision_mask = 1
	var sprite := Sprite2D.new()
	sprite.texture = load("res://assets/hazards/storm_mushroom.png")
	if sprite.texture:
		sprite.scale = Vector2.ONE * (108.0 / sprite.texture.get_width())
	add_child(sprite)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 31.0
	shape.shape = circle
	add_child(shape)
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	elapsed += delta
	position = origin + Vector2(travel.x * sin(elapsed * TAU / period + phase), travel.y * sin(elapsed * TAU / (period * 0.73) + phase))
	queue_redraw()

func _draw() -> void:
	# Electrical arcs change shape locally; no full-screen flashing.
	var flicker := float(int(elapsed * 9.0) % 3)
	for side in [-1.0, 1.0]:
		var points := PackedVector2Array([
			Vector2(side * 28, -12), Vector2(side * (39 + flicker * 2), -4),
			Vector2(side * 32, 5), Vector2(side * (43 + flicker), 15)
		])
		draw_polyline(points, Color(0.86, 0.76, 0.39, 0.85), 1.7, true)

func _on_body_entered(body: Node2D) -> void:
	if body == get_parent().get_node("Player"):
		get_parent().electrocute_player()

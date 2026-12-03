@tool
extends AnimatableBody2D

@export var travel := Vector2.ZERO
@export var period: float = 4.8
@export var phase: float = 0.0
var origin := Vector2.ZERO
var elapsed: float = 0.0

func _ready() -> void:
	origin = position

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or travel == Vector2.ZERO:
		return
	elapsed += delta
	position = origin + travel * sin(elapsed * TAU / period + phase)

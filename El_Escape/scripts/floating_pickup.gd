# EN: Makes the pickup bob around its original position.
# ES: Hace que el objeto recogible oscile alrededor de su posición inicial.
extends Area2D

@export var float_height: float = 3.0
@export var float_speed: float = 1.8
@onready var resting_position: Vector2 = position
var float_time: float = 0.0


# EN: Move the artwork and its trigger together by moving the parent Area2D.
# ES: Mueve la ilustración y su zona de contacto juntas al desplazar el nodo Area2D.
func _process(delta: float) -> void:
	float_time += delta
	position = resting_position + Vector2(0, sin(float_time * float_speed) * float_height)

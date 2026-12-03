# EN: Draws the board pickup waiting on the ship.
# ES: Dibuja la tabla que espera en la nave.
@tool
extends Node2D


func _draw() -> void:
	var deck := PackedVector2Array([
		Vector2(-27, -9), Vector2(-20, -5), Vector2(20, -5), Vector2(27, -9)
	])
	draw_circle(Vector2(-13, -2), 4.0, Color("#20182e"), true, -1.0, true)
	draw_circle(Vector2(13, -2), 4.0, Color("#20182e"), true, -1.0, true)
	draw_circle(Vector2(-13, -2), 1.5, Color("#f5c878"), true, -1.0, true)
	draw_circle(Vector2(13, -2), 1.5, Color("#f5c878"), true, -1.0, true)
	draw_polyline(deck, Color("#20182e"), 7.0, true)
	draw_polyline(deck, Color("#e95b54"), 3.5, true)

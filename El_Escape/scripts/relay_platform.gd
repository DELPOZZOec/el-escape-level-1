# EN: Optional drawn platform from the earlier layout. The tool annotation previews the artwork in the editor.
# ES: Plataforma dibujada opcional del mapa anterior. La anotación tool muestra el dibujo en el editor.
@tool
extends StaticBody2D

const INK := Color("#171323")
@export var cap_color := Color("#b75f91")


# EN: Size the cap and stem from the collision rectangle so the artwork follows the platform width.
# ES: Ajusta el sombrero y el tallo al rectángulo de colisión para que el dibujo siga el ancho de la plataforma.
func _draw() -> void:
	var bounds := ($CollisionShape2D.shape as RectangleShape2D).size
	var half_width := bounds.x * 0.5
	var depth := bounds.y
	var stem := PackedVector2Array([
		Vector2(-half_width * 0.32, 17), Vector2(half_width * 0.25, 17),
		Vector2(half_width * 0.35, depth + 27), Vector2(-half_width * 0.42, depth + 30)
	])
	draw_colored_polygon(stem, Color("#584665"))
	draw_polyline(stem + PackedVector2Array([stem[0]]), INK, 3.0, true)
	var outline := PackedVector2Array([
		Vector2(-half_width, 0), Vector2(-half_width * 0.6, -4),
		Vector2(half_width * 0.37, -3), Vector2(half_width, 0),
		Vector2(half_width - 3, depth * 0.6), Vector2(half_width * 0.58, depth),
		Vector2(-half_width * 0.52, depth - 2), Vector2(-half_width + 2, depth * 0.63)
	])
	draw_colored_polygon(outline, cap_color.darkened(0.4))
	draw_colored_polygon(PackedVector2Array([
		outline[0], outline[1], outline[2], outline[3], Vector2(half_width * 0.6, 9),
		Vector2(-half_width * 0.55, 11)
	]), cap_color)
	draw_polyline(outline + PackedVector2Array([outline[0]]), INK, 3.0, true)
	# EN: Seed the hatching from the width so the pattern stays stable between redraws.
	# ES: Usa el ancho como semilla para que el sombreado sea estable al redibujar.
	var grain := RandomNumberGenerator.new()
	grain.seed = int(bounds.x)
	for x in range(int(-half_width * 0.78), int(half_width * 0.81), 7):
		var start := Vector2(x, grain.randf_range(11, 18))
		var end := Vector2(x - grain.randf_range(2, 8), depth * grain.randf_range(0.53, 0.68))
		draw_line(start, end, Color("#171323bb"), grain.randf_range(0.55, 1.15), true)
		if grain.randf() < 0.29:
			draw_line(Vector2(x, 5), Vector2(x + 3, 4), cap_color.lightened(0.35), 1.0, true)
	# EN: Draw a gold corner only on platforms with a ledge marker.
	# ES: Dibuja una esquina dorada solo en las plataformas con un marcador de borde.
	var ledge := get_node_or_null("Ledge")
	if ledge:
		var corner: Vector2 = ledge.position
		draw_polyline(PackedVector2Array([corner + Vector2(0, 13), corner, corner + Vector2(17, 0)]),
			Color("#ffdc79"), 2.5, true)

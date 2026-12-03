# EN: Optional scenery from the earlier layout. The mushrooms and spores are decorative.
# ES: Decoración opcional del mapa anterior. Los hongos y las esporas son decorativos.
@tool
extends Node2D

const INK := Color("#211a30")
const STALK := Color("#483553")
const BLOOMS := [Color("#a66bcc"), Color("#d16362"), Color("#577f7a")]


# EN: Use a fixed seed to replay the same arrangement of blooms and spores in the editor and in play.
# ES: Usa una semilla fija para repetir la misma distribución de hongos y esporas en el editor y en el juego.
func _draw() -> void:
	var scatter := RandomNumberGenerator.new()
	scatter.seed = 2817
	for cluster in [Vector2(275, 568), Vector2(586, 525), Vector2(833, 453),
			Vector2(1071, 436), Vector2(1398, 423), Vector2(1620, 375),
			Vector2(1875, 332), Vector2(2210, 281)]:
		for index in range(5):
			var root: Vector2 = cluster + Vector2(scatter.randf_range(-35, 35), scatter.randf_range(-12, 12))
			draw_bloom(root, scatter.randf_range(15, 37), BLOOMS[index % BLOOMS.size()])
		for index in range(12):
			var spore: Vector2 = cluster + Vector2(scatter.randf_range(-82, 82), scatter.randf_range(-180, -18))
			draw_circle(spore, scatter.randf_range(0.7, 1.8), Color("#be9eba88"), true, -1.0, true)


# EN: Draw one bloom from its root using a bent stalk, an outlined cap, and a small highlight.
# ES: Dibuja un hongo desde su base con un tallo curvado, un sombrero delineado y un punto de luz.
func draw_bloom(root: Vector2, height: float, cap: Color) -> void:
	var tip := root + Vector2(height * 0.23, -height)
	var stem := PackedVector2Array([root, root + Vector2(0, -height * 0.55), tip])
	draw_polyline(stem, INK, 5.0, true)
	draw_polyline(stem, STALK, 2.3, true)
	var outline := PackedVector2Array([
		tip + Vector2(-height * 0.38, 0), tip + Vector2(-height * 0.15, -height * 0.27),
		tip + Vector2(height * 0.1, -height * 0.35), tip + Vector2(height * 0.37, -height * 0.14),
		tip + Vector2(height * 0.44, 1), tip + Vector2(height * 0.04, height * 0.09)
	])
	draw_colored_polygon(outline, cap)
	draw_polyline(outline + PackedVector2Array([outline[0]]), INK, 1.8, true)
	draw_circle(tip + Vector2(-height * 0.07, -height * 0.12), 1.4, Color("#ecd0b3"), true, -1.0, true)

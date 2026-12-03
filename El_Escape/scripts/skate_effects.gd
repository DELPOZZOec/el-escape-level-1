# EN: Animates the collectible spores and short bursts separate from the static road.
# ES: Anima las esporas y las ráfagas breves aparte del camino estático.
extends Node2D

const SPORE_COLOR := Color("#ffe29c")
const SPIN_COLOR := Color("#a7f6e5")
var spores := PackedVector2Array()
var collected: Array[int] = []
var bursts: Array[Dictionary] = []
var elapsed := 0.0


func _process(delta: float) -> void:
	elapsed += delta
	for index in range(bursts.size() - 1, -1, -1):
		bursts[index].age += delta
		if bursts[index].age >= 0.5:
			bursts.remove_at(index)
	queue_redraw()


# EN: A small ring of debris can read as dust, spores, or a launch flash.
# ES: Un pequeño anillo de partículas sirve como polvo, esporas o destello de lanzamiento.
func burst(point: Vector2, tint: Color, size: float) -> void:
	bursts.append({"point": point, "tint": tint, "size": size, "age": 0.0})


func _draw() -> void:
	for index in spores.size():
		if index in collected:
			continue
		var phase := elapsed * 3.1 + float(index) * 0.7
		var point := spores[index] + Vector2(0, sin(phase) * 3.5)
		draw_circle(point, 17.0, Color(SPORE_COLOR, 0.10), true, -1.0, true)
		draw_circle(point, 10.0, Color(SPORE_COLOR, 0.20), false, 1.5, true)
		draw_colored_polygon(PackedVector2Array([point + Vector2(0, -7), point + Vector2(5, 0),
			point + Vector2(0, 7), point + Vector2(-5, 0)]), SPORE_COLOR)
	for effect in bursts:
		var origin: Vector2 = effect.point
		var progress: float = effect.age * 2.0
		var radius: float = lerpf(4.0, effect.size, progress)
		var tint := Color(effect.tint, pow(1.0 - progress, 2.0))
		draw_arc(origin, radius * 0.65, PI, TAU, 12, tint, 1.5, true)
		for index in 7:
			var angle := PI + PI * float(index) / 6.0
			var travel := Vector2.from_angle(angle) * radius
			var tip := origin + travel + Vector2(0, progress * progress * 11.0)
			draw_line(tip, tip - travel.normalized() * (2.0 + radius * 0.16), tint, 2.0, true)

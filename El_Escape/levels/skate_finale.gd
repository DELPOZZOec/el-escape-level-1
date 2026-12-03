# EN: Drives and draws the relay pipe, gravity run, and final jump.
# ES: Controla y dibuja el tubo, el descenso por gravedad y el salto final.
@tool
extends Node2D

signal pulse(point: Vector2, tint: Color, radius: float)

enum Stage { WAITING, PIPE, TRANSFER, COASTER, FINISH_JUMP, COMPLETE }

const ENTRY := Vector2(6280, 390)
const PIPE_EXIT := Vector2(6600, -175)
const DECK_START := Vector2(6860, -128)
const KICK_LIP := Vector2(8390, 260)
const FINISH := Vector2(8840, 204)
const INK := Color("#211a30")
const TEAL := Color("#82ffe1")
const AMBER := Color("#ffbf79")

var stage := Stage.WAITING
var pipe := Curve2D.new()
var coaster := Curve2D.new()
var distance := 0.0
var airtime := 0.0
var speed := 0.0
var inlet_offset := Vector2.ZERO
var entry_distance := 0.0
var last_point := Vector2.ZERO


func _ready() -> void:
	pipe.add_point(ENTRY, Vector2.ZERO, Vector2(110, 0))
	pipe.add_point(Vector2(6476, 312), Vector2(-43, 79), Vector2(41, -75))
	pipe.add_point(Vector2(6520, 73), Vector2(0, 100), Vector2(0, -100))
	pipe.add_point(PIPE_EXIT, Vector2(-65, 32))
	coaster.add_point(DECK_START, Vector2.ZERO, Vector2(100, 0))
	coaster.add_point(Vector2(7160, -128), Vector2(-90, 0), Vector2(155, 0))
	coaster.add_point(Vector2(7430, 128), Vector2(-82, -150), Vector2(93, 170))
	coaster.add_point(Vector2(7715, 460), Vector2(-120, 0), Vector2(123, 0))
	coaster.add_point(Vector2(8000, 337), Vector2(-81, 0), Vector2(83, 0))
	coaster.add_point(Vector2(8190, 385), Vector2(-64, 0), Vector2(75, 0))
	coaster.add_point(KICK_LIP, Vector2(-91, 78))
	queue_redraw()


func can_board(point: Vector2) -> bool:
	return stage == Stage.WAITING and point.x >= ENTRY.x and point.x <= ENTRY.x + 174.0 \
		and point.y >= ENTRY.y - 134.0 and point.y <= ENTRY.y + 32.0


func board(point: Vector2) -> void:
	stage = Stage.PIPE
	last_point = point
	distance = pipe.get_closest_offset(point)
	entry_distance = distance
	inlet_offset = point - pipe.sample_baked(distance, true)
	pulse.emit(point + Vector2(0, -27), TEAL, 95.0)


# EN: The rails carry the board automatically, speeding up through the dip.
# ES: Los rieles llevan la tabla automáticamente y aceleran en la bajada.
func advance(rider: CharacterBody2D, delta: float) -> bool:
	var point := last_point
	var on_deck := false
	match stage:
		Stage.PIPE:
			distance = minf(distance + 860.0 * delta, pipe.get_baked_length())
			var entry_blend := 1.0 - smoothstep(0.0, 110.0, distance - entry_distance)
			point = pipe.sample_baked(distance, true) + inlet_offset * entry_blend
			if distance >= pipe.get_baked_length():
				stage = Stage.TRANSFER
				pulse.emit(PIPE_EXIT, TEAL, 108.0)
		Stage.TRANSFER:
			airtime += delta
			point = flight(PIPE_EXIT, DECK_START, airtime / 0.72, 73.0)
			if airtime >= 0.72:
				stage = Stage.COASTER
				distance = 0.0
				speed = 440.0
				pulse.emit(DECK_START, AMBER, 58.0)
		Stage.COASTER:
			var ahead := coaster.sample_baked(distance + 11.0, true)
			var tangent := (ahead - last_point).normalized()
			speed = clampf(speed + (160.0 + tangent.y * 1150.0) * delta, 440.0, 1050.0)
			distance = minf(distance + speed * delta, coaster.get_baked_length())
			point = coaster.sample_baked(distance, true)
			on_deck = true
			if distance >= coaster.get_baked_length():
				stage = Stage.FINISH_JUMP
				airtime = 0.0
				pulse.emit(KICK_LIP, AMBER, 110.0)
		Stage.FINISH_JUMP:
			airtime += delta
			point = flight(KICK_LIP, FINISH, airtime / 0.64, 112.0)
			if airtime >= 0.64:
				stage = Stage.COMPLETE
				pulse.emit(FINISH - Vector2(0, 34), TEAL, 125.0)
	var motion := (point - last_point) / delta
	rider.follow_finale(point, motion, on_deck, delta)
	last_point = point
	return stage == Stage.COMPLETE


func flight(start: Vector2, destination: Vector2, progress: float, height: float) -> Vector2:
	var t := clampf(progress, 0.0, 1.0)
	return start.lerp(destination, t) + Vector2.UP * (4.0 * height * t * (1.0 - t))


func _draw() -> void:
	if pipe.point_count == 0:
		return
	draw_pipe()
	draw_coaster()
	draw_finish()


# EN: The open face keeps the rider visible inside the illuminated pipe.
# ES: El frente abierto permite ver al patinador dentro del tubo iluminado.
func draw_pipe() -> void:
	var channel := PackedVector2Array()
	for point in pipe.get_baked_points():
		channel.append(point + Vector2(0, -34))
	draw_polyline(channel, INK, 156.0, true)
	draw_polyline(channel, Color("#648d89"), 141.0, true)
	draw_polyline(channel, Color("#273a47"), 123.0, true)
	draw_polyline(channel, Color("#477672"), 103.0, true)
	draw_polyline(channel, Color("#305955"), 86.0, true)
	draw_polyline(channel, Color(TEAL, 0.34), 27.0, true)
	draw_polyline(channel, Color(TEAL, 0.82), 3.0, true)
	for at in range(64, int(pipe.get_baked_length()) - 25, 69):
		var center := pipe.sample_baked(at, true) + Vector2(0, -34)
		var tangent := (pipe.sample_baked(at + 4, true) - pipe.sample_baked(at - 4, true)).normalized()
		var rim := tangent.orthogonal()
		for side in [-1, 1]:
			draw_line(center + rim * (47.0 * side), center + rim * (72.0 * side), INK, 9.0, true)
			draw_line(center + rim * (47.0 * side), center + rim * (70.0 * side), TEAL, 2.5, true)
	for tip in [ENTRY, PIPE_EXIT]:
		var mouth: Vector2 = tip + Vector2(0, -34)
		draw_circle(mouth, 72.0, Color(TEAL, 0.15), true, -1.0, true)
		draw_circle(mouth, 72.0, INK, false, 13.0, true)
		draw_circle(mouth, 67.0, TEAL, false, 4.0, true)


# EN: The broad deck narrows into a truss-supported downhill track.
# ES: La plataforma ancha se estrecha hasta convertirse en una pista sobre vigas.
func draw_coaster() -> void:
	var rail := coaster.get_baked_points()
	var lower := PackedVector2Array()
	for point in rail:
		lower.append(point + Vector2(0, 43))
	for at in range(38, int(coaster.get_baked_length()) - 34, 155):
		var top := coaster.sample_baked(at, true) + Vector2(0, 39)
		var bottom := Vector2(top.x - 33, clampf(top.y + 220.0, 190.0, 575.0))
		draw_line(top, bottom, INK, 16.0, true)
		draw_line(top, bottom, Color("#625a6b"), 5.0, true)
		draw_line(top + Vector2(-52, 0), bottom, Color("#524d62"), 7.0, true)
	var deck := PackedVector2Array([DECK_START, DECK_START + Vector2(300, 0),
		DECK_START + Vector2(319, 32), DECK_START + Vector2(279, 59),
		DECK_START + Vector2(29, 59), DECK_START + Vector2(0, 38)])
	draw_colored_polygon(deck, Color("#383647"))
	draw_polyline(deck + PackedVector2Array([deck[0]]), INK, 8.0, true)
	for offset in [30, 148, 272]:
		var beacon := DECK_START + Vector2(offset, -16)
		draw_line(beacon, beacon + Vector2(0, 16), INK, 6.0, true)
		draw_circle(beacon, 14.0, Color(AMBER, 0.23), true, -1.0, true)
		draw_circle(beacon, 5.0, AMBER, true, -1.0, true)
	draw_polyline(lower, INK, 12.0, true)
	draw_polyline(lower, Color("#73667b"), 4.0, true)
	for at in range(0, int(coaster.get_baked_length()) - 31, 32):
		var top := coaster.sample_baked(at, true)
		var next := coaster.sample_baked(at + 32, true) + Vector2(0, 43)
		draw_line(top, next, INK, 9.0, true)
		draw_line(top, next, Color("#a28a7d"), 3.0, true)
	draw_polyline(rail, INK, 18.0, true)
	draw_polyline(rail, Color("#907782"), 11.0, true)
	draw_polyline(rail, AMBER, 3.0, true)


func draw_finish() -> void:
	var landing := PackedVector2Array([FINISH + Vector2(-86, 0), FINISH + Vector2(151, 0),
		FINISH + Vector2(116, 32), FINISH + Vector2(-55, 32)])
	for offset in [-48, 99]:
		var top := FINISH + Vector2(offset, 24)
		var foot := top + Vector2(-23, 172)
		draw_line(top, foot, INK, 14.0, true)
		draw_line(top, foot, Color("#676477"), 4.0, true)
	draw_colored_polygon(landing, Color("#524a62"))
	draw_polyline(landing + PackedVector2Array([landing[0]]), INK, 7.0, true)
	draw_line(landing[0], landing[1], AMBER, 3.0, true)
	var origin := FINISH - Vector2(0, 43)
	var gate := PackedVector2Array([origin + Vector2(-58, 43), origin + Vector2(-58, -124),
		origin + Vector2(-32, -151), origin + Vector2(32, -151),
		origin + Vector2(58, -124), origin + Vector2(58, 43)])
	draw_polyline(gate, INK, 18.0, true)
	draw_polyline(gate, TEAL, 5.0, true)
	draw_arc(origin + Vector2(0, -3), 50.0, 0.0, TAU, 32, Color(TEAL, 0.45), 3.0, true)
	for stripe in 8:
		for row in 2:
			var tile := Rect2(origin + Vector2(-48 + stripe * 12, -138 + row * 12), Vector2(12, 12))
			draw_rect(tile, Color("#e2fff4") if (stripe + row) % 2 == 0 else INK)

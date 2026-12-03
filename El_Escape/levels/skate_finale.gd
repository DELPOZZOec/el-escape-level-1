# EN: Drives and draws the relay springboard, gravity run, and final jump.
# ES: Controla y dibuja el trampolín, el descenso por gravedad y el salto final.
@tool
extends Node2D

signal pulse(point: Vector2, tint: Color, radius: float)

enum Stage { WAITING, SPRING, COASTER, FINISH_JUMP, COMPLETE }

const ENTRY := Vector2(6280, 390)
const LOOP_CENTER := Vector2(7980, 267)
const DECK_START := Vector2(6860, -128)
const KICK_LIP := Vector2(11190, 248)
const FINISH := Vector2(11680, 204)
const INK := Color("#211a30")
const TEAL := Color("#82ffe1")
const AMBER := Color("#ffbf79")

var stage := Stage.WAITING
var coaster := Curve2D.new()
var distance := 0.0
var airtime := 0.0
var speed := 0.0
var launch_origin := Vector2.ZERO
var loop_start := 0.0
var loop_end := 0.0
var loop_flash := false
var last_point := Vector2.ZERO


func _ready() -> void:
	coaster.add_point(DECK_START, Vector2.ZERO, Vector2(100, 0))
	coaster.add_point(Vector2(7160, -128), Vector2(-90, 0), Vector2(155, 0))
	coaster.add_point(Vector2(7430, 128), Vector2(-82, -150), Vector2(93, 170))
	coaster.add_point(Vector2(7810, 457), Vector2(-140, 0), Vector2(108, 0))
	loop_start = coaster.get_baked_length()
	coaster.add_point(Vector2(8050, 386), Vector2(-78, 67), Vector2(58, -50))
	coaster.add_point(Vector2(8126, 217), Vector2(0, 85), Vector2(0, -77))
	coaster.add_point(Vector2(7986, 82), Vector2(77, 0), Vector2(-80, 0))
	coaster.add_point(Vector2(7827, 229), Vector2(0, -78), Vector2(0, 69))
	coaster.add_point(Vector2(7902, 374), Vector2(-44, -42), Vector2(62, 59))
	coaster.add_point(Vector2(8192, 455), Vector2(-123, 0), Vector2(117, 0))
	loop_end = coaster.get_baked_length()
	coaster.add_point(Vector2(8395, 333), Vector2(-81, 0), Vector2(83, 0))
	coaster.add_point(Vector2(8590, 385), Vector2(-66, 0), Vector2(75, 0))
	coaster.add_point(Vector2(8950, 50), Vector2(-100, 80), Vector2(120, -50))
	coaster.add_point(Vector2(9340, -70), Vector2(-130, 0), Vector2(130, 0))
	coaster.add_point(Vector2(9720, 390), Vector2(-110, -180), Vector2(120, 150))
	coaster.add_point(Vector2(10030, 460), Vector2(-100, 0), Vector2(100, 0))
	coaster.add_point(Vector2(10310, 205), Vector2(-100, 150), Vector2(105, -140))
	coaster.add_point(Vector2(10660, 55), Vector2(-110, 0), Vector2(105, 0))
	coaster.add_point(Vector2(10920, 360), Vector2(-95, -110), Vector2(95, 65))
	coaster.add_point(KICK_LIP, Vector2(-97, 77))
	queue_redraw()


func can_board(point: Vector2) -> bool:
	return stage == Stage.WAITING and point.x >= ENTRY.x and point.x <= ENTRY.x + 174.0 \
		and point.y >= ENTRY.y - 134.0 and point.y <= ENTRY.y + 32.0


func board(point: Vector2) -> void:
	stage = Stage.SPRING
	last_point = point
	launch_origin = point
	pulse.emit(point + Vector2(0, -16), TEAL, 115.0)
	queue_redraw()


# EN: The rails carry the board automatically, speeding up through the dip.
# ES: Los rieles llevan la tabla automáticamente y aceleran en la bajada.
func advance(rider: CharacterBody2D, delta: float) -> bool:
	var point := last_point
	var on_deck := false
	match stage:
		Stage.SPRING:
			airtime += delta
			var spring_duration: float = 1.20 - rider.speed_bonus * 0.001
			point = flight(launch_origin, DECK_START, airtime / spring_duration, 300.0)
			if airtime >= spring_duration:
				stage = Stage.COASTER
				distance = 0.0
				speed = 440.0 + rider.speed_bonus
				pulse.emit(DECK_START, AMBER, 72.0)
		Stage.COASTER:
			var ahead := coaster.sample_baked(distance + 11.0, true)
			var tangent := (ahead - last_point).normalized()
			var in_loop := distance >= loop_start and distance < loop_end
			var minimum := 650.0 if in_loop else 440.0
			speed = clampf(speed + (160.0 + tangent.y * 1150.0) * delta,
				minimum + rider.speed_bonus, 1050.0 + rider.speed_bonus)
			if in_loop and not loop_flash and last_point.y < 112.0:
				loop_flash = true
				pulse.emit(last_point, TEAL, 128.0)
			distance = minf(distance + speed * delta, coaster.get_baked_length())
			point = coaster.sample_baked(distance, true)
			on_deck = true
			if distance >= coaster.get_baked_length():
				stage = Stage.FINISH_JUMP
				airtime = 0.0
				pulse.emit(KICK_LIP, AMBER, 110.0)
		Stage.FINISH_JUMP:
			var jump_duration: float = 0.68 - rider.speed_bonus * 0.00065
			airtime += delta
			point = flight(KICK_LIP, FINISH, airtime / jump_duration, 112.0)
			if airtime >= jump_duration:
				stage = Stage.COMPLETE
				pulse.emit(FINISH - Vector2(0, 34), TEAL, 125.0)
	var motion := (point - last_point) / delta
	var loop_focus := LOOP_CENTER + Vector2(70, 0) if on_deck and distance >= loop_start and distance < loop_end else Vector2.INF
	rider.follow_finale(point, motion, on_deck, delta, loop_focus)
	last_point = point
	return stage == Stage.COMPLETE


func flight(start: Vector2, destination: Vector2, progress: float, height: float) -> Vector2:
	var t := clampf(progress, 0.0, 1.0)
	return start.lerp(destination, t) + Vector2.UP * (4.0 * height * t * (1.0 - t))


func _draw() -> void:
	if coaster.point_count == 0:
		return
	draw_springboard()
	draw_loop_frame()
	draw_coaster()
	draw_finish()


# EN: A mechanical springboard makes the launch distinct from a mushroom bounce.
# ES: Un trampolín mecánico distingue este lanzamiento del rebote con hongos.
func draw_springboard() -> void:
	var release_height := 25.0 if stage != Stage.WAITING else 5.0
	var base := ENTRY + Vector2(76, 31)
	var deck := ENTRY + Vector2(76, -release_height)
	draw_line(base + Vector2(-102, 10), base + Vector2(104, 10), INK, 24.0, true)
	draw_line(base + Vector2(-96, 10), base + Vector2(98, 10), Color("#597080"), 10.0, true)
	for offset in [-57, 56]:
		var foot := base + Vector2(offset, 0)
		var top := deck + Vector2(offset, 0)
		var coil := PackedVector2Array([foot])
		for turn in range(1, 8):
			coil.append(foot.lerp(top, turn / 8.0) + Vector2(13 * (-1 if turn % 2 == 0 else 1), 0))
		coil.append(top)
		draw_polyline(coil, INK, 12.0, true)
		draw_polyline(coil, AMBER, 5.5, true)
	var plate := PackedVector2Array([deck + Vector2(-111, 2), deck + Vector2(-77, 0),
		deck + Vector2(77, 0), deck + Vector2(110, -15)])
	draw_polyline(plate, INK, 23.0, true)
	draw_polyline(plate, Color("#4b7680"), 15.0, true)
	draw_polyline(plate, TEAL, 4.0, true)
	for offset in [-47, 0, 47]:
		var arrow := deck + Vector2(offset, -26)
		draw_polyline(PackedVector2Array([arrow + Vector2(-9, 5), arrow + Vector2(0, -4),
			arrow + Vector2(9, 5)]), AMBER, 3.0, true)


# EN: A lit relay ring silhouettes the loop against the forest.
# ES: Un anillo iluminado destaca el bucle sobre el bosque.
func draw_loop_frame() -> void:
	draw_circle(LOOP_CENTER, 215.0, Color("#342b46"), false, 19.0, true)
	draw_circle(LOOP_CENTER, 215.0, Color(TEAL, 0.34), false, 3.0, true)
	for index in 12:
		var axis := Vector2.from_angle(index * TAU / 12.0)
		var light := LOOP_CENTER + axis * 214.0
		draw_line(light - axis * 16.0, light + axis * 7.0, AMBER, 5.0, true)
	draw_arc(LOOP_CENTER, 188.0, -PI * 0.86, -PI * 0.14, 22, Color(TEAL, 0.46), 3.0, true)


# EN: The broad deck narrows into a truss-supported downhill track.
# ES: La plataforma ancha se estrecha hasta convertirse en una pista sobre vigas.
func draw_coaster() -> void:
	var rail := coaster.get_baked_points()
	var lower := PackedVector2Array()
	for point in rail:
		lower.append(point + Vector2(0, 36))
	for at in range(38, int(coaster.get_baked_length()) - 34, 155):
		if at >= loop_start and at < loop_end:
			continue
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
		var next := coaster.sample_baked(at + 32, true) + Vector2(0, 36)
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
	var origin := FINISH - Vector2(0, 36)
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

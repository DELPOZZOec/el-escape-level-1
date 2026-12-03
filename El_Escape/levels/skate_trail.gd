# EN: Defines the fungal trail and its single-attempt runs.
# ES: Define el sendero de hongos y sus recorridos de un solo intento.
@tool
extends Node2D

const TRAIL := [
	[Vector2(-420, 400), Vector2(220, 400), Vector2(280, 386), Vector2(350, 419),
		Vector2(442, 435), Vector2(486, 466), Vector2(588, 466), Vector2(620, 515), Vector2(740, 531),
		Vector2(822, 517), Vector2(865, 522), Vector2(970, 480)],
	[Vector2(1105, 510), Vector2(1190, 510), Vector2(1280, 532), Vector2(1380, 550),
		Vector2(1500, 550), Vector2(1600, 480), Vector2(1815, 480), Vector2(1930, 506),
		Vector2(2020, 506)],
	[Vector2(2405, 518), Vector2(2470, 530), Vector2(2730, 530), Vector2(2820, 500),
		Vector2(3000, 500), Vector2(3080, 449), Vector2(3180, 517),
		Vector2(3280, 559), Vector2(3370, 559), Vector2(3460, 515)],
	[Vector2(4100, 548), Vector2(4190, 562), Vector2(4280, 553), Vector2(4390, 508),
		Vector2(4520, 449), Vector2(4900, 449), Vector2(5050, 395)],
	[Vector2(5245, 430), Vector2(5360, 430), Vector2(5480, 465), Vector2(5610, 523), Vector2(5640, 532),
		Vector2(5775, 532), Vector2(5820, 503), Vector2(5940, 419), Vector2(6095, 371),
		Vector2(6210, 390), Vector2(6460, 390)]
]
const UPPER_LEFT := Vector2(1140, 421)
const UPPER_RIGHT := Vector2(1370, 421)
const SPORES := [
	Vector2(820, 484), Vector2(1015, 401), Vector2(1260, 376), Vector2(1345, 377),
	Vector2(1600, 436), Vector2(2240, 280), Vector2(2315, 265), Vector2(2420, 310),
	Vector2(3018, 377), Vector2(3595, 393), Vector2(3710, 402), Vector2(3980, 371),
	Vector2(4180, 355), Vector2(4760, 409), Vector2(5105, 310), Vector2(5200, 311),
	Vector2(5335, 357), Vector2(5700, 380), Vector2(6080, 329)
]
const Finale := preload("res://levels/skate_finale.gd")
const INK := Color("#251a31")
const LEVEL_ONE_TERRAIN := preload("res://assets/terrain/rolling_stones.png")
const LONG_LEDGE := Rect2(0, 300, 2172, 245)
const SHORT_LEDGE := Rect2(0, 300, 2172, 245)
const MUSHROOM := preload("res://assets/terrain/launch_mushroom.png")
const MUSHROOM_REGION := Rect2(235, 65, 1065, 910)
const SWAMP := preload("res://assets/terrain/swamps.png")
const SWAMP_REGION := Rect2(20, 500, 705, 247)
const SWAMP_TOP := 660.0
const SWAMP_PITS := [Vector2(2020, 2405), Vector2(3460, 4100), Vector2(5050, 5245)]
# EN: Left edge, road height, and width of each crystal bank.
# ES: Borde izquierdo, altura del camino y ancho de cada banco de cristales.
const SPIKE_BANKS := [
	Vector3(495, 466, 82), Vector3(1680, 480, 65), Vector3(2912, 500, 82),
	Vector3(4595, 449, 92), Vector3(5650, 532, 114)
]
const BOUNCE_CAPS := [
	{"center": Vector2(2060, 512), "width": 100.0, "speed": 755.0, "glow": Color("#ffc375")},
	{"center": Vector2(3825, 556), "width": 180.0, "speed": 680.0, "glow": Color("#cdb5ff")}
]

const FINAL_GOAL := Vector2(13560, 204)
const FINAL_ROAD := [
	[Vector2(11590, 204), Vector2(11930, 204)],
	[Vector2(12120, 204), Vector2(12550, 204)],
	[Vector2(12760, 204), Vector2(13720, 204)]
]
var final_challenge := false
var pendulum_time := 0.0
var walkman_pickup: Sprite2D
var failure_screen: CanvasLayer
var finished := false
var ride_time := 0.0
var started := false
var spins := 0
var message_time := 0.0

@onready var rider: CharacterBody2D = $Rider
@onready var effects: Node2D = $Effects
@onready var finale: Finale = $Finale


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	walkman_pickup = Sprite2D.new()
	walkman_pickup.texture = load("res://assets/pickups/walkman.png")
	walkman_pickup.position = FINAL_GOAL + Vector2(20, -48)
	if walkman_pickup.texture:
		walkman_pickup.scale = Vector2.ONE * (84.0 / walkman_pickup.texture.get_width())
	add_child(walkman_pickup)
	var hover := create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	hover.tween_property(walkman_pickup, "position:y", walkman_pickup.position.y - 8.0, 0.9)
	hover.tween_property(walkman_pickup, "position:y", walkman_pickup.position.y, 0.9)
	failure_screen = preload("res://scripts/failure_screen.gd").new()
	add_child(failure_screen)
	# EN: Build the floor from the same points used to draw the trail.
	# ES: Construye el suelo con los mismos puntos que dibujan el sendero.
	var segments := PackedVector2Array()
	for section in TRAIL + FINAL_ROAD:
		for index in range(section.size() - 1):
			segments.append(section[index])
			segments.append(section[index + 1])
	var surface := ConcavePolygonShape2D.new()
	surface.segments = segments
	var terrain := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	collision.shape = surface
	terrain.add_child(collision)
	add_child(terrain)
	# EN: One-way caps launch the board when its wheels hit the top.
	# ES: Los sombreros unidireccionales lanzan la tabla al tocar la parte superior.
	for cap in BOUNCE_CAPS:
		add_platform(cap.center, cap.width, cap.speed)
	add_platform(UPPER_LEFT.lerp(UPPER_RIGHT, 0.5), UPPER_RIGHT.x - UPPER_LEFT.x)
	_add_spike_hazards()
	effects.spores = PackedVector2Array(SPORES)
	rider.landed.connect(_on_rider_landed)
	rider.launched.connect(_on_rider_launched)
	rider.spin_landed.connect(_on_spin_landed)
	finale.pulse.connect(effects.burst)
	# EN: Loop a local copy so the earlier level's music settings remain independent.
	# ES: Repite una copia local para conservar los ajustes de música del nivel anterior.
	var music: AudioStreamWAV = $LevelMusic.stream.duplicate()
	music.loop_end = roundi(music.get_length() * music.mix_rate)
	music.loop_mode = AudioStreamWAV.LOOP_FORWARD
	$LevelMusic.stream = music
	$LevelMusic.play()
	_update_hud()


# EN: Both the optional upper route and the mushroom caps are one-way platforms.
# ES: Tanto la ruta superior como los sombreros son plataformas unidireccionales.
func add_platform(point: Vector2, width: float, launch_speed := 0.0) -> void:
	var body := StaticBody2D.new()
	body.position = point
	if launch_speed > 0.0:
		body.set_meta("launch_speed", launch_speed)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, 12.0)
	var collision := CollisionShape2D.new()
	collision.position.y = shape.size.y * 0.5
	collision.shape = shape
	collision.one_way_collision = true
	body.add_child(collision)
	add_child(body)


# EN: Spike art and hitboxes share the same crystal outlines.
# ES: El dibujo y las colisiones comparten los contornos de los cristales.
func _add_spike_hazards() -> void:
	for bank in SPIKE_BANKS:
		var hazard := Area2D.new()
		hazard.collision_layer = 0
		for crystal in _spike_shapes(bank):
			var hitbox := CollisionPolygon2D.new()
			hitbox.polygon = crystal
			hazard.add_child(hitbox)
		hazard.body_entered.connect(_on_spikes_entered)
		add_child(hazard)


func _on_spikes_entered(body: Node2D) -> void:
	if body == rider and not finished:
		_fail_ride.call_deferred()


func _spike_shapes(bank: Vector3) -> Array[PackedVector2Array]:
	var shapes: Array[PackedVector2Array] = []
	var count := roundi(bank.z / 19.0)
	var width := bank.z / count
	for index in count:
		var x := bank.x + index * width
		var height := 33.0 + ((index * 13) % 16)
		shapes.append(PackedVector2Array([Vector2(x, bank.y), Vector2(x + width * 0.42, bank.y - height),
			Vector2(x + width + 1.0, bank.y)]))
	return shapes


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or finished:
		return
	started = started or absf(rider.roll_speed) > 1.0 or Input.is_action_pressed("jump")
	if started:
		ride_time += delta
	_update_hud()
	message_time = maxf(0.0, message_time - delta)
	$UI/Notice.modulate.a = clampf(message_time * 2.0, 0.0, 1.0)

	# EN: The guided finale takes over once the rider reaches the mouth of the pipe.
	# ES: El tramo guiado toma el control al llegar a la entrada del tubo.
	if not final_challenge and finale.stage != Finale.Stage.WAITING:
		if finale.advance(rider, delta):
			_begin_final_challenge()
		return
	if not final_challenge and finale.can_board(rider.position):
		finale.board(rider.position)
		rider.set_physics_process(false)
		$UI/Controls.hide()
		_show_notice("Spring launch")
		return

	for pit in SWAMP_PITS:
		if rider.position.y >= SWAMP_TOP and rider.position.x >= pit.x and rider.position.x <= pit.y:
			_fail_ride()
			return
	if rider.position.y > 775.0:
		_fail_ride()
		return
	_collect_spores()
	if final_challenge:
		pendulum_time += delta
		queue_redraw()
		var stone := _pendulum_position()
		if (rider.position + Vector2(0, -30)).distance_to(stone) < 40.0:
			_fail_ride()
			return
		if rider.position.x >= FINAL_GOAL.x and rider.is_on_floor():
			_finish_ride()


# EN: Collect spores within reach of the rider during this run.
# ES: Recoge las esporas cercanas al patinador durante este recorrido.
func _collect_spores() -> void:
	var center := rider.position + Vector2(0, -35)
	for index in SPORES.size():
		var spore: Vector2 = SPORES[index]
		if center.distance_squared_to(spore) < 41.0 * 41.0 and index not in effects.collected:
			effects.collected.append(index)
			rider.collect_spore()
			effects.burst(spore, effects.SPORE_COLOR, 32.0)


func _finish_ride() -> void:
	finished = true
	rider.velocity = Vector2.ZERO
	rider.set_physics_process(false)
	_update_hud()
	$UI/Info.hide()
	$UI/Controls.hide()
	$UI/Notice.hide()
	$UI/Complete/Result.text = "%s   /   %d of %d spores   /   Spins %d" % [
		_format_time(), effects.collected.size(), SPORES.size(), spins
	]
	preload("res://scripts/game_progress.gd").complete_level(3)
	walkman_pickup.hide()
	var overlay: ColorRect = $UI/Complete
	overlay.modulate.a = 0.0
	overlay.show()
	var finish_fade := create_tween().set_parallel(true)
	finish_fade.tween_property(overlay, "modulate:a", 1.0, 0.4)
	finish_fade.tween_property($LevelMusic, "volume_db", -24.0, 0.6)
	finish_fade.chain().tween_interval(0.6)
	finish_fade.chain().tween_callback(func(): get_tree().change_scene_to_file("res://levels/walkman_story.tscn"))


func _format_time() -> String:
	var minutes := floori(ride_time / 60.0)
	return "%02d:%05.2f" % [minutes, fmod(ride_time, 60.0)]


func _update_hud() -> void:
	var progress: ProgressBar = $UI/Info/Progress
	var position_progress := clampf(inverse_lerp(130.0, FINAL_GOAL.x, rider.position.x), 0.0, 1.0)
	progress.value = maxf(progress.value, position_progress)
	$UI/Info/Stats.text = "%s    /    %02d/%02d spores    /    Spins %d    /    +%d speed" % [
		_format_time(), effects.collected.size(), SPORES.size(), spins, roundi(rider.speed_bonus)
	]


func _show_notice(message: String) -> void:
	$UI/Notice.text = message
	message_time = 1.4


func _on_rider_landed(point: Vector2, speed: float) -> void:
	effects.burst(point, Color("#ceb49a"), clampf(speed * 0.07, 16.0, 44.0))


func _on_rider_launched(point: Vector2) -> void:
	effects.burst(point, Color("#ffc375"), 64.0)


func _on_spin_landed(point: Vector2) -> void:
	spins += 1
	effects.burst(point - Vector2(0, 20), effects.SPIN_COLOR, 49.0)
	_show_notice("Clean 360")

func _unhandled_input(event: InputEvent) -> void:
	if not Engine.is_editor_hint() and event.is_action_pressed("restart"):
		get_tree().reload_current_scene()


func _begin_final_challenge() -> void:
	final_challenge = true
	rider.set_physics_process(true)
	rider.velocity = Vector2(260, 0)
	rider.roll_speed = 260.0
	rider.get_node("Visuals").rotation = 0.0
	rider.get_node("Camera2D").zoom = Vector2(1.15, 1.15)
	$UI/Controls.show()
	_show_notice("Reto final: salta los huecos y esquiva la roca · Final challenge")
	message_time = 5.0

func _pendulum_position() -> Vector2:
	return Vector2(13220, 24) + Vector2(sin(pendulum_time * 2.2) * 105.0, 120.0 + cos(pendulum_time * 2.2) * 28.0)

func _draw() -> void:
	# EN: Use the original swamp and mushroom art with the original Level 1 rock ledges.
	# ES: Usa el arte original del pantano y los hongos con las cornisas de roca originales del nivel 1.
	for pit in SWAMP_PITS:
		draw_texture_rect_region(SWAMP, Rect2(pit.x - 32.0, SWAMP_TOP - 14.0, pit.y - pit.x + 64.0, 138.0),
			SWAMP_REGION, Color.WHITE, false, true)
	for section in FINAL_ROAD:
		draw_terrain_ridge(PackedVector2Array(section), LONG_LEDGE, 310.0)
	var stone := _pendulum_position()
	draw_line(Vector2(13220, -20), stone, INK, 8.0, true)
	draw_circle(stone, 27.0, INK)
	draw_circle(stone, 22.0, Color("#827989"))
	draw_line(stone + Vector2(-12, -6), stone + Vector2(8, 8), Color("#c7b299"), 3.0, true)
	draw_line(FINAL_GOAL + Vector2(0, -120), FINAL_GOAL, Color("#e9d4a6"), 5.0, true)
	draw_colored_polygon(PackedVector2Array([FINAL_GOAL + Vector2(0, -120), FINAL_GOAL + Vector2(66, -102), FINAL_GOAL + Vector2(0, -83)]), Color("#e9b06c"))
	var grain := RandomNumberGenerator.new()
	grain.seed = 286
	for index in range(TRAIL.size()):
		var ridge := PackedVector2Array(TRAIL[index])
		draw_terrain_ridge(ridge, LONG_LEDGE, 310.0)
		if index in [0, 2, 3]:
			var tip := ridge[-1]
			for arrow in range(3):
				var marker := tip.lerp(ridge[-2], 0.15 + arrow * 0.19) + Vector2(0, -15)
				draw_polyline(PackedVector2Array([
					marker + Vector2(-7, -6), marker, marker + Vector2(-7, 6)
				]), Color("#ffc284"), 3.0, true)
	draw_terrain_ridge(PackedVector2Array([UPPER_LEFT, UPPER_RIGHT]), SHORT_LEDGE, 310.0)
	for cap in BOUNCE_CAPS:
		var center: Vector2 = cap.center
		var glow: Color = cap.glow
		draw_mushroom(center - Vector2(0, cap.width * 0.08), cap.width, glow.lightened(0.6))
		draw_line(center - Vector2(cap.width * 0.5, 0), center + Vector2(cap.width * 0.5, 0),
			Color(glow, 0.44), 2.5, true)
		draw_arc(center, 13.0, PI * 1.18, PI * 1.82, 8, glow, 3.0, true)
	for bank in SPIKE_BANKS:
		var strip := Rect2(bank.x - 4.0, bank.y - 6.0, bank.z + 8.0, 8.0)
		draw_rect(strip, Color("#43323e"))
		draw_line(strip.position, strip.position + Vector2(strip.size.x, 0), Color("#ffa660"), 2.0, true)
		for crystal in _spike_shapes(bank):
			draw_colored_polygon(crystal, Color("#7588e5"))
			draw_colored_polygon(PackedVector2Array([crystal[0], crystal[1], crystal[0].lerp(crystal[2], 0.5)]),
				Color("#d7bdff"))
			draw_polyline(crystal + PackedVector2Array([crystal[0]]), INK, 2.4, true)


# EN: Bend the Level 1 ledge texture along the existing rideable ridge.
# ES: Adapta la textura de las cornisas del nivel 1 al perfil transitable existente.
func draw_terrain_ridge(ridge: PackedVector2Array, region: Rect2, surface_y: float) -> void:
	var texture_size := LEVEL_ONE_TERRAIN.get_size()
	var start_x := ridge[0].x
	var width := ridge[-1].x - start_x
	var top := (region.position.y - surface_y) * 0.58
	var bottom := (region.end.y - surface_y) * 0.58
	var top_v := region.position.y / texture_size.y
	var bottom_v := region.end.y / texture_size.y
	for index in range(ridge.size() - 1):
		var left := ridge[index]
		var right := ridge[index + 1]
		var left_u := lerpf(region.position.x, region.end.x, (left.x - start_x) / width) / texture_size.x
		var right_u := lerpf(region.position.x, region.end.x, (right.x - start_x) / width) / texture_size.x
		var corners := PackedVector2Array([left + Vector2(0, top), right + Vector2(0, top),
			right + Vector2(0, bottom), left + Vector2(0, bottom)])
		var uvs := PackedVector2Array([Vector2(left_u, top_v), Vector2(right_u, top_v),
			Vector2(right_u, bottom_v), Vector2(left_u, bottom_v)])
		draw_polygon(corners, PackedColorArray([Color.WHITE]), uvs, LEVEL_ONE_TERRAIN)


# EN: Align the reused mushroom cap to its contact point.
# ES: Alinea el sombrero reutilizado con su punto de contacto.
func draw_mushroom(center: Vector2, width: float, tint: Color) -> void:
	var scale_factor := width / 510.0
	draw_texture_rect_region(MUSHROOM,
		Rect2(center - Vector2(525.0, 115.0) * scale_factor, MUSHROOM_REGION.size * scale_factor),
		MUSHROOM_REGION, tint, false, true)

func _fail_ride() -> void:
	if finished or failure_screen.active:
		return
	failure_screen.show_failure(func(): get_tree().reload_current_scene())

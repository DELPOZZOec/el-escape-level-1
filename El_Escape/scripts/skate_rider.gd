# EN: Controls skating momentum, landings, and one aerial spin per jump.
# ES: Controla el impulso de la tabla, los aterrizajes y un giro aéreo por salto.
extends CharacterBody2D

signal landed(point: Vector2, speed: float)
signal launched(point: Vector2)
signal spin_landed(point: Vector2)

const RIDING := preload("res://assets/zeta/skateboard/riding.png")
const OLLIE := preload("res://assets/zeta/skateboard/ollie.png")
const LANDING := preload("res://assets/zeta/skateboard/landing.png")

const BASE_SPEED := 540.0
const SPORE_BOOST := 7.0
const PUSH := 850.0
const BRAKE := 1400.0
const GRAVITY := 1420.0
const OLLIE_SPEED := 520.0
const SPIN_DURATION := 0.29

@onready var pose: Sprite2D = $Visuals/Pose
@onready var camera: Camera2D = $Camera2D

var roll_speed := 0.0
var speed_bonus := 0.0
var jump_buffer := 0.0
var coyote_time := 0.0
var ignore_floor := false
var airtime := 0.0
var landing_time := 0.0
var spin_time := 0.0
var spinning := false
var facing := 1.0


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.physical_keycode == KEY_X and event.pressed and not event.echo:
		if is_physics_processing() and not is_on_floor() and not spinning and airtime > 0.0:
			spinning = true


func _physics_process(delta: float) -> void:
	# EN: Ignore stale floor data after an automatic mushroom launch.
	# ES: Ignora el contacto anterior al ser lanzado por un hongo.
	var grounded := is_on_floor() and not ignore_floor
	ignore_floor = false
	var direction := Input.get_axis("move_left", "move_right")
	var grade := get_floor_normal().x if grounded else 0.0
	var top_speed := BASE_SPEED + speed_bonus
	if direction != 0.0:
		var acceleration := BRAKE if roll_speed * direction < 0.0 else PUSH
		roll_speed = move_toward(roll_speed, direction * top_speed,
			acceleration * delta * (1.0 if grounded else 0.55))
	elif grounded:
		roll_speed = move_toward(roll_speed, 0.0, 190.0 * delta)
	roll_speed = clampf(roll_speed + grade * 350.0 * delta, -top_speed, top_speed)
	if absf(roll_speed) > 35.0:
		facing = signf(roll_speed)

	# EN: Remember early jumps briefly and allow an ollie just after the edge.
	# ES: Guarda los saltos anticipados y permite saltar justo al salir de un borde.
	coyote_time = 0.10 if grounded else maxf(0.0, coyote_time - delta)
	jump_buffer = 0.13 if Input.is_action_just_pressed("jump") else maxf(0.0, jump_buffer - delta)
	velocity.x = roll_speed
	velocity.y = maxf(0.0, velocity.y) + GRAVITY * delta if grounded else velocity.y + GRAVITY * delta
	if jump_buffer > 0.0 and coyote_time > 0.0:
		velocity.y = -OLLIE_SPEED
		jump_buffer = 0.0
		coyote_time = 0.0
	var impact_speed := velocity.y
	move_and_slide()

	landing_time = maxf(0.0, landing_time - delta)
	if not is_on_floor():
		airtime += delta
		if spinning:
			spin_time = minf(SPIN_DURATION, spin_time + delta)
	else:
		if airtime > 0.08:
			landing_time = 0.14
			landed.emit(position, impact_speed)
			if spinning and spin_time >= SPIN_DURATION:
				spin_landed.emit(position)
		airtime = 0.0
		spinning = false
		spin_time = 0.0
		_check_mushroom()

	var airborne := not is_on_floor() or ignore_floor
	var lean := get_floor_angle() * signf(get_floor_normal().x)
	if airborne:
		lean = clampf(velocity.y * 0.00058, -0.27, 0.30)
	_update_pose(delta, airborne, lean)
	_update_camera(delta)


# EN: Each spore raises the speed limit and gives a small forward kick.
# ES: Cada espora aumenta el límite de velocidad y da un impulso hacia delante.
func collect_spore() -> void:
	speed_bonus += SPORE_BOOST
	if absf(roll_speed) > 25.0:
		roll_speed += signf(roll_speed) * SPORE_BOOST


# EN: Follow the relay rails while the finale supplies movement instead of player input.
# ES: Sigue los rieles mientras el final controla el movimiento en lugar del jugador.
func follow_finale(point: Vector2, motion: Vector2, on_deck: bool, delta: float,
		loop_focus := Vector2.INF) -> void:
	position = point
	velocity = motion
	roll_speed = motion.x
	facing = 1.0
	spinning = false
	landing_time = 0.0
	var lean := motion.angle() if on_deck else clampf(motion.angle(), -0.74, 0.74)
	_update_pose(delta, not on_deck, lean)
	if loop_focus == Vector2.INF:
		_update_camera(delta)
	else:
		camera.offset = camera.offset.lerp(loop_focus - camera.get_screen_center_position() + camera.offset,
			1.0 - exp(-7.0 * delta))
	camera.zoom = camera.zoom.lerp(Vector2(0.92, 0.92), 1.0 - exp(-2.6 * delta))


# EN: Show the next landing while looking ahead along the road.
# ES: Muestra el siguiente aterrizaje y mira hacia delante por el camino.
func _update_camera(delta: float) -> void:
	var ease_camera := 1.0 - exp(-4.0 * delta)
	var look_ahead := clampf(roll_speed, -500.0, 720.0)
	camera.offset.x = lerpf(camera.offset.x, 115.0 + look_ahead * 0.27, ease_camera)
	camera.offset.y = lerpf(camera.offset.y, -75.0 + clampf(velocity.y * 0.12, -65.0, 70.0), ease_camera)


# EN: A mushroom feeds its launch speed into the next physics frame.
# ES: El hongo aplica su impulso durante el siguiente cuadro de física.
func _check_mushroom() -> void:
	for index in range(get_slide_collision_count()):
		var contact := get_slide_collision(index)
		var surface := contact.get_collider()
		if contact.get_normal().y < -0.7 and surface.has_meta("launch_speed"):
			velocity.y = -float(surface.get_meta("launch_speed"))
			roll_speed = (BASE_SPEED + speed_bonus) * facing
			jump_buffer = 0.0
			coyote_time = 0.0
			ignore_floor = true
			launched.emit(position)
			break


# EN: Anchor all three poses at the wheels and foreshorten the aerial spin.
# ES: Ancla las tres poses en las ruedas y estrecha la silueta durante el giro.
func _update_pose(delta: float, airborne: bool, lean: float) -> void:
	var target := OLLIE if airborne else (LANDING if landing_time > 0.0 else RIDING)
	if pose.texture != target:
		pose.texture = target
		pose.scale = Vector2.ONE * (82.0 / target.get_height())
		pose.position = Vector2(0, -41.0)
	var spin_width := cos(spin_time / SPIN_DURATION * TAU) if spinning else 1.0
	$Visuals.scale.x = signf(spin_width) * maxf(0.14, absf(spin_width)) * facing
	$Visuals.rotation = lerp_angle($Visuals.rotation, lean, 1.0 - exp(-13.0 * delta))
	queue_redraw()


# EN: The wind streaks grow with speed and follow the rider through the loop.
# ES: Las estelas crecen con la velocidad y siguen al patinador por el bucle.
func _draw() -> void:
	var intensity := smoothstep(550.0, 1050.0, velocity.length())
	if intensity <= 0.0:
		return
	var trail := -velocity.normalized()
	var side := trail.orthogonal()
	var center := Vector2(0, -34)
	for index in 5:
		var start := center + trail * (33.0 + index * 8.0) + side * (index - 2) * 12.0
		var length := (48.0 + index * 9.0) * intensity
		draw_line(start, start + trail * length, Color(0.68, 1.0, 0.91, intensity * 0.52), 2.0, true)

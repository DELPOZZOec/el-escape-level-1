# EN: Shared player controller for both levels. Handles movement, poses, ledges, and star powers.
# ES: Controlador del jugador para ambos niveles. Gestiona el movimiento, las poses, los bordes y la mejora de la estrella.
extends CharacterBody2D

const IDLE_TEXTURE = preload("res://assets/zeta/actions/idle.tres")
const RUN_TEXTURE = preload("res://assets/zeta/run.png")
const JUMP_TEXTURE = preload("res://assets/zeta/actions/jump.tres")
const FALL_TEXTURE = preload("res://assets/zeta/actions/fall.tres")
const HANG_TEXTURE = preload("res://assets/zeta/actions/hang.tres")

const STAR_DURATION := 15.0
const TINY_SCALE := 0.5
var star_time_left := 0.0
var is_tiny := false
@onready var body_shape: CollisionShape2D = $CollisionShape2D
@onready var normal_shape: RectangleShape2D = body_shape.shape
@onready var tiny_shape: RectangleShape2D = normal_shape.duplicate()

# EN: Size the separate tiny hitbox without modifying the normal hitbox resource.
# ES: Ajusta la caja de colisión pequeña sin modificar el recurso de tamaño normal.
func _ready() -> void:
	tiny_shape.size = normal_shape.size * TINY_SCALE
	speed = normal_move_speed

@onready var normal_camera_zoom: Vector2 = $Camera2D.zoom


# EN: Choose the sprite and facing direction from the current movement or ledge state.
# ES: Elige el sprite y su orientación según el movimiento o el estado de escalada.
func _process(_delta: float) -> void:
	var sprite = $Sprite2D
	if ledge_hanging or ledge_climbing:
		if not is_equal_approx(ledge_climb_target.x, global_position.x):
			sprite.flip_h = ledge_climb_target.x < global_position.x
	elif not is_zero_approx(velocity.x):
		sprite.flip_h = velocity.x < 0.0
	if ledge_hanging or ledge_climbing:
		sprite.texture = HANG_TEXTURE
		sprite.position = Vector2(-19 if sprite.flip_h else 19, -2.5)
	else:
		sprite.position = Vector2.ZERO
		if not is_on_floor():
			sprite.texture = JUMP_TEXTURE if velocity.y < 0 else FALL_TEXTURE
		else:
			sprite.texture = RUN_TEXTURE if not is_zero_approx(velocity.x) else IDLE_TEXTURE
	# EN: Normalize pose sizes so switching textures keeps the character proportions consistent.
	# ES: Ajusta el tamaño de cada pose para mantener las proporciones al cambiar de textura.
	var visual_height = 50.0
	if sprite.texture == JUMP_TEXTURE:
		visual_height = 64.0
	elif sprite.texture == FALL_TEXTURE:
		visual_height = 56.0
	if sprite.texture == JUMP_TEXTURE or sprite.texture == FALL_TEXTURE:
		sprite.position.y = -(visual_height - 50.0) * 0.5
	var size_factor := TINY_SCALE if is_tiny else 1.0
	sprite.position = sprite.position * size_factor + body_shape.position
	sprite.scale = Vector2.ONE * (visual_height * size_factor / sprite.texture.get_height())

# EN: Hanging and climbing use separate targets so the character clears the wall before moving inward.
# ES: La posición de agarre y la de subida son distintas para que el personaje supere la pared antes de avanzar.
var ledge_hanging = false
var ledge_climbing = false
var ledge_climb_target = Vector2.ZERO
var ledge_hang_target := Vector2.ZERO
var climb_start := Vector2.ZERO
var climb_elapsed := 0.0
var jump_buffer := 0.0
@export var fall_limit := 1050.0
@onready var spawn_position := global_position

# EN: Each level can override star jump strength in the Inspector.
# ES: Cada nivel puede ajustar la fuerza del salto con estrella desde el inspector.
@export var star_jump_velocity := -500.0
@export var normal_move_speed := 220.0
@export var boosted_move_speed := 420.0
var speed = 220.0
var jump_velocity = -500.0

const NORMAL_SPEED = 220.0
const NORMAL_JUMP = -500.0
const BOOST_SPEED = 420.0


const GRAVITY = 1200.0
const JUMP_CUT = 0.5

# EN: Update the boost before movement and briefly remember jump presses made before landing.
# ES: Actualiza la mejora antes de moverse y guarda brevemente los saltos pulsados antes de aterrizar.
func _physics_process(delta):
	_update_star_boost(delta)
	jump_buffer = maxf(jump_buffer - delta, 0.0)
	if Input.is_action_just_pressed("jump"):
		jump_buffer = 0.14
	# EN: Ease into the handhold. Jump begins the climb from the current position.
	# ES: Suaviza la llegada al borde. Al pulsar salto, la subida empieza desde la posición actual.
	if ledge_hanging:
		global_position = global_position.lerp(ledge_hang_target, 1.0 - exp(-30.0 * delta))
		if jump_buffer > 0.0:
			jump_buffer = 0.0
			ledge_hanging = false
			ledge_climbing = true
			climb_start = global_position
			climb_elapsed = 0.0
		return
	# EN: Rise outside the wall first, then pull onto the platform.
	# ES: Primero sube por fuera de la pared y luego se desplaza sobre la plataforma.
	if ledge_climbing:
		climb_elapsed += delta
		var rise := smoothstep(0.0, 0.18, climb_elapsed)
		var pull := smoothstep(0.18, 0.32, climb_elapsed)
		global_position = Vector2(
			lerpf(climb_start.x, ledge_climb_target.x, pull),
			lerpf(climb_start.y, ledge_climb_target.y, rise)
		)
		if climb_elapsed >= 0.32:
			ledge_climbing = false
		return
	if not is_on_floor():
		velocity.y += GRAVITY * delta

	var direction = Input.get_axis("move_left", "move_right")

	if direction != 0:
		velocity.x = direction * speed
	else:
		velocity.x = move_toward(velocity.x, 0, speed)

	if is_on_floor() and jump_buffer > 0.0:
		velocity.y = jump_velocity
		jump_buffer = 0.0

	# EN: Releasing jump early cuts upward speed for a shorter jump.
	# ES: Soltar el botón de salto antes de tiempo reduce la velocidad ascendente y acorta el salto.
	if Input.is_action_just_released("jump") and velocity.y < 0:
		velocity.y *= JUMP_CUT
	# EN: Let the current level decide how to respawn the player.
	# ES: Deja que el nivel actual decida cómo reaparece el jugador.
	if global_position.y > fall_limit:
		get_parent().respawn_player()
		return
	move_and_slide()
	# EN: After landing, read launch_speed from the surface. Side collisions never trigger a bounce.
	# ES: Al aterrizar, lee launch_speed de la superficie. Los choques laterales no provocan rebotes.
	if is_on_floor():
		for index in range(get_slide_collision_count()):
			var contact := get_slide_collision(index)
			if contact.get_normal().y < -0.7 and contact.get_collider().has_meta("launch_speed"):
				velocity.y = -float(contact.get_collider().get_meta("launch_speed"))
				break
	# EN: Check ledge markers while airborne. Match the grab distance to the current hitbox width.
	# ES: Comprueba los marcadores de borde en el aire. Ajusta la distancia de agarre a la caja de colisión actual.
	if Input.is_action_pressed("grab_ledge") and not is_on_floor():
		for ledge in get_tree().get_nodes_in_group("climbable_ledge"):
			var offset = global_position - ledge.global_position
			var grab_direction: float = ledge.get_meta("grab_direction", 1.0)
			var approach_x = offset.x * grab_direction
			var half_width := (body_shape.shape as RectangleShape2D).size.x * 0.5
			if approach_x >= -half_width - 24.0 and approach_x <= -half_width + 1.0 and offset.y >= -12.0 and offset.y <= 51.0:
				ledge_hang_target = ledge.global_position + Vector2(-(half_width + 1.0) * grab_direction, 24.0 - body_shape.position.y)
				ledge_climb_target = ledge.global_position + Vector2(32 * grab_direction, -26)
				velocity = Vector2.ZERO
				ledge_hanging = true
				break


# EN: Start the timed speed boost. The physics update applies the smaller hitbox.
# ES: Inicia la mejora temporal de velocidad. La actualización de física aplica la caja de colisión pequeña.
func activate_star_boost() -> void:
	star_time_left = STAR_DURATION
	speed = boosted_move_speed
	jump_velocity = star_jump_velocity


# EN: Restore normal speed at expiry, but wait for headroom before growing.
# ES: Restaura la velocidad normal al agotarse el tiempo, pero espera a tener espacio antes de crecer.
func _update_star_boost(delta: float) -> void:
	if star_time_left > 0.0:
		star_time_left = maxf(star_time_left - delta, 0.0)
		if star_time_left > 0.0:
			_set_tiny(true)
			return
	speed = normal_move_speed
	jump_velocity = NORMAL_JUMP
	if is_tiny and not ledge_hanging and not ledge_climbing and _has_room_to_grow():
		_set_tiny(false)


# EN: Test the normal hitbox against nearby geometry. A small upward offset avoids counting the floor.
# ES: Prueba la caja de tamaño normal contra la geometría cercana. Un pequeño desplazamiento hacia arriba evita detectar el suelo.
func _has_room_to_grow() -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = normal_shape
	query.transform = global_transform.translated(Vector2.UP * 0.25)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


# EN: Swap the hitbox and offset it so the feet stay in place.
# ES: Cambia la caja de colisión y ajusta su posición para que los pies no se muevan.
func _set_tiny(tiny: bool) -> void:
	if tiny == is_tiny:
		return
	is_tiny = tiny
	body_shape.shape = tiny_shape if tiny else normal_shape
	body_shape.position.y = (normal_shape.size.y - tiny_shape.size.y) * 0.5 if tiny else 0.0


# EN: Clear the boost and ledge state when a level resets the player.
# ES: Borra la mejora y el estado de escalada cuando el nivel reinicia al jugador.
func reset_star_boost() -> void:
	ledge_hanging = false
	ledge_climbing = false
	jump_buffer = 0.0
	star_time_left = 0.0
	speed = normal_move_speed
	jump_velocity = NORMAL_JUMP

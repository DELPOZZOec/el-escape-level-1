# EN: Controls the Level 2 prototype. Each mushroom sets its bounce strength in launch_speed metadata.
# ES: Controla el prototipo del nivel 2. Cada hongo define su fuerza de rebote con el metadato launch_speed.
extends Node2D

const NEXT_LEVEL := "res://levels/skate_trail.tscn"
const FAILURE_SCREEN = preload("res://scripts/failure_screen.gd")
var failure_screen: CanvasLayer

var complete := false
var dying := false
var respawn_grace := 0.0
var death_count := 0
var death_elapsed := 0.0
var death_origin := Vector2.ZERO
var skeleton: Sprite2D
var checkpoint_position := Vector2(430, 765)
var checkpoint_height := 500.0
var checkpoint_index := 0
var chase_active := false
const INITIAL_CAMERA_SPEED := 60.0
var chase_speed := INITIAL_CAMERA_SPEED
var camera_y := 500.0
const CAMERA_ACCELERATION := 3.5
const MAX_CAMERA_SPEED := 160.0

func _ready() -> void:
	var music: AudioStreamWAV = $LevelMusic.stream.duplicate()
	music.loop_end = roundi(music.get_length() * music.mix_rate)
	music.loop_mode = AudioStreamWAV.LOOP_FORWARD
	$LevelMusic.stream = music
	$LevelMusic.play()
	failure_screen = FAILURE_SCREEN.new()
	add_child(failure_screen)
	var camera: Camera2D = $Player/Camera2D
	camera.zoom = Vector2.ONE
	camera.position_smoothing_enabled = false
	skeleton = Sprite2D.new()
	skeleton.name = "ShockSkeleton"
	skeleton.texture = load("res://assets/zeta/electrocuted.png")
	if skeleton.texture:
		skeleton.scale = Vector2.ONE * (72.0 / skeleton.texture.get_height())
	skeleton.visible = false
	$Player.add_child(skeleton)
	_update_camera()

func _update_camera() -> void:
	# Hold both axes fixed: the player can use the entire horizontal arena.
	$Player/Camera2D.offset = Vector2(600.0 - $Player.global_position.x, camera_y - $Player.global_position.y)
	$Player/Camera2D.force_update_scroll()

func _physics_process(delta: float) -> void:
	if complete:
		return
	respawn_grace = maxf(respawn_grace - delta, 0.0)
	if dying:
		death_elapsed += delta
		$Player.position = death_origin + Vector2(sin(death_elapsed * 85.0) * 2.5, cos(death_elapsed * 71.0) * 1.5)
		skeleton.visible = int(death_elapsed / 0.12) % 2 == 0
		$Player/Sprite2D.visible = not skeleton.visible
		$UI/ShockFlash.color.a = maxf(0.0, 0.10 - death_elapsed * 0.25)
		if death_elapsed >= 0.72:
			respawn_player()
		return
	$Player.global_position.x = clampf($Player.global_position.x, 70.0, 1130.0)
	# Safe floor and fixed camera until the player leaves the first mushroom.
	if not chase_active and $Player.global_position.y < 520.0:
		chase_active = true
	if chase_active:
		chase_speed = minf(chase_speed + CAMERA_ACCELERATION * delta, MAX_CAMERA_SPEED)
		camera_y -= chase_speed * delta
		# Keep fast climbers visible without allowing the camera to move downward.
		camera_y = minf(camera_y, $Player.global_position.y + 250.0)
	_update_camera()
	for index in range($Player.get_slide_collision_count()):
		var hit = $Player.get_slide_collision(index)
		var island = hit.get_collider()
		if hit.get_normal().y < -0.7 and island.has_meta("checkpoint") and island.get_meta("checkpoint"):
			var number := int(str(island.name).trim_prefix("Step"))
			if number > checkpoint_index:
				checkpoint_index = number
				checkpoint_position = island.global_position + Vector2(0, -40)
				checkpoint_height = checkpoint_position.y - 100.0
	# Touching the rising bottom edge kills the player; no such check in safe zone.
	var half_height: float = get_viewport_rect().size.y * 0.5 / $Player/Camera2D.zoom.y
	if chase_active and $Player.global_position.y + 25.0 >= camera_y + half_height:
		respawn_player()

func electrocute_player() -> void:
	if dying or complete or respawn_grace > 0.0:
		return
	dying = true
	death_count += 1
	death_elapsed = 0.0
	death_origin = $Player.position
	$Player.velocity = Vector2.ZERO
	$Player.set_physics_process(false)
	$Player.set_process(false)
	skeleton.visible = true
	$Player/Sprite2D.hide()
	$UI/ShockFlash.color.a = 0.10

func respawn_player() -> void:
	if complete or failure_screen.active:
		return
	failure_screen.show_failure(_reset_player)

func _reset_player() -> void:
	dying = false
	respawn_grace = 1.2
	$Player.set_physics_process(true)
	$Player.set_process(true)
	$Player/Sprite2D.show()
	if skeleton:
		skeleton.hide()
	$UI/ShockFlash.color.a = 0.0
	$Player.global_position = checkpoint_position
	$Player.velocity = Vector2.ZERO
	$Player.reset_star_boost()
	chase_active = false
	chase_speed = INITIAL_CAMERA_SPEED
	camera_y = checkpoint_height
	_update_camera()
	$Player/Camera2D.reset_smoothing()


# EN: Entering the ship trigger completes the climb and stops player movement.
# ES: Entrar en la zona de la nave completa la subida y detiene al jugador.
func _on_skateboard_body_entered(body: Node2D) -> void:
	if body != $Player or complete:
		return
	complete = true
	$Player.velocity = Vector2.ZERO
	$Player.set_physics_process(false)
	$Skateboard/Board.scale *= 1.15
	$UI/Complete.show()
	create_tween().tween_property($LevelMusic, "volume_db", -24.0, 0.4)
	var choices = preload("res://scripts/level_choices.gd").new()
	add_child(choices)
	choices.show_choices(2, "res://levels/skate_story.tscn")


# EN: R restarts the climb from the first mushroom.
# ES: R reinicia la subida desde el primer hongo.
func _unhandled_input(event: InputEvent) -> void:
	if not complete and event.is_action_pressed("restart"):
		get_tree().reload_current_scene()

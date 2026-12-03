extends Node2D

const FAILURE_SCREEN = preload("res://scripts/failure_screen.gd")
var failure_screen: CanvasLayer

# EN: Controls the Level 1 prototype, its hazards, and the handoff to Level 2.
# ES: Controla el prototipo del nivel 1, sus peligros y la transición al nivel 2.
const NEXT_LEVEL := "res://levels/relay.tscn"

var boost_time_left = 0.0
var boost_active = false
var final_challenge_active = false
var level_complete = false
var final_view_active = false
var final_camera_restored = false
var final_camera_tween: Tween
@onready var default_camera_offset: Vector2 = $Player/Camera2D.offset

# EN: Duplicate the music stream before setting loop points for this level.
# ES: Duplica la pista de música antes de configurar su repetición para este nivel.
func _ready() -> void:
	failure_screen = FAILURE_SCREEN.new()
	add_child(failure_screen)
	var music: AudioStreamWAV = $LevelMusic.stream.duplicate()
	music.loop_end = roundi(music.get_length() * music.mix_rate)
	music.loop_mode = AudioStreamWAV.LOOP_FORWARD
	$LevelMusic.stream = music
	$LevelMusic.play()


# EN: Restore the camera after a ledge grab and display the remaining star time. A timeout restarts the timed section.
# ES: Restaura la cámara al agarrar el borde y muestra el tiempo de la estrella. Si se agota, reinicia el tramo cronometrado.
func _process(_delta: float) -> void:
	if final_view_active and not level_complete:
		if $Player.ledge_hanging and not final_camera_restored:
			final_camera_restored = true
			if final_camera_tween:
				final_camera_tween.kill()
			final_camera_tween = create_tween().set_parallel(true)
			final_camera_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			final_camera_tween.tween_property($Player/Camera2D, "zoom", $Player.normal_camera_zoom, 0.5)
			final_camera_tween.tween_property($Player/Camera2D, "offset", default_camera_offset, 0.5)
	if boost_active:
		boost_time_left = $Player.star_time_left
		$UI/BoostTimer.text = str(ceili(maxf(boost_time_left, 0.0)))
		$UI/BoostTimer/TimeBar.value = maxf(boost_time_left, 0.0)
		$UI/BoostTimer.add_theme_color_override("font_color", Color("e7a2ff") if boost_time_left <= 5.0 else Color("ffe16a"))

		if boost_time_left <= 0:
			_on_darkflower_body_entered($Player)


# EN: Touching a dangerous flower sends the player back to spawn.
# ES: Tocar una flor peligrosa devuelve al jugador al punto inicial.
func _on_darkflower_body_entered(body: Node2D) -> void:
	if body == $Player:
		respawn_player()


# EN: Swamp water uses the same reset as the dangerous flowers.
# ES: El pantano reinicia el nivel igual que las flores peligrosas.
func _on_pantano_body_entered(body: Node2D) -> void:
	_on_darkflower_body_entered(body)


# EN: Reset the player, pickup, timer, and final challenge so the route can be retried.
# ES: Reinicia al jugador, la estrella, el temporizador y el reto final para volver a intentar el recorrido.
func respawn_player() -> void:
	if level_complete or failure_screen.active:
		return
	failure_screen.show_failure(_reset_player)

func _reset_player() -> void:
	$Player.global_position = $Player.spawn_position
	$Player.velocity = Vector2.ZERO
	$Player.reset_star_boost()
	reset_star_flower()
	reset_boost_timer()


# EN: Start the boost and disable the pickup after the physics signal finishes.
# ES: Activa la mejora y deshabilita la estrella después de que termine la señal de física.
func _on_star_flower_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		body.activate_star_boost()

		boost_time_left = body.star_time_left
		boost_active = true
		$UI/BoostTimer.visible = true
		$UI/BoostTimer.text = "15"
		$UI/BoostTimer/TimeBar.value = 15.0
		$UI/BoostTimer.add_theme_color_override("font_color", Color("ffe16a"))

		$StarFlower.visible = false
		$StarFlower.set_deferred("monitoring", false)


# EN: Make the star available again on the next attempt.
# ES: Vuelve a habilitar la estrella para el siguiente intento.
func reset_star_flower():
	$StarFlower.show()
	$StarFlower.set_deferred("monitoring", true)


# EN: Cancel the current camera animation and clear the timed challenge.
# ES: Cancela la animación de cámara y reinicia el reto cronometrado.
func reset_boost_timer():
	if final_camera_tween:
		final_camera_tween.kill()
	final_view_active = false
	final_camera_restored = false
	$Player/Camera2D.offset = default_camera_offset
	$Player/Camera2D.zoom = $Player.normal_camera_zoom
	final_challenge_active = false
	boost_active = false
	boost_time_left = 0.0
	$UI/BoostTimer.visible = false


# EN: End the timed section and bounce the player if they are falling onto the mushroom.
# ES: Termina el tramo cronometrado y lanza al jugador si cae sobre el hongo.
func _on_launch_mushroom_body_entered(body: Node2D) -> void:
	if body == $Player:
		boost_active = false
		boost_time_left = 0.0
		$UI/BoostTimer.visible = false
		if body.velocity.y > 0:
			body.velocity.y = -1200


# EN: Reaching the upper goal turns off the boost and unlocks the final ledge challenge.
# ES: Al llegar a la meta superior, termina la mejora y se desbloquea el reto final de escalada.
func _on_goal_trigger_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		final_challenge_active = true
		boost_active = false
		boost_time_left = 0.0
		$UI/BoostTimer.visible = false
		body.reset_star_boost()


# EN: A fall in the final section only counts once that challenge is active.
# ES: Una caída en el último tramo solo cuenta cuando el reto final está activo.
func _on_final_fall_body_entered(body: Node2D) -> void:
	if body == $Player and final_challenge_active:
		_on_darkflower_body_entered(body)


# EN: Freeze player movement and play the finish sequence once.
# ES: Detiene al jugador y reproduce la secuencia final una sola vez.
func _on_finish_body_entered(body: Node2D) -> void:
	if body == $Player and final_challenge_active and not level_complete:
		level_complete = true
		$UI/BoostTimer.hide()
		body.velocity = Vector2.ZERO
		body.set_physics_process(false)
		_play_completion_animation()


# EN: After the finish screen appears, Enter opens Level 2 and R reloads Level 1.
# ES: Cuando aparece la pantalla final, Enter abre el nivel 2 y R reinicia el nivel 1.
func _unhandled_input(event: InputEvent) -> void:
	if not $UI/CompletionScreen.visible:
		return
	var key_pressed: bool = event is InputEventKey and event.pressed and not event.echo
	var clicked: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if key_pressed or clicked:
		get_tree().change_scene_to_file("res://levels/gloves_story.tscn")


# EN: Pull the camera back and show the ledge to the left of the player.
# ES: Aleja la cámara y encuadra el borde a la izquierda del jugador.
func _on_final_jump_view_body_entered(body: Node2D) -> void:
	if body != $Player or not final_challenge_active or final_view_active:
		return
	final_view_active = true
	final_camera_tween = create_tween().set_parallel(true)
	final_camera_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	final_camera_tween.tween_property($Player/Camera2D, "zoom", Vector2(1.2, 1.2), 0.6)
	final_camera_tween.tween_property($Player/Camera2D, "offset", Vector2(-160, 0), 0.6)


# EN: Animate the gloves and camera, then fade in the completion art and lower the music.
# ES: Anima los guantes y la cámara, luego muestra la ilustración final y baja el volumen.
func _play_completion_animation() -> void:
	boost_active = false
	if final_camera_tween:
		final_camera_tween.kill()
	$Finish.set_process(false)
	$Finish.set_deferred("monitoring", false)
	var gloves: Sprite2D = $Finish/Gloves
	var screen: Control = $UI/CompletionScreen
	var camera: Camera2D = $Player/Camera2D
	var original_scale: Vector2 = gloves.scale
	var celebration = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	celebration.tween_property(camera, "zoom", $Player.normal_camera_zoom * 1.15, 0.4)
	celebration.parallel().tween_property(camera, "offset", default_camera_offset, 0.4)
	celebration.parallel().tween_property(gloves, "position", gloves.position + Vector2(0, -18), 0.4)
	celebration.parallel().tween_property(gloves, "scale", original_scale * 1.15, 0.4)
	celebration.parallel().tween_property(gloves, "modulate", Color(1.8, 1.5, 1.1, 1), 0.25)
	celebration.tween_property(gloves, "modulate", Color.WHITE, 0.15)
	celebration.tween_interval(0.1)
	celebration.tween_callback(func():
		screen.modulate.a = 0.0
		screen.show()
	)
	celebration.tween_property(screen, "modulate:a", 1.0, 0.3)
	celebration.parallel().tween_property($LevelMusic, "volume_db", -22.0, 0.3)

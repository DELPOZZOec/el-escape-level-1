# EN: Controls the Level 2 prototype. Each mushroom sets its bounce strength in launch_speed metadata.
# ES: Controla el prototipo del nivel 2. Cada hongo define su fuerza de rebote con el metadato launch_speed.
extends Node2D

const NEXT_LEVEL := "res://levels/skate_trail.tscn"

@onready var climb_height: float = $Player.spawn_position.y
var complete := false


# EN: Keep the highest point reached so the camera stays up while the player falls.
# ES: Guarda el punto más alto alcanzado para que la cámara no baje cuando cae el jugador.
func _physics_process(delta: float) -> void:
	if complete:
		return
	climb_height = minf(climb_height, $Player.global_position.y)
	var camera: Camera2D = $Player/Camera2D
	var view_y := lerpf(camera.get_screen_center_position().y,
		climb_height - 38.0, 1.0 - exp(-8.0 * delta))
	camera.offset.y = view_y - $Player.global_position.y
	# EN: Use the viewport height and camera zoom to reset after the player drops below the screen.
	# ES: Usa la altura de la pantalla y el zoom para reiniciar si el jugador cae fuera de la vista.
	if $Player.global_position.y > view_y + get_viewport_rect().size.y * 0.5 / camera.zoom.y + 44.0:
		respawn_player()


# EN: Reset the camera and restore the star along with the player.
# ES: Reinicia la cámara y restaura la estrella junto con el jugador.
func respawn_player() -> void:
	$Player.global_position = $Player.spawn_position
	$Player.velocity = Vector2.ZERO
	$Player.reset_star_boost()
	climb_height = $Player.spawn_position.y
	$Player/Camera2D.offset = Vector2.ZERO
	$Player/Camera2D.reset_smoothing()
	$StarFlower.show()
	$StarFlower.set_deferred("monitoring", true)


# EN: Give the player the speed needed for the wide gap and hide the collected star.
# ES: Da al jugador la velocidad para cruzar el hueco ancho y oculta la estrella recogida.
func _on_star_flower_body_entered(body: Node2D) -> void:
	if body == $Player and $StarFlower.visible:
		$Player.activate_star_boost()
		$StarFlower.hide()
		$StarFlower.set_deferred("monitoring", false)


# EN: Pick up the skateboard on the ship and unlock the descent.
# ES: Recoge la patineta en la nave y desbloquea el descenso.
func _on_ship_body_entered(body: Node2D) -> void:
	if body != $Player or complete:
		return
	complete = true
	$Player.velocity = Vector2.ZERO
	$Player.set_physics_process(false)
	$Ship/BoardingLight.color = Color("#78e6af")
	$Ship/Skateboard.hide()
	$UI/Complete.show()


# EN: A fresh keypress or click continues after the pickup. Before that, R restarts the climb.
# ES: Una nueva pulsación o un clic continúa tras recoger la tabla. Antes, R reinicia la subida.
func _unhandled_input(event: InputEvent) -> void:
	var key_pressed: bool = event is InputEventKey and event.pressed and not event.echo
	var clicked: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if complete and (key_pressed or clicked):
		get_tree().change_scene_to_file(NEXT_LEVEL)
	elif not complete and event.is_action_pressed("restart"):
		get_tree().reload_current_scene()

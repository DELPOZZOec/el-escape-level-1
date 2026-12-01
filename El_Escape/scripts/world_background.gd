# EN: Fits a landscape behind the level and gives it a slow parallax effect.
# ES: Ajusta el paisaje detrás del nivel y le da un efecto de paralaje suave.
extends CanvasLayer

@export_range(0.1, 1.0) var visible_height_ratio := 0.66
@onready var landscape: Sprite2D = $Landscape


func _process(_delta: float) -> void:
	var viewport_size = get_viewport().get_visible_rect().size
	var image_size = landscape.texture.get_size()
	# EN: Frame the upper part of the landscape and leave extra image width for horizontal movement.
	# ES: Encuadra la parte alta del paisaje y deja ancho de sobra para moverlo horizontalmente.
	var cover_scale = maxf(viewport_size.x * 1.15 / image_size.x, viewport_size.y / (image_size.y * visible_height_ratio))
	landscape.scale = Vector2.ONE * cover_scale
	var overflow = image_size * cover_scale - viewport_size
	var camera = get_viewport().get_camera_2d()
	var camera_position = camera.get_screen_center_position() if camera else Vector2(135, 500)
	# EN: Keep drift within the extra image area so the viewport never shows gaps.
	# ES: Limita el desplazamiento al área sobrante de la imagen para que no aparezcan huecos.
	landscape.position.x = -clampf(overflow.x * 0.5 + (camera_position.x - 135.0) * 0.04, 0.0, overflow.x)
	landscape.position.y = -clampf(18.0 + (camera_position.y - 500.0) * 0.035, 0.0, overflow.y)

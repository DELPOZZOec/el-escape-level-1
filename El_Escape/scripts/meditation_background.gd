@tool
extends CanvasLayer

# Keep the sanctuary at the bottom and reveal the sky during the ascent.
@export var start_camera_y: float = 580.0
@export var summit_camera_y: float = -1303.0

func _process(_delta: float) -> void:
	var landscape: Sprite2D = $Landscape
	if landscape.texture == null:
		return
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var image_size: Vector2 = landscape.texture.get_size()
	var cover_scale: float = maxf(viewport_size.x * 1.05 / image_size.x, viewport_size.y / image_size.y)
	landscape.scale = Vector2.ONE * cover_scale
	var overflow: Vector2 = (image_size * cover_scale - viewport_size).max(Vector2.ZERO)
	var camera: Camera2D = get_viewport().get_camera_2d()
	var camera_position: Vector2 = camera.get_screen_center_position() if camera else Vector2(430, start_camera_y)
	var ascent: float = clampf((start_camera_y - camera_position.y) / (start_camera_y - summit_camera_y), 0.0, 1.0)
	landscape.position = Vector2(-clampf(overflow.x * 0.5 + (camera_position.x - 430.0) * 0.04, 0.0, overflow.x), -overflow.y * (1.0 - ascent))

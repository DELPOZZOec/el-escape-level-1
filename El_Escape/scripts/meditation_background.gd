@tool
extends CanvasLayer

# The original sanctuary stays at the base; tiled twilight continues beyond it.
@export var start_camera_y: float = 500.0
@export var summit_camera_y: float = -10540.0
var sky_tiles: Array[Sprite2D] = []

func _ready() -> void:
	var sky: Texture2D = load("res://assets/backgrounds/upper_sky.png")
	for index in range(20):
		var tile := Sprite2D.new()
		tile.texture = sky
		tile.centered = false
		tile.z_index = -1
		add_child(tile)
		sky_tiles.append(tile)

func _process(_delta: float) -> void:
	var landscape: Sprite2D = $Landscape
	if landscape.texture == null:
		return
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var image_size: Vector2 = landscape.texture.get_size()
	var cover_scale: float = maxf(viewport_size.x * 1.05 / image_size.x, viewport_size.y / image_size.y)
	landscape.scale = Vector2.ONE * cover_scale
	var camera: Camera2D = get_viewport().get_camera_2d()
	var camera_position: Vector2 = camera.get_screen_center_position() if camera else Vector2(600, start_camera_y)
	var rise: float = maxf(0.0, start_camera_y - camera_position.y) * 0.64
	landscape.position = Vector2(-(image_size.x * cover_scale - viewport_size.x) * 0.5, viewport_size.y - image_size.y * cover_scale + rise)
	for index in range(sky_tiles.size()):
		var tile := sky_tiles[index]
		if tile.texture == null:
			continue
		var tile_scale: float = viewport_size.x * 1.05 / tile.texture.get_width()
		var tile_height: float = tile.texture.get_height() * tile_scale
		tile.scale = Vector2.ONE * tile_scale
		tile.position = Vector2(landscape.position.x, landscape.position.y - (index + 1) * (tile_height - 1.0))

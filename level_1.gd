extends Node2D

@onready var player = $Player
@onready var btn_back = $CanvasLayer/BtnBack
@onready var tilemap = $TileMapLayer

var _cached_textures: Array[ImageTexture] = []
var _cached_fps: float = 8.0
var _cached_frames: int = 0

# ── Atlas coords for terrain type 1 (stone + grass) ──────────────────────────
const TL = Vector2i(1, 0) # top-left corner
const T = Vector2i(2, 0) # top edge
const TR = Vector2i(3, 0) # top-right corner
const L = Vector2i(1, 1) # left edge
const C = Vector2i(2, 1) # center fill
const R = Vector2i(3, 1) # right edge
const BL = Vector2i(1, 2) # bottom-left corner
const B = Vector2i(2, 2) # bottom edge
const BR = Vector2i(3, 2) # bottom-right corner
const SRC = 0

func _ready():
	btn_back.pressed.connect(_on_btn_back_pressed)
	_build_tileset()
	_build_level()
	if _cached_frames > 0:
		player.set_frames(_cached_frames, _cached_textures, _cached_fps)

func setup(textures: Array[ImageTexture], fps: float, num_frames: int):
	_cached_textures = textures
	_cached_fps = fps
	_cached_frames = num_frames

# ── TileSet creation ─────────────────────────────────────────────────────────
func _build_tileset():
	var tileset := TileSet.new()
	tileset.tile_size = Vector2i(16, 16)
	tileset.add_physics_layer()
	tileset.set_physics_layer_collision_layer(0, 1)
	tileset.set_physics_layer_collision_mask(0, 1)

	var atlas := TileSetAtlasSource.new()
	atlas.texture = load("res://Assets/Terrain/Terrain (16x16).png")
	atlas.texture_region_size = Vector2i(16, 16)

	# Los tiles deben crearse ANTES de añadir el atlas, pero las colisiones
	# se configuran DESPUÉS de add_source(), cuando TileData ya tiene el physics layer.
	for coord in [TL, T, TR, L, C, R, BL, B, BR]:
		atlas.create_tile(coord)

	tileset.add_source(atlas, SRC) # ← añadir primero para que TileData tenga el physics layer

	var collision := PackedVector2Array([
		Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)
	])
	for coord in [TL, T, TR, L, C, R, BL, B, BR]:
		var td := atlas.get_tile_data(coord, 0)
		td.add_collision_polygon(0)
		td.set_collision_polygon_points(0, 0, collision)

	tilemap.tile_set = tileset

# ── Level layout ─────────────────────────────────────────────────────────────
func _build_level():
	# Main ground
	_fill_rect(-25, 6, 25, 9)
	# Left wall (connected to ground)
	_fill_rect(-25, -14, -24, 5)
	# Right wall (connected to ground)
	_fill_rect(24, -14, 25, 5)

	# ── Floating platforms (make it fun!) ──
	_fill_rect(-18, 2, -13, 3) # low-left
	_fill_rect(10, 0, 16, 1) # low-right
	_fill_rect(-8, -4, -2, -3) # mid-center-left
	_fill_rect(3, -4, 7, -3) # mid-center-right
	_fill_rect(-14, -8, -9, -7) # high-left
	_fill_rect(12, -8, 18, -7) # high-right
	_fill_rect(-3, -12, 3, -11) # top-center

	# Small stepping stones
	_fill_rect(20, 3, 22, 3) # step right
	_fill_rect(-22, 0, -20, 0) # step far-left

func _fill_rect(x1: int, y1: int, x2: int, y2: int):
	for x in range(x1, x2 + 1):
		for y in range(y1, y2 + 1):
			var is_l = (x == x1)
			var is_r = (x == x2)
			var is_t = (y == y1)
			var is_b = (y == y2)
			var ac := C
			if is_t and is_l: ac = TL
			elif is_t and is_r: ac = TR
			elif is_b and is_l: ac = BL
			elif is_b and is_r: ac = BR
			elif is_t: ac = T
			elif is_b: ac = B
			elif is_l: ac = L
			elif is_r: ac = R
			tilemap.set_cell(Vector2i(x, y), SRC, ac)

func _on_btn_back_pressed():
	queue_free()

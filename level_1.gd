extends Node2D

@onready var player = $Player
@onready var btn_back = $CanvasLayer/BtnBack
@onready var tilemap = $TileMapLayer

var _anim_pack = {}
var _parallax_pack = {}
var FruitClass = preload("res://fruit.gd")
var SpikeClass = preload("res://spike.gd")

var lbl_points: Label
var fade_rect: ColorRect
var _score: int = 0
var _is_dying: bool = false
var _player_start_pos: Vector2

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
	_setup_parallax()
	_build_tileset()
	_create_ui()
	_build_level()
	if not _anim_pack.is_empty():
		player.setup_animations(_anim_pack)
	
	_player_start_pos = player.global_position
	_replace_placeholders()

func _create_ui():
	var canvas = $CanvasLayer
	lbl_points = Label.new()
	lbl_points.text = "Puntos: 0"
	var settings = LabelSettings.new()
	settings.font_size = 24
	settings.outline_size = 4
	settings.outline_color = Color.BLACK
	lbl_points.label_settings = settings
	lbl_points.position = Vector2(20, 70)
	canvas.add_child(lbl_points)

	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(fade_rect)

func _replace_placeholders():
	for child in get_children():
		if child is Sprite2D:
			var tex = child.texture
			if tex == null: continue
			var path = tex.resource_path
			
			if child.name.begins_with("Spikes"):
				var s = SpikeClass.new()
				s.texture = tex
				s.position = child.position
				add_child(s)
				child.queue_free()
			elif path.find("Fruits") != -1:
				var f = FruitClass.new()
				f.texture = tex
				f.position = child.position
				f.points = 100
				add_child(f)
				child.queue_free()
	
	# Add a Pineapple in the new tunnel (forces crouch)
	var tunnel_fruit = FruitClass.new()
	var pine_tex = load("res://Assets/Items/Fruits/Pineapple.png")
	if pine_tex:
		tunnel_fruit.texture = pine_tex
		tunnel_fruit.position = Vector2(-2 * 16, 5 * 16 - 8) # y=5 is inside the tunnel gap
		tunnel_fruit.points = 200
		add_child(tunnel_fruit)

func add_points(p: int):
	_score += p
	lbl_points.text = "Puntos: %d" % _score

func kill_player():
	if _is_dying: return
	_is_dying = true
	player.set_physics_process(false)
	
	var tw = create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.5)
	tw.tween_callback(_restart_level)

func _restart_level():
	player.global_position = _player_start_pos
	player.velocity = Vector2.ZERO
	player.set_physics_process(true)
	_is_dying = false
	_score = 0
	lbl_points.text = "Puntos: %d" % _score
	
	for child in get_children():
		if child.has_method("_setup_animation") and not child.visible: # es una fruta recogida
			child.show()
			child.set_deferred("monitoring", true)
			if "collected" in child:
				child.collected = false
	
	var tw = create_tween()
	tw.tween_property(fade_rect, "color:a", 0.0, 0.5)

func get_random_fruit_spawn(player_world_pos: Vector2) -> Vector2:
	var zones = [
		Vector2(-15 * 16, 2 * 16 - 16),
		Vector2(13 * 16, 0 * 16 - 16),
		Vector2(-5 * 16, -4 * 16 - 16),
		Vector2(5 * 16, -4 * 16 - 16),
		Vector2(-11 * 16, -8 * 16 - 16),
		Vector2(15 * 16, -8 * 16 - 16),
		Vector2(0, -12 * 16 - 16),
		Vector2(-2 * 16, 0 * 16 - 16)
	]
	var best = zones[0]
	var best_dist = INF
	
	# "sobre alguna plataforma pero justo donde esté el personaje"
	# Spawns on the platform with the closest X coordinate to the player.
	for z in zones:
		var d = abs(z.x - player_world_pos.x)
		if d < best_dist:
			best_dist = d
			best = z
	return best

func setup(anim_pack: Dictionary, parallax_pack: Dictionary = {}):
	_anim_pack = anim_pack
	_parallax_pack = parallax_pack

func _setup_parallax() -> void:
	if _parallax_pack.is_empty():
		return
	var pb := ParallaxBackground.new()
	add_child(pb)
	move_child(pb, 0)  # behind everything
	for i in _parallax_pack.keys():
		var d = _parallax_pack[i]
		var tex: ImageTexture = d["texture"]
		var pl := ParallaxLayer.new()
		pl.motion_scale = Vector2(d["speed"], 0.2)
		pl.motion_mirroring = Vector2(tex.get_width(), 0)
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_TILE
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pl.add_child(tr)
		pb.add_child(pl)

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

	# Tunnel (forces crouching)
	# Starts at y=2, bottom at y=3. Ground is y=6.
	# Gap is between bottom of y=3 (which is 64px) and top of y=6 (which is 96px). Gap = 32px.
	# Player crouch height = ~25px. Forces crouch perfectly!
	_fill_rect(-5, 0, 1, 3)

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

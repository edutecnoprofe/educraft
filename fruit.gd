extends Area2D

@export var texture: Texture2D
@export var points: int = 100
@export var is_hazard: bool = false
@export var fps: float = 8.0
@export var damage: int = 1
@export var is_healer: bool = false
@export var heal_amount: int = 1

var anim: AnimatedSprite2D
var collected: bool = false

func _ready():
	collision_layer = 8
	collision_mask = 1 # Player defaults to layer 1

	anim = AnimatedSprite2D.new()
	add_child(anim)
	
	if texture != null:
		_setup_animation()
		_setup_collision()
	else:
		var col = CollisionShape2D.new()
		var shape = CircleShape2D.new()
		shape.radius = 12.0
		col.shape = shape
		add_child(col)

	body_entered.connect(_on_body_entered)

func _setup_animation():
	var sf = SpriteFrames.new()
	sf.add_animation("default")
	sf.set_animation_loop("default", true)
	sf.set_animation_speed("default", fps)
	
	var h = texture.get_height()
	var w = texture.get_width()
	var frame_size = h
	if frame_size == 0: return
	var frames = w / frame_size
	
	for i in range(frames):
		var atlas = AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(i * frame_size, 0, frame_size, frame_size)
		sf.add_frame("default", atlas)
		
	anim.sprite_frames = sf
	anim.play("default")

func _setup_collision():
	var h = texture.get_height()
	var w = texture.get_width()
	var frame_size = h
	if frame_size == 0: return

	var img = texture.get_image()
	var frame_img = img.get_region(Rect2(0, 0, frame_size, frame_size))
	var bmp = BitMap.new()
	bmp.create_from_image_alpha(frame_img)
	# 2.0 epsilon para suavizar ligeramente
	var polys = bmp.opaque_to_polygons(Rect2i(0,0,frame_size,frame_size), 2.0)
	
	if polys.size() > 0:
		for p in polys:
			var col = CollisionPolygon2D.new()
			var centered_poly = PackedVector2Array()
			for pt in p:
				centered_poly.append(pt - Vector2(frame_size/2.0, frame_size/2.0))
			col.polygon = centered_poly
			add_child(col)
	else:
		var col = CollisionShape2D.new()
		var shape = CircleShape2D.new()
		shape.radius = frame_size / 2.0
		col.shape = shape
		add_child(col)

func _on_body_entered(body: Node2D):
	if body.name == "Player" and not collected:
		var level = get_parent()
		if is_hazard:
			if level.has_method("damage_player"):
				level.damage_player(damage)
			elif level.has_method("kill_player"):
				level.kill_player("hazard")
			return

		collected = true
		if is_healer:
			if level.has_method("heal_player"):
				level.heal_player(heal_amount)
			_spawn_floating_text("+%d" % heal_amount, Color(0.3, 1.0, 0.4))
		else:
			if level.has_method("add_points"):
				level.add_points(points)
			_spawn_floating_text(str(points), Color(1.0, 1.0, 0.0))

		
		hide()
		set_deferred("monitoring", false)
		
func _spawn_floating_text(text: String = "", color: Color = Color(1, 1, 0)):
	var lbl = Label.new()
	lbl.text = text if text != "" else str(points)
	var settings = LabelSettings.new()
	settings.font_color = color
	settings.outline_color = Color(0, 0, 0)
	settings.outline_size = 4
	settings.font_size = 16
	lbl.label_settings = settings
	
	var floating = Node2D.new()
	floating.global_position = global_position
	floating.add_child(lbl)
	lbl.position = Vector2(-15, -10)
	
	get_parent().add_child(floating)
	
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(floating, "position", floating.position + Vector2(0, -40), 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(floating, "modulate:a", 0.0, 1.0).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(floating.queue_free)


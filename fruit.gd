extends Area2D

@export var texture: Texture2D
@export var points: int = 100

var anim: AnimatedSprite2D
var collected: bool = false

func _ready():
	collision_layer = 8
	collision_mask = 1 # Player defaults to layer 1

	anim = AnimatedSprite2D.new()
	add_child(anim)
	
	var col = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 12.0
	col.shape = shape
	add_child(col)

	if texture != null:
		_setup_animation()
	
	body_entered.connect(_on_body_entered)

func _setup_animation():
	var sf = SpriteFrames.new()
	sf.add_animation("default")
	sf.set_animation_loop("default", true)
	sf.set_animation_speed("default", 20)
	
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

func _on_body_entered(body: Node2D):
	if body.name == "Player" and not collected:
		collected = true
		var level = get_parent()
		if level.has_method("add_points"):
			level.add_points(points)
		
		_spawn_floating_text()
		
		# Hide and disable collision instead of destroying
		hide()
		set_deferred("monitoring", false)
		
		# Respawn timer
		var t = get_tree().create_timer(1.0)
		t.timeout.connect(_respawn.bind(body))
		
func _spawn_floating_text():
	var lbl = Label.new()
	lbl.text = str(points)
	# Label settings
	var settings = LabelSettings.new()
	settings.font_color = Color(1, 1, 0)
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

func _respawn(player: Node2D):
	var level = get_parent()
	if level.has_method("get_random_fruit_spawn"):
		global_position = level.get_random_fruit_spawn(player.global_position)
	else:
		global_position.y -= 100
		
	show()
	set_deferred("monitoring", true)
	collected = false

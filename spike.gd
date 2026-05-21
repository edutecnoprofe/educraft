extends Area2D

@export var texture: Texture2D

func _ready():
	collision_mask = 1 # Player layer
	
	if texture:
		var sprite = Sprite2D.new()
		sprite.texture = texture
		add_child(sprite)
	
	var col = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(16, 8)
	col.shape = shape
	col.position = Vector2(0, 4)
	add_child(col)
	
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D):
	if body.name == "Player":
		var level = get_parent()
		if level.has_method("kill_player"):
			level.kill_player("spike")

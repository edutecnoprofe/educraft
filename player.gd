extends CharacterBody2D

const SPEED = 200.0
const JUMP_VELOCITY = -400.0

@onready var anim = $AnimatedSprite2D

var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")

func _ready() -> void:
	if gravity == null:
		gravity = 980

func set_frames(frames: int, textures: Array[ImageTexture], fps: float):
	var sprite_frames = SpriteFrames.new()
	sprite_frames.clear("default")
	sprite_frames.set_animation_loop("default", true)
	sprite_frames.set_animation_speed("default", fps)
	
	for tex in textures:
		sprite_frames.add_frame("default", tex)
		
	anim.sprite_frames = sprite_frames
	anim.play("default")

func _physics_process(delta):
	# Add the gravity.
	if not is_on_floor():
		velocity.y += gravity * delta

	# Handle jump. Plan Maestro: Can jump if frames > 2, but for now allow always or check if frame count is enough.
	if Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_up"):
		if is_on_floor():
			velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	var direction = Input.get_axis("ui_left", "ui_right")
	if direction != 0:
		velocity.x = direction * SPEED
		anim.flip_h = direction < 0
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	move_and_slide()

extends CharacterBody2D

const SPEED = 200.0
const JUMP_VELOCITY = -400.0

@onready var anim = $AnimatedSprite2D

var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")

func _ready() -> void:
	if gravity == null:
		gravity = 980

func setup_animations(anim_pack: Dictionary):
	var sprite_frames = SpriteFrames.new()
	if sprite_frames.has_animation("default"):
		sprite_frames.remove_animation("default")
	
	for anim_key in anim_pack.keys():
		var data = anim_pack[anim_key]
		if not sprite_frames.has_animation(anim_key):
			sprite_frames.add_animation(anim_key)
		sprite_frames.clear(anim_key)
		sprite_frames.set_animation_loop(anim_key, true)
		sprite_frames.set_animation_speed(anim_key, data["fps"])
		for tex in data["textures"]:
			sprite_frames.add_frame(anim_key, tex)
			
	anim.sprite_frames = sprite_frames
	if anim_pack.has("Idle"):
		anim.play("Idle")
	elif anim_pack.keys().size() > 0:
		anim.play(anim_pack.keys()[0])

func _physics_process(delta):
	var is_crouching = Input.is_action_pressed("ui_down")
	var target_anim = "Idle"

	# Add the gravity.
	if not is_on_floor():
		velocity.y += gravity * delta
		target_anim = "Jump"

	# Handle jump. Plan Maestro: Can jump if frames > 2, but for now allow always or check if frame count is enough.
	if Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_up"):
		if is_on_floor() and not is_crouching:
			velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	var direction = Input.get_axis("ui_left", "ui_right")
	if direction != 0:
		if is_crouching:
			velocity.x = move_toward(velocity.x, 0, SPEED)
		else:
			velocity.x = direction * SPEED
			anim.flip_h = direction < 0
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	if is_crouching:
		target_anim = "Crouch"
	elif is_on_floor():
		if velocity.x != 0:
			target_anim = "Walk"
		else:
			target_anim = "Idle"

	if anim.sprite_frames != null:
		if anim.sprite_frames.has_animation(target_anim):
			if anim.animation != target_anim:
				anim.play(target_anim)
		elif anim.sprite_frames.has_animation("Idle"):
			if anim.animation != "Idle":
				anim.play("Idle")
		elif anim.sprite_frames.has_animation("default"):
			if anim.animation != "default":
				anim.play("default")

	move_and_slide()

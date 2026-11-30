extends CharacterBody2D

const SPEED = 200.0
const JUMP_VELOCITY = -400.0

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var col_normal: CollisionShape2D = $CollisionShapeNormal
@onready var col_crouch: CollisionShape2D = $CollisionShapeCrouch

var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
var is_crouching: bool = false
var sprite_top_local_y: float = -45.0  # Y local del tope del sprite más alto

# Tamaño variable (controlado desde la placa). Crece/encoge con los pies fijos.
const SIZE_MIN := 0.5
const SIZE_MAX := 2.0
const SIZE_SPEED := 5.0                 # cuanto mayor, más rápido llega al tamaño pedido
# El tamaño cambia el movimiento: altura de salto proporcional al tamaño
# (x2 salta el doble de alto) y velocidad algo menor al crecer (x2 -> 81 %, x0.5 -> 123 %)
const SIZE_SPEED_EXP := 0.3
var size_target := 1.0
var size_current := 1.0
var _size_base := {}                    # nodo -> [posición, escala] a tamaño 1
var _size_base_top := -45.0
var _size_foot_y := 0.0

func _ready() -> void:
	if gravity == null:
		gravity = 980
	# Start in normal state
	set_crouching(false)
	_capture_size_base()
	Events.player_size_target.connect(func(v: float): size_target = clampf(v, SIZE_MIN, SIZE_MAX))
	size_target = clampf(Events.player_size, SIZE_MIN, SIZE_MAX)

func set_crouching(crouching: bool) -> void:
	col_normal.disabled = crouching
	col_crouch.disabled = not crouching

func setup_animations(anim_pack: Dictionary) -> void:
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
	_fit_sprite_to_collision()

	if anim_pack.has("Idle"):
		anim.play("Idle")
	elif anim_pack.keys().size() > 0:
		anim.play(anim_pack.keys()[0])

func _fit_sprite_to_collision() -> void:
	# Target height = height of CollisionShapeNormal
	var shape := col_normal.shape as RectangleShape2D
	if shape == null:
		return
	var col_height: float = shape.size.y        # e.g. 44
	var col_bottom_y: float = col_normal.position.y + shape.size.y / 2.0  # world Y of bottom edge

	# Get the native frame size from the first texture
	var frames := anim.sprite_frames
	if frames == null:
		return
	var first_anim := frames.get_animation_names()[0] if frames.get_animation_names().size() > 0 else ""
	if first_anim == "":
		return
	if frames.get_frame_count(first_anim) == 0:
		return
	var first_tex := frames.get_frame_texture(first_anim, 0)
	if first_tex == null:
		return
	var tex_h: float = float(first_tex.get_height())

	# Scale so the sprite's height equals col_height
	var s: float = col_height / tex_h if tex_h > 0.0 else 1.0
	anim.scale = Vector2(s, s)

	# AnimatedSprite2D draws centered on its position by default.
	# We want the bottom of the sprite to sit at col_bottom_y.
	# Sprite center Y = col_bottom_y - col_height/2
	anim.position.y = col_bottom_y - col_height / 2.0

	# Buscar la frame más alta entre TODAS las animaciones para saber
	# dónde queda el tope visual máximo del sprite (coordenadas locales del player).
	var max_frame_h: float = tex_h
	var frames2 := anim.sprite_frames
	for anim_name in frames2.get_animation_names():
		for fi in range(frames2.get_frame_count(anim_name)):
			var t = frames2.get_frame_texture(anim_name, fi)
			if t != null:
				max_frame_h = max(max_frame_h, float(t.get_height()))
	sprite_top_local_y = anim.position.y - (max_frame_h * s) / 2.0
	_capture_size_base()

## Guarda la disposición a tamaño normal para poder escalar desde ella.
func _capture_size_base() -> void:
	var shape := col_normal.shape as RectangleShape2D
	_size_foot_y = col_normal.position.y + (shape.size.y / 2.0 if shape else 0.0)
	_size_base = {}
	for n in [anim, col_normal, col_crouch]:
		_size_base[n] = [n.position, n.scale]
	_size_base_top = sprite_top_local_y
	if not is_equal_approx(size_current, 1.0):
		_apply_size(size_current)

## Escala sprite y colisiones alrededor de los pies (el personaje no se hunde en el suelo).
func _apply_size(k: float) -> void:
	var foot := Vector2(0, _size_foot_y)
	for n in _size_base:
		var base: Array = _size_base[n]
		n.position = foot + (base[0] - foot) * k
		n.scale = base[1] * k
	sprite_top_local_y = _size_foot_y + (_size_base_top - _size_foot_y) * k

func _physics_process(delta: float) -> void:
	# Cambio de tamaño gradual hacia el objetivo
	if absf(size_current - size_target) > 0.002:
		size_current = lerpf(size_current, size_target, 1.0 - exp(-SIZE_SPEED * delta))
		_apply_size(size_current)

	var has_crouch = anim.sprite_frames != null and anim.sprite_frames.has_animation("Crouch")
	var has_jump = anim.sprite_frames != null and anim.sprite_frames.has_animation("Jump")

	# Update crouch state using persistent variable to avoid flicker.
	# Switching collision shapes can briefly break is_on_floor(),
	# so we only enter/exit crouch based on input, not re-evaluate is_on_floor() every frame.
	var prev_crouching := is_crouching
	if Input.is_action_pressed("ui_down") and is_on_floor() and has_crouch:
		is_crouching = true
	elif not Input.is_action_pressed("ui_down"):
		is_crouching = false
	# If pressing down but not on floor, keep the current state
	if is_crouching != prev_crouching:
		Events.crouched.emit(is_crouching)

	var target_anim := "Idle"

	# Switch active collision shape
	set_crouching(is_crouching)

	# Gravity
	if not is_on_floor():
		velocity.y += gravity * delta
		if has_jump:
			target_anim = "Jump"

	# Jump
	if Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_up"):
		if is_on_floor() and not is_crouching and has_jump:
			# altura = v² / 2g  ->  v ∝ √tamaño para que la altura sea proporcional
			velocity.y = JUMP_VELOCITY * sqrt(size_current)
			# Play jump SFX via parent level
			var level = get_parent()
			if level and level.has_method("_play_sfx"):
				level._play_sfx("jump")
			Events.jumped.emit(abs(velocity.y))

	# Horizontal movement
	var direction := Input.get_axis("ui_left", "ui_right")
	if direction != 0:
		var current_speed := SPEED * (0.5 if is_crouching else 1.0) * pow(size_current, -SIZE_SPEED_EXP)
		velocity.x = direction * current_speed
		anim.flip_h = direction < 0
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	# Determine target animation
	if is_crouching:
		target_anim = "Crouch"
	elif is_on_floor():
		target_anim = "Walk" if abs(velocity.x) > 0.1 else "Idle"

	# Apply animation
	if anim.sprite_frames != null:
		var has_target := anim.sprite_frames.has_animation(target_anim)
		var fallback := "Idle" if anim.sprite_frames.has_animation("Idle") else \
					   ("default" if anim.sprite_frames.has_animation("default") else "")

		var effective_anim := target_anim if has_target else fallback
		if effective_anim == "":
			pass
		else:
			# Switch animation if it changed
			if anim.animation != effective_anim:
				anim.play(effective_anim)

			# Crouch: pause on frame 0 when still, play when moving
			if effective_anim == "Crouch":
				if abs(velocity.x) < 0.1:
					if anim.is_playing():
						anim.pause()
						anim.frame = 0
				else:
					if not anim.is_playing():
						anim.play()
			elif not anim.is_playing():
				anim.play()

	move_and_slide()

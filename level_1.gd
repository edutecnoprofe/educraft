extends Node2D

@onready var player = $Player
@onready var btn_back = $CanvasLayer/BtnBack
@onready var tilemap = $TileMapLayer

var _anim_pack = {}
var _parallax_pack = {}
var _platform_pack = {}
var _fruit_pack = {}
var _sounds_pack = {}  # key -> PackedByteArray
var _music_pack = {}
var _music_playing: bool = false
var _music_col: int = 0
var _music_elapsed: float = 0.0
var _music_step_time: float = 0.0
var FruitClass = preload("res://fruit.gd")
var SpikeClass = preload("res://spike.gd")

var lbl_points: Label
var fade_rect: ColorRect
var _health_bar_bg: ColorRect = null
var _health_bar_fg: ColorRect = null
var _max_health: int = 3
var _current_health: int = 3
var _moving_platforms_state: Array = []  # [{body, pos_a, pos_b, t, dir}]
var _score: int = 0
var _is_dying: bool = false
var _invincible_timer: float = 0.0
const INVINCIBLE_DURATION: float = 2.0
var _player_start_pos: Vector2
var _audio_players := {}  # key -> AudioStreamPlayer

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
	Events.player_healed.connect(func(): heal_player(1))
	Events.player_damaged.connect(func(): damage_player(1))
	_setup_parallax()
	_create_ui()
	_setup_sounds()
	_setup_music()
	_build_tileset()
	if not _anim_pack.is_empty():
		player.setup_animations(_anim_pack)
	
	if not _platform_pack.is_empty() and _platform_pack.has("spawn"):
		var dpx : int = _platform_pack.get("display_px", 16)
		var sp = _platform_pack["spawn"]
		# Centrar X en la celda. Restar 16px en Y para que los pies del personaje
		# queden sobre el tile INICIO, no el centro del cuerpo
		_player_start_pos = Vector2(sp.x * dpx + dpx / 2.0, sp.y * dpx - 16)
		player.global_position = _player_start_pos
	else:
		_player_start_pos = player.global_position
		
	_build_level()

	# Layer 1|2 so fruits/spikes (mask=1) still detect the player,
	# and moving platforms (mask=2) can push it without touching TileMapLayer (layer 1).
	player.collision_layer = 1 | 2
	player.collision_mask  = 1 | 4

	if _platform_pack.is_empty() and _fruit_pack.is_empty():
		_replace_placeholders()
	else:
		# Eliminar todos los placeholders (frutas, pinchos) del nivel si usamos terreno o frutas custom
		for child in get_children():
			if child is Sprite2D and (child.name.begins_with("Spikes") or (child.texture and child.texture.resource_path.find("Fruits") != -1)):
				child.queue_free()
	
	if get_node_or_null("CanvasLayer"):
		# Configure back button
		btn_back.text = " Volver"
		btn_back.icon = preload("res://Assets/icons/volver.png")
		btn_back.expand_icon = true
		
		# Create and configure zoom button
		var btn_zoom = Button.new()
		btn_zoom.text = " Zoom 0.2x (Zoom Out)"
		btn_zoom.icon = preload("res://Assets/icons/zoom_out.png")
		btn_zoom.expand_icon = true
		btn_zoom.size = Vector2(200, 40)
		btn_zoom.position = Vector2(160, 20)
		btn_zoom.pressed.connect(func():
			var cam = get_viewport().get_camera_2d()
			if cam:
				if cam.zoom.x < 1.0:
					cam.zoom = Vector2(4.0, 4.0) # Zoom típico pixel-art
				else:
					cam.zoom = Vector2(0.2, 0.2) # Zoom super lejano
		)
		get_node("CanvasLayer").add_child(btn_zoom)
	Events.level_started.emit()

func _process(delta: float):
	if _music_playing:
		_music_elapsed += delta
		if _music_elapsed >= _music_step_time:
			_music_elapsed -= _music_step_time
			_play_music_column(_music_col)
			var cols = int(_music_pack.get("cols", 16))
			if cols > 0:
				_music_col = (_music_col + 1) % cols

func _physics_process(delta):
	if _is_dying: return

	# sync_to_physics=true lets Godot compute velocity from position change,
	# so move_and_slide() on the player automatically picks up floor velocity.
	var mp_speed = 80.0
	for mp in _moving_platforms_state:
		if not is_instance_valid(mp["body"]): continue
		var ab: Vector2 = mp["pos_b"] - mp["pos_a"]
		var dist: float = ab.length()
		if dist < 1.0: continue
		if Events.moving_control_on and Events.board_connected:   # sin placa siguen patrullando
			# Controladas por la placa: el sensor dice el sentido y la velocidad (A <- 0 -> B)
			mp["t"] = clampf(mp["t"] + Events.moving_control * (mp_speed * 1.5 / dist) * delta, 0.0, 1.0)
		else:
			mp["t"] += mp["dir"] * (mp_speed / dist) * delta
			if mp["t"] >= 1.0:
				mp["t"] = 1.0
				mp["dir"] = -1.0
			elif mp["t"] <= 0.0:
				mp["t"] = 0.0
				mp["dir"] = 1.0
		mp["body"].global_position = mp["pos_a"].lerp(mp["pos_b"], mp["t"])

	_update_health_bar()

	if _invincible_timer > 0.0:
		_invincible_timer -= delta
		player.modulate.a = 1.0 if int(_invincible_timer * 10) % 2 == 0 else 0.25
		if _invincible_timer <= 0.0:
			_invincible_timer = 0.0
			player.modulate.a = 1.0

	# Death zone check - usar display_px si hay plataforma custom
	var floor_y = 1000.0
	if not _platform_pack.is_empty() and _platform_pack.has("floor_y"):
		var dpx : int = _platform_pack.get("display_px", _platform_pack.get("tile_size", 16))
		floor_y = _platform_pack["floor_y"] * dpx

	if player.global_position.y > floor_y:
		kill_player("fall")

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

	_health_bar_bg = ColorRect.new()
	_health_bar_bg.color = Color(0.15, 0.15, 0.15, 0.85)
	_health_bar_bg.size = Vector2(44, 6)
	_health_bar_bg.z_index = 10
	canvas.add_child(_health_bar_bg)

	_health_bar_fg = ColorRect.new()
	_health_bar_fg.color = Color(0.2, 0.85, 0.2, 1.0)
	_health_bar_fg.size = Vector2(44, 6)
	_health_bar_fg.z_index = 11
	canvas.add_child(_health_bar_fg)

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
	_play_sfx("coin")
	Events.fruit_collected.emit(p, _score, player.global_position)

func kill_player(cause: String = "other"):
	if _is_dying: return
	_is_dying = true
	_invincible_timer = 0.0
	player.modulate.a = 1.0
	if _health_bar_bg: _health_bar_bg.hide()
	if _health_bar_fg: _health_bar_fg.hide()
	_play_sfx("damage")
	Events.player_died.emit(cause)
	player.set_physics_process(false)

	var tw = create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.5)
	tw.tween_callback(_restart_level)

func damage_player(amount: int) -> void:
	if _is_dying: return
	if _invincible_timer > 0.0: return
	_current_health = max(0, _current_health - amount)
	_invincible_timer = INVINCIBLE_DURATION
	_update_health_bar()
	if _current_health <= 0:
		kill_player("hazard")

func heal_player(amount: int) -> void:
	if _is_dying: return
	_current_health = min(_current_health + amount, _max_health)
	_update_health_bar()

func _update_health_bar() -> void:
	if _health_bar_bg == null or _health_bar_fg == null: return
	var canvas_tf: Transform2D = get_viewport().get_canvas_transform()
	var screen_pos: Vector2 = canvas_tf * player.global_position
	var bar_w: float = 44.0
	var bar_h: float = 6.0
	var bar_x: float = screen_pos.x - bar_w / 2.0
	# Convertir el tope del sprite (espacio local) a pantalla para situar la barra encima
	var sprite_top_world := Vector2(player.global_position.x,
			player.global_position.y + player.sprite_top_local_y)
	var bar_y: float = (canvas_tf * sprite_top_world).y - bar_h - 2.0
	_health_bar_bg.position = Vector2(bar_x, bar_y)
	_health_bar_bg.size = Vector2(bar_w, bar_h)
	_health_bar_fg.position = Vector2(bar_x, bar_y)
	var ratio: float = 1.0
	if _max_health > 0:
		ratio = clamp(float(_current_health) / float(_max_health), 0.0, 1.0)
	_health_bar_fg.size = Vector2(bar_w * ratio, bar_h)
	if ratio > 0.6:
		_health_bar_fg.color = Color(0.2, 0.85, 0.2, 1.0)
	elif ratio > 0.3:
		_health_bar_fg.color = Color(0.9, 0.7, 0.0, 1.0)
	else:
		_health_bar_fg.color = Color(0.9, 0.2, 0.2, 1.0)

func _restart_level():
	player.global_position = _player_start_pos
	player.velocity = Vector2.ZERO
	player.set_physics_process(true)
	_is_dying = false
	_score = 0
	lbl_points.text = "Puntos: %d" % _score
	_current_health = _max_health
	_invincible_timer = 0.0
	player.modulate.a = 1.0
	if _health_bar_bg: _health_bar_bg.show()
	if _health_bar_fg: _health_bar_fg.show()
	_update_health_bar()
	Events.level_restarted.emit()

	for child in get_children():
		if child.has_method("_setup_animation") and not child.visible: # es una fruta recogida
			child.show()
			child.set_deferred("monitoring", true)
			if "collected" in child:
				child.collected = false
	
	var tw = create_tween()
	tw.tween_property(fade_rect, "color:a", 0.0, 0.5)




func setup(anim_pack: Dictionary, parallax_pack: Dictionary = {}, platform_pack: Dictionary = {}, fruit_pack: Dictionary = {}, sounds_pack: Dictionary = {}, music_pack: Dictionary = {}, player_config: Dictionary = {}):
	_anim_pack = anim_pack
	_parallax_pack = parallax_pack
	_platform_pack = platform_pack
	_fruit_pack = fruit_pack
	_sounds_pack = sounds_pack
	_music_pack = music_pack
	_max_health = int(player_config.get("max_health", 3))
	_current_health = _max_health

# ── Música ───────────────────────────────────────────────────────────────────
func _setup_music() -> void:
	if _music_pack.is_empty(): return
	if not OS.has_feature("web"): return
	
	_music_playing = true
	_music_col = 0
	_music_elapsed = 0.0
	var bpm = float(_music_pack.get("bpm", 120.0))
	_music_step_time = 60.0 / bpm / 2.0
	
	# Asegurar que las funciones JS existan
	var js := """
	if (!window._educraft_audio) {
		window._educraft_audio = {};
		var AudioCtx = window.AudioContext || window.webkitAudioContext;
		if (AudioCtx) window._educraft_audio.ctx = new AudioCtx();
	}
	if (!window._educraft_play_tone) {
		window._educraft_play_tone = function(freq, duration, volume) {
			var ac = window._educraft_audio.ctx;
			if (!ac) return;
			if (ac.state === 'suspended') ac.resume();
			var osc = ac.createOscillator();
			var gain = ac.createGain();
			osc.type = 'square';
			osc.frequency.setValueAtTime(freq, ac.currentTime);
			gain.gain.setValueAtTime(volume * 0.18, ac.currentTime);
			gain.gain.exponentialRampToValueAtTime(0.0001, ac.currentTime + duration);
			osc.connect(gain);
			gain.connect(ac.destination);
			osc.start(ac.currentTime);
			osc.stop(ac.currentTime + duration);
		};
	}
	if (!window._educraft_play_kick) {
		window._educraft_play_kick = function() {
			var ac = window._educraft_audio.ctx;
			if (!ac) return;
			if (ac.state === 'suspended') ac.resume();
			var osc = ac.createOscillator();
			var gain = ac.createGain();
			osc.type = 'square';
			osc.frequency.setValueAtTime(150, ac.currentTime);
			osc.frequency.exponentialRampToValueAtTime(40, ac.currentTime + 0.15);
			gain.gain.setValueAtTime(0.5, ac.currentTime);
			gain.gain.exponentialRampToValueAtTime(0.0001, ac.currentTime + 0.2);
			osc.connect(gain); gain.connect(ac.destination);
			osc.start(); osc.stop(ac.currentTime + 0.25);
		};
	}
	if (!window._educraft_play_snare) {
		window._educraft_play_snare = function() {
			var ac = window._educraft_audio.ctx;
			if (!ac) return;
			if (ac.state === 'suspended') ac.resume();
			var bufSize = ac.sampleRate * 0.1;
			var buf = ac.createBuffer(1, bufSize, ac.sampleRate);
			var data = buf.getChannelData(0);
			for (var i = 0; i < bufSize; i++) data[i] = (Math.random() * 2 - 1);
			var src = ac.createBufferSource();
			src.buffer = buf;
			var gain = ac.createGain();
			var filt = ac.createBiquadFilter();
			filt.type = 'highpass'; filt.frequency.value = 2000;
			gain.gain.setValueAtTime(0.4, ac.currentTime);
			gain.gain.exponentialRampToValueAtTime(0.0001, ac.currentTime + 0.12);
			src.connect(filt); filt.connect(gain); gain.connect(ac.destination);
			src.start(); src.stop(ac.currentTime + 0.15);
		};
	}
	if (!window._educraft_play_hihat) {
		window._educraft_play_hihat = function() {
			var ac = window._educraft_audio.ctx;
			if (!ac) return;
			if (ac.state === 'suspended') ac.resume();
			var bufSize = ac.sampleRate * 0.04;
			var buf = ac.createBuffer(1, bufSize, ac.sampleRate);
			var data = buf.getChannelData(0);
			for (var i = 0; i < bufSize; i++) data[i] = (Math.random() * 2 - 1);
			var src = ac.createBufferSource();
			src.buffer = buf;
			var gain = ac.createGain();
			var filt = ac.createBiquadFilter();
			filt.type = 'highpass'; filt.frequency.value = 7000;
			gain.gain.setValueAtTime(0.25, ac.currentTime);
			gain.gain.exponentialRampToValueAtTime(0.0001, ac.currentTime + 0.05);
			src.connect(filt); filt.connect(gain); gain.connect(ac.destination);
			src.start(); src.stop(ac.currentTime + 0.06);
		};
	}
	"""
	JavaScriptBridge.eval(js)

func _play_music_column(col: int) -> void:
	if not OS.has_feature("web"): return
	var mel = _music_pack.get("melody", [])
	var perc = _music_pack.get("percussion", [])
	var step_dur = _music_step_time * 0.85
	
	const NOTE_FREQS = [
		1047.0, 988.0, 932.0, 880.0, 831.0, 784.0, 740.0, 698.0,
		659.0,  622.0, 587.0, 554.0, 523.0, 494.0, 466.0, 440.0
	]
	
	for r in range(mel.size()):
		if r < NOTE_FREQS.size() and col < mel[r].size() and mel[r][col]:
			var freq = NOTE_FREQS[r]
			JavaScriptBridge.eval("window._educraft_play_tone(%f, %f, 0.7);" % [freq, step_dur])
			
	for pr in range(perc.size()):
		if col < perc[pr].size() and perc[pr][col]:
			match pr:
				0: JavaScriptBridge.eval("window._educraft_play_kick();")
				1: JavaScriptBridge.eval("window._educraft_play_snare();")
				2: JavaScriptBridge.eval("window._educraft_play_hihat();")

# ── Sonidos SFX ──────────────────────────────────────────────────────────────
func _setup_sounds() -> void:
	if _sounds_pack.is_empty(): return
	if OS.has_feature("web"):
		_setup_sounds_web()
	else:
		_setup_sounds_native()

func _setup_sounds_web() -> void:
	# Ensure audio context exists
	var js_init := """
	if (!window._educraft_audio) {
		window._educraft_audio = {};
		var AudioCtx = window.AudioContext || window.webkitAudioContext;
		if (AudioCtx) window._educraft_audio.ctx = new AudioCtx();
	}
	if (!window._educraft_sfx_buffers) window._educraft_sfx_buffers = {};
	window._educraft_play_sfx = function(key) {
		var ac = window._educraft_audio ? window._educraft_audio.ctx : null;
		if (!ac || !window._educraft_sfx_buffers[key]) return;
		if (ac.state === 'suspended') ac.resume();
		var src = ac.createBufferSource();
		src.buffer = window._educraft_sfx_buffers[key];
		var gain = ac.createGain();
		gain.gain.value = 0.6;
		src.connect(gain);
		gain.connect(ac.destination);
		src.start(0);
	};
	window._educraft_upload_sfx = function(key, base64Data) {
		var ac = window._educraft_audio.ctx;
		if (!ac) return;
		if (ac.state === 'suspended') ac.resume();
		var binary = atob(base64Data);
		var len = binary.length;
		var bytes = new Uint8Array(len);
		for (var i = 0; i < len; i++) bytes[i] = binary.charCodeAt(i);
		ac.decodeAudioData(bytes.buffer, function(decoded) {
			window._educraft_sfx_buffers[key] = decoded;
		});
	};
	"""
	JavaScriptBridge.eval(js_init)
	
	for skey in _sounds_pack.keys():
		var buf: PackedByteArray = _sounds_pack[skey]
		if buf.is_empty(): continue
		var b64 = Marshalls.raw_to_base64(buf)
		var chunk_size = 65536
		var total = b64.length()
		JavaScriptBridge.eval("window._educraft_sfx_b64_tmp = '';")
		var i = 0
		while i < total:
			var end = min(i + chunk_size, total)
			var chunk = b64.substr(i, end - i)
			JavaScriptBridge.eval("window._educraft_sfx_b64_tmp += '%s';" % chunk)
			i = end
		JavaScriptBridge.eval("window._educraft_upload_sfx('%s', window._educraft_sfx_b64_tmp); delete window._educraft_sfx_b64_tmp;" % skey)

func _setup_sounds_native() -> void:
	for skey in _sounds_pack.keys():
		var buf: PackedByteArray = _sounds_pack[skey]
		if buf.is_empty(): continue
		var stream = _parse_wav_stream(buf)
		if stream:
			var asp = AudioStreamPlayer.new()
			asp.stream = stream
			asp.name = "SFX_" + skey
			add_child(asp)
			_audio_players[skey] = asp

func _parse_wav_stream(buffer: PackedByteArray) -> AudioStreamWAV:
	if buffer.size() < 44: return null
	var channels = buffer.decode_u16(22)
	var sample_rate = buffer.decode_u32(24)
	var bits_per_sample = buffer.decode_u16(34)
	var data_start = 44
	var data_size = buffer.decode_u32(40)
	var stream = AudioStreamWAV.new()
	stream.mix_rate = sample_rate
	if channels == 2:
		stream.stereo = true
	if bits_per_sample == 16:
		stream.format = AudioStreamWAV.FORMAT_16_BITS
	else:
		stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.data = buffer.slice(data_start, data_start + data_size)
	return stream

func _play_sfx(key: String) -> void:
	if _sounds_pack.is_empty(): return
	if not _sounds_pack.has(key): return
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window._educraft_play_sfx('%s');" % key)
	elif _audio_players.has(key):
		_audio_players[key].stop()
		_audio_players[key].play()

func _setup_parallax() -> void:
	var vp_size = get_viewport_rect().size
	if has_node("ParallaxBackground"):
		get_node("ParallaxBackground").queue_free()
		
	if _parallax_pack.is_empty():
		return

	var global_colors = _parallax_pack.get("_global_colors", {})
	var layer_keys = []
	for k in _parallax_pack.keys():
		if str(k) != "_global_colors":
			layer_keys.append(k)

	layer_keys.sort_custom(func(a, b): return _parallax_pack[a]["speed"] < _parallax_pack[b]["speed"])
	
	for z in range(layer_keys.size()):
		var key = layer_keys[z]
		var d = _parallax_pack[key]
		var tex: ImageTexture = d["texture"]
		var tw = float(tex.get_width())
		var th = float(tex.get_height())
		
		var p2d := Parallax2D.new()
		# Fijar el ratio de scroll a 1.0 en el eje Y hace que el nodo se desplace *con* la cámara exactamente a la misma velocidad, haciendo el fondo visualmente estático en altura.
		p2d.scroll_scale = Vector2(d["speed"], 1.0)
		
		# Ajustar el escalado (aleja 2x los fondos como solicitado)
		var size_s: float = 1.0
		if d.has("size_scale"):
			size_s = float(d["size_scale"])
		var scale_factor: float = (vp_size.y / th) * 0.5 * size_s
		var scaled_w: float = tw * scale_factor

		var rep_h: bool = true
		if d.has("repeat_h"):
			rep_h = bool(d["repeat_h"])
		var rep_v: bool = false
		if d.has("repeat_v"):
			rep_v = bool(d["repeat_v"])
		var rep_x: float = 0.0
		if rep_h:
			rep_x = scaled_w
		var rep_y: float = 0.0
		if rep_v:
			rep_y = th * scale_factor
		# Repetir la textura perfectamente basándose en su nueva anchura escalada
		p2d.repeat_size = Vector2(rep_x, rep_y)
		p2d.repeat_times = 4
		p2d.z_index = -100 + z
		p2d.scroll_offset = Vector2.ZERO
		
		var y_off = 0.0
		if d.has("y_offset"):
			# Invertimos el signo para que valores positivos suban el fondo (como en editor)
			# Moderamos el zoom multiplicando por un factor (0.4 en vez de raw pixels)
			y_off = -float(d["y_offset"]) * 0.4
		
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.scale = Vector2(scale_factor, scale_factor)
		# Colocar el fondo: centra verticalmente el sprite y lo baja ~media pantalla
		# Ajuste: Subirlo un 15% del shift original de 0.5 (0.5 * 0.85 = 0.425)
		var sprite_y_pos = -(th * scale_factor) / 2.0 + y_off + vp_size.y * 0.425
		s.position = Vector2(0.0, sprite_y_pos)

		# Para la capa más lejana (z == 0), rellenamos el espacio infinito arriba y abajo
		if z == 0:
			var img: Image = tex.get_image()
			if img and img.get_width() > 0 and img.get_height() > 0:
				var top_color: Color = img.get_pixel(img.get_width() / 2, 0)
				var bot_color: Color = img.get_pixel(img.get_width() / 2, img.get_height() - 1)
				
				# Aplicar overrides definidos por el usuario si tienen alpha > 0
				var p_top = global_colors.get("top", Color(0,0,0,0))
				var p_bot = global_colors.get("bot", Color(0,0,0,0))
				if p_top.a > 0.0: top_color = p_top
				if p_bot.a > 0.0: bot_color = p_bot
				
				# Uniremos los dos fondos exactamente en el centro de la imagen de fondo original
				var mid_y = sprite_y_pos + (th * scale_factor) / 2.0
				
				var top_rect = ColorRect.new()
				top_rect.color = top_color
				top_rect.position = Vector2(0, mid_y - 10000)
				top_rect.size = Vector2(scaled_w, 10000)
				p2d.add_child(top_rect)
				
				var bot_rect = ColorRect.new()
				bot_rect.color = bot_color
				bot_rect.position = Vector2(0, mid_y)
				bot_rect.size = Vector2(scaled_w, 10000)
				p2d.add_child(bot_rect)
				
		# Añadir el sprite principal (s) al final para que tape exactamente la unión
		p2d.add_child(s)
		
		add_child(p2d)
		move_child(p2d, 0)

# ── TileSet creation ─────────────────────────────────────────────────────────
func _build_tileset():
	var tileset := TileSet.new()
	var ts = 16
	if not _platform_pack.is_empty() and _platform_pack.has("tile_size"):
		ts = _platform_pack["tile_size"]

	tileset.tile_size = Vector2i(ts, ts)
	tileset.add_physics_layer()
	tileset.set_physics_layer_collision_layer(0, 1)
	tileset.set_physics_layer_collision_mask(0, 1)

	var custom_coords = [
		Vector2i(0,0), Vector2i(1,0), Vector2i(2,0),
		Vector2i(0,1), Vector2i(1,1), Vector2i(2,1),
		Vector2i(0,2), Vector2i(1,2), Vector2i(2,2)
	]

	# New multi-texture format
	if not _platform_pack.is_empty() and _platform_pack.has("textures") and not _platform_pack["textures"].is_empty():
		var textures_dict = _platform_pack["textures"]
		for src_id_key in textures_dict.keys():
			var src_id = int(src_id_key)
			var src_img: Image = textures_dict[src_id_key]
			var src_ts = src_img.get_width() / 3
			var src_atlas := TileSetAtlasSource.new()
			src_atlas.texture = ImageTexture.create_from_image(src_img)
			src_atlas.texture_region_size = Vector2i(src_ts, src_ts)
			for c in custom_coords:
				src_atlas.create_tile(c)
			tileset.add_source(src_atlas, src_id)  # must be added before collision polygons can be set
			_set_nine_patch_collisions(src_atlas, src_img, src_ts)

		tilemap.tile_set = tileset
		# (la capa de colisión la define el TileSet: physics layer 0 -> capa 1)
		if _platform_pack.has("display_px") and _platform_pack.has("tile_size"):
			var dpx: float = float(_platform_pack["display_px"])
			var real_ts: float = float(_platform_pack["tile_size"])
			if real_ts > 0:
				tilemap.scale = Vector2(dpx / real_ts, dpx / real_ts)
		return

	# Legacy single-texture or hardcoded fallback
	var atlas := TileSetAtlasSource.new()
	var tex = null
	if not _platform_pack.is_empty() and _platform_pack.has("texture"):
		var img: Image = _platform_pack["texture"]
		tex = ImageTexture.create_from_image(img)
	else:
		tex = load("res://Assets/Terrain/Terrain (16x16).png")

	atlas.texture = tex
	atlas.texture_region_size = Vector2i(ts, ts)

	var coords_map: Array
	if not _platform_pack.is_empty() and _platform_pack.has("texture"):
		coords_map = custom_coords
	else:
		coords_map = [TL, T, TR, L, C, R, BL, B, BR]

	for c in coords_map:
		atlas.create_tile(c)
	tileset.add_source(atlas, SRC)

	if not _platform_pack.is_empty() and _platform_pack.has("texture"):
		_set_nine_patch_collisions(atlas, _platform_pack["texture"], ts)
	else:
		var collision := PackedVector2Array([
			Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)
		])
		for coord in coords_map:
			var td := atlas.get_tile_data(coord, 0)
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, collision)

	tilemap.tile_set = tileset

	if not _platform_pack.is_empty() and _platform_pack.has("display_px"):
		var dpx: float = float(_platform_pack["display_px"])
		var real_ts: float = float(ts)
		var s = dpx / real_ts
		tilemap.scale = Vector2(s, s)

## Colisiones de una textura nine-patch 3x3 con rectángulos limpios.
## Antes se copiaba la silueta de cada baldosa (césped ondulado): los bordes de
## baldosas vecinas no coincidían y el personaje se enganchaba al andar.
## Ahora: la fila de arriba comparte el mismo borde superior (el de la baldosa
## central de arriba), la de abajo el mismo inferior, y cada columna lateral su
## margen izquierdo/derecho; las caras interiores ocupan la baldosa entera.
func _set_nine_patch_collisions(atlas: TileSetAtlasSource, img: Image, ts: int) -> void:
	var used := {}
	for cy in 3:
		for cx in 3:
			var t := Image.create(ts, ts, false, Image.FORMAT_RGBA8)
			t.blit_rect(img, Rect2i(cx * ts, cy * ts, ts, ts), Vector2i.ZERO)
			used[Vector2i(cx, cy)] = t.get_used_rect()
	var full := Rect2i(0, 0, ts, ts)
	var top := (used[Vector2i(1, 0)] as Rect2i).position.y if (used[Vector2i(1, 0)] as Rect2i).has_area() else 0
	var bottom := (used[Vector2i(1, 2)] as Rect2i).end.y if (used[Vector2i(1, 2)] as Rect2i).has_area() else ts
	var left := (used[Vector2i(0, 1)] as Rect2i).position.x if (used[Vector2i(0, 1)] as Rect2i).has_area() else 0
	var right := (used[Vector2i(2, 1)] as Rect2i).end.x if (used[Vector2i(2, 1)] as Rect2i).has_area() else ts
	for cy in 3:
		for cx in 3:
			var r: Rect2i = used[Vector2i(cx, cy)]
			if not r.has_area():
				continue            # baldosa vacía: sin colisión
			var x0 := left if cx == 0 else 0
			var x1 := right if cx == 2 else ts
			var y0 := top if cy == 0 else 0
			var y1 := bottom if cy == 2 else ts
			var h := ts / 2.0
			var poly := PackedVector2Array([
				Vector2(x0 - h, y0 - h), Vector2(x1 - h, y0 - h),
				Vector2(x1 - h, y1 - h), Vector2(x0 - h, y1 - h)])
			var td := atlas.get_tile_data(Vector2i(cx, cy), 0)
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, td.get_collision_polygons_count(0) - 1, poly)

# ── Level layout ─────────────────────────────────────────────────────────────
func _build_level():
	if not _platform_pack.is_empty() and _platform_pack.has("grid"):
		tilemap.clear()   # quita el nivel de ejemplo pintado en level_1.tscn
		var grid = _platform_pack["grid"]
		for key_str in grid.keys():
			var parts = key_str.split(",")
			var gx = int(parts[0])
			var gy = int(parts[1])
			var cell_data = grid[key_str]
			if cell_data is Dictionary:
				var src_id = int(cell_data.get("source", 0))
				var atlas_coord = cell_data.get("atlas", Vector2i(1, 0))
				if src_id < 0:
					src_id = SRC
				tilemap.set_cell(Vector2i(gx, gy), src_id, atlas_coord)
			else:
				tilemap.set_cell(Vector2i(gx, gy), SRC, cell_data)
		_build_fruits()
		_build_moving_platforms()
		return

	# Fallback hardcoded logic...
	_fill_rect(-25, 6, 25, 9)
	_fill_rect(-25, -14, -24, 5)
	_fill_rect(24, -14, 25, 5)
	_fill_rect(-18, 2, -13, 3) 
	_fill_rect(10, 0, 16, 1) 
	_fill_rect(-8, -4, -2, -3) 
	_fill_rect(3, -4, 7, -3) 
	_fill_rect(-14, -8, -9, -7) 
	_fill_rect(12, -8, 18, -7) 
	_fill_rect(-3, -12, 3, -11)
	_fill_rect(-5, 0, 1, 3)
	_fill_rect(20, 3, 22, 3)
	_fill_rect(-22, 0, -20, 0)
	_build_moving_platforms()

func _build_moving_platforms() -> void:
	if not _platform_pack.has("moving_platforms"): return
	var mp_list = _platform_pack["moving_platforms"]
	if mp_list.is_empty(): return

	var dp: int = _platform_pack.get("display_px", 16)
	var mp_img: Image = _platform_pack.get("moving_plat_img", null)
	var mh: float = dp * float(_platform_pack.get("moving_scale", 1.0))   # alto de la móvil
	# Sin textura propia: la fila de arriba (3 casillas) de la primera textura de plataforma
	if mp_img == null:
		var texs: Dictionary = _platform_pack.get("textures", {})
		if not texs.is_empty():
			var first: Image = texs[texs.keys()[0]]
			var ts := first.get_width() / 3
			if ts > 0:
				mp_img = first.get_region(Rect2i(0, 0, ts * 3, ts))
		elif _platform_pack.has("texture") and _platform_pack["texture"] is Image:
			var legacy: Image = _platform_pack["texture"]
			var lts := legacy.get_width() / 3
			if lts > 0:
				mp_img = legacy.get_region(Rect2i(0, 0, lts * 3, lts))

	for mp_data in mp_list:
		var pa_grid: Vector2i = mp_data["pos_a"]
		var pb_grid: Vector2i = mp_data["pos_b"]
		var pos_a = Vector2(pa_grid.x * dp, pa_grid.y * dp)
		var pos_b = Vector2(pb_grid.x * dp, pb_grid.y * dp)

		var body = AnimatableBody2D.new()
		body.sync_to_physics = true   # Godot computes velocity from position delta → move_and_slide carries player
		body.collision_layer = 4      # moving platforms layer (separate from TileMapLayer layer 1)
		body.collision_mask  = 2      # only detects player (layer 2), passes through TileMapLayer (layer 1)

		var col_shape = CollisionShape2D.new()
		var rect_shape = RectangleShape2D.new()

		if mp_img != null:
			var sprite = Sprite2D.new()
			var mp_tex = ImageTexture.create_from_image(mp_img)
			sprite.texture = mp_tex
			var scale_h = mh / float(mp_img.get_height()) if mp_img.get_height() > 0 else 1.0
			var draw_w = int(mp_img.get_width() * scale_h)
			sprite.scale = Vector2(scale_h, scale_h)
			sprite.centered = false
			rect_shape.size = Vector2(draw_w, mh)
			col_shape.shape = rect_shape
			col_shape.position = Vector2(draw_w / 2.0, mh / 2.0)
			body.add_child(sprite)
		else:
			# Sin ninguna textura: bloque de color (como en el editor web) para que se vea
			var w = mh * 3
			rect_shape.size = Vector2(w, mh)
			col_shape.shape = rect_shape
			col_shape.position = Vector2(w / 2.0, mh / 2.0)
			var block := ColorRect.new()
			block.color = Color(0.2, 0.6, 1.0, 0.9)
			block.size = Vector2(w, mh)
			block.mouse_filter = Control.MOUSE_FILTER_IGNORE
			body.add_child(block)

		body.add_child(col_shape)
		body.global_position = pos_a
		add_child(body)

		_moving_platforms_state.append({
			"body": body,
			"pos_a": pos_a,
			"pos_b": pos_b,
			"t": 0.0,
			"dir": 1.0
		})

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

func _build_fruits():
	if _fruit_pack.is_empty() or not _fruit_pack.has("grid"): return
	var dpx : int = _platform_pack.get("display_px", 16)
	var map_grid = _fruit_pack["grid"]
	var f_data = _fruit_pack["data"]
	
	for k in map_grid.keys():
		var f_id = str(map_grid[k])
		if f_data.has(f_id):
			var parts = k.split(",")
			var gx = int(parts[0])
			var gy = int(parts[1])
			
			var f = FruitClass.new()
			f.texture = f_data[f_id]["texture"]
			f.points = f_data[f_id]["points"]
			f.is_hazard = f_data[f_id].get("is_hazard", false)
			f.damage = int(f_data[f_id].get("damage", 1))
			f.is_healer = f_data[f_id].get("is_healer", false)
			f.heal_amount = int(f_data[f_id].get("heal_amount", 1))
			f.fps = f_data[f_id].get("fps", 8.0)
			# Center in tile cell
			f.position = Vector2(gx * dpx + dpx/2.0, gy * dpx + dpx/2.0)
			add_child(f)

func _on_btn_back_pressed():
	Events.back_to_menu_pressed.emit()
	queue_free()

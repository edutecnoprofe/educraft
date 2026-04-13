extends VBoxContainer
## sounds_tab.gd — Tab "Sonidos" para EduCraft
## Permite cargar sonidos WAV/OGG para Saltar, Moneda y Daño.
## Script autocontenido con preview de audio vía Web Audio API.

# ── Tipos de sonido ───────────────────────────────────────────────────────────
const SOUND_KEYS := ["jump", "coin", "damage"]
const SOUND_LABELS := {
	"jump": "Saltar",
	"coin": "Moneda",
	"damage": "Daño"
}
const SOUND_COLORS := {
	"jump": Color("#4D9DE0"),
	"coin": Color("#FFB300"),
	"damage": Color("#FF6B6B")
}

# ── Estado ────────────────────────────────────────────────────────────────────
var sounds_data := {}   # key -> { "buffer": PackedByteArray, "format": String, "loaded": bool }
var _js_audio_callback = null
var _current_upload_key := ""

# UI refs
var _cards := {}  # key -> { "btn_upload", "btn_play", "btn_clear", "lbl_status", "waveform" }

func _ready() -> void:
	_init_data()
	_build_ui()
	_load_defaults()
	if OS.has_feature("web"):
		_js_audio_callback = JavaScriptBridge.create_callback(_on_audio_file_received)
		_ensure_audio_js()

func _init_data() -> void:
	for key in SOUND_KEYS:
		sounds_data[key] = {
			"buffer": PackedByteArray(),
			"format": "",
			"loaded": false
		}

func _build_ui() -> void:
	var font_bold = load("res://Assets/Fonts/PlusJakartaSans-Bold.ttf") if ResourceLoader.exists("res://Assets/Fonts/PlusJakartaSans-Bold.ttf") else null
	var font_reg = load("res://Assets/Fonts/PlusJakartaSans-Regular.ttf") if ResourceLoader.exists("res://Assets/Fonts/PlusJakartaSans-Regular.ttf") else null

	add_theme_constant_override("separation", 16)

	# ── Contenedor de tarjetas ────────────────────────────────────────────────
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(grid)

	for key in SOUND_KEYS:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_child(card)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 12)
		card.add_child(vbox)

		# Título con color
		var lbl_title := Label.new()
		lbl_title.text = SOUND_LABELS[key]
		if font_bold: lbl_title.add_theme_font_override("font", font_bold)
		lbl_title.add_theme_font_size_override("font_size", 18)
		lbl_title.add_theme_color_override("font_color", SOUND_COLORS[key])
		lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(lbl_title)

		# Waveform visual (dibuja forma de onda)
		var waveform_panel := Panel.new()
		waveform_panel.custom_minimum_size = Vector2(0, 100)
		waveform_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		waveform_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var wf_style := StyleBoxFlat.new()
		wf_style.bg_color = Color(0.12, 0.12, 0.18)
		wf_style.corner_radius_top_left = 8
		wf_style.corner_radius_top_right = 8
		wf_style.corner_radius_bottom_left = 8
		wf_style.corner_radius_bottom_right = 8
		waveform_panel.add_theme_stylebox_override("panel", wf_style)
		vbox.add_child(waveform_panel)

		var waveform := Control.new()
		waveform.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		waveform_panel.add_child(waveform)
		waveform.draw.connect(_on_waveform_draw.bind(key))

		# Estado label
		var lbl_status := Label.new()
		lbl_status.text = "Sin sonido cargado"
		if font_reg: lbl_status.add_theme_font_override("font", font_reg)
		lbl_status.add_theme_font_size_override("font_size", 12)
		lbl_status.add_theme_color_override("font_color", Color(0.5, 0.5, 0.6))
		lbl_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(lbl_status)

		# Botones
		var hbox_btns := HBoxContainer.new()
		hbox_btns.add_theme_constant_override("separation", 8)
		hbox_btns.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_child(hbox_btns)

		var btn_upload := Button.new()
		btn_upload.text = " Cargar"
		btn_upload.custom_minimum_size = Vector2(100, 36)
		if font_bold: btn_upload.add_theme_font_override("font", font_bold)
		btn_upload.add_theme_font_size_override("font_size", 12)
		if ResourceLoader.exists("res://Assets/icons/cargar2.png"):
			btn_upload.icon = preload("res://Assets/icons/cargar2.png")
			btn_upload.expand_icon = true
		btn_upload.focus_mode = Control.FOCUS_NONE
		btn_upload.pressed.connect(_on_upload_pressed.bind(key))
		hbox_btns.add_child(btn_upload)

		var btn_play := Button.new()
		btn_play.text = " ▶ Probar"
		btn_play.custom_minimum_size = Vector2(100, 36)
		if font_bold: btn_play.add_theme_font_override("font", font_bold)
		btn_play.add_theme_font_size_override("font_size", 12)
		btn_play.focus_mode = Control.FOCUS_NONE
		btn_play.pressed.connect(_on_play_pressed.bind(key))
		hbox_btns.add_child(btn_play)

		var btn_clear := Button.new()
		btn_clear.custom_minimum_size = Vector2(40, 36)
		if ResourceLoader.exists("res://Assets/icons/borrar_todas.png"):
			btn_clear.icon = preload("res://Assets/icons/borrar_todas.png")
			btn_clear.expand_icon = true
		btn_clear.focus_mode = Control.FOCUS_NONE
		btn_clear.pressed.connect(_on_clear_pressed.bind(key))
		hbox_btns.add_child(btn_clear)

		_cards[key] = {
			"btn_upload": btn_upload,
			"btn_play": btn_play,
			"btn_clear": btn_clear,
			"lbl_status": lbl_status,
			"waveform": waveform
		}

# ── Cargar sonidos por defecto ────────────────────────────────────────────────
func _load_defaults() -> void:
	var defaults := {
		"jump": "res://Assets/sounds/jump.wav",
		"coin": "res://Assets/sounds/coin.wav",
		"damage": "res://Assets/sounds/damage.wav"
	}
	for key in defaults.keys():
		var path = defaults[key]
		if FileAccess.file_exists(path):
			var f = FileAccess.open(path, FileAccess.READ)
			if f:
				var buffer = f.get_buffer(f.get_length())
				f.close()
				_apply_sound(key, buffer, "wav")

# ── Upload ────────────────────────────────────────────────────────────────────
func _on_upload_pressed(key: String) -> void:
	_current_upload_key = key
	if OS.has_feature("web"):
		_open_web_audio_picker()
	else:
		# Desktop fallback
		var defaults := {
			"jump": "res://Assets/sounds/jump.wav",
			"coin": "res://Assets/sounds/coin.wav",
			"damage": "res://Assets/sounds/damage.wav"
		}
		if defaults.has(key) and FileAccess.file_exists(defaults[key]):
			var f = FileAccess.open(defaults[key], FileAccess.READ)
			if f:
				var buffer = f.get_buffer(f.get_length())
				f.close()
				_apply_sound(key, buffer, "wav")

func _open_web_audio_picker() -> void:
	var js := """
	(function() {
		var input = document.createElement('input');
		input.type  = 'file';
		input.accept = 'audio/wav,audio/ogg,.wav,.ogg';
		input.onchange = function(e) {
			var file   = e.target.files[0];
			var reader = new FileReader();
			reader.onload = function(ev) {
				window._godot_audio_cb(new Uint8Array(ev.target.result));
			};
			reader.readAsArrayBuffer(file);
		};
		input.click();
	})();
	"""
	JavaScriptBridge.get_interface("window")["_godot_audio_cb"] = _js_audio_callback
	JavaScriptBridge.eval(js)

func _on_audio_file_received(args: Array) -> void:
	var buffer := JavaScriptBridge.js_buffer_to_packed_byte_array(args[0])
	var fmt := "wav"
	# Detect OGG by magic bytes: "OggS"
	if buffer.size() >= 4 and buffer[0] == 0x4F and buffer[1] == 0x67 and buffer[2] == 0x67 and buffer[3] == 0x53:
		fmt = "ogg"
	_apply_sound(_current_upload_key, buffer, fmt)

func _apply_sound(key: String, buffer: PackedByteArray, format: String) -> void:
	sounds_data[key]["buffer"] = buffer
	sounds_data[key]["format"] = format
	sounds_data[key]["loaded"] = true

	var size_kb = buffer.size() / 1024.0
	_cards[key]["lbl_status"].text = "✓ %s cargado (%.1f KB)" % [format.to_upper(), size_kb]
	_cards[key]["lbl_status"].add_theme_color_override("font_color", SOUND_COLORS[key])
	_cards[key]["waveform"].queue_redraw()

	# Upload to Web Audio for preview
	if OS.has_feature("web"):
		_upload_sound_to_web(key, buffer)

# ── Playback ──────────────────────────────────────────────────────────────────
func _on_play_pressed(key: String) -> void:
	if not sounds_data[key]["loaded"]:
		return
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window._educraft_play_sfx('%s');" % key)
	else:
		_play_sound_native(key)

func _play_sound_native(key: String) -> void:
	var buffer = sounds_data[key]["buffer"]
	var fmt = sounds_data[key]["format"]
	if buffer.is_empty(): return

	var stream: AudioStream = null
	if fmt == "wav":
		stream = AudioStreamWAV.new()
		# WAV files need proper parsing - let's load from resource instead
		var tmp_path = "user://tmp_sfx_%s.wav" % key
		var f = FileAccess.open(tmp_path, FileAccess.WRITE)
		if f:
			f.store_buffer(buffer)
			f.close()
		# Use AudioStreamWAV by loading the file
		stream = _parse_wav(buffer)
	elif fmt == "ogg":
		stream = AudioStreamOggVorbis.load_from_buffer(buffer)

	if stream:
		var asp = AudioStreamPlayer.new()
		asp.stream = stream
		add_child(asp)
		asp.play()
		asp.finished.connect(asp.queue_free)

func _parse_wav(buffer: PackedByteArray) -> AudioStreamWAV:
	if buffer.size() < 44: return null

	# Parse WAV header
	var channels = buffer.decode_u16(22)
	var sample_rate = buffer.decode_u32(24)
	var bits_per_sample = buffer.decode_u16(34)

	# Find data chunk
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

# ── Clear ─────────────────────────────────────────────────────────────────────
func _on_clear_pressed(key: String) -> void:
	sounds_data[key]["buffer"] = PackedByteArray()
	sounds_data[key]["format"] = ""
	sounds_data[key]["loaded"] = false
	_cards[key]["lbl_status"].text = "Sin sonido cargado"
	_cards[key]["lbl_status"].add_theme_color_override("font_color", Color(0.5, 0.5, 0.6))
	_cards[key]["waveform"].queue_redraw()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window._educraft_sfx_buffers['%s'] = null;" % key)

# ── Waveform drawing ─────────────────────────────────────────────────────────
func _on_waveform_draw(key: String) -> void:
	var wf: Control = _cards[key]["waveform"]
	var w = wf.size.x
	var h = wf.size.y
	var mid_y = h / 2.0

	if not sounds_data[key]["loaded"]:
		# Draw empty state
		wf.draw_line(Vector2(0, mid_y), Vector2(w, mid_y), Color(0.3, 0.3, 0.4, 0.5), 1.0)
		var font = ThemeDB.fallback_font
		wf.draw_string(font, Vector2(w / 2.0 - 40, mid_y + 5), "🔇 Vacío",
			HORIZONTAL_ALIGNMENT_CENTER, -1, 12, Color(0.4, 0.4, 0.5))
		return

	var buffer = sounds_data[key]["buffer"]
	var color: Color = SOUND_COLORS[key]

	# Draw simple waveform from raw bytes
	var samples := []
	var fmt = sounds_data[key]["format"]
	var data_start = 44 if fmt == "wav" else 0
	var bits = 16 if fmt == "wav" and buffer.size() > 34 else 8
	if fmt == "wav" and buffer.size() > 34:
		bits = buffer.decode_u16(34)

	if fmt == "wav" and bits == 16:
		var i = data_start
		while i + 1 < buffer.size():
			var sample = buffer.decode_s16(i)
			samples.append(float(sample) / 32768.0)
			i += 2
	elif fmt == "wav" and bits == 8:
		var i = data_start
		while i < buffer.size():
			samples.append((float(buffer[i]) - 128.0) / 128.0)
			i += 1
	else:
		# For OGG, just show a placeholder wave
		for i in range(int(w)):
			samples.append(sin(float(i) * 0.1) * 0.5)

	if samples.is_empty(): return

	# Downsample to fit width
	var num_points = int(w)
	var step_size = max(1, samples.size() / num_points)

	# Draw filled waveform
	for i in range(num_points):
		var sample_idx = int(i * step_size)
		if sample_idx >= samples.size(): break

		# Get min/max in this window
		var s_min = 0.0
		var s_max = 0.0
		var end_idx = min(sample_idx + int(step_size), samples.size())
		for j in range(sample_idx, end_idx):
			s_min = min(s_min, samples[j])
			s_max = max(s_max, samples[j])

		var y_top = mid_y - s_max * (h / 2.0 - 4)
		var y_bot = mid_y - s_min * (h / 2.0 - 4)

		# Draw bar
		var bar_color = color * Color(1, 1, 1, 0.7)
		wf.draw_line(Vector2(i, y_top), Vector2(i, y_bot), bar_color, 1.0)

	# Center line
	wf.draw_line(Vector2(0, mid_y), Vector2(w, mid_y), color * Color(1, 1, 1, 0.2), 1.0)

# ── Web Audio JS ──────────────────────────────────────────────────────────────
func _ensure_audio_js() -> void:
	if not OS.has_feature("web"): return
	var js := """
if (!window._educraft_sfx_buffers) {
	window._educraft_sfx_buffers = {};

	window._educraft_upload_sfx = function(key, base64Data) {
		var ac = window._educraft_audio ? window._educraft_audio.ctx : null;
		if (!ac) {
			var AudioCtx = window.AudioContext || window.webkitAudioContext;
			if (!window._educraft_audio) window._educraft_audio = {};
			ac = new AudioCtx();
			window._educraft_audio.ctx = ac;
		}
		if (ac.state === 'suspended') ac.resume();
		var binary = atob(base64Data);
		var len = binary.length;
		var bytes = new Uint8Array(len);
		for (var i = 0; i < len; i++) bytes[i] = binary.charCodeAt(i);
		ac.decodeAudioData(bytes.buffer, function(decoded) {
			window._educraft_sfx_buffers[key] = decoded;
		}, function(err) {
			console.error('Failed to decode audio for ' + key, err);
		});
	};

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
}
"""
	JavaScriptBridge.eval(js)

func _upload_sound_to_web(key: String, buffer: PackedByteArray) -> void:
	if not OS.has_feature("web"): return
	var b64 = Marshalls.raw_to_base64(buffer)
	# Split into chunks to avoid JS string length limits
	var chunk_size = 65536
	var total = b64.length()
	JavaScriptBridge.eval("window._educraft_sfx_b64_tmp = '';")
	var i = 0
	while i < total:
		var end = min(i + chunk_size, total)
		var chunk = b64.substr(i, end - i)
		JavaScriptBridge.eval("window._educraft_sfx_b64_tmp += '%s';" % chunk)
		i = end
	JavaScriptBridge.eval("window._educraft_upload_sfx('%s', window._educraft_sfx_b64_tmp); delete window._educraft_sfx_b64_tmp;" % key)

# ── API pública para export/import ────────────────────────────────────────────
func get_sounds_data() -> Dictionary:
	var result := {}
	for key in SOUND_KEYS:
		if sounds_data[key]["loaded"]:
			result[key] = {
				"format": sounds_data[key]["format"]
			}
	return result

func get_sound_buffer(key: String) -> PackedByteArray:
	if sounds_data.has(key) and sounds_data[key]["loaded"]:
		return sounds_data[key]["buffer"]
	return PackedByteArray()

func load_sound_from_buffer(key: String, buffer: PackedByteArray, format: String) -> void:
	_apply_sound(key, buffer, format)

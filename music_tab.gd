extends VBoxContainer
## music_tab.gd — Tab "Música" para EduCraft
## Script completamente autocontenido. No modifica otros tabs.
## Usa Web Audio API vía JavaScriptBridge para síntesis de sonido 8-bit en web.

# ── Constantes de diseño ──────────────────────────────────────────────────────
const MELODY_ROWS   := 16   # 2 octavas: C4..B5
const PERC_ROWS     := 3    # kick, snare, hihat
const TOTAL_ROWS    := MELODY_ROWS + PERC_ROWS
const DEFAULT_COLS  := 16
const CELL_W        := 36
const CELL_H        := 24
const LABEL_W       := 64

# Frecuencias en Hz para 2 octavas (C4→B5), de arriba a abajo en la cuadrícula
const NOTE_FREQS := [
	1047.0, 988.0, 932.0, 880.0, 831.0, 784.0, 740.0, 698.0,
	659.0,  622.0, 587.0, 554.0, 523.0, 494.0, 466.0, 440.0
]
const NOTE_NAMES := [
	"C6", "B5", "A#5", "A5", "G#5", "G5", "F#5", "F5",
	"E5", "D#5", "D5", "C#5", "C5", "B4", "A#4", "A4"
]
const PERC_NAMES := ["Kick", "Snare", "Hi-hat"]

# Paleta de colores: cada fila de melodía tiene su color
const ROW_COLORS := [
	Color("#FF6B9D"), Color("#FF8C42"), Color("#FFC43D"), Color("#A8E6CF"),
	Color("#88D8B0"), Color("#56B4D3"), Color("#4D9DE0"), Color("#7B68EE"),
	Color("#E040FB"), Color("#F06292"), Color("#FF7043"), Color("#FFB300"),
	Color("#66BB6A"), Color("#26C6DA"), Color("#5C6BC0"), Color("#EC407A")
]
const PERC_COLORS := [Color("#9D4EDD"), Color("#C77DFF"), Color("#E0AAFF")]
const BG_COLOR    := Color.WHITE
const GRID_COLOR  := Color("#2D2E4A")
const ACTIVE_BG   := Color("#252640")
const HEADER_COLOR:= Color.WHITE
const TEXT_COLOR  := Color("#CFD1E1")
const PLAYHEAD_COLOR := Color(1.0, 0.9, 0.2, 0.85)

# ── Estado ────────────────────────────────────────────────────────────────────
var num_cols := DEFAULT_COLS
var cells: Array = []      # cells[row][col] = bool
var bpm    := 120.0
var playing:= false
var loop   := true
var current_col := -1
var _step_time := 0.0
var _elapsed   := 0.0

# UI widgets (creados en _ready)
var _grid_canvas: Control
var _btn_play: Button
var _btn_stop: Button
var _btn_add_cols: Button
var _btn_sub_cols: Button
var _lbl_bpm: Label
var _slider_bpm: HSlider
var _edit_code: LineEdit

# ── Inicialización ────────────────────────────────────────────────────────────
func _ready() -> void:
	_init_cells()
	_build_ui()
	_ensure_audio_js()

func _init_cells() -> void:
	cells = []
	for _r in range(TOTAL_ROWS):
		var row_arr = []
		for _c in range(num_cols):
			row_arr.append(false)
		cells.append(row_arr)

func _build_ui() -> void:
	# Estilos internos
	var font_bold = load("res://Assets/Fonts/PlusJakartaSans-Bold.ttf") if ResourceLoader.exists("res://Assets/Fonts/PlusJakartaSans-Bold.ttf") else null
	var font_reg  = load("res://Assets/Fonts/PlusJakartaSans-Regular.ttf") if ResourceLoader.exists("res://Assets/Fonts/PlusJakartaSans-Regular.ttf") else null

	add_theme_constant_override("separation", 10)

	# ── Barra de controles ────────────────────────────────────────────────────
	var ctrl_bar := HBoxContainer.new()
	ctrl_bar.add_theme_constant_override("separation", 12)
	ctrl_bar.custom_minimum_size = Vector2(0, 32)

	_btn_play = Button.new()
	_btn_play.text = "▶ Play"
	_btn_play.custom_minimum_size = Vector2(75, 28)
	if font_bold: _btn_play.add_theme_font_override("font", font_bold)
	_btn_play.add_theme_font_size_override("font_size", 12)
	_btn_play.pressed.connect(_on_play_pressed)
	_btn_play.focus_mode = Control.FOCUS_NONE
	ctrl_bar.add_child(_btn_play)

	_btn_stop = Button.new()
	_btn_stop.text = "■ Stop"
	_btn_stop.custom_minimum_size = Vector2(75, 28)
	if font_bold: _btn_stop.add_theme_font_override("font", font_bold)
	_btn_stop.add_theme_font_size_override("font_size", 12)
	_btn_stop.pressed.connect(_on_stop_pressed)
	_btn_stop.focus_mode = Control.FOCUS_NONE
	ctrl_bar.add_child(_btn_stop)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND
	ctrl_bar.add_child(spacer)

	_lbl_bpm = Label.new()
	_lbl_bpm.text = "BPM: 120"
	if font_bold: _lbl_bpm.add_theme_font_override("font", font_bold)
	_lbl_bpm.add_theme_font_size_override("font_size", 12)
	_lbl_bpm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ctrl_bar.add_child(_lbl_bpm)

	_slider_bpm = HSlider.new()
	_slider_bpm.min_value = 60
	_slider_bpm.max_value = 200
	_slider_bpm.step = 1
	_slider_bpm.value = 120
	_slider_bpm.custom_minimum_size = Vector2(120, 24)
	_slider_bpm.focus_mode = Control.FOCUS_NONE
	_slider_bpm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_slider_bpm.value_changed.connect(func(v):
		bpm = v
		_lbl_bpm.text = "BPM: %d" % int(v)
		_update_code_label()
	)
	ctrl_bar.add_child(_slider_bpm)

	var spacer2 := Control.new()
	spacer2.size_flags_horizontal = Control.SIZE_EXPAND
	ctrl_bar.add_child(spacer2)

	_btn_sub_cols = Button.new()
	_btn_sub_cols.text = "-8 cols"
	_btn_sub_cols.custom_minimum_size = Vector2(70, 28)
	if font_bold: _btn_sub_cols.add_theme_font_override("font", font_bold)
	_btn_sub_cols.add_theme_font_size_override("font_size", 12)
	_btn_sub_cols.pressed.connect(_on_sub_cols)
	_btn_sub_cols.focus_mode = Control.FOCUS_NONE
	ctrl_bar.add_child(_btn_sub_cols)

	_btn_add_cols = Button.new()
	_btn_add_cols.text = "+8 cols"
	_btn_add_cols.custom_minimum_size = Vector2(70, 28)
	if font_bold: _btn_add_cols.add_theme_font_override("font", font_bold)
	_btn_add_cols.add_theme_font_size_override("font_size", 12)
	_btn_add_cols.pressed.connect(_on_add_cols)
	_btn_add_cols.focus_mode = Control.FOCUS_NONE
	ctrl_bar.add_child(_btn_add_cols)

	var btn_clear := Button.new()
	btn_clear.text = " Borrar"
	btn_clear.custom_minimum_size = Vector2(75, 28)
	if font_bold: btn_clear.add_theme_font_override("font", font_bold)
	btn_clear.add_theme_font_size_override("font_size", 12)
	btn_clear.add_theme_color_override("font_color", Color(1.0, 0.5, 0.5))
	
	if ResourceLoader.exists("res://Assets/icons/borrar_todas.png"):
		var img_clr = preload("res://Assets/icons/borrar_todas.png").get_image().duplicate()
		img_clr.resize(28, 28, Image.INTERPOLATE_BILINEAR)
		for y in img_clr.get_height():
			for x in img_clr.get_width():
				var a = img_clr.get_pixel(x, y).a
				img_clr.set_pixel(x, y, Color(1, 0.4, 0.4, a))
		btn_clear.icon = ImageTexture.create_from_image(img_clr)
		btn_clear.expand_icon = false

	btn_clear.pressed.connect(_on_clear)
	btn_clear.focus_mode = Control.FOCUS_NONE
	ctrl_bar.add_child(btn_clear)

	add_child(ctrl_bar)

	# ── ScrollContainer + Lienzo ──────────────────────────────────────────────
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_child(scroll)

	_grid_canvas = Control.new()
	_grid_canvas.focus_mode = Control.FOCUS_CLICK
	scroll.add_child(_grid_canvas)

	_grid_canvas.draw.connect(_on_grid_draw)
	_grid_canvas.gui_input.connect(_on_grid_input)
	_update_canvas_size()

	# ── Barra de código compartible ───────────────────────────────────────────
	var code_bar := HBoxContainer.new()
	code_bar.add_theme_constant_override("separation", 8)
	code_bar.custom_minimum_size = Vector2(0, 30)

	var lbl_code := Label.new()
	lbl_code.text = "Código:"
	if font_bold: lbl_code.add_theme_font_override("font", font_bold)
	lbl_code.add_theme_font_size_override("font_size", 11)
	lbl_code.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	code_bar.add_child(lbl_code)

	_edit_code = LineEdit.new()
	_edit_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit_code.custom_minimum_size = Vector2(200, 26)
	if font_reg: _edit_code.add_theme_font_override("font", font_reg)
	_edit_code.add_theme_font_size_override("font_size", 10)
	_edit_code.focus_entered.connect(func(): _edit_code.select_all())
	_edit_code.text_submitted.connect(func(new_text: String):
		if _decode_music_string(new_text):
			_grid_canvas.queue_redraw()
			_update_code_label()
		else:
			_edit_code.modulate = Color(1.0, 0.35, 0.35)
			get_tree().create_timer(0.8).timeout.connect(func():
				_edit_code.modulate = Color.WHITE
				_update_code_label()
			)
	)
	code_bar.add_child(_edit_code)

	add_child(code_bar)
	_update_code_label()

func _update_canvas_size() -> void:
	if _grid_canvas == null: return
	var w = LABEL_W + num_cols * CELL_W + 4
	var h = TOTAL_ROWS * CELL_H + 28 + 4   # +28 for col-number header
	_grid_canvas.custom_minimum_size = Vector2(w, h)
	_grid_canvas.queue_redraw()

# ── Dibujo de la cuadrícula ───────────────────────────────────────────────────
func _on_grid_draw() -> void:
	var c := _grid_canvas
	var header_h := 28
	var total_w := LABEL_W + num_cols * CELL_W
	var total_h := header_h + TOTAL_ROWS * CELL_H

	# Fondo
	c.draw_rect(Rect2(Vector2.ZERO, Vector2(total_w, total_h)), BG_COLOR)

	# Cabecera de columnas (números de beat)
	c.draw_rect(Rect2(Vector2(LABEL_W, 0), Vector2(num_cols * CELL_W, header_h)), HEADER_COLOR)
	var default_font := ThemeDB.fallback_font
	for col in range(num_cols):
		var x = LABEL_W + col * CELL_W
		if (col % 4) == 0:
			var beat_num = col / 4 + 1
			c.draw_string(default_font, Vector2(x + 4, header_h - 6), str(beat_num),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.2, 0.2, 0.2))
		# Línea vertical de beat
		if (col % 4) == 0:
			c.draw_line(Vector2(x, 0), Vector2(x, total_h), Color(0.2, 0.2, 0.2, 0.8), 2.5)

	# Filas de melodía
	for row in range(MELODY_ROWS):
		var y = header_h + row * CELL_H
		var row_color: Color = ROW_COLORS[row % ROW_COLORS.size()]
		var lbl_bg = row_color.darkened(0.55)

		# Etiqueta de nota
		c.draw_rect(Rect2(Vector2(0, y), Vector2(LABEL_W, CELL_H)), lbl_bg)
		c.draw_string(default_font, Vector2(6, y + CELL_H - 7), NOTE_NAMES[row],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, TEXT_COLOR)

		# Celdas
		for col in range(num_cols):
			var x = LABEL_W + col * CELL_W
			var is_active = cells[row][col]
			var bg = row_color if is_active else GRID_COLOR
			if (col % 4) >= 2: bg = bg.darkened(0.08)
			c.draw_rect(Rect2(Vector2(x + 1, y + 1), Vector2(CELL_W - 2, CELL_H - 2)), bg)
			if not is_active:
				c.draw_rect(Rect2(Vector2(x + 1, y + 1), Vector2(CELL_W - 2, CELL_H - 2)),
					row_color * Color(1,1,1,0.12))

		# Separador de fila
		c.draw_line(Vector2(0, y), Vector2(total_w, y), Color(0,0,0,0.1))

	# Separador melodía/percusión
	var sep_y = header_h + MELODY_ROWS * CELL_H
	c.draw_line(Vector2(0, sep_y), Vector2(total_w, sep_y), Color(0,0,0,0.3), 2.0)

	# Filas de percusión
	for pr in range(PERC_ROWS):
		var row = MELODY_ROWS + pr
		var y = header_h + row * CELL_H
		var row_color: Color = PERC_COLORS[pr]
		var lbl_bg = row_color.darkened(0.55)

		c.draw_rect(Rect2(Vector2(0, y), Vector2(LABEL_W, CELL_H)), lbl_bg)
		c.draw_string(default_font, Vector2(4, y + CELL_H - 7), PERC_NAMES[pr],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 10, TEXT_COLOR)

		for col in range(num_cols):
			var x = LABEL_W + col * CELL_W
			var is_active = cells[row][col]
			var bg = row_color if is_active else GRID_COLOR
			if (col % 4) >= 2: bg = bg.darkened(0.08)
			c.draw_rect(Rect2(Vector2(x + 1, y + 1), Vector2(CELL_W - 2, CELL_H - 2)), bg)
			if not is_active:
				c.draw_rect(Rect2(Vector2(x + 1, y + 1), Vector2(CELL_W - 2, CELL_H - 2)),
					row_color * Color(1,1,1,0.12))

		c.draw_line(Vector2(0, y), Vector2(total_w, y), Color(0,0,0,0.1))

	# Playhead (columna activa durante reproducción)
	if current_col >= 0:
		var px = LABEL_W + current_col * CELL_W
		c.draw_rect(Rect2(Vector2(px, 0), Vector2(CELL_W, total_h)), PLAYHEAD_COLOR * Color(1,1,1,0.18))
		c.draw_line(Vector2(px, 0), Vector2(px, total_h), PLAYHEAD_COLOR, 2.5)

# ── Input en la cuadrícula ────────────────────────────────────────────────────
func _on_grid_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var header_h := 28
		var lx = event.position.x
		var ly = event.position.y
		if lx < LABEL_W or ly < header_h: return
		var col = int((lx - LABEL_W) / CELL_W)
		var row = int((ly - header_h) / CELL_H)
		if col < 0 or col >= num_cols or row < 0 or row >= TOTAL_ROWS: return
		cells[row][col] = not cells[row][col]
		_grid_canvas.queue_redraw()
		_update_code_label()
		# Preview del sonido al clicar
		if cells[row][col]:
			_play_note_preview(row)

# ── Reproducción ──────────────────────────────────────────────────────────────
func _process(delta: float) -> void:
	if not playing: return
	_elapsed += delta
	_step_time = 60.0 / bpm / 2.0  # semicorcheas
	if _elapsed >= _step_time:
		_elapsed -= _step_time
		current_col = (current_col + 1) % num_cols
		if current_col == 0 and not loop:
			_on_stop_pressed()
			return
		_play_column(current_col)
		_grid_canvas.queue_redraw()

func _on_play_pressed() -> void:
	playing = true
	_elapsed = 0.0
	if current_col < 0: current_col = 0
	_play_column(current_col)
	_grid_canvas.queue_redraw()

func _on_stop_pressed() -> void:
	playing = false
	current_col = -1
	_grid_canvas.queue_redraw()

func _on_add_cols() -> void:
	var old_cols = num_cols
	num_cols += 8
	for row in range(TOTAL_ROWS):
		for _i in range(8):
			cells[row].append(false)
	_update_canvas_size()
	_update_code_label()

func _on_sub_cols() -> void:
	if num_cols <= 8: return
	num_cols -= 8
	for row in range(TOTAL_ROWS):
		for _i in range(8):
			cells[row].pop_back()
	if current_col >= num_cols:
		current_col = -1
	_update_canvas_size()
	_update_code_label()

func _on_clear() -> void:
	for row in range(TOTAL_ROWS):
		for col in range(num_cols):
			cells[row][col] = false
	_grid_canvas.queue_redraw()
	_update_code_label()

# ── Síntesis de audio (Web Audio API) ────────────────────────────────────────
func _ensure_audio_js() -> void:
	if not OS.has_feature("web"): return
	var js := """
if (!window._educraft_audio) {
	window._educraft_audio = {};
	var AudioCtx = window.AudioContext || window.webkitAudioContext;
	if (AudioCtx) window._educraft_audio.ctx = new AudioCtx();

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

func _play_note_preview(row: int) -> void:
	if not OS.has_feature("web"): return
	var dur = 0.18
	if row < MELODY_ROWS:
		var freq = NOTE_FREQS[row]
		JavaScriptBridge.eval("window._educraft_play_tone(%f, %f, 0.8);" % [freq, dur])
	else:
		match row - MELODY_ROWS:
			0: JavaScriptBridge.eval("window._educraft_play_kick();")
			1: JavaScriptBridge.eval("window._educraft_play_snare();")
			2: JavaScriptBridge.eval("window._educraft_play_hihat();")

func _play_column(col: int) -> void:
	if not OS.has_feature("web"): return
	var step_dur = 60.0 / bpm / 2.0 * 0.85
	for row in range(MELODY_ROWS):
		if cells[row][col]:
			var freq = NOTE_FREQS[row]
			JavaScriptBridge.eval("window._educraft_play_tone(%f, %f, 0.7);" % [freq, step_dur])
	for pr in range(PERC_ROWS):
		var row = MELODY_ROWS + pr
		if cells[row][col]:
			match pr:
				0: JavaScriptBridge.eval("window._educraft_play_kick();")
				1: JavaScriptBridge.eval("window._educraft_play_snare();")
				2: JavaScriptBridge.eval("window._educraft_play_hihat();")

# ── API pública para export/import ────────────────────────────────────────────
func get_music_data() -> Dictionary:
	var mel_data = []
	for row in range(MELODY_ROWS):
		mel_data.append(cells[row].duplicate())
	var perc_data = []
	for pr in range(PERC_ROWS):
		perc_data.append(cells[MELODY_ROWS + pr].duplicate())
	return {
		"bpm": bpm,
		"cols": num_cols,
		"melody": mel_data,
		"percussion": perc_data
	}

func load_music_data(data: Dictionary) -> void:
	bpm = float(data.get("bpm", 120.0))
	_slider_bpm.value = bpm
	_lbl_bpm.text = "BPM: %d" % int(bpm)
	var new_cols = int(data.get("cols", DEFAULT_COLS))
	num_cols = new_cols
	_init_cells()
	var mel = data.get("melody", [])
	for row in range(min(mel.size(), MELODY_ROWS)):
		var row_data = mel[row]
		for col in range(min(row_data.size(), num_cols)):
			cells[row][col] = bool(row_data[col])
	var perc = data.get("percussion", [])
	for pr in range(min(perc.size(), PERC_ROWS)):
		var row_data = perc[pr]
		for col in range(min(row_data.size(), num_cols)):
			cells[MELODY_ROWS + pr][col] = bool(row_data[col])
	_update_canvas_size()
	_update_code_label()

# ── Codificación Base62 de la música ─────────────────────────────────────────
# Stream de bits: [8b BPM-60][4b (cols/8)-1][19×cols bits cuadrícula]
# Empaquetado en chunks de 5 bytes → 7 chars Base62.
# 16 cols → 56 chars  |  32 cols → 112 chars

const _B62 = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"

func _encode_music_string() -> String:
	var total_bits  = 12 + TOTAL_ROWS * num_cols
	var total_bytes = ((total_bits + 39) / 40) * 5
	var buf = PackedByteArray()
	buf.resize(total_bytes)
	buf.fill(0)
	buf[0] = int(bpm) - 60
	buf[1] = ((num_cols / 8) - 1) << 4
	var bit_idx = 12
	for row in range(TOTAL_ROWS):
		for col in range(num_cols):
			if cells[row][col]:
				buf[bit_idx / 8] = buf[bit_idx / 8] | (1 << (7 - (bit_idx % 8)))
			bit_idx += 1
	var result = ""
	for chunk in range(total_bytes / 5):
		var val: int = 0
		for i in range(5):
			val = val * 256 + buf[chunk * 5 + i]
		var s7 = ""
		for _i in range(7):
			s7 = _B62[val % 62] + s7
			val = val / 62
		result += s7
	return result

func _decode_music_string(s: String) -> bool:
	s = s.strip_edges()
	if s.length() < 7: return false
	# Primer chunk → obtener BPM y cols
	var first_val: int = 0
	for i in range(7):
		var d = _B62.find(s[i])
		if d < 0: return false
		first_val = first_val * 62 + d
	var new_bpm  = (first_val >> 32) & 0xFF
	var cols_g   = (first_val >> 28) & 0xF
	new_bpm += 60
	var new_cols = (cols_g + 1) * 8
	if new_bpm < 60 or new_bpm > 200 or new_cols < 8 or new_cols > 128: return false
	var total_bits  = 12 + TOTAL_ROWS * new_cols
	var total_bytes = ((total_bits + 39) / 40) * 5
	if s.length() != (total_bytes / 5) * 7: return false
	# Decodificar todos los chunks
	var buf = PackedByteArray()
	buf.resize(total_bytes)
	for chunk in range(total_bytes / 5):
		var val: int = 0
		for i in range(7):
			var d = _B62.find(s[chunk * 7 + i])
			if d < 0: return false
			val = val * 62 + d
		for i in range(4, -1, -1):
			buf[chunk * 5 + i] = val & 0xFF
			val = val >> 8
	# Aplicar
	bpm = float(new_bpm)
	num_cols = new_cols
	_slider_bpm.value = bpm
	_lbl_bpm.text = "BPM: %d" % int(bpm)
	_init_cells()
	var bit_idx = 12
	for row in range(TOTAL_ROWS):
		for col in range(new_cols):
			cells[row][col] = bool((buf[bit_idx / 8] >> (7 - (bit_idx % 8))) & 1)
			bit_idx += 1
	_update_canvas_size()
	return true

func _update_code_label() -> void:
	if _edit_code == null: return
	_edit_code.text = _encode_music_string()

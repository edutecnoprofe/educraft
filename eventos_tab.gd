extends VBoxContainer

# ── Constantes: eventos del juego → micro:bit ─────────────────────────────────
const EVENT_IDS := [
	"jumped", "crouched", "fruit_collected", "player_died",
	"level_restarted", "level_started", "back_to_menu_pressed", "test_level_pressed"
]
const EVENT_LABELS := {
	"jumped": "Salto", "crouched": "Agacharse", "fruit_collected": "Puntos",
	"player_died": "Daño / Muerte", "level_restarted": "Reinicio",
	"level_started": "Inicio nivel", "back_to_menu_pressed": "Al menú",
	"test_level_pressed": "Probar nivel",
}
const EVENT_DEFAULTS := {
	"jumped": "SALTO", "crouched": "AGACHA", "fruit_collected": "PUNTO",
	"player_died": "DANO", "level_restarted": "RESET",
	"level_started": "START", "back_to_menu_pressed": "MENU", "test_level_pressed": "PLAY",
}

# ── Constantes: acciones del juego (micro:bit → juego) ───────────────────────
const ACTIONS_IDS := [
	"", "ui_accept", "ui_up", "ui_left", "ui_right", "ui_down",
	"game_restart", "game_heal", "game_damage", "game_points", "game_stop"
]
const ACTIONS_LBLS := [
	"Ninguna", "Saltar (Espacio)", "Saltar (Arriba)", "Izquierda", "Derecha", "Agacharse",
	"Reiniciar nivel", "Curar", "Recibir daño", "Marcar puntos", "Parar movimiento"
]

# Acciones que se mantienen pulsadas hasta recibir game_stop
const CONTINUOUS_ACTIONS := ["ui_left", "ui_right", "ui_down"]

const DEFAULT_PAIRS := [
	{"keyword": "A", "action": "ui_accept"},
	{"keyword": "B", "action": "ui_down"},
]
const LOG_MAX := 30

# ── Estado ────────────────────────────────────────────────────────────────────
var _keywords      := {}
var _connected     := false
var _log_lines     := []
var _js_callback   = null
var _held_actions  := []

# ── UI refs ───────────────────────────────────────────────────────────────────
var _btn_conectar : Button        = null
var _lbl_estado   : Label         = null
var _lbl_nota     : Label         = null
var _iframe_panel : PanelContainer = null
var _line_edits   := {}
var _probar_btns  := {}
var _pairs_vbox   : VBoxContainer = null
var _log_label    : RichTextLabel = null

# ─────────────────────────────────────────────────────────────────────────────

func _ready() -> void:
	for id in EVENT_IDS:
		_keywords[id] = EVENT_DEFAULTS.get(id, "")
	call_deferred("_build_ui")

func _build_ui() -> void:
	add_theme_constant_override("separation", 10)

	# ── Fila superior: conexión ───────────────────────────────────────────────
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	add_child(hbox)

	_btn_conectar = Button.new()
	_btn_conectar.text = "Conectar micro:bit"
	_btn_conectar.custom_minimum_size = Vector2(190, 36)
	_btn_conectar.focus_mode = Control.FOCUS_NONE
	_btn_conectar.pressed.connect(_on_conectar_pressed)
	hbox.add_child(_btn_conectar)

	_lbl_estado = Label.new()
	_lbl_estado.text = "Desconectado"
	_lbl_estado.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hbox.add_child(_lbl_estado)

	_lbl_nota = Label.new()
	_lbl_nota.text = "Solo Chrome/Edge."
	_lbl_nota.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_nota.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_nota.add_theme_font_size_override("font_size", 11)
	hbox.add_child(_lbl_nota)

	# Panel iframe: visible solo cuando el juego corre dentro de un iframe (itch.io)
	_iframe_panel = PanelContainer.new()
	var ip_style := StyleBoxFlat.new()
	ip_style.bg_color = Color(1.0, 0.87, 0.3)
	ip_style.corner_radius_top_left    = 8
	ip_style.corner_radius_top_right   = 8
	ip_style.corner_radius_bottom_left = 8
	ip_style.corner_radius_bottom_right = 8
	ip_style.content_margin_left   = 12
	ip_style.content_margin_right  = 12
	ip_style.content_margin_top    = 6
	ip_style.content_margin_bottom = 6
	_iframe_panel.add_theme_stylebox_override("panel", ip_style)
	_iframe_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_iframe_panel.visible = false
	hbox.add_child(_iframe_panel)

	var ip_hbox := HBoxContainer.new()
	ip_hbox.add_theme_constant_override("separation", 12)
	_iframe_panel.add_child(ip_hbox)

	var ip_lbl := Label.new()
	ip_lbl.text = "El visor de itch.io bloquea el puerto serie. Abre el juego en su propia pestaña para usar micro:bit."
	ip_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ip_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ip_lbl.add_theme_font_size_override("font_size", 11)
	ip_lbl.add_theme_color_override("font_color", Color(0.2, 0.14, 0.0))
	ip_hbox.add_child(ip_lbl)

	var ip_btn := Button.new()
	ip_btn.text = "Abrir EduCraft para micro:bit  ->"
	ip_btn.focus_mode = Control.FOCUS_NONE
	ip_btn.pressed.connect(_on_abrir_tab_pressed)
	ip_hbox.add_child(ip_btn)

	# ── Dos columnas ─────────────────────────────────────────────────────────
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 24)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(cols)

	# ── Columna izquierda: eventos del juego → palabras ───────────────────────
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 6)
	cols.add_child(left)

	var lbl_ev := Label.new()
	lbl_ev.text = "Evento del juego  →  palabra que envía la micro:bit"
	lbl_ev.add_theme_font_size_override("font_size", 12)
	left.add_child(lbl_ev)

	var grid_ev := GridContainer.new()
	grid_ev.columns = 3
	grid_ev.add_theme_constant_override("h_separation", 8)
	grid_ev.add_theme_constant_override("v_separation", 4)
	left.add_child(grid_ev)

	for id in EVENT_IDS:
		var lbl := Label.new()
		lbl.text = EVENT_LABELS.get(id, id)
		lbl.custom_minimum_size = Vector2(110, 0)
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 12)
		grid_ev.add_child(lbl)

		var le := LineEdit.new()
		le.text = _keywords.get(id, "")
		le.custom_minimum_size = Vector2(90, 0)
		le.text_changed.connect(_on_keyword_changed.bind(id))
		grid_ev.add_child(le)
		_line_edits[id] = le

		var btn_p := Button.new()
		btn_p.text = "Probar"
		btn_p.focus_mode = Control.FOCUS_NONE
		btn_p.pressed.connect(_on_probar_pressed.bind(id))
		grid_ev.add_child(btn_p)
		_probar_btns[id] = btn_p

	# ── Columna derecha: palabras recibidas → acciones del juego ─────────────
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	cols.add_child(right)

	var lbl_pairs := Label.new()
	lbl_pairs.text = "Palabra recibida de micro:bit  →  acción en el juego"
	lbl_pairs.add_theme_font_size_override("font_size", 12)
	right.add_child(lbl_pairs)

	# Cabecera de columnas
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	right.add_child(header)

	var hdr_kw := Label.new()
	hdr_kw.text = "Palabra clave"
	hdr_kw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_kw.add_theme_font_size_override("font_size", 11)
	hdr_kw.add_theme_color_override("font_color", Color(0.5, 0.5, 0.6))
	header.add_child(hdr_kw)

	var hdr_ac := Label.new()
	hdr_ac.text = "Acción"
	hdr_ac.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_ac.add_theme_font_size_override("font_size", 11)
	hdr_ac.add_theme_color_override("font_color", Color(0.5, 0.5, 0.6))
	header.add_child(hdr_ac)

	var hdr_sp := Control.new()
	hdr_sp.custom_minimum_size = Vector2(28, 0)
	header.add_child(hdr_sp)

	# Contenedor de pares dinámicos
	_pairs_vbox = VBoxContainer.new()
	_pairs_vbox.add_theme_constant_override("separation", 4)
	right.add_child(_pairs_vbox)

	for pair in DEFAULT_PAIRS:
		_add_pair_row(pair["keyword"], pair["action"])

	var btn_add := Button.new()
	btn_add.text = "+ Añadir par"
	btn_add.focus_mode = Control.FOCUS_NONE
	btn_add.pressed.connect(_on_add_pair)
	right.add_child(btn_add)

	# Tip MakeCode
	var tip_panel := PanelContainer.new()
	var tip_style := StyleBoxFlat.new()
	tip_style.bg_color = Color(0.86, 0.93, 1.0)
	tip_style.corner_radius_top_left = 8
	tip_style.corner_radius_top_right = 8
	tip_style.corner_radius_bottom_left = 8
	tip_style.corner_radius_bottom_right = 8
	tip_style.content_margin_left = 10
	tip_style.content_margin_right = 10
	tip_style.content_margin_top = 8
	tip_style.content_margin_bottom = 8
	tip_panel.add_theme_stylebox_override("panel", tip_style)
	right.add_child(tip_panel)

	var tip_lbl := Label.new()
	tip_lbl.text = "MakeCode: bloque  serial → write line → \"PALABRA\"\n" \
		+ "Codigo:  serial.writeLine(\"PALABRA\")\n" \
		+ "MicroPython:  print(\"PALABRA\")"
	tip_lbl.add_theme_font_size_override("font_size", 11)
	tip_lbl.add_theme_color_override("font_color", Color(0.15, 0.25, 0.5))
	tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_panel.add_child(tip_lbl)

	# Log
	var log_header := HBoxContainer.new()
	right.add_child(log_header)

	var lbl_log := Label.new()
	lbl_log.text = "Log de comunicación"
	lbl_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_log.add_theme_font_size_override("font_size", 12)
	log_header.add_child(lbl_log)

	var btn_clear := Button.new()
	btn_clear.text = "Limpiar"
	btn_clear.focus_mode = Control.FOCUS_NONE
	btn_clear.pressed.connect(_on_clear_log)
	log_header.add_child(btn_clear)

	_log_label = RichTextLabel.new()
	_log_label.bbcode_enabled = true
	_log_label.scroll_following = true
	_log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_label.add_theme_font_size_override("normal_font_size", 13)
	right.add_child(_log_label)

	call_deferred("_connect_game_events")
	if OS.has_feature("web"):
		call_deferred("_setup_js")

# ── Gestión de pares palabra-acción ──────────────────────────────────────────

func _add_pair_row(keyword: String, action: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_pairs_vbox.add_child(row)

	var le := LineEdit.new()
	le.text = keyword
	le.placeholder_text = "palabra..."
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.custom_minimum_size = Vector2(70, 0)
	row.add_child(le)

	var opt := OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt.focus_mode = Control.FOCUS_NONE
	for i in range(ACTIONS_LBLS.size()):
		opt.add_item(ACTIONS_LBLS[i], i)
	var sel: int = ACTIONS_IDS.find(action)
	if sel < 0:
		sel = 0
	opt.selected = sel
	row.add_child(opt)

	var btn_rm := Button.new()
	btn_rm.text = "×"
	btn_rm.custom_minimum_size = Vector2(28, 0)
	btn_rm.focus_mode = Control.FOCUS_NONE
	btn_rm.pressed.connect(row.queue_free)
	row.add_child(btn_rm)

func _on_add_pair() -> void:
	_add_pair_row("", "")

# ── Señales juego ─────────────────────────────────────────────────────────────

func _connect_game_events() -> void:
	Events.jumped.connect(_ev_jumped)
	Events.crouched.connect(_ev_crouched)
	Events.fruit_collected.connect(_ev_fruit_collected)
	Events.player_died.connect(_ev_player_died)
	Events.level_restarted.connect(_ev_level_restarted)
	Events.level_started.connect(_ev_level_started)
	Events.back_to_menu_pressed.connect(_ev_back_to_menu)
	Events.test_level_pressed.connect(_ev_test_level)

func _ev_jumped(_s: float)                              -> void: _on_event_emit("jumped")
func _ev_crouched(_a: bool)                             -> void: _on_event_emit("crouched")
func _ev_fruit_collected(_p: int, _t: int, _v: Vector2) -> void: _on_event_emit("fruit_collected")
func _ev_player_died(_c: String)                        -> void: _on_event_emit("player_died")
func _ev_level_restarted()                              -> void: _on_event_emit("level_restarted")
func _ev_level_started()                                -> void: _on_event_emit("level_started")
func _ev_back_to_menu()                                 -> void: _on_event_emit("back_to_menu_pressed")
func _ev_test_level()                                   -> void: _on_event_emit("test_level_pressed")

func _on_event_emit(event_id: String) -> void:
	var kw: String = _keywords.get(event_id, "")
	if kw.strip_edges() == "": return
	_send_to_microbit(kw)
	_push_log("[color=#3a86ff]→ " + kw + "[/color]  [color=#aaaaaa]" + EVENT_LABELS.get(event_id, event_id) + "[/color]")

func _on_keyword_changed(new_text: String, id: String) -> void:
	_keywords[id] = new_text

func _on_probar_pressed(id: String) -> void:
	var kw: String = _keywords.get(id, "")
	if kw.strip_edges() == "": return
	_send_to_microbit(kw)
	_push_log("[color=#06d6a0]→ " + kw + "[/color]  [color=#aaaaaa](test)[/color]")

# ── Ejecutar acción del juego ─────────────────────────────────────────────────

func _execute_action(action_id: String) -> void:
	if action_id == "": return
	match action_id:
		"game_restart":
			Events.level_restarted.emit()
		"game_heal":
			Events.player_healed.emit()
		"game_damage":
			Events.player_damaged.emit()
		"game_points":
			Events.points_added.emit(100)
		"game_stop":
			_release_all_held()
		_:
			if action_id in CONTINUOUS_ACTIONS:
				if action_id not in _held_actions:
					_held_actions.append(action_id)
				Input.action_press(action_id)
			else:
				Input.action_press(action_id)
				call_deferred("_release_input", action_id)

func _release_input(action_id: String) -> void:
	Input.action_release(action_id)

func _release_all_held() -> void:
	for a in _held_actions:
		Input.action_release(a)
	_held_actions.clear()

# ── Conexión micro:bit ────────────────────────────────────────────────────────

func _setup_js() -> void:
	_js_callback = JavaScriptBridge.create_callback(_on_microbit_msg)
	JavaScriptBridge.get_interface("window")["_godot_microbit_cb"] = _js_callback
	var in_iframe = JavaScriptBridge.eval("window.self !== window.top")
	if in_iframe:
		if _btn_conectar: _btn_conectar.hide()
		if _lbl_estado:   _lbl_estado.hide()
		if _lbl_nota:     _lbl_nota.hide()
		if _iframe_panel: _iframe_panel.show()

func _on_abrir_tab_pressed() -> void:
	JavaScriptBridge.eval("window.open(window.location.href, '_blank')")

func _on_conectar_pressed() -> void:
	if _connected:
		if OS.has_feature("web"):
			JavaScriptBridge.get_interface("window").desconectarMicrobit()
	else:
		if OS.has_feature("web"):
			JavaScriptBridge.get_interface("window").conectarMicrobit()
		else:
			_push_log("[color=#ff6b6b]Solo disponible en web (Chrome/Edge)[/color]")

func _on_state_change(state: String) -> void:
	_connected = (state == "CONNECTED")
	if not _connected:
		_release_all_held()
	if _lbl_estado:
		_lbl_estado.text = "Conectado" if _connected else "Desconectado"
	if _btn_conectar:
		_btn_conectar.text = "Desconectar" if _connected else "Conectar micro:bit"

func _on_data_received(line: String) -> void:
	if _pairs_vbox == null:
		_push_log("[color=#ffd166]← " + line + "[/color]")
		return
	var upper := line.strip_edges().to_upper()
	var matched := false
	for row in _pairs_vbox.get_children():
		if not row is HBoxContainer: continue
		var le := row.get_child(0) as LineEdit
		var opt := row.get_child(1) as OptionButton
		if le == null or opt == null: continue
		if le.text.strip_edges().to_upper() == upper:
			var sel: int = opt.selected
			var action_id: String = ACTIONS_IDS[sel] if sel < ACTIONS_IDS.size() else ""
			_execute_action(action_id)
			var action_lbl: String = ACTIONS_LBLS[sel] if sel < ACTIONS_LBLS.size() else action_id
			_push_log("[color=#ffd166]← " + line + "[/color]  [color=#06d6a0]→ " + action_lbl + "[/color]")
			matched = true
			break
	if not matched:
		_push_log("[color=#ffd166]← " + line + "[/color]  [color=#aaaaaa](sin acción)[/color]")

func _on_microbit_msg(args) -> void:
	var msg: String = str(args[0])
	if msg.begins_with("STATE:"): _on_state_change(msg.substr(6))
	elif msg.begins_with("RX:"): _on_data_received(msg.substr(3))
	elif msg.begins_with("ERR:"): _push_log("[color=#ff6b6b]! " + msg.substr(4) + "[/color]")

func _send_to_microbit(text: String) -> void:
	if not _connected or not OS.has_feature("web"): return
	JavaScriptBridge.get_interface("window").enviarAMicrobit(text)

func _on_clear_log() -> void:
	_log_lines.clear()
	if _log_label: _log_label.clear()

func _push_log(line: String) -> void:
	_log_lines.append(line)
	if _log_lines.size() > LOG_MAX: _log_lines.pop_front()
	if _log_label:
		_log_label.clear()
		_log_label.append_text("\n".join(_log_lines))

# ── Serialización ─────────────────────────────────────────────────────────────

func get_eventos_data() -> Dictionary:
	var pairs := []
	if _pairs_vbox:
		for row in _pairs_vbox.get_children():
			if not row is HBoxContainer: continue
			var le := row.get_child(0) as LineEdit
			var opt := row.get_child(1) as OptionButton
			if le == null or opt == null: continue
			var sel: int = opt.selected
			var action_id: String = ACTIONS_IDS[sel] if sel < ACTIONS_IDS.size() else ""
			pairs.append({"keyword": le.text, "action": action_id})
	return {"keywords": _keywords.duplicate(), "word_actions": pairs}

func load_eventos_data(d: Dictionary) -> void:
	if d.has("keywords"):
		for id in EVENT_IDS:
			if d["keywords"].has(id):
				_keywords[id] = d["keywords"][id]
				if _line_edits.has(id):
					_line_edits[id].text = _keywords[id]
	if d.has("word_actions") and _pairs_vbox != null:
		for child in _pairs_vbox.get_children():
			child.queue_free()
		for pair in d["word_actions"]:
			_add_pair_row(pair.get("keyword", ""), pair.get("action", ""))

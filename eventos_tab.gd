extends VBoxContainer
## Pestaña Eventos: conexión con la placa (Echidna Black2, micro:bit o texto) y
## tres sub-pestañas: Sensores (gráficas + umbrales), Placa → Juego y Juego → Placa.

# ── Eventos del juego (juego → placa) ─────────────────────────────────────────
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

# ── Acciones del juego (placa → juego) ────────────────────────────────────────
const ACTIONS_IDS := [
	"", "ui_accept", "ui_up", "ui_left", "ui_right", "ui_down",
	"game_restart", "game_heal", "game_damage", "game_points", "game_stop"
]
const ACTIONS_LBLS := [
	"Ninguna", "Saltar (Espacio)", "Saltar (Arriba)", "Izquierda", "Derecha", "Agacharse",
	"Reiniciar nivel", "Curar", "Recibir daño", "Marcar puntos", "Parar movimiento"
]
const ACTIONS_DESC := [
	"No hace nada", "El personaje salta (como la tecla Espacio)", "El personaje salta (como la flecha arriba)",
	"Empieza a andar a la izquierda hasta «Parar movimiento»", "Empieza a andar a la derecha hasta «Parar movimiento»",
	"Se agacha hasta «Parar movimiento»", "Vuelve a empezar el nivel", "Recupera una vida",
	"Pierde una vida", "Suma 100 puntos", "Suelta izquierda, derecha y agacharse"
]
# Acciones que se mantienen pulsadas hasta recibir game_stop
const CONTINUOUS_ACTIONS := ["ui_left", "ui_right", "ui_down"]

const DEFAULT_PAIRS := [
	{"keyword": "A", "action": "ui_accept"},
	{"keyword": "B", "action": "ui_down"},
]

# ── Placas ───────────────────────────────────────────────────────────────────
const PLACAS_IDS  := ["echidna", "microbit", "texto"]
const PLACAS_LBLS := ["Echidna Black2", "micro:bit", "Arduino / otra (texto 9600)"]

# Lo que la Echidna envía al juego, agrupado por sensor (orden del desplegable)
const ECHIDNA_SENSOR_GROUPS := [
	["Joystick",    ["IZQUIERDA", "DERECHA", "ARRIBA", "ABAJO", "CENTRO"]],
	["Botones",     ["SL", "SL_SUELTA", "SR", "SR_SUELTA"]],
	["Luz",         ["OSCURO", "LUZ"]],
	["Micrófono",   ["PALMADA"]],
	["Movimiento",  ["INCLINA_IZQ", "INCLINA_DER", "INCLINA_DELANTE", "INCLINA_ATRAS", "PLANA", "AGITAR"]],
	["Temperatura", ["CALOR", "FRESCO"]],
]
const ECHIDNA_SENSOR_DESC := {
	"IZQUIERDA": "joystick a la izquierda", "DERECHA": "joystick a la derecha",
	"ARRIBA": "joystick arriba", "ABAJO": "joystick abajo", "CENTRO": "joystick vuelve al centro",
	"SL": "pulsar SL", "SL_SUELTA": "soltar SL", "SR": "pulsar SR (o el joystick)", "SR_SUELTA": "soltar SR",
	"OSCURO": "luz por debajo del umbral", "LUZ": "vuelve la luz",
	"PALMADA": "sonido por encima del umbral",
	"INCLINA_IZQ": "placa inclinada a la izquierda", "INCLINA_DER": "placa inclinada a la derecha",
	"INCLINA_DELANTE": "placa inclinada hacia delante", "INCLINA_ATRAS": "placa inclinada hacia atrás",
	"PLANA": "placa en horizontal", "AGITAR": "sacudir la placa",
	"CALOR": "temperatura por encima del umbral", "FRESCO": "vuelve a bajar la temperatura",
}

# Lo que el juego puede mandar a la Echidna, agrupado (orden del desplegable)
const ECHIDNA_CMD_GROUPS := [
	["LED rojo",    ["LED_ROJO", "LED_ROJO_ON", "LED_ROJO_OFF"]],
	["LED naranja", ["LED_NARANJA", "LED_NARANJA_ON", "LED_NARANJA_OFF"]],
	["LED verde",   ["LED_VERDE", "LED_VERDE_ON", "LED_VERDE_OFF"]],
	["Sonido",      ["PITIDO", "PITIDO_LARGO", "ZUMBADOR_ON", "ZUMBADOR_OFF"]],
	["LED RGB",     ["RGB_ROJO", "RGB_NARANJA", "RGB_AMARILLO", "RGB_VERDE", "RGB_CIAN",
					 "RGB_AZUL", "RGB_MAGENTA", "RGB_BLANCO", "RGB_APAGA"]],
	["Secuencias",  ["CELEBRA", "ALARMA", "SEMAFORO", "APAGA_TODO"]],
]
const ECHIDNA_CMD_DESC := {
	"LED_ROJO": "parpadeo", "LED_ROJO_ON": "encender", "LED_ROJO_OFF": "apagar",
	"LED_NARANJA": "parpadeo", "LED_NARANJA_ON": "encender", "LED_NARANJA_OFF": "apagar",
	"LED_VERDE": "parpadeo", "LED_VERDE_ON": "encender", "LED_VERDE_OFF": "apagar",
	"PITIDO": "corto", "PITIDO_LARGO": "largo", "ZUMBADOR_ON": "encender", "ZUMBADOR_OFF": "apagar",
	"RGB_ROJO": "rojo", "RGB_NARANJA": "naranja", "RGB_AMARILLO": "amarillo", "RGB_VERDE": "verde",
	"RGB_CIAN": "cian", "RGB_AZUL": "azul", "RGB_MAGENTA": "magenta", "RGB_BLANCO": "blanco",
	"RGB_APAGA": "apagar",
	"CELEBRA": "verde y pitidos", "ALARMA": "rojo y pitidos", "SEMAFORO": "verde, naranja, rojo",
	"APAGA_TODO": "apaga LEDs y sonido",
}

const ECHIDNA_EVENT_DEFAULTS := {
	"jumped": "LED_VERDE", "crouched": "LED_NARANJA", "fruit_collected": "PITIDO",
	"player_died": "ALARMA", "level_restarted": "RGB_AZUL",
	"level_started": "RGB_VERDE", "back_to_menu_pressed": "APAGA_TODO", "test_level_pressed": "SEMAFORO",
}
const ECHIDNA_PAIRS := [
	{"keyword": "IZQUIERDA", "action": "ui_left"},
	{"keyword": "DERECHA",   "action": "ui_right"},
	{"keyword": "CENTRO",    "action": "game_stop"},
	{"keyword": "SR",        "action": "ui_accept"},
	{"keyword": "ABAJO",     "action": "ui_down"},
	{"keyword": "PALMADA",   "action": "ui_accept"},
]

# Umbrales (luz y micro = -1: se calibran solos al conectar)
const UMBRALES_DEF := {"joy": 300.0, "luz": -1.0, "micro": -1.0, "incl": 0.45, "agitar": 1.8, "temp": 30.0}

# Grupos de palabras excluyentes (para iluminar la etiqueta activa)
const EXCLUSIVOS := [
	["IZQUIERDA", "DERECHA"], ["ARRIBA", "ABAJO"], ["OSCURO", "LUZ"], ["CALOR", "FRESCO"],
	["INCLINA_IZQ", "INCLINA_DER", "INCLINA_DELANTE", "INCLINA_ATRAS", "PLANA"],
]
const MOMENTANEOS := ["CENTRO", "PALMADA", "AGITAR", "SL_SUELTA", "SR_SUELTA"]

# Controles continuos: un sensor mueve un valor del juego de forma gradual
const FUENTES_IDS  := ["", "jy", "jx", "ay", "ax", "luz"]
const FUENTES_LBLS := ["Nada", "Joystick arriba / abajo", "Joystick izquierda / derecha",
	"Inclinar delante / atrás", "Inclinar izquierda / derecha", "Nivel de luz"]

const LOG_MAX := 40

# ── Colores ──────────────────────────────────────────────────────────────────
const C_PRIMARY := Color("#005da4")
const C_TEXT    := Color("#1c2e51")
const C_MUTED   := Color(0.45, 0.5, 0.62)
const C_CHIP    := Color("#e6ebf7")
const C_CHIP_ON := Color("#06d6a0")
const C_WARN    := Color("#ef476f")

# ── Estado ───────────────────────────────────────────────────────────────────
var _placa       := "echidna"
var _keywords    := {}          # event_id → comando/palabra
var _pairs       : Array = []   # [{keyword, action}]
var _umbrales    := UMBRALES_DEF.duplicate()
var _connected   := false
var _log_lines   := []
var _js_callback = null
var _held_actions := []
var _tamano := {"fuente": "", "invertir": false}   # control continuo del tamaño
var _moviles := {"fuente": "", "invertir": false}  # control continuo de las plataformas móviles
var _mover := {"fuente": "", "invertir": false}    # control continuo de andar izquierda/derecha
var _mover_dir := ""                               # acción pulsada por ese control
var _tamano_ultimo := 1.0
var _ultimo_mon := {}

# ── Referencias UI ───────────────────────────────────────────────────────────
var _opt_placa    : OptionButton
var _btn_conectar : Button
var _lbl_estado   : Label
var _lbl_nota     : Label
var _iframe_panel : PanelContainer
var _subtabs      : TabContainer
var _sensores_box : Control
var _sensores_msg : Label
var _pairs_vbox   : VBoxContainer
var _cmd_grid     : GridContainer
var _manual_box   : HBoxContainer
var _tip_lbl      : Label
var _logs         : Array = []    # RichTextLabels que muestran el mismo log
var _chips        := {}           # palabra → Label
var _sliders      := {}           # clave umbral → HSlider
var _slider_lbls  := {}           # clave umbral → Label
var _graph_luz    : SensorGraph
var _graph_micro  : SensorGraph
var _graph_acel   : SensorGraph
var _graph_temp   : SensorGraph
var _pad          : JoystickPad
var _val_lbls     := {}           # nombre → Label con el valor actual
var _btn_sl       : Panel
var _btn_sr       : Panel
var _analog_box   : Control
var _opt_tamano   : OptionButton
var _chk_tamano   : CheckBox
var _lbl_tamano   : Label
var _bar_tamano   : ProgressBar

# ─────────────────────────────────────────────────────────────────────────────

func _ready() -> void:
	_keywords = _event_defaults(_placa).duplicate()
	_pairs = _pair_defaults(_placa).duplicate(true)
	call_deferred("_build_ui")

func _event_defaults(placa: String) -> Dictionary:
	return ECHIDNA_EVENT_DEFAULTS if placa == "echidna" else EVENT_DEFAULTS

func _pair_defaults(placa: String) -> Array:
	return ECHIDNA_PAIRS if placa == "echidna" else DEFAULT_PAIRS

# ══ Construcción de la interfaz ══════════════════════════════════════════════

func _build_ui() -> void:
	add_theme_constant_override("separation", 8)
	_build_top_bar()

	_subtabs = TabContainer.new()
	_subtabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_subtabs.add_theme_color_override("font_selected_color", C_PRIMARY)
	_subtabs.add_theme_color_override("font_unselected_color", C_MUTED)
	_subtabs.add_theme_color_override("font_hovered_color", C_TEXT)
	add_child(_subtabs)

	var t1 := _build_tab_sensores()
	t1.name = "Sensores"
	_subtabs.add_child(t1)
	var t2 := _build_tab_entrada()
	t2.name = "Placa -> Juego"
	_subtabs.add_child(t2)
	var t3 := _build_tab_salida()
	t3.name = "Juego -> Placa"
	_subtabs.add_child(t3)

	_apply_placa_ui()
	call_deferred("_connect_game_events")
	if OS.has_feature("web"):
		call_deferred("_setup_js")

func _build_top_bar() -> void:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	add_child(hbox)

	_opt_placa = OptionButton.new()
	_opt_placa.focus_mode = Control.FOCUS_NONE
	_opt_placa.custom_minimum_size = Vector2(190, 36)
	for i in PLACAS_LBLS.size():
		_opt_placa.add_item(PLACAS_LBLS[i], i)
	_opt_placa.selected = PLACAS_IDS.find(_placa)
	_opt_placa.item_selected.connect(_on_placa_selected)
	hbox.add_child(_opt_placa)

	_btn_conectar = Button.new()
	_btn_conectar.text = "Conectar placa"
	_btn_conectar.custom_minimum_size = Vector2(170, 36)
	_btn_conectar.focus_mode = Control.FOCUS_NONE
	_btn_conectar.pressed.connect(_on_conectar_pressed)
	hbox.add_child(_btn_conectar)

	_lbl_estado = Label.new()
	_lbl_estado.text = "Desconectado"
	_lbl_estado.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hbox.add_child(_lbl_estado)

	var btn_help := Button.new()
	btn_help.text = "?  Ayuda"
	btn_help.tooltip_text = "Esquema de la placa, palabras, comandos y acciones"
	btn_help.focus_mode = Control.FOCUS_NONE
	btn_help.custom_minimum_size = Vector2(110, 36)
	btn_help.pressed.connect(_on_ayuda)
	hbox.add_child(btn_help)

	_lbl_nota = Label.new()
	_lbl_nota.text = "Chrome, Edge o Chromium."
	_lbl_nota.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_nota.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_nota.add_theme_font_size_override("font_size", 11)
	_lbl_nota.add_theme_color_override("font_color", C_MUTED)
	hbox.add_child(_lbl_nota)

	# Aviso cuando el juego está incrustado en un iframe (el navegador bloquea WebSerial)
	_iframe_panel = PanelContainer.new()
	_iframe_panel.add_theme_stylebox_override("panel", _box(Color(1.0, 0.87, 0.3), 8))
	_iframe_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_iframe_panel.visible = false
	hbox.add_child(_iframe_panel)
	var ip := HBoxContainer.new()
	ip.add_theme_constant_override("separation", 12)
	_iframe_panel.add_child(ip)
	var ip_lbl := Label.new()
	ip_lbl.text = "Página incrustada: el navegador bloquea el puerto serie. Abre EduCraft en su propia pestaña."
	ip_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ip_lbl.add_theme_font_size_override("font_size", 11)
	ip_lbl.add_theme_color_override("font_color", Color(0.2, 0.14, 0.0))
	ip.add_child(ip_lbl)
	var ip_btn := Button.new()
	ip_btn.text = "Abrir en otra pestaña"
	ip_btn.focus_mode = Control.FOCUS_NONE
	ip_btn.pressed.connect(func(): JavaScriptBridge.eval("window.open(window.location.href, '_blank')"))
	ip.add_child(ip_btn)

func _on_ayuda() -> void:
	var acciones: Array = []
	for i in range(1, ACTIONS_LBLS.size()):
		acciones.append([ACTIONS_LBLS[i], ACTIONS_DESC[i]])
	HelpPanel.open(get_tree(), {
		"sensor_groups": ECHIDNA_SENSOR_GROUPS, "sensor_desc": ECHIDNA_SENSOR_DESC,
		"cmd_groups": ECHIDNA_CMD_GROUPS, "cmd_desc": ECHIDNA_CMD_DESC,
		"actions": acciones, "fuentes": FUENTES_LBLS.slice(1),
	})

# ── Sub-pestaña 1: Sensores ──────────────────────────────────────────────────

func _build_tab_sensores() -> Control:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)

	_sensores_msg = Label.new()
	_sensores_msg.text = "Los sensores en directo solo están disponibles con la Echidna Black2.\n" \
		+ "Con micro:bit o Arduino, programa tu placa para que envíe palabras y configúralas en «Placa -> Juego»."
	_sensores_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sensores_msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sensores_msg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sensores_msg.add_theme_color_override("font_color", C_MUTED)
	root.add_child(_sensores_msg)

	var box := VBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	root.add_child(box)
	_sensores_box = box

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	box.add_child(top)
	var hint := Label.new()
	hint.text = "Mueve los deslizadores: la línea discontinua es el umbral. Cuando la señal entra en la zona sombreada, la placa envía la palabra (se ilumina en verde)."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", C_MUTED)
	top.add_child(hint)
	var btn_cal := Button.new()
	btn_cal.text = "Recalibrar luz y micro"
	btn_cal.focus_mode = Control.FOCUS_NONE
	btn_cal.tooltip_text = "Toma la luz y el ruido actuales como referencia"
	btn_cal.pressed.connect(_on_recalibrar)
	top.add_child(btn_cal)
	var btn_def := Button.new()
	btn_def.text = "Valores por defecto"
	btn_def.focus_mode = Control.FOCUS_NONE
	btn_def.pressed.connect(_on_umbrales_defecto)
	top.add_child(btn_def)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

	# Joystick
	var c := _card(grid, "Joystick", "joy")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	c.add_child(row)
	_pad = JoystickPad.new()
	_pad.custom_minimum_size = Vector2(96, 96)
	row.add_child(_pad)
	var chips_col := VBoxContainer.new()
	chips_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(chips_col)
	_chip_row(chips_col, ["IZQUIERDA", "DERECHA"])
	_chip_row(chips_col, ["ARRIBA", "ABAJO"])
	_chip_row(chips_col, ["CENTRO"])
	_slider_row(c, "Sensibilidad", "joy", 100, 480, 10, "distancia al centro: %d")

	# Botones
	c = _card(grid, "Botones", "")
	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 40)
	brow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.add_child(brow)
	_btn_sl = _boton_indicador(brow, "SL")
	_btn_sr = _boton_indicador(brow, "SR")
	_chip_row(c, ["SL", "SL_SUELTA", "SR", "SR_SUELTA"])
	var nota := Label.new()
	nota.text = "Pulsar el joystick equivale a SR."
	nota.add_theme_font_size_override("font_size", 10)
	nota.add_theme_color_override("font_color", C_MUTED)
	c.add_child(nota)

	# Luz
	c = _card(grid, "Luz", "luz")
	_graph_luz = _graph(c, 0, 1023)
	_chip_row(c, ["OSCURO", "LUZ"])
	_slider_row(c, "Umbral oscuro", "luz", 10, 1000, 5, "OSCURO por debajo de %d")

	# Micrófono
	c = _card(grid, "Micrófono", "micro")
	_graph_micro = _graph(c, 0, 1023)
	_chip_row(c, ["PALMADA"])
	_slider_row(c, "Umbral palmada", "micro", 20, 1020, 5, "PALMADA por encima de %d")

	# Movimiento (acelerómetro)
	c = _card(grid, "Movimiento (acelerómetro)", "acel")
	_graph_acel = _graph(c, -1.5, 1.5)
	_graph_acel.series_colors = [Color("#ef476f"), Color("#06a77d"), Color("#3a86ff")]
	_graph_acel.series_names = PackedStringArray(["X", "Y", "Z"])
	_chip_row(c, ["INCLINA_IZQ", "INCLINA_DER", "PLANA"])
	_chip_row(c, ["INCLINA_DELANTE", "INCLINA_ATRAS", "AGITAR"])
	_slider_row(c, "Inclinación", "incl", 0.15, 0.95, 0.05, "a partir de %.2f g")
	_slider_row(c, "Agitar", "agitar", 1.2, 3.0, 0.1, "fuerza mayor de %.1f g")

	# Temperatura
	c = _card(grid, "Temperatura", "temp")
	_graph_temp = _graph(c, 0, 45)
	_chip_row(c, ["CALOR", "FRESCO"])
	_slider_row(c, "Umbral calor", "temp", 10, 45, 0.5, "CALOR por encima de %.1f °C")

	_refresh_thresholds()
	return root

func _card(parent: Control, title: String, val_key: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(320, 0)
	parent.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := Label.new()
	t.text = title
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_font_size_override("font_size", 14)
	t.add_theme_color_override("font_color", C_TEXT)
	head.add_child(t)
	if val_key != "":
		var val := Label.new()
		val.text = "-"
		val.add_theme_font_size_override("font_size", 13)
		val.add_theme_color_override("font_color", C_PRIMARY)
		head.add_child(val)
		_val_lbls[val_key] = val
	return v

func _graph(parent: Control, vmin: float, vmax: float) -> SensorGraph:
	var g := SensorGraph.new()
	g.min_value = vmin
	g.max_value = vmax
	g.custom_minimum_size = Vector2(0, 78)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(g)
	return g

func _chip_row(parent: Control, words: Array) -> void:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 4)
	row.add_theme_constant_override("v_separation", 4)
	parent.add_child(row)
	for w in words:
		var chip := Label.new()
		chip.text = w
		chip.tooltip_text = ECHIDNA_SENSOR_DESC.get(w, "")
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		chip.add_theme_font_size_override("font_size", 10)
		row.add_child(chip)
		_chips[w] = chip
		_set_chip(w, false)

func _set_chip(word: String, on: bool) -> void:
	var chip: Label = _chips.get(word)
	if chip == null: return
	chip.add_theme_stylebox_override("normal", _box(C_CHIP_ON if on else C_CHIP, 10, 7, 2))
	chip.add_theme_color_override("font_color", Color.WHITE if on else C_MUTED)

func _flash_chip(word: String) -> void:
	_set_chip(word, true)
	get_tree().create_timer(0.6).timeout.connect(_set_chip.bind(word, false))

func _boton_indicador(parent: Control, txt: String) -> Panel:
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(col)
	var p := Panel.new()
	p.custom_minimum_size = Vector2(46, 46)
	p.add_theme_stylebox_override("panel", _box(C_CHIP, 23))
	col.add_child(p)
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", C_TEXT)
	col.add_child(l)
	return p

func _slider_row(parent: Control, title: String, key: String, vmin: float, vmax: float, step: float, fmt: String) -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	parent.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 11)
	head.add_child(t)
	var l := Label.new()
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", C_MUTED)
	head.add_child(l)
	var s := HSlider.new()
	s.min_value = vmin
	s.max_value = vmax
	s.step = step
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size = Vector2(0, 20)
	s.focus_mode = Control.FOCUS_NONE
	s.set_meta("fmt", fmt)
	var track := _box(Color("#dfe5f4"), 3, 0, 3)
	var fill := _box(C_PRIMARY, 3, 0, 3)
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	col.add_child(s)
	_sliders[key] = s
	_slider_lbls[key] = l
	_sync_slider(key)
	s.value_changed.connect(_on_slider_changed.bind(key))

func _sync_slider(key: String) -> void:
	var s: HSlider = _sliders.get(key)
	if s == null: return
	var v: float = _umbrales.get(key, -1.0)
	s.set_value_no_signal(v if v >= 0 else (s.min_value + s.max_value) / 2.0)
	var l: Label = _slider_lbls[key]
	l.text = (s.get_meta("fmt") % v) if v >= 0 else "automático al conectar"

func _on_slider_changed(v: float, key: String) -> void:
	_umbrales[key] = v
	_sync_slider(key)
	_refresh_thresholds()
	_send_umbrales()

func _refresh_thresholds() -> void:
	if _pad: _pad.set_umbral(_umbrales["joy"])
	if _graph_luz:
		_graph_luz.set_thresholds([{"value": _umbrales["luz"], "color": C_WARN, "above": false}] if _umbrales["luz"] >= 0 else [])
	if _graph_micro:
		_graph_micro.set_thresholds([{"value": _umbrales["micro"], "color": C_WARN, "above": true}] if _umbrales["micro"] >= 0 else [])
	if _graph_acel:
		var i: float = _umbrales["incl"]
		_graph_acel.set_thresholds([{"value": i, "color": C_WARN, "above": true}, {"value": -i, "color": C_WARN, "above": false}])
	if _graph_temp:
		_graph_temp.set_thresholds([{"value": _umbrales["temp"], "color": C_WARN, "above": true}])

func _on_recalibrar() -> void:
	if _connected and OS.has_feature("web"):
		JavaScriptBridge.get_interface("window").placaCalibrar()
	else:
		_push_log("[color=#ff6b6b]Conecta la Echidna para calibrar[/color]")

func _on_umbrales_defecto() -> void:
	_umbrales = UMBRALES_DEF.duplicate()
	for k in _sliders: _sync_slider(k)
	_refresh_thresholds()
	_send_umbrales()
	_on_recalibrar()

func _send_umbrales() -> void:
	if not OS.has_feature("web"): return
	JavaScriptBridge.get_interface("window").placaUmbrales(JSON.stringify(_umbrales))

# ── Sub-pestaña 2: Placa → Juego ─────────────────────────────────────────────

func _build_tab_entrada() -> Control:
	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 16)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 6)
	root.add_child(left)

	var lbl := Label.new()
	lbl.text = "Cuando la placa envía…  el juego hace…"
	lbl.add_theme_font_size_override("font_size", 13)
	left.add_child(lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	_pairs_vbox = VBoxContainer.new()
	_pairs_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pairs_vbox.add_theme_constant_override("separation", 4)
	scroll.add_child(_pairs_vbox)

	var btn_add := Button.new()
	btn_add.text = "+ Añadir regla"
	btn_add.focus_mode = Control.FOCUS_NONE
	btn_add.pressed.connect(func():
		_pairs.append({"keyword": "", "action": ""})
		_rebuild_pairs())
	left.add_child(btn_add)

	_analog_box = _build_analog_panel()
	left.add_child(_analog_box)

	var tip_panel := PanelContainer.new()
	tip_panel.add_theme_stylebox_override("panel", _box(Color(0.86, 0.93, 1.0), 8, 10, 8))
	left.add_child(tip_panel)
	_tip_lbl = Label.new()
	_tip_lbl.add_theme_font_size_override("font_size", 11)
	_tip_lbl.add_theme_color_override("font_color", Color(0.15, 0.25, 0.5))
	_tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_panel.add_child(_tip_lbl)

	root.add_child(_build_log_panel())
	return root

func _rebuild_pairs() -> void:
	if _pairs_vbox == null: return
	for ch in _pairs_vbox.get_children():
		_pairs_vbox.remove_child(ch)
		ch.queue_free()
	for i in _pairs.size():
		_add_pair_row(i)

func _add_pair_row(i: int) -> void:
	var pair: Dictionary = _pairs[i]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_pairs_vbox.add_child(row)

	if _placa == "echidna":
		var opt := _grouped_option(ECHIDNA_SENSOR_GROUPS, ECHIDNA_SENSOR_DESC, pair["keyword"], "Elige evento…")
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opt.item_selected.connect(func(idx): _pairs[i]["keyword"] = str(opt.get_item_metadata(idx)))
		row.add_child(opt)
	else:
		var le := LineEdit.new()
		le.text = pair["keyword"]
		le.placeholder_text = "palabra..."
		le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		le.text_changed.connect(func(t): _pairs[i]["keyword"] = t)
		row.add_child(le)

	var arrow := Label.new()
	arrow.text = ">"
	arrow.add_theme_color_override("font_color", C_MUTED)
	row.add_child(arrow)

	var act := OptionButton.new()
	act.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act.focus_mode = Control.FOCUS_NONE
	for k in ACTIONS_LBLS.size():
		act.add_item(ACTIONS_LBLS[k], k)
	act.selected = max(ACTIONS_IDS.find(pair["action"]), 0)
	act.item_selected.connect(func(idx): _pairs[i]["action"] = ACTIONS_IDS[idx])
	row.add_child(act)

	var rm := Button.new()
	rm.text = "×"
	rm.custom_minimum_size = Vector2(32, 0)
	rm.focus_mode = Control.FOCUS_NONE
	rm.pressed.connect(func():
		_pairs.remove_at(i)
		_rebuild_pairs())
	row.add_child(rm)

func _build_analog_panel() -> Control:
	var panel := PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	panel.add_child(v)
	var t := Label.new()
	t.text = "Control continuo: tamaño del personaje (mitad, normal, doble)"
	t.add_theme_font_size_override("font_size", 13)
	v.add_child(t)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	var l := Label.new()
	l.text = "Lo controla:"
	l.add_theme_font_size_override("font_size", 12)
	row.add_child(l)
	_opt_tamano = OptionButton.new()
	_opt_tamano.focus_mode = Control.FOCUS_NONE
	_opt_tamano.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in FUENTES_LBLS.size():
		_opt_tamano.add_item(FUENTES_LBLS[i], i)
	_opt_tamano.item_selected.connect(func(idx):
		_tamano["fuente"] = FUENTES_IDS[idx]
		if _tamano["fuente"] == "": _set_tamano(1.0))
	row.add_child(_opt_tamano)
	_chk_tamano = CheckBox.new()
	_chk_tamano.text = "Invertir"
	_chk_tamano.focus_mode = Control.FOCUS_NONE
	_chk_tamano.toggled.connect(func(on): _tamano["invertir"] = on)
	row.add_child(_chk_tamano)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	v.add_child(row2)
	var a := Label.new()
	a.text = "x0.5"
	a.add_theme_font_size_override("font_size", 10)
	row2.add_child(a)
	_bar_tamano = ProgressBar.new()
	_bar_tamano.min_value = -1.0
	_bar_tamano.max_value = 1.0
	_bar_tamano.step = 0.01
	_bar_tamano.show_percentage = false
	_bar_tamano.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar_tamano.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar_tamano.custom_minimum_size = Vector2(0, 10)
	row2.add_child(_bar_tamano)
	var b := Label.new()
	b.text = "x2"
	b.add_theme_font_size_override("font_size", 10)
	row2.add_child(b)
	_lbl_tamano = Label.new()
	_lbl_tamano.text = "x1.00"
	_lbl_tamano.custom_minimum_size = Vector2(50, 0)
	_lbl_tamano.add_theme_color_override("font_color", C_PRIMARY)
	row2.add_child(_lbl_tamano)
	_sync_tamano_ui()
	return panel

func _sync_tamano_ui() -> void:
	if _opt_tamano == null: return
	_opt_tamano.selected = max(FUENTES_IDS.find(_tamano["fuente"]), 0)
	_chk_tamano.set_pressed_no_signal(_tamano["invertir"])

## Convierte la lectura del sensor elegido en un valor entre -1 y 1.
func _fuente_valor(fuente: String, d: Dictionary) -> float:
	var t := 0.0
	match fuente:
		"jy": t = (float(d.get("jy", 512)) - 512.0) / 512.0
		"jx": t = (float(d.get("jx", 512)) - 512.0) / 512.0
		"ay": t = float(d.get("ay", 0.0)) / 0.7
		"ax": t = float(d.get("ax", 0.0)) / 0.7
		"luz":
			# Referencia = luz normal del aula (el umbral de oscuro es la mitad)
			var ref: float = _umbrales["luz"] * 2.0 if _umbrales["luz"] > 0 else 400.0
			t = float(d.get("luz", 0)) / ref - 1.0
	if absf(t) < 0.08: t = 0.0          # zona muerta para que «normal» sea estable
	return clampf(t, -1.0, 1.0)

func _actualizar_tamano(d: Dictionary) -> void:
	# Plataformas móviles: el sensor marca hacia dónde y cuán rápido se mueven
	_actualizar_mover(d)
	var fm: String = _moviles["fuente"]
	if fm != "":
		var tm := _fuente_valor(fm, d)
		Events.moving_control = -tm if _moviles["invertir"] else tm
	var fuente: String = _tamano["fuente"]
	if fuente == "": return
	var t := _fuente_valor(fuente, d)
	if _tamano["invertir"]: t = -t
	_set_tamano(pow(2.0, t))          # -1 → x0.5, 0 → x1, 1 → x2

## Andar a izquierda/derecha según un sensor: la inclinación marca sentido y velocidad.
func _actualizar_mover(d: Dictionary) -> void:
	var f: String = _mover["fuente"]
	if f == "": return
	var t := _fuente_valor(f, d)
	if _mover["invertir"]: t = -t
	var accion := ""
	if t <= -0.12: accion = "ui_left"
	elif t >= 0.12: accion = "ui_right"
	if _mover_dir != "" and _mover_dir != accion:
		Input.action_release(_mover_dir)
	_mover_dir = accion
	if accion != "":
		Input.action_press(accion, clampf(absf(t) * 1.3, 0.25, 1.0))   # más inclinación, más rápido

func _soltar_mover() -> void:
	if _mover_dir != "":
		Input.action_release(_mover_dir)
		_mover_dir = ""

func _set_tamano(k: float) -> void:
	if _bar_tamano:
		_bar_tamano.value = log(k) / log(2.0)
		_lbl_tamano.text = "x%.2f" % k
	if absf(k - _tamano_ultimo) > 0.01 or (k == 1.0 and _tamano_ultimo != 1.0):
		_tamano_ultimo = k
		Events.player_size = k
		Events.player_size_target.emit(k)

# ── Sub-pestaña 3: Juego → Placa ─────────────────────────────────────────────

func _build_tab_salida() -> Control:
	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 16)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 6)
	root.add_child(left)

	var lbl := Label.new()
	lbl.text = "Cuando en el juego pasa…  la placa hace…"
	lbl.add_theme_font_size_override("font_size", 13)
	left.add_child(lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	_cmd_grid = GridContainer.new()
	_cmd_grid.columns = 3
	_cmd_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cmd_grid.add_theme_constant_override("h_separation", 8)
	_cmd_grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(_cmd_grid)

	var sep := HSeparator.new()
	left.add_child(sep)
	var lbl2 := Label.new()
	lbl2.text = "Probar un comando a mano"
	lbl2.add_theme_font_size_override("font_size", 13)
	left.add_child(lbl2)
	_manual_box = HBoxContainer.new()
	_manual_box.add_theme_constant_override("separation", 8)
	left.add_child(_manual_box)

	root.add_child(_build_log_panel())
	return root

func _rebuild_commands() -> void:
	if _cmd_grid == null: return
	for ch in _cmd_grid.get_children():
		_cmd_grid.remove_child(ch)
		ch.queue_free()
	for id in EVENT_IDS:
		var l := Label.new()
		l.text = EVENT_LABELS.get(id, id)
		l.custom_minimum_size = Vector2(110, 0)
		l.add_theme_font_size_override("font_size", 12)
		_cmd_grid.add_child(l)
		if _placa == "echidna":
			var opt := _grouped_option(ECHIDNA_CMD_GROUPS, ECHIDNA_CMD_DESC, _keywords.get(id, ""), "Nada")
			opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			opt.item_selected.connect(func(idx): _keywords[id] = str(opt.get_item_metadata(idx)))
			_cmd_grid.add_child(opt)
		else:
			var le := LineEdit.new()
			le.text = _keywords.get(id, "")
			le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			le.text_changed.connect(func(t): _keywords[id] = t)
			_cmd_grid.add_child(le)
		var b := Button.new()
		b.text = "Probar"
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func(): _enviar(_keywords.get(id, ""), "(prueba)"))
		_cmd_grid.add_child(b)

	# Envío manual
	for ch in _manual_box.get_children():
		_manual_box.remove_child(ch)
		ch.queue_free()
	var getter: Callable
	if _placa == "echidna":
		var opt := _grouped_option(ECHIDNA_CMD_GROUPS, ECHIDNA_CMD_DESC, "PITIDO", "")
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_manual_box.add_child(opt)
		getter = func(): return str(opt.get_item_metadata(opt.selected))
	else:
		var le := LineEdit.new()
		le.placeholder_text = "texto a enviar..."
		le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_manual_box.add_child(le)
		getter = func(): return le.text
	var send := Button.new()
	send.text = "Enviar"
	send.focus_mode = Control.FOCUS_NONE
	send.pressed.connect(func(): _enviar(getter.call(), "(a mano)"))
	_manual_box.add_child(send)

## Desplegable con secciones. Cada opción guarda su palabra en metadata.
func _grouped_option(groups: Array, desc: Dictionary, selected: String, none_label: String) -> OptionButton:
	var opt := OptionButton.new()
	opt.focus_mode = Control.FOCUS_NONE
	opt.fit_to_longest_item = false
	var sel_idx := -1
	if none_label != "":
		opt.add_item(none_label)
		opt.set_item_metadata(opt.item_count - 1, "")
		sel_idx = 0
	for g in groups:
		opt.add_separator(g[0])
		for w in g[1]:
			var d: String = desc.get(w, "")
			opt.add_item(w + ("   (" + d + ")" if d != "" else ""))
			opt.set_item_metadata(opt.item_count - 1, w)
			if w == selected:
				sel_idx = opt.item_count - 1
	# Palabra desconocida (p. ej. de un proyecto antiguo): se conserva al final
	if selected != "" and sel_idx <= 0 and none_label != "":
		opt.add_separator("Otras")
		opt.add_item(selected)
		opt.set_item_metadata(opt.item_count - 1, selected)
		sel_idx = opt.item_count - 1
	if sel_idx >= 0:
		opt.select(sel_idx)
	return opt

# ── Log compartido ───────────────────────────────────────────────────────────

func _build_log_panel() -> Control:
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(330, 0)
	v.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	v.add_child(head)
	var l := Label.new()
	l.text = "Log de comunicación"
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 13)
	head.add_child(l)
	var b := Button.new()
	b.text = "Limpiar"
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(_on_clear_log)
	head.add_child(b)
	var panel := PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(panel)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.scroll_following = true
	rt.add_theme_font_size_override("normal_font_size", 12)
	panel.add_child(rt)
	_logs.append(rt)
	return v

func _on_clear_log() -> void:
	_log_lines.clear()
	for rt in _logs: rt.clear()

func _push_log(line: String) -> void:
	_log_lines.append(line)
	if _log_lines.size() > LOG_MAX: _log_lines.pop_front()
	var txt := "\n".join(_log_lines)
	for rt in _logs:
		rt.clear()
		rt.append_text(txt)

# ── Cambiar de placa ─────────────────────────────────────────────────────────

func _on_placa_selected(idx: int) -> void:
	var nueva: String = PLACAS_IDS[idx]
	if nueva == _placa: return
	if _connected and OS.has_feature("web"):
		JavaScriptBridge.get_interface("window").desconectarPlaca()
	# Si no se ha tocado la configuración, cargar la propia de la nueva placa
	var es_default := _keywords == _event_defaults(_placa) and _pairs == _pair_defaults(_placa)
	_placa = nueva
	if es_default:
		_keywords = _event_defaults(nueva).duplicate()
		_pairs = _pair_defaults(nueva).duplicate(true)
	_apply_placa_ui()

func _apply_placa_ui() -> void:
	var es_echidna := _placa == "echidna"
	if _sensores_box: _sensores_box.visible = es_echidna
	if _sensores_msg: _sensores_msg.visible = not es_echidna
	if _analog_box: _analog_box.visible = es_echidna
	if _subtabs:
		_subtabs.current_tab = 0 if es_echidna else 1
	match _placa:
		"echidna":
			_tip_lbl.text = "La Echidna no se programa: usa su firmware de fábrica. Ajusta cuándo se disparan las palabras en la pestaña «Sensores»."
		"microbit":
			_tip_lbl.text = "MakeCode: bloque  serial > write line > \"PALABRA\"\n" \
				+ "MicroPython:  print(\"PALABRA\")"
		_:
			_tip_lbl.text = "Arduino / ArduinoBlocks:  Serial.begin(9600);  Serial.println(\"PALABRA\");"
	_rebuild_pairs()
	_rebuild_commands()

# ══ Conexión con la placa (placa_bridge.js) ══════════════════════════════════

func _setup_js() -> void:
	_js_callback = JavaScriptBridge.create_callback(_on_placa_msg)
	JavaScriptBridge.get_interface("window")["_godot_placa_cb"] = _js_callback
	if JavaScriptBridge.eval("window.self !== window.top"):
		_btn_conectar.hide()
		_lbl_estado.hide()
		_lbl_nota.hide()
		_iframe_panel.show()

func _on_conectar_pressed() -> void:
	if not OS.has_feature("web"):
		_push_log("[color=#ff6b6b]Solo disponible en la versión web (Chrome/Edge)[/color]")
		return
	var w = JavaScriptBridge.get_interface("window")
	if _connected:
		w.desconectarPlaca()
	else:
		if _placa == "echidna":
			_send_umbrales()
		w.conectarPlaca(_placa)

func _on_placa_msg(args) -> void:
	var msg: String = str(args[0])
	if msg.begins_with("MON:"): _on_monitor(msg.substr(4))
	elif msg.begins_with("RX:"): _on_data_received(msg.substr(3))
	elif msg.begins_with("STATE:"): _on_state_change(msg.substr(6))
	elif msg.begins_with("CAL:"): _on_calibrado(msg.substr(4))
	elif msg.begins_with("INFO:"): _push_log("[color=#8899aa]" + msg.substr(5) + "[/color]")
	elif msg.begins_with("ERR:"): _push_log("[color=#ff6b6b]! " + msg.substr(4) + "[/color]")

func _on_state_change(state: String) -> void:
	_connected = (state == "CONNECTED")
	Events.board_connected = _connected
	if not _connected:
		_release_all_held()
		for w in _chips: _set_chip(w, false)
		_set_tamano(1.0)
		Events.moving_control = 0.0
		_soltar_mover()
	_opt_placa.disabled = _connected
	_lbl_estado.text = "Conectado" if _connected else "Desconectado"
	_lbl_estado.add_theme_color_override("font_color", Color("#06a77d") if _connected else C_TEXT)
	_btn_conectar.text = "Desconectar" if _connected else "Conectar placa"

func _on_calibrado(json: String) -> void:
	var d = JSON.parse_string(json)
	if typeof(d) != TYPE_DICTIONARY: return
	for k in ["luz", "micro"]:
		if d.has(k) and d[k] != null:
			_umbrales[k] = float(d[k])
			_sync_slider(k)
	_refresh_thresholds()
	_push_log("[color=#8899aa]Calibrado: oscuro < %d, palmada > %d[/color]" % [_umbrales["luz"], _umbrales["micro"]])

func _on_monitor(json: String) -> void:
	var d = JSON.parse_string(json)
	if typeof(d) != TYPE_DICTIONARY or _pad == null: return
	_actualizar_tamano(d)
	_pad.set_pos(d.get("jx", 512), d.get("jy", 512))
	_val_lbls["joy"].text = "X %d   Y %d" % [d.get("jx", 0), d.get("jy", 0)]
	_graph_luz.push([d.get("luz", 0)])
	_val_lbls["luz"].text = str(int(d.get("luz", 0)))
	_graph_micro.push([d.get("micro", 0)])
	_val_lbls["micro"].text = str(int(d.get("micro", 0)))
	_graph_acel.push([d.get("ax", 0.0), d.get("ay", 0.0), d.get("az", 0.0)])
	_val_lbls["acel"].text = "X %.2f  Y %.2f  Z %.2f  |%.1f g|" % [d.get("ax", 0.0), d.get("ay", 0.0), d.get("az", 0.0), d.get("g", 0.0)]
	_graph_temp.push([d.get("temp", 0.0)])
	_val_lbls["temp"].text = "%.1f °C" % d.get("temp", 0.0)
	_btn_sl.add_theme_stylebox_override("panel", _box(C_CHIP_ON if d.get("sl", 0) else C_CHIP, 23))
	_btn_sr.add_theme_stylebox_override("panel", _box(C_CHIP_ON if d.get("sr", 0) else C_CHIP, 23))

func _on_data_received(line: String) -> void:
	var upper := line.strip_edges().to_upper()
	_light_word(upper)
	var matched := false
	# Se ejecutan TODAS las reglas de esa palabra (una pila de bloques puede tener varias acciones)
	for pair in _pairs:
		if str(pair["keyword"]).strip_edges().to_upper() == upper and upper != "":
			var action_id: String = pair["action"]
			_execute_action(action_id)
			var idx := ACTIONS_IDS.find(action_id)
			var action_lbl: String = ACTIONS_LBLS[idx] if idx >= 0 else action_id
			_push_log("[color=#e09f00]< " + line + "[/color]  [color=#06a77d]> " + action_lbl + "[/color]")
			matched = true
	if not matched:
		_push_log("[color=#e09f00]< " + line + "[/color]  [color=#aaaaaa](sin acción)[/color]")

func _light_word(w: String) -> void:
	if w in MOMENTANEOS:
		if w == "CENTRO":
			for x in ["IZQUIERDA", "DERECHA", "ARRIBA", "ABAJO"]: _set_chip(x, false)
		elif w == "SL_SUELTA": _set_chip("SL", false)
		elif w == "SR_SUELTA": _set_chip("SR", false)
		_flash_chip(w)
		return
	for grupo in EXCLUSIVOS:
		if w in grupo:
			for x in grupo: _set_chip(x, x == w)
			return
	_set_chip(w, true)

func _enviar(text: String, nota: String) -> void:
	if text.strip_edges() == "": return
	if not _connected:
		_push_log("[color=#ff6b6b]No hay placa conectada[/color]")
		return
	_ejecutar_secuencia(text, nota)

## Envía uno o varios comandos separados por comas. "WAIT 0.5" espera medio segundo
## (así guarda la web las pilas de bloques de «Juego -> Placa»).
func _ejecutar_secuencia(text: String, nota: String) -> void:
	for parte in text.split(","):
		var cmd := parte.strip_edges()
		if cmd == "": continue
		if cmd.to_upper().begins_with("WAIT"):
			var t := cmd.substr(4).strip_edges().to_float()
			if t > 0.0:
				await get_tree().create_timer(minf(t, 10.0)).timeout
			continue
		if not _connected: return
		if OS.has_feature("web"):
			JavaScriptBridge.get_interface("window").enviarAPlaca(cmd)
		_push_log("[color=#3a86ff]> " + cmd + "[/color]  [color=#aaaaaa]" + nota + "[/color]")

# ══ Eventos del juego ════════════════════════════════════════════════════════

func _connect_game_events() -> void:
	Events.jumped.connect(func(_s): _on_event_emit("jumped"))
	Events.crouched.connect(func(_a): _on_event_emit("crouched"))
	Events.fruit_collected.connect(func(_p, _t, _v): _on_event_emit("fruit_collected"))
	Events.player_died.connect(func(_c): _on_event_emit("player_died"))
	Events.level_restarted.connect(func(): _on_event_emit("level_restarted"))
	Events.level_started.connect(func(): _on_event_emit("level_started"))
	Events.back_to_menu_pressed.connect(func(): _on_event_emit("back_to_menu_pressed"))
	Events.test_level_pressed.connect(func(): _on_event_emit("test_level_pressed"))

func _on_event_emit(event_id: String) -> void:
	var kw: String = _keywords.get(event_id, "")
	if kw.strip_edges() == "" or not _connected: return
	_ejecutar_secuencia(kw, EVENT_LABELS.get(event_id, event_id))

## Conexión sin diálogo a la placa que ya se autorizó en el Creator Hub web.
func auto_conectar(tipo: String) -> void:
	if not OS.has_feature("web") or _connected: return
	if tipo in PLACAS_IDS and tipo != _placa:
		_placa = tipo
		if _opt_placa: _opt_placa.selected = PLACAS_IDS.find(tipo)
	if _placa == "echidna":
		_send_umbrales()
	JavaScriptBridge.get_interface("window").conectarPlacaAuto(_placa)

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

# ══ Guardar / cargar (ZIP del proyecto) ══════════════════════════════════════

func get_eventos_data() -> Dictionary:
	return {
		"placa": _placa,
		"keywords": _keywords.duplicate(),
		"word_actions": _pairs.duplicate(true),
		"umbrales": _umbrales.duplicate(),
		"tamano": _tamano.duplicate(),
		"moviles": _moviles.duplicate(),
		"mover": _mover.duplicate(),
	}

func load_eventos_data(d: Dictionary) -> void:
	# Proyectos antiguos (sin "placa") eran de micro:bit
	var p: String = d.get("placa", "microbit")
	if p in PLACAS_IDS:
		_placa = p
		if _opt_placa: _opt_placa.selected = PLACAS_IDS.find(p)
	if d.has("keywords"):
		for id in EVENT_IDS:
			if d["keywords"].has(id):
				_keywords[id] = str(d["keywords"][id])
	if d.has("word_actions"):
		_pairs = []
		for pair in d["word_actions"]:
			_pairs.append({"keyword": str(pair.get("keyword", "")), "action": str(pair.get("action", ""))})
	if d.has("umbrales") and typeof(d["umbrales"]) == TYPE_DICTIONARY:
		for k in UMBRALES_DEF:
			if d["umbrales"].has(k):
				_umbrales[k] = float(d["umbrales"][k])
		for k in _sliders: _sync_slider(k)
		_refresh_thresholds()
		if _connected: _send_umbrales()
	_soltar_mover()
	_mover = {"fuente": "", "invertir": false}
	if d.has("mover") and typeof(d["mover"]) == TYPE_DICTIONARY:
		_mover["fuente"] = str(d["mover"].get("fuente", ""))
		_mover["invertir"] = bool(d["mover"].get("invertir", false))
	_moviles = {"fuente": "", "invertir": false}
	if d.has("moviles") and typeof(d["moviles"]) == TYPE_DICTIONARY:
		_moviles["fuente"] = str(d["moviles"].get("fuente", ""))
		_moviles["invertir"] = bool(d["moviles"].get("invertir", false))
	Events.moving_control_on = _moviles["fuente"] != ""
	Events.moving_control = 0.0
	if d.has("tamano") and typeof(d["tamano"]) == TYPE_DICTIONARY:
		_tamano["fuente"] = str(d["tamano"].get("fuente", ""))
		_tamano["invertir"] = bool(d["tamano"].get("invertir", false))
		_sync_tamano_ui()
	if _subtabs:
		_apply_placa_ui()

# ══ Utilidades ═══════════════════════════════════════════════════════════════

func _box(col: Color, radius: int, mx: int = 12, my: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = mx
	sb.content_margin_right = mx
	sb.content_margin_top = my
	sb.content_margin_bottom = my
	return sb

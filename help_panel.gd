class_name HelpPanel
extends CanvasLayer
## Panel de ayuda a pantalla completa (modal): esquema de la placa y tablas de
## palabras, comandos y acciones. Bloquea el resto del programa hasta cerrarlo.

const C_BG      := Color("#f5f6ff")
const C_CARD    := Color("#ffffff")
const C_PRIMARY := Color("#005da4")
const C_TEXT    := Color("#1c2e51")
const C_MUTED   := Color(0.45, 0.5, 0.62)
const C_HEAD    := Color("#e3ebfa")
const C_ROW_ALT := Color("#f6f8fd")

## datos: {"sensor_groups", "sensor_desc", "cmd_groups", "cmd_desc",
##         "actions" ([[label, descripción]]), "fuentes" ([label])}
static func open(tree: SceneTree, datos: Dictionary) -> HelpPanel:
	var hp := HelpPanel.new()
	hp.layer = 100
	tree.root.add_child(hp)
	hp._build(datos)
	return hp

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()

func _build(d: Dictionary) -> void:
	# Fondo que tapa y bloquea todo
	var shade := ColorRect.new()
	shade.color = Color(0.07, 0.1, 0.2, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 24
	panel.offset_top = 20
	panel.offset_right = -24
	panel.offset_bottom = -20
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_BG
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", sb)
	shade.add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	panel.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	var title := Label.new()
	title.text = "Ayuda: placa Echidna Black2 y eventos"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", C_TEXT)
	head.add_child(title)
	var close := Button.new()
	close.text = "Cerrar  X"
	close.focus_mode = Control.FOCUS_NONE
	close.custom_minimum_size = Vector2(120, 38)
	close.pressed.connect(queue_free)
	head.add_child(close)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	scroll.add_child(body)

	# 1. La placa
	var c := _section(body, "1. La placa y sus componentes")
	var leyenda := HFlowContainer.new()
	leyenda.add_theme_constant_override("h_separation", 16)
	c.add_child(leyenda)
	for item in [["Sensores (entradas)", BoardDiagram.C_SENSOR], ["Actuadores (salidas)", BoardDiagram.C_ACT],
			["Conexiones", BoardDiagram.C_CONN], ["Modo MkMk", BoardDiagram.C_MODE]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		var sw := ColorRect.new()
		sw.color = item[1]
		sw.custom_minimum_size = Vector2(14, 14)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(sw)
		var l := Label.new()
		l.text = item[0]
		l.add_theme_color_override("font_color", C_TEXT)
		l.add_theme_font_size_override("font_size", 12)
		h.add_child(l)
		leyenda.add_child(h)
	var board := BoardDiagram.new()
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_child(board)
	_note(c, "Pon el selector de modo en «Sensores» (testigo rojo apagado) para usar joystick, luz, micrófono, temperatura y acelerómetro.")

	# 2. Palabras que envía la placa
	c = _section(body, "2. Lo que la placa envía al juego (eventos)")
	_note(c, "Úsalas en la pestaña «Placa -> Juego». Los umbrales se ajustan en «Sensores».")
	var rows: Array = []
	for g in d["sensor_groups"]:
		for w in g[1]:
			rows.append([w, g[0], d["sensor_desc"].get(w, "")])
	_table(c, ["Palabra", "Sensor", "Cuándo se envía"], rows, [190, 140, 0])

	# 3. Comandos
	c = _section(body, "3. Lo que el juego puede mandar a la placa (comandos)")
	_note(c, "Elígelos en la pestaña «Juego -> Placa» o pruébalos con «Probar un comando a mano».")
	rows = []
	for g in d["cmd_groups"]:
		for w in g[1]:
			rows.append([w, g[0], d["cmd_desc"].get(w, "")])
	_table(c, ["Comando", "Componente", "Qué hace"], rows, [190, 140, 0])

	# 4. Acciones del juego
	c = _section(body, "4. Acciones que puede hacer el juego")
	_table(c, ["Acción", "Qué pasa en el juego"], d["actions"], [190, 0])

	# 5. Control continuo
	c = _section(body, "5. Control continuo: tamaño del personaje")
	_note(c, "En «Placa -> Juego» puedes elegir un sensor que cambia el tamaño del personaje poco a poco: " \
		+ "en un extremo mide la mitad (x0.5), en reposo es normal (x1) y en el otro extremo el doble (x2). " \
		+ "«Invertir» cambia el sentido. Fuentes: " + ", ".join(d["fuentes"]) + ".")

func _section(parent: Control, text: String) -> VBoxContainer:
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_CARD
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", sb)
	parent.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	var t := Label.new()
	t.text = text
	t.add_theme_font_size_override("font_size", 17)
	t.add_theme_color_override("font_color", C_PRIMARY)
	v.add_child(t)
	return v

func _note(parent: Control, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", C_MUTED)
	parent.add_child(l)

func _table(parent: Control, headers: Array, rows: Array, widths: Array) -> void:
	var grid := GridContainer.new()
	grid.columns = headers.size()
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	parent.add_child(grid)
	for i in headers.size():
		grid.add_child(_cell(str(headers[i]), C_HEAD, true, widths[i]))
	for r in rows.size():
		var bg: Color = C_ROW_ALT if r % 2 == 1 else C_CARD
		for i in headers.size():
			grid.add_child(_cell(str(rows[r][i]), bg, i == 0, widths[i]))

func _cell(text: String, bg: Color, bold: bool, width: float) -> Control:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", sb)
	if width > 0:
		p.custom_minimum_size = Vector2(width, 0)
	else:
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 13 if bold else 12)
	l.add_theme_color_override("font_color", C_PRIMARY if bold else C_TEXT)
	p.add_child(l)
	return p

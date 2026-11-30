class_name BoardDiagram
extends Control
## Esquema dibujado de la EchidnaBlack2 con sus componentes, nombres y pines.
## Posiciones aproximadas tomadas del manual (placa vista desde arriba, USB arriba).

const BOARD_BG   := Color("#22252b")
const BOARD_EDGE := Color("#3a3f48")
const C_SENSOR   := Color("#5fa83a")
const C_ACT      := Color("#f07c1e")
const C_CONN     := Color("#1b7f9a")
const C_MODE     := Color("#d9a400")
const C_TEXT     := Color("#1c2e51")

# [nombre, pines, posición (0..1 dentro de la placa), tipo, lado de la etiqueta]
const PARTS := [
	["Joystick", "A0 (X), A1 (Y)", Vector2(0.12, 0.49), "sensor", "L"],
	["Pulsar joystick", "= SR (D2)", Vector2(0.14, 0.62), "sensor", "L"],
	["Zumbador", "D10", Vector2(0.13, 0.82), "act", "L"],
	["Volumen", "rueda del sonido", Vector2(0.36, 0.27), "act", "L"],
	["Pines I/O", "A2, D4, D7, D8", Vector2(0.11, 0.13), "conn", "L"],
	["LED RGB", "D9, D5, D6", Vector2(0.49, 0.17), "act", "L"],
	["LED rojo", "D13", Vector2(0.49, 0.28), "act", "L"],
	["LED naranja", "D12", Vector2(0.49, 0.37), "act", "L"],
	["LED verde", "D11", Vector2(0.49, 0.46), "act", "L"],
	["Entradas MkMk", "A0 A1 A2 A3 A6 A7 D2 D3", Vector2(0.47, 0.93), "mode", "L"],
	["USB-C", "conexión al PC", Vector2(0.71, 0.03), "conn", "R"],
	["Selector modo", "Sensores / MkMk", Vector2(0.81, 0.05), "mode", "R"],
	["Sensor de luz (LDR)", "A3", Vector2(0.92, 0.11), "sensor", "R"],
	["Pulsador SR", "D2", Vector2(0.88, 0.30), "sensor", "R"],
	["Pulsador SL", "D3", Vector2(0.80, 0.55), "sensor", "R"],
	["Acelerómetro", "I2C (A4, A5)", Vector2(0.50, 0.56), "sensor", "R"],
	["Micrófono", "A7", Vector2(0.49, 0.66), "sensor", "R"],
	["Temperatura", "A6", Vector2(0.67, 0.69), "sensor", "R"],
]

func _ready() -> void:
	custom_minimum_size = Vector2(0, 430)

func _color(tipo: String) -> Color:
	match tipo:
		"sensor": return C_SENSOR
		"act": return C_ACT
		"conn": return C_CONN
		_: return C_MODE

func _draw() -> void:
	var font := get_theme_default_font()
	var label_w := 190.0
	var bw: float = min(size.x - label_w * 2.0 - 40.0, 560.0)
	var bh := bw * 0.70
	if bh > size.y - 50.0:
		bh = size.y - 50.0
		bw = bh / 0.70
	var bx := (size.x - bw) / 2.0
	var by := 20.0
	var board := Rect2(bx, by, bw, bh)
	var P := func(v: Vector2) -> Vector2: return board.position + v * board.size

	# Placa
	var sb := StyleBoxFlat.new()
	sb.bg_color = BOARD_BG
	sb.set_corner_radius_all(int(bw * 0.07))
	sb.set_border_width_all(3)
	sb.border_color = BOARD_EDGE
	draw_style_box(sb, board)
	draw_string(font, P.call(Vector2(0.72, 0.86)), "EchidnaBlack2", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.8))

	# Componentes
	var u := bw / 100.0     # unidad de dibujo
	_comp_joystick(P.call(Vector2(0.12, 0.49)), u)
	draw_circle(P.call(Vector2(0.13, 0.82)), 6.5 * u, Color("#111"))
	draw_circle(P.call(Vector2(0.13, 0.82)), 1.2 * u, Color("#e8d23a"))
	draw_circle(P.call(Vector2(0.36, 0.27)), 3.5 * u, Color("#5a7fc0"))
	for i in 4:
		for j in 2:
			draw_rect(Rect2(P.call(Vector2(0.07 + j * 0.035, 0.07 + i * 0.045)), Vector2(2.2, 2.2) * u), Color("#e33"))
	draw_circle(P.call(Vector2(0.49, 0.17)), 2.4 * u, Color.WHITE)
	draw_circle(P.call(Vector2(0.485, 0.165)), 0.9 * u, Color("#e33"))
	draw_circle(P.call(Vector2(0.497, 0.175)), 0.9 * u, Color("#3c3"))
	draw_circle(P.call(Vector2(0.49, 0.18)), 0.9 * u, Color("#36f"))
	draw_circle(P.call(Vector2(0.49, 0.28)), 3.0 * u, Color("#e0322e"))
	draw_circle(P.call(Vector2(0.49, 0.37)), 3.0 * u, Color("#f2d10f"))
	draw_circle(P.call(Vector2(0.49, 0.46)), 3.0 * u, Color("#33b54a"))
	draw_rect(Rect2(P.call(Vector2(0.67, 0.0)), Vector2(8, 3) * u), Color("#c9ccd2"))
	draw_rect(Rect2(P.call(Vector2(0.78, 0.02)), Vector2(6, 2.5) * u), Color("#eee"))
	draw_circle(P.call(Vector2(0.92, 0.11)), 2.2 * u, Color("#d9b38c"))
	_comp_boton(P.call(Vector2(0.88, 0.30)), u)
	_comp_boton(P.call(Vector2(0.80, 0.55)), u)
	draw_rect(Rect2(P.call(Vector2(0.50, 0.56)) - Vector2(1.5, 1.5) * u, Vector2(3, 3) * u), Color("#111"))
	draw_circle(P.call(Vector2(0.49, 0.66)), 2.6 * u, Color("#9aa"))
	draw_circle(P.call(Vector2(0.67, 0.69)), 2.0 * u, Color("#111"))
	draw_arc(P.call(Vector2(0.67, 0.69)), 2.0 * u, 0, TAU, 20, Color("#888"), 1.0)
	var pins := ["A0", "A1", "A2", "A3", "A6", "A7", "D2", "D3"]
	for i in pins.size():
		var c: Vector2 = P.call(Vector2(0.27 + i * 0.058, 0.93))
		draw_circle(c, 2.2 * u, Color("#c9ccd2"))
		draw_circle(c, 1.1 * u, BOARD_BG)
		draw_string(font, c + Vector2(-8, -3.2 * u), pins[i], HORIZONTAL_ALIGNMENT_CENTER, 16, 10, Color(1, 1, 1, 0.85))

	# Etiquetas con líneas
	var izq: Array = []
	var der: Array = []
	for p in PARTS:
		if p[4] == "L":
			izq.append(p)
		else:
			der.append(p)
	izq.sort_custom(func(a, b): return a[2].y < b[2].y)
	der.sort_custom(func(a, b): return a[2].y < b[2].y)
	_labels(izq, true, board, label_w, font)
	_labels(der, false, board, label_w, font)

func _labels(parts: Array, left: bool, board: Rect2, w: float, font: Font) -> void:
	if parts.is_empty(): return
	var top := board.position.y - 10.0
	var span := board.size.y + 20.0
	var step := span / parts.size()
	for i in parts.size():
		var p: Array = parts[i]
		var col := _color(p[3])
		var y := top + step * (i + 0.5)
		var box := Rect2((board.position.x - w - 24.0) if left else (board.end.x + 24.0), y - 17.0, w, 34.0)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color.WHITE
		sb.set_border_width_all(2)
		sb.border_color = col
		sb.set_corner_radius_all(8)
		draw_style_box(sb, box)
		draw_string(font, box.position + Vector2(8, 14), p[0], HORIZONTAL_ALIGNMENT_LEFT, w - 12, 12, C_TEXT)
		draw_string(font, box.position + Vector2(8, 28), p[1], HORIZONTAL_ALIGNMENT_LEFT, w - 12, 11, col.darkened(0.15))
		var target: Vector2 = board.position + p[2] * board.size
		var start := Vector2(box.end.x if left else box.position.x, y)
		draw_line(start, target, Color(col, 0.85), 1.5, true)
		draw_circle(target, 3.0, col)

func _comp_joystick(c: Vector2, u: float) -> void:
	draw_circle(c, 11.0 * u, Color("#111"))
	draw_circle(c, 8.0 * u, Color("#2c2c2c"))
	draw_arc(c, 8.0 * u, 0, TAU, 32, Color("#444"), 2.0)

func _comp_boton(c: Vector2, u: float) -> void:
	draw_rect(Rect2(c - Vector2(5, 5) * u, Vector2(10, 10) * u), Color("#d7d9de"))
	draw_circle(c, 3.2 * u, Color("#222"))

class_name SensorGraph
extends Control
## Gráfica de líneas en tiempo real con líneas de umbral.
## Uso: push([v1, v2...]) en cada lectura; set_thresholds([...]) para dibujar umbrales.

@export var min_value := 0.0
@export var max_value := 1023.0
@export var history := 110                     # puntos visibles (~10 s a 11 Hz)
var series_colors: Array[Color] = [Color("#005da4")]
var series_names: PackedStringArray = []
## Cada umbral: {"value": float, "color": Color, "above": bool}
## above = true sombrea la zona por encima (donde se dispara); false la de debajo
var thresholds: Array = []

var _data: Array = []                          # Array de Array[float], uno por serie

const BG     := Color(1, 1, 1)
const GRID   := Color(0.88, 0.9, 0.96)
const BORDER := Color(0.8, 0.84, 0.93)

func _ready() -> void:
	custom_minimum_size.y = max(custom_minimum_size.y, 70)
	clip_contents = true

func push(values: Array) -> void:
	while _data.size() < values.size():
		_data.append([])
	for i in values.size():
		_data[i].append(float(values[i]))
		if _data[i].size() > history:
			_data[i].pop_front()
	queue_redraw()

func clear() -> void:
	_data.clear()
	queue_redraw()

func set_thresholds(t: Array) -> void:
	thresholds = t
	queue_redraw()

func _y(v: float) -> float:
	var t := inverse_lerp(min_value, max_value, clampf(v, min_value, max_value))
	return size.y - 2.0 - t * (size.y - 4.0)

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, BG)
	# Rejilla horizontal (4 divisiones)
	for i in range(1, 4):
		var y := size.y * i / 4.0
		draw_line(Vector2(0, y), Vector2(size.x, y), GRID, 1.0)
	# Zonas y líneas de umbral
	for th in thresholds:
		var y := _y(th.get("value", 0.0))
		var c: Color = th.get("color", Color.ORANGE_RED)
		var zone := Rect2(0, 0, size.x, y) if th.get("above", true) else Rect2(0, y, size.x, size.y - y)
		draw_rect(zone, Color(c, 0.10))
		_draw_dashed(Vector2(0, y), Vector2(size.x, y), c)
	# Series
	var step := size.x / float(max(history - 1, 1))
	for s in _data.size():
		var pts := PackedVector2Array()
		var serie: Array = _data[s]
		var x0 := size.x - (serie.size() - 1) * step
		for i in serie.size():
			pts.append(Vector2(x0 + i * step, _y(serie[i])))
		if pts.size() >= 2:
			var col: Color = series_colors[s % series_colors.size()]
			draw_polyline(pts, col, 2.0, true)
	# Leyenda de series
	if series_names.size() > 1:
		var font := get_theme_default_font()
		var x := 6.0
		for s in series_names.size():
			var col: Color = series_colors[s % series_colors.size()]
			draw_rect(Rect2(x, 5, 8, 8), col)
			draw_string(font, Vector2(x + 11, 13), series_names[s], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.3, 0.33, 0.45))
			x += 30.0
	draw_rect(r, BORDER, false, 1.0)

func _draw_dashed(a: Vector2, b: Vector2, c: Color) -> void:
	var length := a.distance_to(b)
	var dir := (b - a).normalized()
	var d := 0.0
	while d < length:
		draw_line(a + dir * d, a + dir * min(d + 6.0, length), c, 2.0)
		d += 10.0

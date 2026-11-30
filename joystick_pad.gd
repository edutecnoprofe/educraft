class_name JoystickPad
extends Control
## Muestra la posición del joystick (0..1023 por eje) y la zona muerta del umbral.

var jx := 512.0
var jy := 512.0
var umbral := 300.0          # distancia al centro a partir de la cual se dispara

const BG     := Color(1, 1, 1)
const BORDER := Color(0.8, 0.84, 0.93)
const ZONE   := Color(0.0, 0.36, 0.64, 0.10)
const LINE   := Color(0.0, 0.36, 0.64, 0.55)
const DOT    := Color("#005da4")
const DOT_ON := Color("#ef476f")

func _ready() -> void:
	custom_minimum_size = Vector2(110, 110)

func set_pos(x: float, y: float) -> void:
	jx = x; jy = y
	queue_redraw()

func set_umbral(u: float) -> void:
	umbral = u
	queue_redraw()

func _draw() -> void:
	var side: float = min(size.x, size.y)
	var o := Vector2((size.x - side) / 2.0, (size.y - side) / 2.0)
	var r := Rect2(o, Vector2(side, side))
	draw_rect(r, BG)
	var c := r.get_center()
	var k := side / 1023.0
	# Zona central (sin disparo)
	var half := umbral * k
	draw_rect(Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0), ZONE)
	draw_rect(Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0), LINE, false, 1.5)
	# Cruz
	draw_line(Vector2(r.position.x, c.y), Vector2(r.end.x, c.y), Color(0.88, 0.9, 0.96), 1.0)
	draw_line(Vector2(c.x, r.position.y), Vector2(c.x, r.end.y), Color(0.88, 0.9, 0.96), 1.0)
	# Punto (Y hacia arriba = valores altos)
	var p := Vector2(r.position.x + jx * k, r.end.y - jy * k)
	var fuera: bool = absf(jx - 512.0) > umbral or absf(jy - 512.0) > umbral
	draw_circle(p, 7.0, DOT_ON if fuera else DOT)
	draw_rect(r, BORDER, false, 1.0)

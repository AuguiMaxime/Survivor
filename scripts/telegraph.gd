class_name Telegraph
extends Node2D
## Zone rouge au sol qui annonce une attaque de boss, pour qu'on puisse l'éviter.
## Formes : "circle" (radius), "rect" (direction, length, width), "cone" (direction, length, angle).

var shape := "circle"
var radius := 100.0
var direction := Vector2.RIGHT
var length := 300.0
var width := 80.0
var angle := PI / 2.0
var duration := 0.8
## Temps pendant lequel la zone reste affichée après la fin de l'annonce.
var linger := 0.2
var _t := 0.0


func _ready() -> void:
	z_index = -3


func _process(delta: float) -> void:
	_t += delta
	if _t >= duration + linger:
		queue_free()
	queue_redraw()


## Le point (global) est-il dans la zone ?
func contains(p: Vector2, margin := 0.0) -> bool:
	var local := p - global_position
	match shape:
		"circle":
			return local.length() <= radius + margin
		"rect":
			var along := local.dot(direction)
			var across := absf(local.dot(direction.orthogonal()))
			return along >= -margin and along <= length + margin and across <= width / 2.0 + margin
		"cone":
			return local.length() <= length + margin and absf(direction.angle_to(local)) <= angle / 2.0
	return false


func _draw() -> void:
	var k := clampf(_t / duration, 0.0, 1.0)
	var fill := Color(0.9, 0.1, 0.1, 0.18 + 0.2 * k)
	var edge := Color(1.0, 0.2, 0.2, 0.8)
	match shape:
		"circle":
			AtlasArt.disc(self, Vector2.ZERO, radius, fill)
			AtlasArt.disc(self, Vector2.ZERO, radius * k, Color(1, 0.2, 0.2, 0.25))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, edge, 3.0)
		"rect":
			var side := direction.orthogonal() * width / 2.0
			var pts := PackedVector2Array([side, side + direction * length, -side + direction * length, -side])
			draw_colored_polygon(pts, fill)
			var inner := PackedVector2Array([side, side + direction * length * k, -side + direction * length * k, -side])
			draw_colored_polygon(inner, Color(1, 0.2, 0.2, 0.2))
			draw_polyline(pts + PackedVector2Array([pts[0]]), edge, 3.0)
		"cone":
			var a := direction.angle()
			var pts := PackedVector2Array([Vector2.ZERO])
			for i in 17:
				pts.append(Vector2.RIGHT.rotated(a - angle / 2.0 + angle * i / 16.0) * length)
			draw_colored_polygon(pts, fill)
			draw_polyline(pts + PackedVector2Array([Vector2.ZERO]), edge, 3.0)

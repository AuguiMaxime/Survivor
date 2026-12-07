class_name XpGem
extends Area2D
## Éclat d'XP lâché par un zombie. Attiré par le joueur quand il entre dans son rayon d'attraction.

const COLORS := {1: Color("4aa3e8"), 5: Color("5cc26b"), 25: Color("e04b4b")}

var value := 1
var _target: Player
var _speed := 0.0
var _t := randf() * TAU


func set_value(v: int) -> void:
	value = v
	queue_redraw()


func attract(player: Player) -> void:
	_target = player


func _physics_process(delta: float) -> void:
	_t += delta * 4.0
	if _target == null:
		return
	_speed = minf(_speed + 1800.0 * delta, 1400.0)
	var to_target := _target.global_position - global_position
	if to_target.length() < 20.0:
		_target.add_xp(value)
		queue_free()
		return
	global_position += to_target.normalized() * _speed * delta


func _draw() -> void:
	var c: Color = COLORS.get(value, COLORS[1])
	var s := 7.0 if value == 1 else (9.0 if value == 5 else 12.0)
	var pts := PackedVector2Array([Vector2(0, -s), Vector2(s * 0.7, 0), Vector2(0, s), Vector2(-s * 0.7, 0)])
	draw_colored_polygon(pts, c)
	draw_polyline(pts + PackedVector2Array([pts[0]]), c.lightened(0.5), 1.5)

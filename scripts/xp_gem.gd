class_name XpGem
extends Area2D
## Éclat d'XP lâché par un zombie. Attiré par le joueur quand il entre dans son rayon d'attraction.
## Quand beaucoup d'éclats traînent au même endroit, Main les fusionne en un seul éclat qui vaut
## leur somme (voir Main._merge_gems) : la couleur et la taille suivent la valeur.

## Valeur minimale -> couleur (bleu, vert, rouge, violet pour les grosses fusions).
const TIERS := [[100, Color("b06ae8")], [25, Color("e04b4b")], [5, Color("5cc26b")], [1, Color("4aa3e8")]]

var value := 1
var _target: Player
var _speed := 0.0
var _t := randf() * TAU


func set_value(v: int) -> void:
	value = v
	queue_redraw()


func attract(player: Player) -> void:
	_target = player


func is_attracted() -> bool:
	return _target != null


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


static func color_for(v: int) -> Color:
	for t in TIERS:
		if v >= int(t[0]):
			return t[1]
	return TIERS[-1][1]


static func size_for(v: int) -> float:
	if v <= 1:
		return 7.0
	return minf(7.0 + 3.0 * log(float(v)) / log(5.0) * 1.2, 22.0)


func _draw() -> void:
	var c := color_for(value)
	var s := size_for(value)
	var pts := PackedVector2Array([Vector2(0, -s), Vector2(s * 0.7, 0), Vector2(0, s), Vector2(-s * 0.7, 0)])
	if value >= 100:
		draw_circle(Vector2.ZERO, s * 1.1, Color(c, 0.25))
	draw_colored_polygon(pts, c)
	draw_polyline(pts + PackedVector2Array([pts[0]]), c.lightened(0.5), 1.5)

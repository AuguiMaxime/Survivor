class_name FxFloor
extends Node2D
## Taches au sol laissées par les zombies tués. Dessinées sous la horde, elles s'effacent en quelques
## secondes. Redessinées seulement 5 fois par seconde (elles changent lentement) : presque gratuit.

var _pos := PackedVector2Array()
var _r := PackedFloat32Array()
var _life := PackedFloat32Array()
var _col := PackedColorArray()
var _t := 0.0


func add(pos: Vector2, color: Color, r: float) -> void:
	if _pos.size() >= Fx.MAX_DECALS:
		_pos.remove_at(0)
		_r.remove_at(0)
		_life.remove_at(0)
		_col.remove_at(0)
	_pos.append(pos)
	_r.append(r)
	_life.append(Fx.DECAL_LIFE)
	_col.append(color)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if _t < 0.2:
		return
	var step := _t
	_t = 0.0
	var i := _pos.size() - 1
	while i >= 0:
		_life[i] -= step
		if _life[i] <= 0.0:
			_pos.remove_at(i)
			_r.remove_at(i)
			_life.remove_at(i)
			_col.remove_at(i)
		i -= 1
	queue_redraw()


func _draw() -> void:
	for i in _pos.size():
		var k := clampf(_life[i] / 2.0, 0.0, 1.0) # s'efface pendant les 2 dernières secondes
		var c := _col[i]
		var p := _pos[i]
		var r := _r[i]
		AtlasArt.disc(self, p, r, Color(c, 0.45 * k))
		# Quelques gouttes autour, placées de façon stable (pas de hasard à chaque redessin).
		var seed := int(p.x * 7.0 + p.y * 13.0)
		for j in 3:
			var a := float((seed + j * 97) % 628) * 0.01
			AtlasArt.disc(self, p + Vector2.RIGHT.rotated(a) * r * 1.25, r * 0.3, Color(c, 0.4 * k))

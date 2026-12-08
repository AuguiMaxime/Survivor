extends Weapon
## Laser : un rayon qui traverse tout sur sa ligne.
## Ultime « Rayon orbital » : deux lasers tournent en permanence autour du joueur.

const BEAM_TIME := 0.25
const LENGTH := 900.0
const ORBIT_SPEED := 1.6
const ORBIT_TICK := 0.15

var _beams: Array[Vector2] = []
var _beam_t := 0.0
var _beam_width := 12.0
var _orbit_angle := 0.0
var _orbit_tick := 0.0


func _stats() -> Dictionary:
	var s := {"damage": 18.0, "cooldown": 1.6, "width": 12.0, "count": 1}
	if level >= 2: s.damage += 8.0
	if level >= 3: s.width *= 1.4
	if level >= 4: s.cooldown *= 0.8
	if level >= 5: s.count += 1
	if level >= 6: s.damage += 12.0
	if level >= 7: s.cooldown *= 0.8
	if level >= 8:
		s.count += 1
		s.damage += 12.0
	return s


func get_cooldown() -> float:
	return _stats().cooldown


func fire() -> bool:
	if is_ultimate():
		return true
	var target := nearest_zombie(player.global_position, LENGTH)
	if target == null:
		return false
	var s := _stats()
	var base := (target.global_position - player.global_position).normalized()
	_beams.clear()
	for i in s.count:
		var dir := base.rotated(TAU * i / s.count)
		_beams.append(dir)
		_damage_line(dir, scaled_damage(s.damage), s.width)
	_beam_t = BEAM_TIME
	_beam_width = s.width
	return true


func _damage_line(dir: Vector2, dmg: float, width: float) -> void:
	var a := player.global_position
	var b := a + dir * LENGTH
	for z in zombies():
		var zz := z as Zombie
		var closest := Geometry2D.get_closest_point_to_segment(zz.global_position, a, b)
		if closest.distance_to(zz.global_position) <= width / 2.0 + zz.radius:
			hit(zz, dmg, dir, 30.0)


func _physics_process(delta: float) -> void:
	super(delta)
	if not is_ultimate() or player == null or player.is_dead:
		return
	_orbit_angle += ORBIT_SPEED * delta
	_orbit_tick -= delta
	if _orbit_tick <= 0.0:
		_orbit_tick = ORBIT_TICK
		var s := _stats()
		for i in 2:
			_damage_line(Vector2.RIGHT.rotated(_orbit_angle + PI * i), scaled_damage(s.damage) * 0.35, s.width * 1.5)


func _process(delta: float) -> void:
	if _beam_t > 0.0:
		_beam_t -= delta
	queue_redraw()


func _draw() -> void:
	if is_ultimate():
		var w: float = _stats().width * 1.5
		for i in 2:
			var d := Vector2.RIGHT.rotated(_orbit_angle + PI * i)
			_draw_beam(d, w, 1.0)
		return
	if _beam_t <= 0.0:
		return
	var k := _beam_t / BEAM_TIME
	for d in _beams:
		_draw_beam(d, _beam_width * k, k)


func _draw_beam(d: Vector2, w: float, alpha: float) -> void:
	draw_line(d * 16.0, d * LENGTH, Color(1.0, 0.2, 0.25, 0.45 * alpha), w * 1.8)
	draw_line(d * 16.0, d * LENGTH, Color(1.0, 0.85, 0.85, 0.9 * alpha), maxf(w * 0.45, 2.0))

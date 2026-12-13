extends Weapon
## Lance-flammes : cône de feu continu vers la horde la plus proche (ou devant soi).
## Ultime « Souffle du dragon » : cône immense qui laisse le sol en feu.

const TICK := 0.2

var _dir := Vector2.RIGHT
var _firing := false
var _particles: Array[Dictionary] = []
var _puddle_t := 0.0


func _stats() -> Dictionary:
	var s := {"damage": 4.0, "range": 170.0, "angle": deg_to_rad(40.0), "tick": TICK}
	if level >= 2: s.range *= 1.2
	if level >= 3: s.damage += 2.0
	if level >= 4: s.angle *= 1.25
	if level >= 5: s.damage += 2.0
	if level >= 6: s.range *= 1.2
	if level >= 7: s.tick *= 0.75
	if level >= 8:
		s.damage += 3.0
		s.angle *= 1.25
	if is_ultimate():
		s.angle = deg_to_rad(110.0)
		s.range *= 1.3
		s.damage += 3.0
	s.range *= player.area_mult
	if player.has_synergy("gregeois"):
		s.range *= 1.2
	return s


func get_cooldown() -> float:
	return _stats().tick


func fire() -> bool:
	var s := _stats()
	var near := nearest_zombie(player.global_position, s.range + 60.0)
	if near == null:
		_firing = false
		return false
	_firing = true
	_dir = (near.global_position - player.global_position).normalized()
	var dmg := scaled_damage(s.damage)
	var sets_fire := player.has_synergy("gregeois")
	for z in zombies_in_radius(player.global_position, s.range):
		var to_z := z.global_position - player.global_position
		if to_z.length() < 30.0 or absf(_dir.angle_to(to_z)) <= s.angle / 2.0:
			hit(z, dmg)
			if sets_fire:
				z.ignite(dmg, 1.5, id)
	if is_ultimate():
		_puddle_t -= s.tick
		if _puddle_t <= 0.0:
			_puddle_t = 0.8
			var puddle := FirePuddle.new()
			var target: Vector2 = player.global_position + _dir * s.range * 0.7
			puddle.global_position = target
			puddle.target = target
			puddle.radius = 55.0
			puddle.tick_damage = dmg * 1.5
			puddle.duration = 2.5
			puddle.skip_flight = true
			puddle.source = id
			projectiles_root.add_child(puddle)
	return true


func _process(delta: float) -> void:
	var s := _stats()
	if _firing and player and not player.is_dead:
		for i in (6 if is_ultimate() else 3):
			var a := randf_range(-s.angle / 2.0, s.angle / 2.0)
			_particles.append({"p": _dir * 18.0, "v": _dir.rotated(a) * s.range * randf_range(2.2, 2.8), "life": 0.38})
	for p in _particles:
		p.p += p.v * delta
		p.life -= delta
	_particles = _particles.filter(func(p: Dictionary) -> bool: return p.life > 0.0)
	queue_redraw()


func _draw() -> void:
	for p in _particles:
		var k: float = p.life / 0.38
		var c := Color(1.0, 0.85, 0.3).lerp(Color(0.9, 0.25, 0.05), 1.0 - k)
		AtlasArt.disc(self, p.p, 6.0 + (1.0 - k) * 14.0, Color(c, 0.55 * k + 0.1))

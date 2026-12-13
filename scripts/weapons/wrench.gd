extends Weapon
## Clé à molette : un coup en arc devant le joueur, qui repousse.
## Ultime « Tornade d'acier » : deux clés tournent sans arrêt autour du joueur.

const SWING_TIME := 0.2
const SPIN_SPEED := 5.5
const SPIN_HIT_COOLDOWN := 0.35

var _swing_t := 0.0
var _swing_dir := Vector2.RIGHT
var _swing_stats := {}
var _spin_angle := 0.0
var _spin_hits: Dictionary = {} # zombie -> temps restant avant de pouvoir être retouché


func _stats() -> Dictionary:
	var s := {"damage": 16.0, "cooldown": 1.1, "range": 120.0, "arc": deg_to_rad(110.0), "knockback": 280.0}
	if level >= 2: s.arc *= 1.2
	if level >= 3: s.damage += 8.0
	if level >= 4: s.cooldown *= 0.82
	if level >= 5: s.range *= 1.2
	if level >= 6: s.damage += 10.0
	if level >= 7: s.cooldown *= 0.82
	if level >= 8:
		s.damage += 12.0
		s.knockback *= 2.0
	s.range *= player.area_mult
	return s


func get_cooldown() -> float:
	return _stats().cooldown


func fire() -> bool:
	if is_ultimate():
		return true # la tornade frappe en continu dans _physics_process
	var s := _stats()
	var dir := player.facing
	var near := nearest_zombie(player.global_position, s.range + 40.0)
	if near:
		dir = (near.global_position - player.global_position).normalized()
	var hits := 0
	var dmg := scaled_damage(s.damage)
	var cocktail := player.has_synergy("cocktail")
	for z in zombies_in_radius(player.global_position, s.range):
		var to_z := z.global_position - player.global_position
		if to_z.length() < 30.0 or absf(dir.angle_to(to_z)) <= s.arc / 2.0:
			hit(z, dmg, to_z.normalized(), s.knockback)
			if cocktail and randf() < 0.25:
				z.ignite(dmg * 0.5, 3.0, id)
			hits += 1
	Sfx.play("swing")
	if hits > 0:
		Juice.shake(0.05)
	# Synergie « Atelier ambulant » : chaque coup lance un disque de scie.
	if player.has_synergy("atelier") and player.weapons.has("saw"):
		player.weapons["saw"].launch_disc(player.global_position, dir)
	_swing_t = SWING_TIME
	_swing_dir = dir
	_swing_stats = s
	player.on_melee_hits(hits)
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	if not is_ultimate() or player == null or player.is_dead:
		return
	_spin_angle += SPIN_SPEED * delta
	for z in _spin_hits.keys():
		_spin_hits[z] -= delta
		if _spin_hits[z] <= 0.0 or not is_instance_valid(z):
			_spin_hits.erase(z)
	var s := _stats()
	var dmg := scaled_damage(s.damage)
	for i in 2:
		var p: Vector2 = player.global_position + Vector2.RIGHT.rotated(_spin_angle + PI * i) * s.range
		for z in zombies_in_radius(p, 28.0):
			if not _spin_hits.has(z):
				_spin_hits[z] = SPIN_HIT_COOLDOWN
				hit(z, dmg, (z.global_position - player.global_position).normalized(), 200.0)


func _process(delta: float) -> void:
	if _swing_t > 0.0:
		_swing_t -= delta
	queue_redraw()


func _draw() -> void:
	if is_ultimate():
		var r: float = _stats().range
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(1, 1, 1, 0.08), 26.0)
		for i in 2:
			var p := Vector2.RIGHT.rotated(_spin_angle + PI * i) * r
			_draw_wrench(p, _spin_angle * 3.0)
		return
	if _swing_t <= 0.0 or _swing_stats.is_empty():
		return
	var k := 1.0 - _swing_t / SWING_TIME
	var a := _swing_dir.angle()
	var half: float = _swing_stats.arc / 2.0
	var r: float = _swing_stats.range
	draw_arc(Vector2.ZERO, r * (0.7 + 0.3 * k), a - half, a - half + (half * 2.0) * k, 20, Color(0.9, 0.9, 0.85, 0.85 * (1.0 - k * 0.5)), 14.0)
	_draw_wrench(Vector2.RIGHT.rotated(a - half + half * 2.0 * k) * r * 0.85, a + k * 2.0)


func _draw_wrench(p: Vector2, angle: float) -> void:
	var d := Vector2.RIGHT.rotated(angle)
	draw_line(p - d * 18.0, p + d * 18.0, Color("9aa3ab"), 7.0)
	AtlasArt.disc(self, p + d * 20.0, 8.0, Color("9aa3ab"))
	AtlasArt.disc(self, p + d * 24.0, 4.0, Color("2b2a24"))

extends Weapon
## Pulsation : une onde de dégâts autour du joueur.
## Ultime « Onde de choc » : rayon doublé, repousse fortement les zombies.

const WAVE_TIME := 0.35

var _wave_t := 0.0
var _wave_radius := 0.0


func _stats() -> Dictionary:
	var s := {"damage": 10.0, "cooldown": 1.8, "radius": 130.0, "knockback": 60.0}
	if level >= 2: s.radius *= 1.15
	if level >= 3: s.damage += 6.0
	if level >= 4: s.cooldown *= 0.8
	if level >= 5: s.radius *= 1.15
	if level >= 6: s.damage += 8.0
	if level >= 7: s.cooldown *= 0.8
	if level >= 8:
		s.damage += 10.0
		s.radius *= 1.15
	if is_ultimate():
		s.radius *= 2.0
		s.knockback = 420.0
	s.radius *= player.area_mult
	return s


func get_cooldown() -> float:
	return _stats().cooldown


func fire() -> bool:
	var s := _stats()
	var targets := zombies_in_radius(player.global_position, s.radius)
	if targets.is_empty():
		return false
	var dmg := scaled_damage(s.damage)
	for z in targets:
		hit(z, dmg, (z.global_position - player.global_position).normalized(), s.knockback)
	Sfx.play("swing", 0.6)
	if is_ultimate():
		Juice.shake(0.08)
	# Synergie « Arc électrique » : foudroie des zombies juste hors de la zone.
	if player.has_synergy("arc"):
		var zapped := 0
		for z in zombies_in_radius(player.global_position, s.radius * 1.9):
			if zapped >= 5:
				break
			if z.global_position.distance_to(player.global_position) > s.radius:
				hit(z, dmg * 1.2)
				Fx.arc(player.global_position, z.global_position)
				zapped += 1
		if zapped > 0:
			Sfx.play("zap")
	_wave_t = WAVE_TIME
	_wave_radius = s.radius
	return true


func _process(delta: float) -> void:
	if _wave_t > 0.0:
		_wave_t -= delta
		queue_redraw()


func _draw() -> void:
	if _wave_t <= 0.0:
		return
	var k := 1.0 - _wave_t / WAVE_TIME
	var c := Color("e07b2a") if not is_ultimate() else Color("ffd166")
	AtlasArt.disc(self, Vector2.ZERO, _wave_radius * k, Color(c, 0.12 * (1.0 - k)))
	draw_arc(Vector2.ZERO, _wave_radius * k, 0.0, TAU, 48, Color(c, 0.9 * (1.0 - k)), 6.0)

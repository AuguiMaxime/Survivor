extends Weapon
## Clé à molette : frappe circulaire autour du joueur, repousse les zombies.

const SWING_TIME := 0.22

var _swing_t := 0.0
var _swing_radius := 0.0


func _stats() -> Dictionary:
	var s := {"damage": 12.0, "cooldown": 1.6, "radius": 95.0, "knockback": 260.0}
	if level >= 2: s.radius *= 1.2
	if level >= 3: s.damage += 6.0
	if level >= 4: s.cooldown *= 0.82
	if level >= 5: s.radius *= 1.2
	if level >= 6: s.damage += 8.0
	if level >= 7: s.cooldown *= 0.82
	if level >= 8:
		s.damage += 10.0
		s.knockback *= 2.0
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
		var dir := (z.global_position - player.global_position).normalized()
		z.take_damage(dmg, dir, s.knockback)
	_swing_t = SWING_TIME
	_swing_radius = s.radius
	return true


func _process(delta: float) -> void:
	if _swing_t > 0.0:
		_swing_t -= delta
		queue_redraw()


func _draw() -> void:
	if _swing_t <= 0.0:
		return
	var k := 1.0 - _swing_t / SWING_TIME
	var start := k * TAU * 0.9
	draw_arc(Vector2.ZERO, _swing_radius * (0.6 + 0.4 * k), start, start + PI * 0.9, 24, Color(0.85, 0.85, 0.8, 0.8 * (1.0 - k)), 10.0)
	draw_circle(Vector2.ZERO, _swing_radius, Color(1, 1, 1, 0.08 * (1.0 - k)))

extends Weapon
## Disque de scie : rebondit sur les bords de l'écran et traverse les zombies.
## Ultime « Scie folle » : 3 disques géants qui rebondissent sans limite pendant 6 s.

func _stats() -> Dictionary:
	var s := {"damage": 12.0, "cooldown": 2.6, "count": 1, "bounces": 2, "radius": 16.0, "speed": 520.0, "lifetime": 4.0}
	if level >= 2: s.bounces += 1
	if level >= 3: s.damage += 6.0
	if level >= 4: s.count += 1
	if level >= 5: s.radius *= 1.25
	if level >= 6: s.bounces += 2
	if level >= 7: s.damage += 8.0
	if level >= 8: s.count += 1
	if is_ultimate():
		s.count = 3
		s.radius = 30.0
		s.bounces = 999
		s.lifetime = 6.0
		s.damage += 8.0
		s.cooldown = 6.5
	s.bounces += player.extra_bounces
	s.radius *= player.area_mult
	if player.has_synergy("atelier"):
		s.damage *= 1.3
	return s


func get_cooldown() -> float:
	return _stats().cooldown


func fire() -> bool:
	var s := _stats()
	var base := player.facing
	var near := nearest_zombie(player.global_position, 700.0)
	if near:
		base = (near.global_position - player.global_position).normalized()
	for i in s.count:
		_spawn_disc(s, player.global_position, base.rotated(TAU * i / s.count + randf_range(-0.2, 0.2)))
	Sfx.play("swing", 1.5)
	return true


## Disque supplémentaire (synergie « Atelier ambulant » : lancé par la clé à molette).
func launch_disc(from: Vector2, dir: Vector2) -> void:
	var s := _stats()
	s.bounces = mini(s.bounces, 3)
	s.lifetime = minf(s.lifetime, 3.0)
	_spawn_disc(s, from, dir)


func _spawn_disc(s: Dictionary, from: Vector2, dir: Vector2) -> void:
	var disc := SawDisc.new()
	disc.weapon = self
	disc.global_position = from
	disc.velocity = dir * s.speed
	disc.damage = scaled_damage(s.damage)
	disc.bounces = s.bounces
	disc.radius = s.radius
	disc.lifetime = s.lifetime
	disc.plasma = player.has_synergy("scie_plasma")
	projectiles_root.add_child(disc)

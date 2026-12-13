extends Weapon
## Cocktail Molotov : lancé vers un zombie proche (ou au hasard), laisse une flaque de feu.

const THROW_RANGE := 420.0

func _stats() -> Dictionary:
	var s := {"tick_damage": 6.0, "cooldown": 3.2, "radius": 60.0, "duration": 3.0, "count": 1}
	if level >= 2: s.count += 1
	if level >= 3: s.radius *= 1.25
	if level >= 4: s.tick_damage += 3.0
	if level >= 5: s.duration += 1.0
	if level >= 6: s.count += 1
	if level >= 7: s.cooldown *= 0.8
	if level >= 8:
		s.tick_damage += 4.0
		s.radius *= 1.25
	if is_ultimate():
		s.duration += 2.0
		s.radius *= 1.2
	s.radius *= player.area_mult
	return s


func get_cooldown() -> float:
	return _stats().cooldown


func fire() -> bool:
	var s := _stats()
	var candidates := zombies_in_radius(player.global_position, THROW_RANGE)
	for i in s.count:
		var target_pos: Vector2
		if not candidates.is_empty():
			target_pos = (candidates.pick_random() as Node2D).global_position
		else:
			target_pos = player.global_position + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(80.0, 250.0)
		var flask := FirePuddle.new()
		flask.global_position = player.global_position
		flask.target = target_pos
		flask.radius = s.radius
		flask.tick_damage = scaled_damage(s.tick_damage)
		flask.duration = s.duration
		flask.grows = is_ultimate()
		flask.pushes = player.has_synergy("cocktail")
		flask.sets_fire = player.has_synergy("gregeois")
		flask.source = id
		projectiles_root.add_child(flask)
	return true

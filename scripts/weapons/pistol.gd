extends Weapon
## Pistolet : une balle vers le zombie le plus proche.
## Ultime « Double Aigle » : balles doublées, qui traversent 3 zombies.

const BULLET_SCENE := preload("res://scenes/bullet.tscn")
const RANGE := 650.0
const SPREAD := 0.14


func _stats() -> Dictionary:
	var s := {"damage": 10.0, "cooldown": 0.65, "count": 1, "pierce": 0}
	if level >= 2: s.count += 1
	if level >= 3: s.damage += 5.0
	if level >= 4: s.cooldown *= 0.8
	if level >= 5: s.count += 1
	if level >= 6: s.pierce += 1
	if level >= 7: s.damage += 5.0
	if level >= 8:
		s.count += 1
		s.cooldown *= 0.8
	if is_ultimate():
		s.count *= 2
		s.pierce = 3
		s.damage += 5.0
	return s


func get_cooldown() -> float:
	return _stats().cooldown


func fire() -> bool:
	var target := nearest_zombie(player.global_position, RANGE)
	if target == null:
		return false
	var s := _stats()
	var base_dir := (target.global_position - player.global_position).normalized()
	var incendiary := player.has_synergy("incendiaire")
	var col := Color("ffb347") if is_ultimate() else (Color("ff7b3a") if incendiary else Color("ffe08a"))
	for i in s.count:
		var offset: float = (i - (s.count - 1) / 2.0) * SPREAD
		var bullet := Pool.acquire("bullet") as Bullet
		if bullet == null:
			bullet = BULLET_SCENE.instantiate()
		bullet.launch(player.global_position + base_dir * 20.0, base_dir.rotated(offset), scaled_damage(s.damage), s.pierce, id, col)
		if incendiary:
			bullet.ignite_dps = scaled_damage(s.damage) * 0.4
		projectiles_root.add_child(bullet)
	Sfx.play("shot")
	return true

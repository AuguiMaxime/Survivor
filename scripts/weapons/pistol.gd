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
	for i in s.count:
		var offset: float = (i - (s.count - 1) / 2.0) * SPREAD
		var bullet: Bullet = BULLET_SCENE.instantiate()
		bullet.global_position = player.global_position + base_dir * 20.0
		bullet.direction = base_dir.rotated(offset)
		bullet.damage = scaled_damage(s.damage)
		bullet.pierce = s.pierce
		bullet.source = id
		if is_ultimate():
			bullet.color = Color("ffb347")
		projectiles_root.add_child(bullet)
	return true

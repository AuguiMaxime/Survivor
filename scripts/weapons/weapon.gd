class_name Weapon
extends Node2D
## Base des armes : se déclenchent seules à chaque fin de temps de recharge.
## Les sous-classes calculent leurs stats à partir de `level` (1 à 8).

var id := ""
var level := 1
var player: Player
var projectiles_root: Node2D

var _cooldown_left := 0.3


func _physics_process(delta: float) -> void:
	if player == null or player.is_dead:
		return
	_cooldown_left -= delta
	if _cooldown_left <= 0.0:
		if fire():
			_cooldown_left = get_cooldown() * player.cooldown_mult
		else:
			_cooldown_left = 0.1 # pas de cible : on réessaie vite


func get_cooldown() -> float:
	return 1.0


## Retourne true si l'arme a tiré.
func fire() -> bool:
	return false


func scaled_damage(base: float) -> float:
	return base * player.damage_mult


func is_ultimate() -> bool:
	return level >= Upgrades.ULTIMATE_LEVEL


## Inflige des dégâts en prévenant le joueur (capacités de héros, statistiques).
func hit(z: Zombie, amount: float, knock_dir := Vector2.ZERO, knock_force := 0.0) -> void:
	z.last_hit_by = id
	z.take_damage(amount, knock_dir, knock_force)


## Rectangle du monde visible à l'écran (pour les rebonds sur les bords).
func view_rect() -> Rect2:
	var cam := get_viewport().get_camera_2d()
	var size := get_viewport_rect().size
	if cam == null:
		return Rect2(player.global_position - size / 2.0, size)
	size /= cam.zoom
	return Rect2(cam.get_screen_center_position() - size / 2.0, size)


func zombies() -> Array[Node]:
	return get_tree().get_nodes_in_group("zombies")


func nearest_zombie(from: Vector2, max_range: float) -> Zombie:
	var best: Zombie = null
	var best_d := max_range * max_range
	for z in zombies():
		var d := from.distance_squared_to((z as Node2D).global_position)
		if d < best_d:
			best_d = d
			best = z
	return best


func zombies_in_radius(center: Vector2, radius: float) -> Array[Zombie]:
	var result: Array[Zombie] = []
	for z in zombies():
		var zz := z as Zombie
		var r := radius + zz.radius
		if center.distance_squared_to(zz.global_position) <= r * r:
			result.append(zz)
	return result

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
			_cooldown_left = get_cooldown()
		else:
			_cooldown_left = 0.1 # pas de cible : on réessaie vite


func get_cooldown() -> float:
	return 1.0


## Retourne true si l'arme a tiré.
func fire() -> bool:
	return false


func scaled_damage(base: float) -> float:
	return base * player.damage_mult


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
	var r2 := radius * radius
	for z in zombies():
		var zz := z as Zombie
		var r := radius + zz.radius
		if center.distance_squared_to(zz.global_position) <= r * r:
			result.append(zz)
	return result

class_name EnemyProjectile
extends Node2D
## Crachat d'acide : avance tout droit et blesse le joueur au contact. Toujours rouge (lisibilité).

var velocity := Vector2.RIGHT * 260.0
var damage := 6.0
var radius := 9.0
var lifetime := 3.0
var player: Player


func _physics_process(delta: float) -> void:
	global_position += velocity * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	if player and not player.is_dead and global_position.distance_to(player.global_position) < radius + 16.0:
		player.take_damage(damage)
		queue_free()
	queue_redraw()


func _draw() -> void:
	AtlasArt.disc(self, Vector2.ZERO, radius + 3.0, Color(0.9, 0.15, 0.15, 0.35))
	AtlasArt.disc(self, Vector2.ZERO, radius, Color("e0403a"))
	AtlasArt.disc(self, Vector2(-2, -2), radius * 0.35, Color("ffb0a8"))

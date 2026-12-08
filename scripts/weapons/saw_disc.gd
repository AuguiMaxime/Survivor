class_name SawDisc
extends Node2D
## Disque de scie en vol. Traverse les zombies (chacun touché au plus toutes les 0,3 s)
## et rebondit sur les bords de l'écran.

const REHIT := 0.3

var weapon: Weapon
var velocity := Vector2.RIGHT
var damage := 12.0
var bounces := 2
var radius := 16.0
var lifetime := 4.0
var _hits: Dictionary = {}
var _spin := 0.0


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0 or not is_instance_valid(weapon):
		queue_free()
		return
	global_position += velocity * delta
	_spin += delta * 20.0
	_bounce()
	for z in _hits.keys():
		_hits[z] -= delta
		if _hits[z] <= 0.0:
			_hits.erase(z)
	for z in weapon.zombies_in_radius(global_position, radius):
		if not _hits.has(z):
			_hits[z] = REHIT
			weapon.hit(z, damage, velocity.normalized(), 40.0)
	queue_redraw()


func _bounce() -> void:
	var r := weapon.view_rect().grow(-radius)
	var bounced := false
	if global_position.x < r.position.x and velocity.x < 0.0 or global_position.x > r.end.x and velocity.x > 0.0:
		velocity.x = -velocity.x
		bounced = true
	if global_position.y < r.position.y and velocity.y < 0.0 or global_position.y > r.end.y and velocity.y > 0.0:
		velocity.y = -velocity.y
		bounced = true
	if bounced:
		bounces -= 1
		if bounces < 0:
			queue_free()


func _draw() -> void:
	AtlasArt.disc(self, Vector2.ZERO, radius, Color("b8c0c8"))
	for i in 8:
		var a := _spin + TAU * i / 8.0
		var tip := Vector2.RIGHT.rotated(a) * (radius + 5.0)
		var side := Vector2.RIGHT.rotated(a + 0.5) * radius
		draw_colored_polygon(PackedVector2Array([Vector2.RIGHT.rotated(a - 0.2) * radius, tip, side]), Color("dfe5ea"))
	AtlasArt.disc(self, Vector2.ZERO, radius * 0.35, Color("4a4f55"))

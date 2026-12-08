class_name Bullet
extends Area2D
## Projectile simple : avance tout droit, blesse le premier zombie touché.

var direction := Vector2.RIGHT
var speed := 750.0
var damage := 10.0
var pierce := 0
var lifetime := 1.1
var source := ""
var color := Color("ffe08a")
var _hit: Dictionary = {}


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	rotation = direction.angle()


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if pierce < 0 or _hit.has(body) or not body is Zombie:
		return
	_hit[body] = true
	(body as Zombie).last_hit_by = source
	(body as Zombie).take_damage(damage, direction, 60.0)
	pierce -= 1
	if pierce < 0:
		queue_free()


func _draw() -> void:
	draw_line(Vector2(-10, 0), Vector2(4, 0), Color(color, 0.5), 4.0)
	AtlasArt.disc(self, Vector2(4, 0), 4.0, color)

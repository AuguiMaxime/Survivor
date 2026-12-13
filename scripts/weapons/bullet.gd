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
var ignite_dps := 0.0 # synergie « Balles incendiaires »
var _hit: Dictionary = {}
var _done := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


## Prépare une balle (neuve ou réutilisée) : appelé par l'arme avant add_child.
func launch(pos: Vector2, dir: Vector2, dmg: float, pierce_count: int, src: String, col: Color) -> void:
	global_position = pos
	direction = dir
	rotation = dir.angle()
	damage = dmg
	pierce = pierce_count
	source = src
	color = col
	lifetime = 1.1
	ignite_dps = 0.0
	_hit.clear()
	_done = false
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _done:
		return
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		_finish()


func _finish() -> void:
	_done = true
	Pool.release("bullet", self)


func _on_body_entered(body: Node2D) -> void:
	if _done or pierce < 0 or _hit.has(body) or not body is Zombie:
		return
	var z := body as Zombie
	_hit[body] = true
	z.last_hit_by = source
	z.take_damage(damage, direction, 60.0)
	if ignite_dps > 0.0:
		z.ignite(ignite_dps, 3.0, source)
	Fx.burst(global_position, color, 2, 160.0, 3.5, 0.2)
	pierce -= 1
	if pierce < 0:
		_finish()


func _draw() -> void:
	draw_line(Vector2(-10, 0), Vector2(4, 0), Color(color, 0.5), 4.0)
	AtlasArt.disc(self, Vector2(4, 0), 4.0, color)

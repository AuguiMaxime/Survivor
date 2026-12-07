class_name Zombie
extends CharacterBody2D
## Un zombie : marche vers le joueur et le blesse au contact.

signal died(zombie: Zombie)

const ATTACK_COOLDOWN := 0.8
const RECYCLE_DISTANCE := 1900.0

var player: Player
var type_id := "rodeur"
var max_hp := 10.0
var hp := 10.0
var speed := 80.0
var damage := 10.0
var radius := 15.0
var xp_value := 1
var color := Color.GREEN

var _attack_cd := 0.0
var _flash := 0.0
var _knockback := Vector2.ZERO
var _dir := Vector2.RIGHT
var _dead := false
var _wobble := randf() * TAU


func setup(id: String, hp_mult: float) -> void:
	var data: Dictionary = ZombieTypes.TYPES[id]
	type_id = id
	max_hp = data.hp * hp_mult
	hp = max_hp
	speed = data.speed * ZombieTypes.SPEED_SCALE * randf_range(0.9, 1.1)
	damage = data.damage
	radius = data.radius
	xp_value = data.xp
	color = data.color
	var shape := CircleShape2D.new()
	shape.radius = radius
	$CollisionShape2D.shape = shape


func _physics_process(delta: float) -> void:
	if _dead or player == null:
		return
	var to_player := player.global_position - global_position
	var dist := to_player.length()
	if dist > RECYCLE_DISTANCE:
		# Trop loin : on le replace devant le joueur au lieu de le perdre.
		global_position = player.global_position + to_player.normalized() * 900.0
		return
	if dist > 0.01:
		_dir = to_player / dist
	velocity = _dir * speed + _knockback
	_knockback = _knockback.move_toward(Vector2.ZERO, 900.0 * delta)
	move_and_slide()

	_attack_cd -= delta
	if dist < radius + 20.0 and _attack_cd <= 0.0 and not player.is_dead:
		player.take_damage(damage)
		_attack_cd = ATTACK_COOLDOWN
	if _flash > 0.0:
		_flash -= delta
	_wobble += delta * 6.0
	queue_redraw()


func take_damage(amount: float, knock_dir := Vector2.ZERO, knock_force := 0.0) -> void:
	if _dead:
		return
	hp -= amount
	_flash = 0.08
	if knock_force > 0.0:
		_knockback += knock_dir * knock_force
	if hp <= 0.0:
		_dead = true
		died.emit(self)
		queue_free()


func _draw() -> void:
	var c := Color.WHITE if _flash > 0.0 else color
	var side := _dir.orthogonal()
	var sway := sin(_wobble) * 3.0
	draw_circle(Vector2(0, 5), radius, Color(0, 0, 0, 0.25))
	# Bras tendus vers le joueur
	var arm := radius * 1.25
	draw_line(side * radius * 0.6, side * radius * 0.6 + _dir * (arm + sway), c.darkened(0.25), 5.0)
	draw_line(-side * radius * 0.6, -side * radius * 0.6 + _dir * (arm - sway), c.darkened(0.25), 5.0)
	draw_circle(Vector2.ZERO, radius, c)
	draw_circle(Vector2.ZERO, radius, c.darkened(0.45), false, 2.5)
	# Yeux
	var eye := _dir * radius * 0.45
	draw_circle(eye + side * radius * 0.3, 2.5, Color("f2d64b"))
	draw_circle(eye - side * radius * 0.3, 2.5, Color("f2d64b"))

class_name Zombie
extends CharacterBody2D
## Un zombie : marche vers le joueur et le blesse au contact.
## Comportements : walker (fonce), exploder (explose en mourant), spitter (garde ses distances et crache).

signal died(zombie: Zombie)

const ATTACK_COOLDOWN := 0.8
const RECYCLE_DISTANCE := 1900.0
const EXPLOSION_RADIUS := 90.0
const SPIT_RANGE := 280.0
const SPIT_COOLDOWN := 2.6

var player: Player
var projectiles_root: Node2D
var type_id := "rodeur"
var behavior := "walker"
var max_hp := 10.0
var hp := 10.0
var speed := 80.0
var damage := 10.0
var radius := 15.0
var xp_value := 1
var account_xp := 1
var scrap := 0
var color := Color.GREEN
var is_elite := false
var is_boss := false
var last_hit_by := ""
## Poussée pour ne pas se chevaucher, calculée par Main.update_separation().
var separation := Vector2.ZERO

var _attack_cd := 0.0
var _spit_cd := randf_range(1.0, SPIT_COOLDOWN)
var _flash := 0.0
var _knockback := Vector2.ZERO
var _dir := Vector2.RIGHT
var _dead := false
var _wobble := randf() * TAU
var _wall_normal := Vector2.ZERO # contournement des obstacles de la carte
var _wall_t := 0.0
## Corps = sprite généré une fois par type (AtlasArt), simplement tourné vers le joueur :
## redessiner 400 zombies en formes géométriques à chaque image coûtait plus de la moitié
## du temps CPU d'une partie, et beaucoup de travail au GPU d'un téléphone.
var _body: Sprite2D

const FLASH_MODULATE := Color(2.4, 2.4, 2.4)


func _ready() -> void:
	if is_boss:
		return
	_body = Sprite2D.new()
	_body.name = "Corps"
	_body.texture = AtlasArt.atlas_texture()
	_body.region_enabled = true
	_body.region_rect = AtlasArt.body_region(type_id, is_elite)
	_body.scale = Vector2.ONE / AtlasArt.SCALE
	add_child(_body)
	_body.rotation = _dir.angle()
	queue_redraw()


func is_dead() -> bool:
	return _dead


func setup(id: String, hp_mult: float, elite := false) -> void:
	var data: Dictionary = ZombieTypes.TYPES[id]
	type_id = id
	behavior = data.behavior
	max_hp = data.hp * hp_mult
	speed = data.speed * ZombieTypes.SPEED_SCALE * randf_range(0.9, 1.1)
	damage = data.damage
	radius = data.radius
	xp_value = data.xp
	color = data.color
	account_xp = 1
	scrap = 1 if randf() < 0.2 else 0
	if elite:
		is_elite = true
		max_hp *= 3.0
		radius = AtlasArt.elite_radius(radius)
		damage *= 1.5
		xp_value = 25
		account_xp = 10
		scrap = 10
		color = AtlasArt.elite_color(color)
	hp = max_hp
	_set_shape(radius)


func _set_shape(r: float) -> void:
	var shape := CircleShape2D.new()
	shape.radius = r
	$CollisionShape2D.shape = shape


func _physics_process(delta: float) -> void:
	if _dead or player == null:
		return
	var to_player := player.global_position - global_position
	var dist := to_player.length()
	if dist > RECYCLE_DISTANCE and not is_boss:
		# Trop loin : on le replace devant le joueur au lieu de le perdre.
		global_position = player.global_position + to_player.normalized() * 900.0
		if GameMap.current:
			global_position = GameMap.current.clamp_point(global_position)
		return
	if dist > 0.01:
		_dir = to_player / dist
	var move := _dir * speed
	if behavior == "spitter":
		move = _spitter_move(dist, delta)
	if _wall_t > 0.0:
		move = _around_obstacle(move)
		_wall_t -= delta
	velocity = move + _knockback + separation
	_knockback = _knockback.move_toward(Vector2.ZERO, 900.0 * delta)
	move_and_slide()
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		if col.get_collider() is StaticBody2D:
			_wall_normal = col.get_normal()
			_wall_t = 0.5
			break
	_contact_damage(dist, delta)
	if _flash > 0.0:
		_flash -= delta
		if _flash <= 0.0 and _body:
			_body.modulate = Color.WHITE
	_wobble += delta * 6.0
	if _body:
		# Seule la transformation change à chaque image (tourner + se dandiner) : aucun redessin.
		_body.rotation = _dir.angle()
		var k := sin(_wobble) * 0.05
		_body.scale = Vector2(1.0 + k, 1.0 - k) / AtlasArt.SCALE


## Bloqué face à un mur : longe-le du côté le plus proche de la direction voulue.
func _around_obstacle(move: Vector2) -> Vector2:
	if move.dot(_wall_normal) >= 0.0:
		return move
	var tangent := _wall_normal.orthogonal()
	var side := signf(move.dot(tangent))
	if side == 0.0:
		side = 1.0 if get_instance_id() % 2 == 0 else -1.0
	return tangent * side * move.length()


func _contact_damage(dist: float, delta: float) -> void:
	_attack_cd -= delta
	if dist < radius + 20.0 and _attack_cd <= 0.0 and not player.is_dead:
		player.take_damage(damage)
		_attack_cd = ATTACK_COOLDOWN


func _spitter_move(dist: float, delta: float) -> Vector2:
	_spit_cd -= delta
	if dist < SPIT_RANGE + 80.0 and _spit_cd <= 0.0 and projectiles_root:
		_spit_cd = SPIT_COOLDOWN
		var p := EnemyProjectile.new()
		p.global_position = global_position + _dir * radius
		p.velocity = _dir * 260.0
		p.damage = damage
		p.player = player
		projectiles_root.add_child(p)
	if dist < SPIT_RANGE * 0.8:
		return -_dir * speed * 0.6
	if dist < SPIT_RANGE:
		return _dir.orthogonal() * speed * 0.5
	return _dir * speed


func take_damage(amount: float, knock_dir := Vector2.ZERO, knock_force := 0.0) -> void:
	if _dead:
		return
	hp -= amount
	if _body:
		_body.modulate = FLASH_MODULATE
	_flash = 0.08
	if knock_force > 0.0:
		_knockback += knock_dir * knock_force * (0.3 if is_boss or is_elite else 1.0)
	if hp <= 0.0:
		_die()


func _die() -> void:
	_dead = true
	if behavior == "exploder" and player and global_position.distance_to(player.global_position) < EXPLOSION_RADIUS:
		player.take_damage(damage * 2.0)
	if behavior == "exploder":
		_spawn_explosion_fx()
	died.emit(self)
	queue_free()


func _spawn_explosion_fx() -> void:
	if projectiles_root == null:
		return
	var fx := Telegraph.new()
	fx.shape = "circle"
	fx.radius = EXPLOSION_RADIUS
	fx.duration = 0.25
	fx.global_position = global_position
	projectiles_root.add_child.call_deferred(fx)


## Ombre portée (fixe, dessinée une fois).
func _draw() -> void:
	if is_boss:
		return
	var r := radius * (1.7 if type_id == "chien" else 1.15)
	draw_texture_rect_region(AtlasArt.atlas_texture(), Rect2(Vector2(-r, -r * 0.8 + 6.0), Vector2(r * 2.0, r * 1.6)),
		AtlasArt.shadow_region())

class_name Zombie
extends CharacterBody2D
## Un zombie : marche vers le joueur et le blesse au contact.
## Comportements : walker (fonce), exploder (explose en mourant), spitter (garde ses distances et crache),
## screamer (hurle : les zombies autour accélèrent). Option « armor » : encaisse moins et ne recule pas.
## États : brûlure (dégâts réguliers), hâte (hurleur), gel (bonus « Chrono »), charge (événement « Ruée »).
## Les zombies sont réutilisés (Pool) : setup() remet tout à zéro.

signal died(zombie: Zombie)

const ATTACK_COOLDOWN := 0.8
const RECYCLE_DISTANCE := 1900.0
const EXPLOSION_RADIUS := 90.0
const SPIT_RANGE := 280.0
const SPIT_COOLDOWN := 2.6
const FAR_DISTANCE := 820.0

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
var armor := 0.0 # part des dégâts ignorée (blindé)
## Brûlure : dégâts par seconde pendant burn_t secondes.
var burn_t := 0.0
var burn_dps := 0.0
var burn_source := ""
var haste_t := 0.0
var charge_dir := Vector2.ZERO # ruée : fonce tout droit tant que charge_t > 0
var charge_t := 0.0

## Dégâts infligés par source pendant la partie (écran de fin). Remis à zéro par Main.
static var damage_by_source := {}
## Tous les zombies sont gelés (bonus « Chrono »).
static var frozen := false
const HIT_COLORS := {"default": Color(0.32, 0.45, 0.12), "elite": Color(0.55, 0.1, 0.08)}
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
var _burn_tick := 0.0
var _scream_cd := 3.0
var _far_phase := false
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
	_body.scale = Vector2.ONE / AtlasArt.SCALE
	add_child(_body)
	_refresh_body()


func _refresh_body() -> void:
	if _body == null:
		return
	_body.region_rect = AtlasArt.body_region(type_id, is_elite)
	_body.rotation = _dir.angle()
	modulate = Color.WHITE
	queue_redraw()


func is_dead() -> bool:
	return _dead


func setup(id: String, hp_mult: float, elite := false) -> void:
	var data: Dictionary = ZombieTypes.TYPES[id]
	# Remise à zéro (zombie réutilisé).
	_dead = false
	is_elite = false
	last_hit_by = ""
	burn_t = 0.0
	haste_t = 0.0
	charge_t = 0.0
	separation = Vector2.ZERO
	_knockback = Vector2.ZERO
	_flash = 0.0
	_attack_cd = 0.0
	_wall_t = 0.0
	_scream_cd = randf_range(2.0, 4.0)
	armor = float(data.get("armor", 0.0))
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
	_refresh_body()


func _set_shape(r: float) -> void:
	var cs := $CollisionShape2D as CollisionShape2D
	var shape := cs.shape as CircleShape2D
	if shape == null:
		shape = CircleShape2D.new()
		cs.shape = shape
	shape.radius = r


## Poussée sans dégâts (montée de niveau, onde).
func push(force: Vector2) -> void:
	_knockback += force * (0.25 if is_boss or armor > 0.0 else (0.5 if is_elite else 1.0))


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
	# Hors de l'écran : mis à jour une image sur deux (deux fois plus de mouvement à chaque fois).
	# Presque la moitié de la horde est souvent hors champ : c'est autant de calcul en moins.
	var catch_up := 1.0
	if dist > FAR_DISTANCE and charge_t <= 0.0:
		_far_phase = not _far_phase
		if _far_phase:
			return
		delta *= 2.0
		catch_up = 2.0
	if burn_t > 0.0 or haste_t > 0.0:
		_update_status(delta)
	if frozen:
		velocity = _knockback
		_knockback = _knockback.move_toward(Vector2.ZERO, 900.0 * delta)
		move_and_slide()
		return
	if dist > 0.01:
		_dir = to_player / dist
	var move := _dir * speed * (1.6 if haste_t > 0.0 else 1.0)
	if charge_t > 0.0:
		charge_t -= delta
		_dir = charge_dir
		move = charge_dir * speed * 1.4
	elif behavior == "spitter":
		move = _spitter_move(dist, delta)
	elif behavior == "screamer":
		_scream(dist, delta)
	if _wall_t > 0.0:
		move = _around_obstacle(move)
		_wall_t -= delta
	velocity = move + _knockback + separation
	_knockback = _knockback.move_toward(Vector2.ZERO, 900.0 * delta)
	velocity *= catch_up # image sautée : on rattrape le mouvement
	if GameMap.current == null or GameMap.current.near_obstacle(global_position):
		move_and_slide()
		for i in get_slide_collision_count():
			var col := get_slide_collision(i)
			if col.get_collider() is StaticBody2D:
				_wall_normal = col.get_normal()
				_wall_t = 0.5
				break
	else:
		# Loin de tout obstacle : simple déplacement, sans le moteur physique (bien moins cher).
		global_position += velocity * get_physics_process_delta_time()
		# Ne traverse pas le joueur (le moteur s'en chargeait).
		var gap := radius + 16.0
		if dist < gap and dist > 0.01:
			global_position = player.global_position - _dir * gap
	_contact_damage(dist, delta)
	if _flash > 0.0:
		_flash -= delta
		if _flash <= 0.0 and _body:
			modulate = _tint()
	# Loin de l'écran : inutile d'animer le sprite.
	if dist > FAR_DISTANCE:
		return
	_wobble += delta * 6.0
	if _body:
		# Seule la transformation change à chaque image (tourner + se dandiner) : aucun redessin.
		_body.rotation = _dir.angle()
		var k := sin(_wobble) * 0.05
		_body.scale = Vector2(1.0 + k, 1.0 - k) / AtlasArt.SCALE


## Brûlure et hâte : appelé à chaque image (aussi par les boss).
func _update_status(delta: float) -> void:
	if haste_t > 0.0:
		haste_t -= delta
		if haste_t <= 0.0 and _body and _flash <= 0.0:
			modulate = _tint()
	if burn_t > 0.0:
		burn_t -= delta
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick = 0.5
			last_hit_by = burn_source
			Fx.burst(global_position, Color(1.0, 0.55, 0.15, 0.9), 2, 90.0, 6.0, 0.35)
			take_damage(burn_dps * 0.5, Vector2.ZERO, 0.0, true)
		if burn_t <= 0.0 and _body and _flash <= 0.0:
			modulate = _tint()


## Couleur du sprite selon l'état (gel, brûlure, hâte).
func _tint() -> Color:
	if frozen:
		return Color(0.6, 0.85, 1.4)
	if burn_t > 0.0:
		return Color(1.5, 0.8, 0.45)
	if haste_t > 0.0:
		return Color(1.4, 0.6, 0.6)
	return Color.WHITE


## Enflamme le zombie (garde la brûlure la plus forte).
func ignite(dps: float, duration: float, source: String) -> void:
	if _dead:
		return
	if burn_t <= 0.0:
		_burn_tick = 0.5
	burn_dps = maxf(burn_dps if burn_t > 0.0 else 0.0, dps)
	burn_t = maxf(burn_t, duration)
	burn_source = source
	if _body and _flash <= 0.0:
		modulate = _tint()


## Hurleur : toutes les 5 s près du joueur, les zombies autour de lui accélèrent 3 s.
func _scream(dist: float, delta: float) -> void:
	_scream_cd -= delta
	if _scream_cd > 0.0 or dist > 650.0:
		return
	_scream_cd = 5.0
	Fx.ring(global_position, 220.0, Color(1.0, 0.3, 0.3, 0.8), 0.5, 6.0)
	for z in Horde.in_radius(self, global_position, 220.0):
		z.haste_t = 3.0
		if z._body and z._flash <= 0.0:
			z.modulate = z._tint()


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


func take_damage(amount: float, knock_dir := Vector2.ZERO, knock_force := 0.0, quiet := false) -> void:
	if _dead:
		return
	var crit := false
	if player and randf() < player.crit_chance:
		amount *= player.crit_mult
		crit = true
	amount *= 1.0 - armor
	var dealt := minf(amount, hp)
	damage_by_source[last_hit_by] = float(damage_by_source.get(last_hit_by, 0.0)) + dealt
	hp -= amount
	if _body:
		modulate = FLASH_MODULATE
	_flash = 0.08
	if knock_force > 0.0:
		var k := 0.3 if is_boss or is_elite else 1.0
		if armor > 0.0:
			k *= 0.2
		_knockback += knock_dir * knock_force * k
	Fx.number(global_position, amount, crit)
	if crit:
		Sfx.play("crit")
	elif not quiet:
		Sfx.play("hit")
	if hp <= 0.0:
		_die()


func _die() -> void:
	_dead = true
	if behavior == "exploder" and player and global_position.distance_to(player.global_position) < EXPLOSION_RADIUS:
		player.take_damage(damage * 2.0)
	if behavior == "exploder":
		_spawn_explosion_fx()
		Sfx.play("explosion")
		Juice.shake(0.2)
		Fx.burst(global_position, Color("c7d36b"), 14, 380.0, 8.0, 0.5)
	_death_fx()
	died.emit(self)
	if is_boss:
		queue_free()
	else:
		Pool.release("zombie", self)


## Éclaboussure, gerbe de particules et son. Les élites secouent un peu l'écran.
func _death_fx() -> void:
	var c: Color = HIT_COLORS.elite if is_elite else HIT_COLORS.default
	Fx.burst(global_position, color.lerp(c, 0.5), 6 if not is_elite else 14, 240.0, 5.0 if not is_elite else 7.0)
	Fx.splat(global_position, c, radius * (0.9 if not is_elite else 1.3))
	Sfx.play("kill")
	if is_elite:
		Juice.shake(0.15)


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

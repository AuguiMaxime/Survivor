class_name Boss
extends Zombie
## Mini-boss et boss. Chacun a ses PV, sa vitesse, ses attaques annoncées par une zone rouge
## au sol, et une phase de rage sous 30 % de PV.
##   Le Gros (mini) : coup de ventre en zone autour de lui. Rage : +50 % de vitesse.
##   La Cracheuse (mini) : salves de 5 crachats en éventail. Rage : salves de 9.
##   Le Boucher (boss) : charge, crochet qui attire, coup de hachoir en cône. Rage : enchaîne 2 charges.

var boss_id := "gros"
var boss_name := ""
var is_mini := true
var world_fx: Node2D # où poser les zones rouges

var _state := "chase"
var _state_t := 0.0
var _skill_cd := 2.0
var _attack_index := 0
var _telegraph: Telegraph
var _charge_dir := Vector2.ZERO
var _charge_left := 0.0
var _charges_queued := 0
var _enraged := false
var _chaining := false


func setup_boss(id: String, hp_mult: float) -> void:
	var data: Dictionary = ZombieTypes.BOSSES[id]
	boss_id = id
	boss_name = data.name
	is_mini = data.mini
	is_boss = true
	type_id = id
	behavior = "boss"
	max_hp = data.hp * hp_mult
	hp = max_hp
	speed = data.speed
	damage = data.damage
	radius = data.radius
	color = data.color
	xp_value = 25
	account_xp = 50 if is_mini else 200
	scrap = 30 if is_mini else 100
	_set_shape(radius)


func _physics_process(delta: float) -> void:
	if _dead or player == null:
		return
	var to_player := player.global_position - global_position
	var dist := to_player.length()
	if dist > 0.01 and _state == "chase":
		_dir = to_player / dist
	if not _enraged and hp < max_hp * 0.3:
		_enraged = true
		if boss_id == "gros":
			speed *= 1.5
	_state_t += delta
	if burn_t > 0.0 or haste_t > 0.0:
		_update_status(delta)
	match _state:
		"chase":
			var desired := _dir * speed
			if boss_id == "cracheuse" and dist < 260.0:
				desired = _dir.orthogonal() * speed
			velocity = desired + _knockback
			_skill_cd -= delta
			if _skill_cd <= 0.0 and dist < 700.0:
				_start_attack()
		"windup":
			velocity = _knockback * 0.2
			if _state_t >= _telegraph_duration():
				_execute_attack()
		"charge":
			velocity = _charge_dir * 950.0
			_charge_left -= 950.0 * delta
			if dist < radius + 20.0:
				player.take_damage(damage * 2.0)
				_charge_left = 0.0
			if _charge_left <= 0.0:
				if _charges_queued > 0:
					_charges_queued -= 1
					_attack_index -= 1 # rejoue la charge
					_start_attack()
				else:
					_back_to_chase(1.2)
		"recover":
			velocity = Vector2.ZERO
			if _state_t >= 0.5:
				_back_to_chase(_attack_delay())
	_knockback = _knockback.move_toward(Vector2.ZERO, 900.0 * delta)
	move_and_slide()
	if _state != "charge":
		_contact_damage(dist, delta)
	if _flash > 0.0:
		_flash -= delta
	_wobble += delta * 4.0
	queue_redraw()


func _attack_delay() -> float:
	return (1.6 if _enraged else 2.4) if not is_mini else (2.2 if _enraged else 3.0)


func _telegraph_duration() -> float:
	return 0.7 if _enraged else 0.9


func _current_attack() -> String:
	match boss_id:
		"gros":
			return "slam"
		"cracheuse":
			return "spit_fan"
		_:
			return ["charge", "cleaver", "hook"][_attack_index % 3]


func _start_attack() -> void:
	_state = "windup"
	_state_t = 0.0
	var to_player := (player.global_position - global_position).normalized()
	_dir = to_player
	_telegraph = Telegraph.new()
	_telegraph.duration = _telegraph_duration()
	_telegraph.global_position = global_position
	match _current_attack():
		"slam":
			_telegraph.shape = "circle"
			_telegraph.radius = 160.0
		"spit_fan":
			_telegraph.shape = "cone"
			_telegraph.direction = to_player
			_telegraph.length = 220.0
			_telegraph.angle = deg_to_rad(80.0 if not _enraged else 130.0)
		"charge":
			_telegraph.shape = "rect"
			_telegraph.direction = to_player
			_telegraph.length = 520.0
			_telegraph.width = radius * 2.0 + 20.0
		"cleaver":
			_telegraph.shape = "cone"
			_telegraph.direction = to_player
			_telegraph.length = 200.0
			_telegraph.angle = deg_to_rad(110.0)
		"hook":
			_telegraph.shape = "rect"
			_telegraph.direction = to_player
			_telegraph.length = 650.0
			_telegraph.width = 40.0
	if world_fx:
		world_fx.add_child(_telegraph)


func _execute_attack() -> void:
	var attack := _current_attack()
	_attack_index += 1
	var t := _telegraph
	if not is_instance_valid(t):
		_back_to_chase(0.5)
		return
	match attack:
		"slam":
			if t.contains(player.global_position, 14.0):
				player.take_damage(damage * 2.0)
			_shockwave_fx(160.0)
			Juice.shake(0.35)
			Sfx.play("explosion", 0.7)
		"spit_fan":
			var n := 9 if _enraged else 5
			for i in n:
				var a := (i - (n - 1) / 2.0) * (t.angle / maxf(n - 1, 1))
				var p := EnemyProjectile.new()
				p.global_position = global_position + _dir * radius
				p.velocity = _dir.rotated(a) * 300.0
				p.damage = damage
				p.player = player
				p.radius = 11.0
				projectiles_root.add_child(p)
		"charge":
			_charge_dir = t.direction
			_charge_left = t.length
			_state = "charge"
			_state_t = 0.0
			if _enraged and not _chaining:
				_chaining = true
				_charges_queued = 1
			return
		"cleaver":
			if t.contains(player.global_position, 14.0):
				player.take_damage(damage * 2.5)
		"hook":
			if t.contains(player.global_position, 12.0):
				player.take_damage(damage)
				player.pull_towards(global_position + _dir * (radius + 40.0))
	_state = "recover"
	_state_t = 0.0


func _back_to_chase(cooldown: float) -> void:
	_chaining = false
	_state = "chase"
	_state_t = 0.0
	_skill_cd = cooldown


func _shockwave_fx(r: float) -> void:
	if world_fx == null:
		return
	var fx := Telegraph.new()
	fx.radius = r
	fx.duration = 0.2
	fx.global_position = global_position
	world_fx.add_child(fx)


func _die() -> void:
	if is_instance_valid(_telegraph):
		_telegraph.queue_free()
	super()


func _draw() -> void:
	var c := Color.WHITE if _flash > 0.0 else color
	if _enraged and _flash <= 0.0:
		c = c.lerp(Color("c0392b"), 0.35 + 0.15 * sin(_wobble * 3.0))
	var side := _dir.orthogonal()
	AtlasArt.disc(self, Vector2(0, 8), radius, Color(0, 0, 0, 0.3))
	var arm := radius * 1.1
	draw_line(side * radius * 0.7, side * radius * 0.7 + _dir * arm, c.darkened(0.3), 12.0)
	draw_line(-side * radius * 0.7, -side * radius * 0.7 + _dir * arm, c.darkened(0.3), 12.0)
	if boss_id == "boucher":
		# Hachoir
		var h := side * radius * 0.7 + _dir * arm
		draw_line(h, h + side * 26.0, Color("c8ccd0"), 16.0)
	AtlasArt.disc(self, Vector2.ZERO, radius, c)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color("2b2a24"), 4.0)
	if boss_id == "cracheuse":
		AtlasArt.disc(self, _dir * radius * 0.6, radius * 0.35, Color("9be07a"))
	var eye := _dir * radius * 0.45
	AtlasArt.disc(self, eye + side * radius * 0.3, 5.0, Color("ff5b4a"))
	AtlasArt.disc(self, eye - side * radius * 0.3, 5.0, Color("ff5b4a"))

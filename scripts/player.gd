class_name Player
extends CharacterBody2D
## Le survivant contrôlé par le joueur. Ses statistiques viennent du héros choisi
## et des améliorations permanentes achetées au camp.
## Se déplace au joystick (ou ZQSD / WASD / flèches), les armes tirent seules.

signal hp_changed(hp: float, max_hp: float)
signal xp_changed(xp: float, xp_needed: float, level: int)
signal leveled_up
signal died

const BASE_SPEED := 200.0 # « vitesse 100 » du GDD
const BASE_MAX_HP := 100.0
const BASE_PICKUP_RADIUS := 60.0
const FIRST_LEVEL_XP := 5.0
const XP_GROWTH := 1.10

var hero_id := "leo"
var xp_mult := 1.0
var regen := 0.0 # PV par seconde
var extra_bounces := 0
var cooldown_mult := 1.0
var passive_slots := 3
var pickup_radius := BASE_PICKUP_RADIUS
var color := Color("3d6fa8")

var joystick: TouchJoystick
var autopilot := false # utilisé par le test automatique

var max_hp := BASE_MAX_HP
var hp := BASE_MAX_HP
var armor := 0.0
var speed_mult := 1.0
var damage_mult := 1.0
var level := 1
var xp := 0.0
var xp_needed := FIRST_LEVEL_XP
var weapons: Dictionary = {} # id -> Weapon
var passives: Dictionary = {} # id -> niveau
var facing := Vector2.RIGHT
var is_dead := false
## Coups critiques (dégâts ×crit_mult), taille des zones, cadence (multiplie les temps de recharge).
var crit_chance := 0.03
var crit_mult := 2.0
var area_mult := 1.0
var fire_rate_mult := 1.0
var synergies: Dictionary = {} # id -> true
var revives := 0

const INVULN_TIME := 0.3 # courte invulnérabilité après un coup : la horde ne « fond » pas sur toi
var _invuln := 0.0

var _hurt_flash := 0.0
var _time := 0.0
var _burst_t := 0.0 # Kara : cadence doublée
var _pull_target := Vector2.ZERO
var _pull_t := 0.0
var artifacts: ArtifactEffects

@onready var weapons_root: Node2D = $Weapons
@onready var pickup_area: Area2D = $PickupArea
@onready var pickup_shape: CollisionShape2D = $PickupArea/CollisionShape2D


func _ready() -> void:
	pickup_area.area_entered.connect(_on_pickup_area_entered)
	var shape := CircleShape2D.new()
	shape.radius = BASE_PICKUP_RADIUS
	pickup_shape.shape = shape


## Appelé par Main une fois le joueur dans l'arbre : applique le héros et les améliorations du camp.
func start(projectiles_root: Node2D, hero: String) -> void:
	_projectiles_root = projectiles_root
	hero_id = hero
	var h: Dictionary = Heroes.HEROES[hero]
	color = h.color
	max_hp = BASE_MAX_HP * float(h.get("hp_mult", 1.0)) * (1.0 + Save.bonus("max_hp"))
	hp = max_hp
	speed_mult = float(h.get("speed_mult", 1.0)) * (1.0 + Save.bonus("speed"))
	damage_mult = float(h.get("damage_mult", 1.0)) * (1.0 + Save.bonus("damage"))
	xp_mult = float(h.get("xp_mult", 1.0))
	regen = float(h.get("regen", 0.0)) + Save.bonus("regen")
	armor = Save.bonus("armor")
	fire_rate_mult = 1.0 - Save.bonus("cooldown")
	crit_chance += Save.bonus("crit")
	xp_mult *= 1.0 + Save.bonus("growth")
	revives = Save.rank("revive")
	extra_bounces = int(h.get("extra_bounces", 0))
	passive_slots = Save.passive_slots()
	set_pickup_radius(BASE_PICKUP_RADIUS * (1.0 + Save.bonus("magnet")))
	add_weapon(h.weapon)
	artifacts = ArtifactEffects.new()
	artifacts.name = "Artefacts"
	add_child(artifacts)
	artifacts.setup(self, Artifacts.equipped())
	hp_changed.emit(hp, max_hp)
	xp_changed.emit(xp, xp_needed, level)

var _projectiles_root: Node2D


func _physics_process(delta: float) -> void:
	_time += delta
	if is_dead:
		return
	var input := _read_input()
	velocity = input * BASE_SPEED * speed_mult
	if input.length() > 0.1:
		facing = input.normalized()
	if _pull_t > 0.0:
		_pull_t -= delta
		velocity = (_pull_target - global_position) * 6.0
	move_and_slide()
	if _hurt_flash > 0.0:
		_hurt_flash -= delta
	if _invuln > 0.0:
		_invuln -= delta
	if regen > 0.0 and hp < max_hp:
		heal(regen * delta)
	_update_hero_ability(delta)
	queue_redraw()


func _update_hero_ability(delta: float) -> void:
	var mult := 1.0
	if hero_id == "kara":
		_burst_t += delta
		if fmod(_burst_t, 30.0) >= 27.0:
			mult = 0.5
	if artifacts:
		mult *= artifacts.cooldown_mult()
	cooldown_mult = mult * fire_rate_mult


## Bruno : un coup qui touche 5 zombies ou plus soigne.
func on_melee_hits(count: int) -> void:
	if hero_id == "bruno" and count >= 5:
		heal(2.0)


## Crochet du Boucher : le joueur est tiré vers ce point.
func pull_towards(target: Vector2) -> void:
	_pull_target = target
	_pull_t = 0.3


func _read_input() -> Vector2:
	if autopilot:
		return _autopilot_input()
	var kb := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_physical_key_pressed(KEY_A): kb.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D): kb.x += 1.0
	if Input.is_physical_key_pressed(KEY_W): kb.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S): kb.y += 1.0
	if kb != Vector2.ZERO:
		return kb.limit_length(1.0)
	if joystick:
		return joystick.output
	return Vector2.ZERO


## Pilote automatique très simple pour les tests : fuit les zombies trop proches,
## sinon ramasse les éclats, sinon s'approche de la horde.
func _autopilot_input() -> Vector2:
	var away := Vector2.ZERO
	var nearest_z: Node2D = null
	var nearest_d := INF
	for z in get_tree().get_nodes_in_group("zombies"):
		var d := global_position - (z as Node2D).global_position
		var l := d.length()
		if l < nearest_d:
			nearest_d = l
			nearest_z = z
		if l < 110.0 and l > 1.0:
			away += d / (l * l)
	if away != Vector2.ZERO:
		return (away.normalized() + away.normalized().orthogonal() * 0.5).normalized()
	var best_gem: Node2D = null
	var best_g := 500.0
	for g in get_tree().get_nodes_in_group("gems"):
		var l := global_position.distance_to((g as Node2D).global_position)
		if l < best_g:
			best_g = l
			best_gem = g
	if best_gem:
		return (best_gem.global_position - global_position).normalized()
	if nearest_z and nearest_d > 140.0:
		return (nearest_z.global_position - global_position).normalized() * 0.7
	return Vector2.RIGHT.rotated(_time * 0.3) * 0.5


func take_damage(amount: float) -> void:
	if is_dead or _invuln > 0.0:
		return
	if artifacts and artifacts.absorb_hit():
		_hurt_flash = 0.0
		_invuln = INVULN_TIME
		Sfx.play("click", 0.6)
		return
	var dmg := maxf(amount - armor, 1.0)
	hp -= dmg
	_hurt_flash = 0.15
	_invuln = INVULN_TIME
	Sfx.play("hurt")
	Juice.shake(clampf(0.25 + dmg / max_hp * 2.0, 0.25, 0.7))
	Juice.vibrate(35)
	Fx.text(global_position + Vector2(0, -30), "-%d" % ceili(dmg), Color("ff4d5e"), 28)
	hp_changed.emit(maxf(hp, 0.0), max_hp)
	if hp <= 0.0:
		if revives > 0:
			_revive()
			return
		is_dead = true
		velocity = Vector2.ZERO
		died.emit()


## Seconde chance : revit avec la moitié des PV et repousse violemment la horde.
func _revive() -> void:
	revives -= 1
	hp = max_hp * 0.5
	_invuln = 2.0
	hp_changed.emit(hp, max_hp)
	shockwave(320.0, 900.0, 0.0)
	Fx.text(global_position + Vector2(0, -50), "SECONDE CHANCE", Color("ffd23f"), 34)
	Juice.hitstop(0.12)


## Onde qui repousse (et blesse si damage > 0) les zombies proches : montée de niveau, résurrection.
func shockwave(radius: float, force: float, damage: float) -> void:
	for z in Horde.in_radius(self, global_position, radius):
		var d := z.global_position - global_position
		if damage > 0.0:
			z.last_hit_by = "onde"
			z.take_damage(damage, d.normalized(), force)
		else:
			z.push(d.normalized() * force * (1.0 - d.length() / radius * 0.5))
	Fx.ring(global_position, radius, Color(UiStyle.NEON, 0.9), 0.45, 10.0)


func heal(amount: float) -> void:
	hp = minf(hp + amount, max_hp)
	hp_changed.emit(hp, max_hp)


func add_xp(amount: float) -> void:
	xp += amount * xp_mult
	while xp >= xp_needed:
		xp -= xp_needed
		level += 1
		xp_needed = roundf(xp_needed * XP_GROWTH + 1.0)
		Sfx.play("levelup")
		shockwave(230.0, 700.0, 0.0)
		leveled_up.emit()
	xp_changed.emit(xp, xp_needed, level)


func add_weapon(id: String) -> void:
	var data: Dictionary = Upgrades.WEAPONS[id]
	var weapon: Weapon = (load(data.script) as GDScript).new()
	weapon.id = id
	weapon.name = id
	weapon.player = self
	weapon.projectiles_root = _projectiles_root
	weapons_root.add_child(weapon)
	weapons[id] = weapon


func apply_upgrade(choice: Dictionary) -> void:
	match choice.type:
		"weapon":
			if weapons.has(choice.id):
				weapons[choice.id].level = choice.level
			else:
				add_weapon(choice.id)
		"passive":
			passives[choice.id] = choice.level
			match choice.id:
				"max_hp":
					max_hp += 20.0
					heal(20.0)
				"speed":
					speed_mult += 0.1
				"damage":
					damage_mult += 0.1
				"cooldown":
					fire_rate_mult *= 0.92
				"area":
					area_mult += 0.1
				"crit":
					crit_chance += 0.06
				"armor":
					armor += 1.0
				"magnet":
					set_pickup_radius(pickup_radius * 1.3)
				"regen":
					regen += 0.3
				"growth":
					xp_mult *= 1.08
		"synergy":
			synergies[choice.id] = true
			match choice.id:
				"precision":
					crit_chance += 0.15
					crit_mult = 3.0
		"heal":
			heal(40.0)


func set_pickup_radius(radius: float) -> void:
	pickup_radius = radius
	(pickup_shape.shape as CircleShape2D).radius = radius


func _on_pickup_area_entered(area: Area2D) -> void:
	if area is XpGem:
		(area as XpGem).attract(self)


func has_synergy(id: String) -> bool:
	return synergies.has(id)


func _draw() -> void:
	# Clignote pendant l'invulnérabilité.
	if _invuln > 0.0 and fmod(_invuln, 0.12) < 0.05 and _hurt_flash <= 0.0:
		return
	var body_color := Color("d9b38c") if _hurt_flash <= 0.0 else Color(1, 0.35, 0.3)
	# Ombre
	AtlasArt.disc(self, Vector2(0, 6), 18.0, Color(0, 0, 0, 0.25))
	# Sac à dos
	AtlasArt.disc(self, -facing * 10.0, 11.0, Color("4d5b3a"))
	# Corps et contour clair (lisibilité dans la horde)
	AtlasArt.disc(self, Vector2.ZERO, 17.0, color)
	draw_circle(Vector2.ZERO, 17.0, Color("f4efe2"), false, 3.0)
	if cooldown_mult < 1.0:
		draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 32, Color("ffd166"), 3.0)
	# Tête
	AtlasArt.disc(self, facing * 4.0, 9.0, body_color)
	# Arme tenue
	draw_line(facing * 10.0 + facing.orthogonal() * 7.0, facing * 28.0 + facing.orthogonal() * 7.0, Color("2b2a24"), 5.0)
	# Barre de vie sous le personnage
	if hp < max_hp:
		var w := 44.0
		var y := 28.0
		draw_rect(Rect2(-w / 2.0, y, w, 6.0), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-w / 2.0, y, w * clampf(hp / max_hp, 0.0, 1.0), 6.0), Color("d94a3d"))

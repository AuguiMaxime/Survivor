class_name Player
extends CharacterBody2D
## Le survivant contrôlé par le joueur (Léo pour le prototype).
## Se déplace au joystick (ou ZQSD / WASD / flèches), les armes tirent seules.

signal hp_changed(hp: float, max_hp: float)
signal xp_changed(xp: float, xp_needed: float, level: int)
signal leveled_up
signal died

const BASE_SPEED := 200.0 # « vitesse 100 » du GDD
const BASE_MAX_HP := 100.0
const BASE_PICKUP_RADIUS := 60.0
const FIRST_LEVEL_XP := 5.0
const XP_GROWTH := 1.12

## Capacité de Léo : +10 % d'XP.
@export var xp_mult := 1.1
@export var starting_weapon := "pistol"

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

var _hurt_flash := 0.0
var _time := 0.0

@onready var weapons_root: Node2D = $Weapons
@onready var pickup_area: Area2D = $PickupArea
@onready var pickup_shape: CollisionShape2D = $PickupArea/CollisionShape2D


func _ready() -> void:
	pickup_area.area_entered.connect(_on_pickup_area_entered)
	var shape := CircleShape2D.new()
	shape.radius = BASE_PICKUP_RADIUS
	pickup_shape.shape = shape


## Appelé par Main une fois le joueur dans l'arbre.
func start(projectiles_root: Node2D) -> void:
	_projectiles_root = projectiles_root
	add_weapon(starting_weapon)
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
	move_and_slide()
	if _hurt_flash > 0.0:
		_hurt_flash -= delta
	queue_redraw()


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


## Pilote automatique très simple pour les tests : fuit les zombies proches en tournant.
func _autopilot_input() -> Vector2:
	var away := Vector2.ZERO
	for z in get_tree().get_nodes_in_group("zombies"):
		var d := global_position - (z as Node2D).global_position
		var l2 := d.length_squared()
		if l2 < 350.0 * 350.0 and l2 > 1.0:
			away += d / l2
	if away == Vector2.ZERO:
		return Vector2.RIGHT.rotated(_time * 0.3) * 0.5
	return (away.normalized() + away.normalized().orthogonal() * 0.6).normalized()


func take_damage(amount: float) -> void:
	if is_dead:
		return
	hp -= maxf(amount - armor, 1.0)
	_hurt_flash = 0.15
	hp_changed.emit(maxf(hp, 0.0), max_hp)
	if hp <= 0.0:
		is_dead = true
		velocity = Vector2.ZERO
		died.emit()


func heal(amount: float) -> void:
	hp = minf(hp + amount, max_hp)
	hp_changed.emit(hp, max_hp)


func add_xp(amount: float) -> void:
	xp += amount * xp_mult
	while xp >= xp_needed:
		xp -= xp_needed
		level += 1
		xp_needed = roundf(xp_needed * XP_GROWTH * 10.0) / 10.0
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
		"heal":
			heal(40.0)


func set_pickup_radius(radius: float) -> void:
	(pickup_shape.shape as CircleShape2D).radius = radius


func _on_pickup_area_entered(area: Area2D) -> void:
	if area is XpGem:
		(area as XpGem).attract(self)


func _draw() -> void:
	var body_color := Color("d9b38c") if _hurt_flash <= 0.0 else Color(1, 0.35, 0.3)
	# Ombre
	draw_circle(Vector2(0, 6), 18.0, Color(0, 0, 0, 0.25))
	# Sac à dos
	draw_circle(-facing * 10.0, 11.0, Color("4d5b3a"))
	# Corps et contour clair (lisibilité dans la horde)
	draw_circle(Vector2.ZERO, 17.0, Color("3d6fa8"))
	draw_circle(Vector2.ZERO, 17.0, Color("f4efe2"), false, 3.0)
	# Tête
	draw_circle(facing * 4.0, 9.0, body_color)
	# Arme tenue
	draw_line(facing * 10.0 + facing.orthogonal() * 7.0, facing * 28.0 + facing.orthogonal() * 7.0, Color("2b2a24"), 5.0)
	# Barre de vie sous le personnage
	if hp < max_hp:
		var w := 44.0
		var y := 28.0
		draw_rect(Rect2(-w / 2.0, y, w, 6.0), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-w / 2.0, y, w * clampf(hp / max_hp, 0.0, 1.0), 6.0), Color("d94a3d"))

extends Node2D
## Chef d'orchestre d'une partie : vagues de zombies, éclats d'XP, montées de niveau,
## pause et fin de partie.

const ZOMBIE_SCENE := preload("res://scenes/zombie.tscn")
const GEM_SCENE := preload("res://scenes/xp_gem.tscn")

const RUN_DURATION := 15.0 * 60.0
const MAX_ZOMBIES := 400
const HP_GROWTH_PER_MIN := 0.08
const SPAWN_MARGIN := 80.0

## Test automatique : le joueur se déplace seul et prend toujours la première carte.
@export var autoplay := false

var elapsed := 0.0
var kills := 0
var game_over := false

var _spawn_budget := 0.0
var _next_event_minute := 1
var _pending_levels := 0

@onready var player: Player = $World/Player
@onready var zombies_root: Node2D = $World/Zombies
@onready var gems_root: Node2D = $World/Gems
@onready var projectiles_root: Node2D = $World/Projectiles
@onready var hud: Hud = $Hud
@onready var joystick: TouchJoystick = $Controls/Joystick
@onready var level_up_menu: LevelUpMenu = $LevelUpMenu
@onready var overlay: MenuOverlay = $Overlay


func _ready() -> void:
	randomize()
	get_tree().root.size_changed.connect(_adapt_to_orientation)
	_adapt_to_orientation()
	player.joystick = joystick
	player.autopilot = autoplay
	player.xp_changed.connect(hud.set_xp)
	player.leveled_up.connect(_on_player_leveled_up)
	player.died.connect(_on_player_died)
	player.start(projectiles_root)
	level_up_menu.player = player
	level_up_menu.chosen.connect(_on_upgrade_chosen)
	hud.pause_pressed.connect(open_pause)


func _physics_process(delta: float) -> void:
	if game_over:
		return
	elapsed += delta
	hud.set_time(elapsed)
	if elapsed >= RUN_DURATION:
		_end_run(true)
		return
	_update_spawning(delta)


## Même échelle en portrait et en paysage : on garde 720 px sur le petit côté de l'écran.
## En paysage on voit donc plus loin sur les côtés, en portrait plus loin en haut et en bas.
func _adapt_to_orientation() -> void:
	var win := get_tree().root
	var s := win.size
	win.content_scale_size = Vector2i(1280, 720) if s.x > s.y else Vector2i(720, 1280)


# --- Vagues --------------------------------------------------------------

func _spawn_rate() -> float:
	# Zombies par seconde : monte doucement, puis plus vite après 5 minutes.
	var minutes := elapsed / 60.0
	return 1.2 + minutes * 1.6 + maxf(minutes - 5.0, 0.0) * 2.0


func _hp_mult() -> float:
	return 1.0 + HP_GROWTH_PER_MIN * (elapsed / 60.0)


func _update_spawning(delta: float) -> void:
	_spawn_budget += _spawn_rate() * delta
	while _spawn_budget >= 1.0:
		_spawn_budget -= 1.0
		if zombies_root.get_child_count() >= MAX_ZOMBIES:
			_spawn_budget = 0.0
			break
		_spawn_zombie(_pick_type(), _random_offscreen_position())
	# Événement toutes les minutes : un cercle de zombies qui se referme.
	if elapsed >= _next_event_minute * 60.0:
		_spawn_ring(16 + _next_event_minute * 6)
		_next_event_minute += 1


func _pick_type() -> String:
	var available: Array[String] = []
	for id in ZombieTypes.TYPES:
		if elapsed >= ZombieTypes.TYPES[id].from_time:
			available.append(id)
	if available.size() > 1 and randf() < 0.3:
		return available[randi_range(1, available.size() - 1)]
	return available[0]


func _view_half_size() -> Vector2:
	var cam := get_viewport().get_camera_2d()
	var zoom := cam.zoom if cam else Vector2.ONE
	return get_viewport_rect().size * 0.5 / zoom


func _random_offscreen_position() -> Vector2:
	var r := _view_half_size().length() + SPAWN_MARGIN
	return player.global_position + Vector2.RIGHT.rotated(randf() * TAU) * r


func _spawn_ring(count: int) -> void:
	var r := _view_half_size().length() + SPAWN_MARGIN
	for i in count:
		if zombies_root.get_child_count() >= MAX_ZOMBIES:
			return
		var pos := player.global_position + Vector2.RIGHT.rotated(TAU * i / count) * r
		_spawn_zombie("rodeur", pos)


func _spawn_zombie(type_id: String, pos: Vector2) -> void:
	var z: Zombie = ZOMBIE_SCENE.instantiate()
	z.setup(type_id, _hp_mult())
	z.player = player
	z.global_position = pos
	z.died.connect(_on_zombie_died)
	zombies_root.add_child(z)


func _on_zombie_died(z: Zombie) -> void:
	kills += 1
	hud.set_kills(kills)
	var value := z.xp_value
	if randf() < 0.04:
		value = 5
	call_deferred("_drop_gem", z.global_position, value)


func _drop_gem(pos: Vector2, value: int) -> void:
	var gem: XpGem = GEM_SCENE.instantiate()
	gem.global_position = pos
	gem.set_value(value)
	gems_root.add_child(gem)


# --- Montée de niveau ----------------------------------------------------

func _on_player_leveled_up() -> void:
	_pending_levels += 1
	if not level_up_menu.visible:
		_open_level_up()


func _open_level_up() -> void:
	get_tree().paused = true
	level_up_menu.open(player.level - _pending_levels + 1)
	if autoplay:
		level_up_menu.call_deferred("pick_first")


func _on_upgrade_chosen(choice: Dictionary) -> void:
	player.apply_upgrade(choice)
	_pending_levels -= 1
	if _pending_levels > 0:
		_open_level_up()
	else:
		get_tree().paused = false


# --- Pause et fin de partie ---------------------------------------------

func open_pause() -> void:
	if game_over or level_up_menu.visible or overlay.visible:
		return
	get_tree().paused = true
	overlay.show_menu("Pause", "", [["Reprendre", _resume], ["Recommencer", restart]])


func _resume() -> void:
	overlay.close()
	get_tree().paused = level_up_menu.visible


func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_player_died() -> void:
	_end_run(false)


func _end_run(victory: bool) -> void:
	if game_over:
		return
	game_over = true
	level_up_menu.hide()
	get_tree().paused = true
	var title := "Tu as survécu !" if victory else "Tu es tombé"
	var t := int(elapsed)
	var body := "Temps : %02d:%02d\nZombies tués : %d\nNiveau : %d" % [t / 60, t % 60, kills, player.level]
	overlay.show_menu(title, body, [["Rejouer", restart]])


func _notification(what: int) -> void:
	# Pause automatique quand l'appli passe en arrière-plan.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_inside_tree() and not autoplay:
			open_pause()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		open_pause()

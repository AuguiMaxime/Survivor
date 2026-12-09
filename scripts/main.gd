extends Node2D
## Chef d'orchestre d'une partie : vagues de zombies, mini-boss toutes les 2 minutes,
## boss de zone à 14 minutes, éclats d'XP, montées de niveau, coffres, carte de la zone
## et objectifs secrets, pause et fin de partie.

const ZOMBIE_SCENE := preload("res://scenes/zombie.tscn")
const BOSS_SCENE := preload("res://scenes/boss.tscn")
const GEM_SCENE := preload("res://scenes/xp_gem.tscn")
const CAMP_SCENE := "res://scenes/camp.tscn"

const MAX_ZOMBIES := 400
const HP_GROWTH_PER_MIN := 0.08
const SPAWN_MARGIN := 80.0
const MINI_BOSS_EVERY := 120.0
const BOSS_TIME := 14.0 * 60.0

## Fusion des éclats d'XP : au-delà de GEM_MERGE_START éclats au sol, ceux qui sont au moins
## GEM_MERGE_COUNT dans une même case de GEM_MERGE_CELL px fusionnent en un seul (somme des valeurs).
## Au-delà de GEM_HARD_CAP, on fusionne plus large pour ne jamais dépasser ce nombre (anti-lag).
const GEM_MERGE_START := 60
const GEM_MERGE_CELL := 140.0
const GEM_MERGE_COUNT := 6
const GEM_HARD_CAP := 250
const GEM_MERGE_EVERY := 0.5

## Écartement des zombies : ils ne se bousculent plus par le moteur physique (trop cher à 400),
## on les écarte nous-mêmes une image sur deux (grille de cases de SEP_CELL px, voir update_separation).
const SEP_CELL := 34.0
const SEP_PUSH := 45.0

## Test automatique : le joueur se déplace seul et prend toujours la première carte.
@export var autoplay := false
## Remplace le héros et la zone de la sauvegarde (tests).
@export var hero_override := ""
@export var zone_override := -1

var elapsed := 0.0
var kills := 0
var game_over := false
var zone_index := 0
var zone: Dictionary
var run_account_xp := 0
var run_scrap := 0
var run_bosses := 0

var _spawn_budget := 0.0
var _next_event_minute := 1
var _next_mini_boss := MINI_BOSS_EVERY
var _mini_boss_count := 0
var _boss_spawned := false
var _pending_levels := 0
var _pending_chests := 0
var _boss: Boss
var _merge_t := 0.0
var _sep_frame := 0
var _hud_t := 0.0
var _artifacts_before: Array[String] = []
var map: GameMap

@onready var player: Player = $World/Player
@onready var zombies_root: Node2D = $World/Zombies
@onready var gems_root: Node2D = $World/Gems
@onready var projectiles_root: Node2D = $World/Projectiles
@onready var hud: Hud = $Hud
@onready var joystick: TouchJoystick = $Controls/Joystick
@onready var level_up_menu: LevelUpMenu = $LevelUpMenu
@onready var overlay: MenuOverlay = $Overlay
@onready var map_view: MapView = $MapView


func _ready() -> void:
	randomize()
	get_tree().root.size_changed.connect(_adapt_to_orientation)
	_adapt_to_orientation()
	zone_index = clampi(zone_override if zone_override >= 0 else int(Save.data.zone), 0, ZombieTypes.ZONES.size() - 1)
	zone = ZombieTypes.ZONES[zone_index]
	_load_map()
	_prewarm_zombie_art()
	# Ambiance noire et verte sur le monde (pas sur le HUD) : un simple filtre de couleur, gratuit.
	var tint := CanvasModulate.new()
	tint.color = Color(0.62, 0.72, 0.66)
	add_child(tint)
	var hero := hero_override if hero_override != "" else str(Save.data.hero)
	if not Heroes.HEROES.has(hero) or (hero_override == "" and Secrets.is_hero_locked(hero)):
		hero = "leo"
	player.joystick = joystick
	player.autopilot = autoplay
	player.xp_changed.connect(hud.set_xp)
	player.hp_changed.connect(hud.set_hp)
	player.leveled_up.connect(_on_player_leveled_up)
	player.died.connect(_on_player_died)
	player.start(projectiles_root, hero)
	player.artifacts.triggered.connect(_on_artifact_triggered)
	_artifacts_before = Artifacts.unlocked()
	level_up_menu.rerolls_left = Save.rerolls() + int(Artifacts.total("rerolls"))
	level_up_menu.chosen.connect(_on_upgrade_chosen)
	hud.pause_pressed.connect(open_pause)
	hud.map_pressed.connect(open_map)
	map_view.closed.connect(_resume)
	hud.show_banner("Zone %d : %s" % [zone_index + 1, zone.name])


## Prépare les sprites des zombies avant le début (évite un à-coup au premier zombie).
func _prewarm_zombie_art() -> void:
	var t := Time.get_ticks_msec()
	AtlasArt.ensure_atlas()
	if OS.is_debug_build():
		print("Atlas des sprites : %d ms" % (Time.get_ticks_msec() - t))


## Charge la carte de la zone sous le monde, place le joueur au départ et branche les secrets.
func _load_map() -> void:
	map = (load(zone.map) as PackedScene).instantiate()
	map.z_index = -10
	add_child(map)
	move_child(map, 0)
	player.global_position = map.player_start
	map.start(player)
	for o in map.objectives():
		o.message.connect(func(text: String) -> void: hud.show_banner(text, 4.0))
		o.completed.connect(_on_secret_completed)
	var cam := player.get_node("Camera2D") as Camera2D
	var b := map.bounds().grow(240.0)
	cam.limit_left = int(b.position.x)
	cam.limit_top = int(b.position.y)
	cam.limit_right = int(b.end.x)
	cam.limit_bottom = int(b.end.y)
	cam.reset_smoothing()


func _on_secret_completed(o: SecretObjective, reward_text: String) -> void:
	hud.show_banner("Secret découvert : %s !\n%s" % [o.title, reward_text], 5.0)
	# Une nouvelle attaque est donnée tout de suite s'il reste un emplacement.
	if o.reward == SecretObjective.Reward.WEAPON and not player.weapons.has(o.reward_id) \
			and player.weapons.size() < Upgrades.MAX_WEAPONS:
		player.add_weapon(o.reward_id)


## Même échelle en portrait et en paysage : on garde 720 px sur le petit côté de l'écran.
## En paysage on voit donc plus loin sur les côtés, en portrait plus loin en haut et en bas.
func _adapt_to_orientation() -> void:
	var win := get_tree().root
	var s := win.size
	win.content_scale_size = Vector2i(1280, 720) if s.x > s.y else Vector2i(720, 1280)


func _physics_process(delta: float) -> void:
	if game_over:
		return
	elapsed += delta
	hud.set_time(elapsed)
	hud.set_boss(_boss if is_instance_valid(_boss) else null)
	_update_spawning(delta)
	_update_bosses()
	_sep_frame += 1
	if _sep_frame % 2 == 0:
		update_separation()
	_merge_t += delta
	if _merge_t >= GEM_MERGE_EVERY:
		_merge_t = 0.0
		merge_gems()
	_hud_t -= delta
	if _hud_t <= 0.0:
		_hud_t = 0.2 # le texte des artéfacts n'a pas besoin d'être refait 60 fois par seconde
		hud.set_artifacts(player.artifacts)


func _on_artifact_triggered(id: String) -> void:
	if id in ["aimant", "onde"]:
		hud.show_banner(Artifacts.ARTIFACTS[id].name + " !", 1.5)


# --- Écartement des zombies ---------------------------------------------

## Version O(n) : chaque zombie est poussé loin du centre des zombies de sa case.
## Beaucoup moins cher que les collisions zombie-zombie du moteur, et la horde reste lisible.
func update_separation() -> void:
	var sums := {}
	var list := zombies_root.get_children()
	for n in list:
		var z := n as Zombie
		if z.is_boss:
			continue
		var k := Vector2i((z.global_position / SEP_CELL).floor())
		sums[k] = sums.get(k, Vector3.ZERO) + Vector3(z.global_position.x, z.global_position.y, 1.0)
	for n in list:
		var z := n as Zombie
		if z.is_boss:
			continue
		var acc: Vector3 = sums[Vector2i((z.global_position / SEP_CELL).floor())]
		if acc.z < 1.5:
			z.separation = Vector2.ZERO
			continue
		var d := z.global_position - Vector2(acc.x, acc.y) / acc.z
		if d.length_squared() < 1.0:
			d = Vector2.RIGHT.rotated(float(z.get_instance_id() % 628) * 0.01)
		z.separation = d.normalized() * minf(acc.z - 1.0, 4.0) * SEP_PUSH


# --- Fusion des éclats d'XP ----------------------------------------------

## Fusionne les éclats posés au sol (pas ceux déjà attirés par le joueur). Retourne le nombre supprimé.
func merge_gems() -> int:
	var gems := gems_root.get_children().filter(func(g: Node) -> bool:
		return g is XpGem and not g.is_queued_for_deletion() and not (g as XpGem).is_attracted())
	if gems.size() <= GEM_MERGE_START:
		return 0
	var removed := _merge_pass(gems, GEM_MERGE_CELL, GEM_MERGE_COUNT)
	# Toujours trop d'éclats : cases de plus en plus grandes, fusion dès 2 éclats.
	var cell := GEM_MERGE_CELL * 2.0
	while gems.size() - removed > GEM_HARD_CAP and cell < 20000.0:
		gems = gems.filter(func(g: Node) -> bool: return not g.is_queued_for_deletion())
		removed += _merge_pass(gems, cell, 2)
		cell *= 2.0
	return removed


func _merge_pass(gems: Array, cell: float, min_count: int) -> int:
	var cells := {}
	for g in gems:
		var gem := g as XpGem
		if gem.is_queued_for_deletion():
			continue
		var k := Vector2i((gem.global_position / cell).floor())
		if not cells.has(k):
			cells[k] = []
		cells[k].append(gem)
	var removed := 0
	for k in cells:
		var group: Array = cells[k]
		if group.size() < min_count:
			continue
		var total := 0
		var center := Vector2.ZERO
		for gem in group:
			total += gem.value
			center += gem.global_position
		center /= group.size()
		# On garde le premier éclat, qui prend la somme ; les autres disparaissent.
		var keep: XpGem = group[0]
		keep.global_position = center
		keep.set_value(total)
		for i in range(1, group.size()):
			group[i].queue_free()
		removed += group.size() - 1
	return removed


# --- Vagues --------------------------------------------------------------

func _spawn_rate() -> float:
	# Zombies par seconde : monte doucement, puis plus vite après 5 minutes.
	var minutes := elapsed / 60.0
	var rate := 1.2 + minutes * 1.6 + maxf(minutes - 5.0, 0.0) * 2.0
	if is_instance_valid(_boss) and not _boss.is_mini:
		rate *= 0.4 # on laisse de la place au combat de boss
	return rate


func _hp_mult() -> float:
	return float(zone.hp_mult) * (1.0 + HP_GROWTH_PER_MIN * (elapsed / 60.0))


func _update_spawning(delta: float) -> void:
	_spawn_budget += _spawn_rate() * delta
	while _spawn_budget >= 1.0:
		_spawn_budget -= 1.0
		if zombies_root.get_child_count() >= MAX_ZOMBIES:
			_spawn_budget = 0.0
			break
		var type_id := _pick_type()
		var pos := _random_offscreen_position()
		var pack: int = ZombieTypes.TYPES[type_id].get("pack", 1)
		for i in pack:
			_spawn_zombie(type_id, pos + Vector2(randf_range(-40, 40), randf_range(-40, 40)))
	# Événement toutes les minutes : un cercle de zombies qui se referme.
	if elapsed >= _next_event_minute * 60.0:
		_spawn_ring(16 + _next_event_minute * 6)
		_next_event_minute += 1


func _pick_type() -> String:
	var available: Array[String] = []
	for id in zone.types:
		if elapsed >= float(zone.types[id]):
			available.append(id)
	# Les types les plus récents sont plus rares que la masse de rôdeurs.
	if available.size() > 1 and randf() < 0.35:
		return available[randi_range(1, available.size() - 1)]
	return available[0]


func _view_half_size() -> Vector2:
	var cam := get_viewport().get_camera_2d()
	var zoom := cam.zoom if cam else Vector2.ONE
	return get_viewport_rect().size * 0.5 / zoom


func _random_offscreen_position() -> Vector2:
	var r := _view_half_size().length() + SPAWN_MARGIN
	return map.clamp_point(player.global_position + Vector2.RIGHT.rotated(randf() * TAU) * r)


func _spawn_ring(count: int) -> void:
	var r := _view_half_size().length() + SPAWN_MARGIN
	for i in count:
		if zombies_root.get_child_count() >= MAX_ZOMBIES:
			return
		var pos := map.clamp_point(player.global_position + Vector2.RIGHT.rotated(TAU * i / count) * r)
		_spawn_zombie("rodeur", pos)


func _spawn_zombie(type_id: String, pos: Vector2) -> void:
	if zombies_root.get_child_count() >= MAX_ZOMBIES:
		return
	var z: Zombie = ZOMBIE_SCENE.instantiate()
	z.setup(type_id, _hp_mult(), randf() < float(zone.elite_chance))
	z.player = player
	z.projectiles_root = projectiles_root
	z.global_position = pos
	z.died.connect(_on_zombie_died)
	zombies_root.add_child(z)


# --- Boss ------------------------------------------------------------------

func _update_bosses() -> void:
	if not _boss_spawned and elapsed >= BOSS_TIME:
		_boss_spawned = true
		spawn_boss(zone.boss)
	elif elapsed >= _next_mini_boss and elapsed < BOSS_TIME:
		_next_mini_boss += MINI_BOSS_EVERY
		var list: Array = zone.mini_bosses
		spawn_boss(list[_mini_boss_count % list.size()])
		_mini_boss_count += 1


func spawn_boss(id: String) -> void:
	var b: Boss = BOSS_SCENE.instantiate()
	b.setup_boss(id, float(zone.hp_mult))
	b.player = player
	b.projectiles_root = projectiles_root
	b.world_fx = gems_root
	b.global_position = _random_offscreen_position()
	b.died.connect(_on_zombie_died)
	zombies_root.add_child(b)
	if not is_instance_valid(_boss) or _boss.is_mini or not b.is_mini:
		_boss = b
	hud.show_banner(("Mini-boss : " if b.is_mini else "BOSS : ") + b.boss_name)


func _on_zombie_died(z: Zombie) -> void:
	kills += 1
	hud.set_kills(kills)
	map.on_zombie_killed(z.global_position)
	run_account_xp += z.account_xp
	run_scrap += z.scrap
	# Inès : les zombies tués par le feu laissent une flaque de feu.
	if player.hero_id == "ines" and z.last_hit_by in ["flamethrower", "molotov"] and randf() < 0.35:
		call_deferred("_spawn_fire", z.global_position)
	if z.is_boss:
		run_bosses += 1
		var b := z as Boss
		if b.is_mini:
			_pending_chests += 1
			call_deferred("_open_next_menu")
		else:
			call_deferred("_end_run", true)
		return
	var value := z.xp_value
	if not z.is_elite and randf() < 0.04:
		value = 5
	call_deferred("_drop_gem", z.global_position, value)


func _spawn_fire(pos: Vector2) -> void:
	var f := FirePuddle.new()
	f.global_position = pos
	f.target = pos
	f.skip_flight = true
	f.radius = 40.0
	f.tick_damage = 4.0 * player.damage_mult
	f.duration = 2.0
	f.source = "ines"
	projectiles_root.add_child(f)


func _drop_gem(pos: Vector2, value: int) -> void:
	var gem: XpGem = GEM_SCENE.instantiate()
	gem.global_position = pos
	gem.set_value(value)
	gems_root.add_child(gem)


# --- Montée de niveau et coffres ----------------------------------------

func _on_player_leveled_up() -> void:
	_pending_levels += 1
	_open_next_menu()


func _open_next_menu() -> void:
	if level_up_menu.visible or game_over:
		return
	if _pending_chests > 0:
		get_tree().paused = true
		level_up_menu.open("Coffre !", "Choisis une nouvelle attaque",
			func() -> Array[Dictionary]: return Upgrades.roll_chest_choices(player, Save.card_count()))
	elif _pending_levels > 0:
		get_tree().paused = true
		level_up_menu.open("Niveau %d !" % (player.level - _pending_levels + 1), "Améliore une attaque ou un objet",
			func() -> Array[Dictionary]: return Upgrades.roll_level_choices(player, Save.card_count()))
	else:
		return
	if autoplay:
		level_up_menu.call_deferred("pick_first")


func _on_upgrade_chosen(choice: Dictionary) -> void:
	player.apply_upgrade(choice)
	if _pending_chests > 0:
		_pending_chests -= 1
	else:
		_pending_levels -= 1
	if _pending_chests > 0 or _pending_levels > 0:
		_open_next_menu()
	else:
		get_tree().paused = false


# --- Pause et fin de partie ---------------------------------------------

func open_map() -> void:
	if game_over or level_up_menu.visible or overlay.visible or map_view.visible:
		return
	get_tree().paused = true
	map_view.open(map, player)


func open_pause() -> void:
	if game_over or level_up_menu.visible or overlay.visible or map_view.visible:
		return
	get_tree().paused = true
	overlay.show_menu("Pause", "", [["Reprendre", _resume], ["Recommencer", restart], ["Abandonner", _abandon]])


func _resume() -> void:
	overlay.close()
	map_view.close()
	get_tree().paused = level_up_menu.visible


func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func go_to_camp() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(CAMP_SCENE)


func _abandon() -> void:
	overlay.close()
	_end_run(false)


func _on_player_died() -> void:
	_end_run(false)


func _end_run(victory: bool) -> void:
	if game_over:
		return
	game_over = true
	level_up_menu.hide()
	map_view.close()
	get_tree().paused = true
	var unlocked := Save.add_run_rewards(run_account_xp, run_scrap, kills, run_bosses, int(elapsed))
	for id in Artifacts.unlocked():
		if not id in _artifacts_before:
			unlocked.append("Nouvel artéfact : " + Artifacts.ARTIFACTS[id].name)
	var title := "Zone terminée !" if victory else "Tu es tombé"
	var t := int(elapsed)
	var body := "Temps : %02d:%02d\nZombies tués : %d\nNiveau : %d\n\n+%d XP de compte\n+%d ferraille" % [
		t / 60, t % 60, kills, player.level, run_account_xp, run_scrap]
	if not unlocked.is_empty():
		body += "\n\n" + "\n".join(unlocked)
	overlay.show_menu(title, body, [["Rejouer", restart], ["Camp", go_to_camp]])


func _notification(what: int) -> void:
	# Pause automatique quand l'appli passe en arrière-plan.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_inside_tree() and not autoplay:
			open_pause()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		open_pause()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M:
		open_map()
		return
	# Raccourcis de développement (uniquement dans l'éditeur / les versions de debug).
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_F1:
				player.add_xp(player.xp_needed)
			KEY_F2:
				spawn_boss(zone.mini_bosses[randi() % zone.mini_bosses.size()])
			KEY_F3:
				spawn_boss(zone.boss)
			KEY_F4:
				elapsed += 60.0
			KEY_F5:
				# Réussit l'objectif secret le plus proche.
				var best: SecretObjective = null
				for o in map.objectives():
					if not o.done and (best == null or player.global_position.distance_to(o.global_position) < player.global_position.distance_to(best.global_position)):
						best = o
				if best:
					best.complete()

extends SceneTree
## Capture d'écran après N secondes de partie en pilote automatique.
## Usage : godot --resolution 720x1280 --fixed-fps 60 --script res://tests/screenshot.gd -- <secondes> <sortie.png> [héros] [zone] [levelup] [ultimes] [boss] [camp] [artefacts] [carte] [secret]
##   artefacts : avec camp, affiche l'écran des artéfacts
##   carte  : ouvre l'écran Carte au moment de la capture
##   secret : place le joueur dans la zone du 2e objectif secret de la carte
##   demo   : sauvegarde de démonstration (ferraille, améliorations, Menace) remise en place à la fin
##   synergie : attaques au niveau 4 et carte de synergie à l'écran
##   horde  : grosse horde variée (blindés, hurleurs, élites), bonus au sol, ruée, armes fortes

var _main: Node
var _frames := 0
var _target := 600
var _out := "user://capture.png"
var _args: PackedStringArray
var _done := false


var _backup := {}


func _initialize() -> void:
	_args = OS.get_cmdline_user_args()
	if "demo" in _args:
		_backup = Save.data.duplicate(true)
		Save.data = Save._defaults()
		Save.data.scrap = 2350
		Save.data.account_level = 9
		Save.data.account_xp = 310
		Save.data.upgrades = {"max_hp": 4, "damage": 3, "speed": 2, "magnet": 2, "armor": 2, "regen": 1, "cooldown": 3, "crit": 1, "growth": 2, "greed": 0, "revive": 0}
		Save.data.menace = {"0": 2}
		Save.data.menace_sel = 1
		Save.data.settings.music = false
		Save._settings_cache.clear()
	if _args.size() > 0: _target = int(_args[0]) * 60
	if _args.size() > 1: _out = _args[1]
	if "camp" in _args:
		_main = (load("res://scenes/camp.tscn") as PackedScene).instantiate()
		if "artefacts" in _args:
			_main._view = "artifacts"
		root.add_child(_main)
		return
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.autoplay = true
	if _args.size() > 2: _main.hero_override = _args[2]
	if _args.size() > 3: _main.zone_override = int(_args[3])
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frames += 1
	# camp + « defiler=N » : fait défiler l'écran du camp de N pixels (sections du bas).
	if "camp" in _args and _frames == 5:
		for a in _args:
			if a.begins_with("defiler="):
				for c in _main.get_children():
					if c is ScrollContainer:
						(c as ScrollContainer).scroll_vertical = int(a.trim_prefix("defiler="))
	if not "camp" in _args:
		if _frames == 2 and "synergie" in _args:
			_main.player.add_weapon("flamethrower")
			_main.player.weapons.pistol.level = 4
			_main.player.weapons.flamethrower.level = 5
		if _frames == 2 and "horde" in _args:
			var p: Player = _main.player
			p.max_hp = 1e6
			p.hp = 1e6
			for id in ["pistol", "saw", "wrench", "pulse"]:
				if not p.weapons.has(id):
					p.add_weapon(id)
			p.weapons.pistol.level = 7
			p.weapons.saw.level = 6
			p.weapons.wrench.level = 6
			p.weapons.pulse.level = 5
			p.apply_upgrade({"type": "synergy", "id": "atelier", "level": 1})
			p.apply_upgrade({"type": "synergy", "id": "scie_plasma", "level": 1})
			_main.elapsed = 9.0 * 60.0
			_main._next_event_minute = 10
		if "horde" in _args and _frames > 2 and _frames < _target - 30 and _frames % 3 == 0:
			var t: String = ["rodeur", "rodeur", "coureur", "blinde", "hurleur", "gonfle"][_frames % 6]
			_main._spawn_zombie(t, _main.player.global_position + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(250, 520), randf() < 0.06)
		if "horde" in _args and _frames == _target - 90:
			_main._run_event("rush", 6)
			_main.spawn_pickup("bombe", _main.player.global_position + Vector2(-140, 120))
			_main.spawn_pickup("soin", _main.player.global_position + Vector2(150, -170))
			_main._run_event("supply", 6)
		if _frames == 2 and "ultimes" in _args:
			for id in ["pistol", "saw", "laser", "pulse", "wrench", "flamethrower"]:
				if not _main.player.weapons.has(id):
					_main.player.add_weapon(id)
				_main.player.weapons[id].level = Upgrades.ULTIMATE_LEVEL
		if _frames == maxi(_target - 240, 3) and "boss" in _args:
			_main.spawn_boss("boucher")
		if _frames == maxi(_target - 300, 3) and "secret" in _args:
			var objs: Array = _main.map.objectives()
			_main.player.global_position = objs[mini(1, objs.size() - 1)].global_position + Vector2(60, 0)
		if _frames == _target and "carte" in _args:
			_main.open_map()
		if _frames == _target and "synergie" in _args:
			_main.autoplay = false
			_main._pending_levels += 1
			_main._open_next_menu()
			var lm: LevelUpMenu = _main.level_up_menu
			lm._choices = [{"type": "synergy", "id": "incendiaire", "level": 1},
				{"type": "weapon", "id": "flamethrower", "level": 6}, {"type": "passive", "id": "area", "level": 1}] as Array[Dictionary]
			lm._build_cards()
		if _frames == _target and "levelup" in _args:
			_main.autoplay = false
			_main._pending_levels += 1
			_main._open_next_menu()
	if _frames == _target + 10 and not _done:
		_done = true
		_capture()
	return false


func _capture() -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out)
	print("capture : ", _out)
	if not _backup.is_empty():
		Save.data = _backup
		Save._settings_cache.clear()
		Save.save_data()
	quit(0)

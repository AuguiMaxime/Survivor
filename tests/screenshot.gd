extends SceneTree
## Capture d'écran après N secondes de partie en pilote automatique.
## Usage : godot --resolution 720x1280 --fixed-fps 60 --script res://tests/screenshot.gd -- <secondes> <sortie.png> [héros] [zone] [levelup] [ultimes] [boss] [camp] [artefacts] [carte] [secret]
##   artefacts : avec camp, affiche l'écran des artéfacts
##   carte  : ouvre l'écran Carte au moment de la capture
##   secret : place le joueur dans la zone du 2e objectif secret de la carte

var _main: Node
var _frames := 0
var _target := 600
var _out := "user://capture.png"
var _args: PackedStringArray
var _done := false


func _initialize() -> void:
	_args = OS.get_cmdline_user_args()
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
	if not "camp" in _args:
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
	quit(0)

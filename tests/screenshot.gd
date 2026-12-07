extends SceneTree
## Capture d'écran après N secondes de partie en pilote automatique.
## Usage : godot --resolution 720x1280 --fixed-fps 60 --script res://tests/screenshot.gd -- 60 sortie.png [levelup]

var _main: Node
var _frames := 0
var _target := 600
var _out := "user://capture.png"
var _levelup := false
var _done := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: _target = int(args[0]) * 60
	if args.size() > 1: _out = args[1]
	_levelup = args.size() > 2 and args[2] == "levelup"
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.autoplay = true
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == _target and _levelup:
		_main.autoplay = false
		_main._on_player_leveled_up()
	if _frames == _target + 10 and not _done:
		_done = true
		_capture()
	return false


func _capture() -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out)
	print("capture : ", _out)
	quit(0)

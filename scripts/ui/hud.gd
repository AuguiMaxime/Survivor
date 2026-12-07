class_name Hud
extends CanvasLayer
## Interface en partie : barre d'XP, niveau, minuteur, zombies tués, bouton pause.
## Les marges laissent libres les bords de l'écran (encoches).

signal pause_pressed

var _xp_bar: ProgressBar
var _level_label: Label
var _time_label: Label
var _kills_label: Label


func _ready() -> void:
	var root := MarginContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	for side in ["left", "right"]:
		root.add_theme_constant_override("margin_" + side, 36)
	root.add_theme_constant_override("margin_top", 40)

	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 10)
	root.add_child(v)

	var xp_row := HBoxContainer.new()
	xp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(xp_row)
	_xp_bar = ProgressBar.new()
	_xp_bar.show_percentage = false
	_xp_bar.custom_minimum_size = Vector2(0, 22)
	_xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bg.set_corner_radius_all(8)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("4aa3e8")
	fill.set_corner_radius_all(8)
	_xp_bar.add_theme_stylebox_override("background", bg)
	_xp_bar.add_theme_stylebox_override("fill", fill)
	xp_row.add_child(_xp_bar)
	_level_label = _make_label("Niv. 1")
	_level_label.custom_minimum_size = Vector2(110, 0)
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	xp_row.add_child(_level_label)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(row)
	_kills_label = _make_label("Tués : 0")
	_kills_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_kills_label)
	_time_label = _make_label("00:00")
	_time_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_time_label.add_theme_font_size_override("font_size", 40)
	row.add_child(_time_label)
	var right := HBoxContainer.new()
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(right)
	var pause := Button.new()
	pause.text = "II"
	pause.custom_minimum_size = Vector2(80, 80)
	pause.focus_mode = Control.FOCUS_NONE
	UiStyle.style_button(pause, Color(1, 1, 1, 0.4), Color(0, 0, 0, 0.45))
	pause.pressed.connect(func() -> void: pause_pressed.emit())
	right.add_child(pause)


func _make_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	return l


func set_xp(xp: float, xp_needed: float, level: int) -> void:
	_xp_bar.max_value = xp_needed
	_xp_bar.value = xp
	_level_label.text = "Niv. %d" % level


func set_time(seconds: float) -> void:
	var s := int(seconds)
	_time_label.text = "%02d:%02d" % [s / 60, s % 60]


func set_kills(kills: int) -> void:
	_kills_label.text = "Tués : %d" % kills

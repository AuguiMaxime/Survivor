class_name Hud
extends CanvasLayer
## Interface en partie : barre d'XP, niveau, minuteur, zombies tués, boutons carte et pause.
## Les marges laissent libres les bords de l'écran (encoches).

signal pause_pressed
signal map_pressed

var _xp_bar: ProgressBar
var _level_label: Label
var _time_label: Label
var _kills_label: Label
var _boss_box: VBoxContainer
var _boss_name: Label
var _boss_bar: ProgressBar
var _banner: Label
var _artifacts_label: Label
var _banner_t := 0.0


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
	right.add_theme_constant_override("separation", 12)
	var map_btn := Button.new()
	map_btn.text = "Carte"
	map_btn.custom_minimum_size = Vector2(110, 80)
	map_btn.focus_mode = Control.FOCUS_NONE
	map_btn.add_theme_font_size_override("font_size", 26)
	UiStyle.style_button(map_btn, Color(1, 1, 1, 0.4), Color(0, 0, 0, 0.45))
	map_btn.pressed.connect(func() -> void: map_pressed.emit())
	right.add_child(map_btn)
	var pause := Button.new()
	pause.text = "II"
	pause.custom_minimum_size = Vector2(80, 80)
	pause.focus_mode = Control.FOCUS_NONE
	UiStyle.style_button(pause, Color(1, 1, 1, 0.4), Color(0, 0, 0, 0.45))
	pause.pressed.connect(func() -> void: pause_pressed.emit())
	right.add_child(pause)

	# Artéfacts équipés : temps avant le prochain déclenchement
	_artifacts_label = _make_label("")
	_artifacts_label.add_theme_font_size_override("font_size", 22)
	_artifacts_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	_artifacts_label.visible = false
	v.add_child(_artifacts_label)

	# Barre de vie du boss
	_boss_box = VBoxContainer.new()
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.visible = false
	v.add_child(_boss_box)
	_boss_name = _make_label("")
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name.add_theme_color_override("font_color", Color("ff8a7a"))
	_boss_box.add_child(_boss_name)
	_boss_bar = ProgressBar.new()
	_boss_bar.show_percentage = false
	_boss_bar.custom_minimum_size = Vector2(0, 18)
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bbg := StyleBoxFlat.new()
	bbg.bg_color = Color(0, 0, 0, 0.55)
	bbg.set_corner_radius_all(6)
	var bfill := StyleBoxFlat.new()
	bfill.bg_color = Color("d94a3d")
	bfill.set_corner_radius_all(6)
	_boss_bar.add_theme_stylebox_override("background", bbg)
	_boss_bar.add_theme_stylebox_override("fill", bfill)
	_boss_box.add_child(_boss_bar)

	# Annonce au centre de l'écran (arrivée d'un boss...)
	_banner = _make_label("")
	_banner.add_theme_font_size_override("font_size", 44)
	_banner.add_theme_color_override("font_color", Color("ff8a7a"))
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.visible = false
	add_child(_banner)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_banner.offset_top = 300
	_banner.offset_bottom = 420
	_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner.offset_left = 30
	_banner.offset_right = -30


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


func set_boss(boss: Boss) -> void:
	if boss == null or not is_instance_valid(boss):
		_boss_box.visible = false
		return
	_boss_box.visible = true
	_boss_name.text = boss.boss_name
	_boss_bar.max_value = boss.max_hp
	_boss_bar.value = maxf(boss.hp, 0.0)


func set_artifacts(fx: ArtifactEffects) -> void:
	if fx == null or fx.equipped.is_empty():
		return
	var parts: Array[String] = []
	for id in fx.equipped:
		var a: Dictionary = Artifacts.ARTIFACTS[id]
		var txt := str(a.name).get_slice(" ", 0)
		if id == "adrenaline" and fx.adrenaline_left > 0.0:
			txt += " ACTIF"
		elif id == "bouclier" and fx.shield_ready:
			txt += " prêt"
		elif float(a.get("period", 0.0)) > 0.0:
			txt += " %ds" % ceili(fx.time_left(id))
		parts.append(txt)
	_artifacts_label.text = "   ".join(parts)
	_artifacts_label.visible = true


func show_banner(text: String, duration := 2.5) -> void:
	_banner.text = text
	_banner.add_theme_font_size_override("font_size", 44 if text.length() < 32 else 34)
	_banner.visible = true
	_banner_t = duration


func _process(delta: float) -> void:
	if _banner_t > 0.0:
		_banner_t -= delta
		if _banner_t <= 0.0:
			_banner.visible = false

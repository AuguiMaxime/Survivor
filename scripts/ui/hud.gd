class_name Hud
extends CanvasLayer
## Interface en partie (style noir et vert) : niveau, barres de PV et d'XP, boutons carte et pause,
## zombies tués, chrono, artéfacts, barre du boss et annonces.
## Les marges laissent libres les bords de l'écran (encoches).

signal pause_pressed
signal map_pressed

var _xp_bar: ProgressBar
var _xp_label: Label
var _hp_bar: ProgressBar
var _hp_label: Label
var _level_label: Label
var _time_label: Label
var _kills_label: Label
var _boss_box: PanelContainer
var _boss_name: Label
var _boss_bar: ProgressBar
var _banner: PanelContainer
var _banner_label: Label
var _artifacts_label: Label
var _artifacts_box: PanelContainer
var _banner_t := 0.0
var _hp_ratio := 1.0


func _ready() -> void:
	var root := MarginContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	for side in ["left", "right"]:
		root.add_theme_constant_override("margin_" + side, 20)
	root.add_theme_constant_override("margin_top", 34)

	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 10)
	root.add_child(v)

	# Bandeau du haut : niveau, barres PV / XP, boutons carte et pause
	var top := PanelContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top_sb := UiStyle.panel(Color(0.01, 0.03, 0.02, 0.78), Color(UiStyle.NEON, 0.35), 2)
	top_sb.set_content_margin_all(12)
	top.add_theme_stylebox_override("panel", top_sb)
	v.add_child(top)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	top.add_child(row)

	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.custom_minimum_size = Vector2(92, 92)
	var badge_sb := UiStyle.panel(UiStyle.GREEN_DARK, UiStyle.NEON, 3)
	badge_sb.set_content_margin_all(4)
	badge.add_theme_stylebox_override("panel", badge_sb)
	row.add_child(badge)
	var badge_v := VBoxContainer.new()
	badge_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_v.alignment = BoxContainer.ALIGNMENT_CENTER
	badge_v.add_theme_constant_override("separation", -8)
	badge.add_child(badge_v)
	var niv := UiStyle.label("NIV", 18, UiStyle.MUTED, true)
	niv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_v.add_child(niv)
	_level_label = UiStyle.label("1", 42, UiStyle.NEON, true)
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_v.add_child(_level_label)

	var bars := VBoxContainer.new()
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars.alignment = BoxContainer.ALIGNMENT_CENTER
	bars.add_theme_constant_override("separation", 10)
	row.add_child(bars)
	var hp := _bar_row("coeur", UiStyle.HP, 26)
	_hp_bar = hp[0]
	_hp_label = hp[1]
	bars.add_child(hp[2])
	var xp := _bar_row("eclat", UiStyle.XP, 20)
	_xp_bar = xp[0]
	_xp_label = xp[1]
	bars.add_child(xp[2])

	row.add_child(_icon_button("carte", func() -> void: map_pressed.emit()))
	row.add_child(_icon_button("pause", func() -> void: pause_pressed.emit()))

	# Ligne des compteurs : zombies tués, chrono
	var stats := HBoxContainer.new()
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.add_theme_constant_override("separation", 10)
	v.add_child(stats)
	var kills := _chip("crane", UiStyle.TEXT)
	_kills_label = kills[1]
	stats.add_child(kills[0])
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_child(spacer)
	var time := _chip("chrono", UiStyle.NEON)
	_time_label = time[1]
	_time_label.add_theme_font_size_override("font_size", 34)
	stats.add_child(time[0])

	# Artéfacts équipés : temps avant le prochain déclenchement
	_artifacts_box = PanelContainer.new()
	_artifacts_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art_sb := UiStyle.panel(Color(0.02, 0.02, 0.04, 0.6), Color(UiStyle.ARTIFACT, 0.5), 2)
	art_sb.content_margin_top = 4
	art_sb.content_margin_bottom = 4
	art_sb.content_margin_left = 14
	art_sb.content_margin_right = 14
	_artifacts_box.add_theme_stylebox_override("panel", art_sb)
	_artifacts_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_artifacts_box.visible = false
	v.add_child(_artifacts_box)
	_artifacts_label = UiStyle.label("", 20, Color("dcc3ff"), true)
	_artifacts_box.add_child(_artifacts_label)

	# Barre de vie du boss
	_boss_box = PanelContainer.new()
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var boss_sb := UiStyle.panel(Color(0.08, 0.0, 0.01, 0.75), Color(UiStyle.DANGER, 0.7), 2)
	boss_sb.set_content_margin_all(10)
	_boss_box.add_theme_stylebox_override("panel", boss_sb)
	_boss_box.visible = false
	v.add_child(_boss_box)
	var boss_v := VBoxContainer.new()
	boss_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_v.add_theme_constant_override("separation", 6)
	_boss_box.add_child(boss_v)
	var boss_head := HBoxContainer.new()
	boss_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_head.alignment = BoxContainer.ALIGNMENT_CENTER
	boss_head.add_theme_constant_override("separation", 10)
	boss_v.add_child(boss_head)
	boss_head.add_child(HudIcon.make("crane", UiStyle.DANGER, 26))
	_boss_name = UiStyle.label("", 26, Color("ffb3ba"), true, 6)
	boss_head.add_child(_boss_name)
	_boss_bar = ProgressBar.new()
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.style_bar(_boss_bar, UiStyle.DANGER, 20)
	boss_v.add_child(_boss_bar)

	# Annonce au centre de l'écran (arrivée d'un boss, secret...)
	_banner = PanelContainer.new()
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ban_sb := StyleBoxFlat.new()
	ban_sb.bg_color = Color(0, 0, 0, 0.72)
	ban_sb.border_color = UiStyle.NEON
	ban_sb.border_width_top = 3
	ban_sb.border_width_bottom = 3
	ban_sb.content_margin_top = 18
	ban_sb.content_margin_bottom = 18
	ban_sb.content_margin_left = 30
	ban_sb.content_margin_right = 30
	_banner.add_theme_stylebox_override("panel", ban_sb)
	_banner.visible = false
	add_child(_banner)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_banner.offset_top = 330
	_banner_label = UiStyle.label("", 40, UiStyle.NEON, true, 8)
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner.add_child(_banner_label)
	_strip_aa(self)


## Le HUD est redessiné à chaque image : on retire le lissage des cadres (moins de triangles).
func _strip_aa(n: Node) -> void:
	for c in n.get_children():
		if c is PanelContainer:
			var sb := (c as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
			if sb:
				sb.anti_aliasing = false
				sb.shadow_size = 0
		_strip_aa(c)


## Ligne « icône + barre + valeur ». Retourne [barre, libellé, ligne].
func _bar_row(icon: String, color: Color, height: int) -> Array:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 8)
	h.add_child(HudIcon.make(icon, color, 26))
	var bar := ProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiStyle.style_bar(bar, color, height)
	h.add_child(bar)
	var l := UiStyle.label("", 20, UiStyle.TEXT, true, 5)
	l.custom_minimum_size = Vector2(84, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(l)
	return [bar, l, h]


## Pastille « icône + texte » sur fond sombre. Retourne [pastille, libellé].
func _chip(icon: String, color: Color) -> Array:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UiStyle.panel(Color(0, 0, 0, 0.55), Color(color, 0.35), 2)
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	sb.content_margin_left = 12
	sb.content_margin_right = 16
	p.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 8)
	p.add_child(h)
	h.add_child(HudIcon.make(icon, color, 28))
	var l := UiStyle.label("0", 28, color, true, 6)
	h.add_child(l)
	return [p, l]


func _icon_button(icon: String, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(84, 84)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	UiStyle.style_button(b, UiStyle.GREEN, Color(0.02, 0.07, 0.04, 0.85))
	b.pressed.connect(cb)
	_no_glow(b)
	var i := HudIcon.make(icon, UiStyle.NEON, 40)
	b.add_child(i)
	i.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_TOP]:
		i.set_offset(side, 22)
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		i.set_offset(side, -22)
	return b


## Boutons du HUD sans halo ni lissage (dessinés à chaque image pendant la partie).
static func _no_glow(b: Button) -> void:
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb := b.get_theme_stylebox(st) as StyleBoxFlat
		if sb:
			sb.shadow_size = 0
			sb.anti_aliasing = false


func set_hp(hp: float, max_hp: float) -> void:
	_hp_bar.max_value = max_hp
	_hp_bar.value = hp
	_hp_label.text = "%d" % ceili(hp)
	# La barre vire au rouge vif quand il reste moins d'un tiers des PV.
	var ratio := hp / maxf(max_hp, 1.0)
	if (ratio < 0.33) != (_hp_ratio < 0.33):
		UiStyle.style_bar(_hp_bar, Color("ff1f3d") if ratio < 0.33 else UiStyle.HP, 26)
	_hp_ratio = ratio


func set_xp(xp: float, xp_needed: float, level: int) -> void:
	_xp_bar.max_value = xp_needed
	_xp_bar.value = xp
	_xp_label.text = "%d%%" % int(100.0 * xp / maxf(xp_needed, 1.0))
	_level_label.text = str(level)


func set_time(seconds: float) -> void:
	var s := int(seconds)
	_time_label.text = "%02d:%02d" % [s / 60, s % 60]


func set_kills(kills: int) -> void:
	_kills_label.text = str(kills)


func set_boss(boss: Boss) -> void:
	if boss == null or not is_instance_valid(boss):
		_boss_box.visible = false
		return
	_boss_box.visible = true
	_boss_name.text = boss.boss_name.to_upper()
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
	_artifacts_label.text = "   ·   ".join(parts)
	_artifacts_box.visible = true


func show_banner(text: String, duration := 2.5) -> void:
	_banner_label.text = text
	_banner_label.add_theme_font_size_override("font_size", 40 if text.length() < 32 else 30)
	# Rouge pour les boss, vert sinon.
	var danger := text.begins_with("BOSS") or text.begins_with("Mini-boss")
	_banner_label.add_theme_color_override("font_color", UiStyle.DANGER if danger else UiStyle.NEON)
	(_banner.get_theme_stylebox("panel") as StyleBoxFlat).border_color = UiStyle.DANGER if danger else UiStyle.NEON
	_banner.visible = true
	_banner_t = duration


func _process(delta: float) -> void:
	if _banner_t > 0.0:
		_banner_t -= delta
		if _banner_t <= 0.0:
			_banner.visible = false

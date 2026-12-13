extends Control
## Le camp, entre deux parties : niveau de compte, ferraille, améliorations permanentes,
## choix du héros et de la zone (avec les indices des objectifs secrets), puis « Partir ».
## Les héros débloqués par un secret restent verrouillés tant que le secret n'est pas trouvé.
## Le bouton « Artéfacts » ouvre l'écran où l'on équipe jusqu'à 3 artéfacts débloqués par des missions.

const RUN_SCENE := "res://scenes/main.tscn"

var _content: VBoxContainer
var _hero_info: Label
var _locked_info := ""
var _view := "camp" # ou "artifacts"
var _artifact_info := ""


func _ready() -> void:
	get_tree().root.size_changed.connect(_adapt_to_orientation)
	_adapt_to_orientation()
	_build()
	Sfx.music(true)


func _adapt_to_orientation() -> void:
	var win := get_tree().root
	win.content_scale_size = Vector2i(1280, 720) if win.size.x > win.size.y else Vector2i(720, 1280)


func _build() -> void:
	for c in get_children():
		c.queue_free()
	var bg := GridBackground.new()
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var margin := MarginContainer.new()
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	margin.add_theme_constant_override("margin_top", 48)
	margin.add_theme_constant_override("margin_bottom", 48)
	center.add_child(margin)
	_content = VBoxContainer.new()
	_content.custom_minimum_size = Vector2(670, 0)
	_content.add_theme_constant_override("separation", 18)
	margin.add_child(_content)
	if _view == "artifacts":
		_build_artifacts()
		return

	# Logo
	var logo := VBoxContainer.new()
	logo.add_theme_constant_override("separation", -10)
	_content.add_child(logo)
	var top := UiStyle.label("DERNIER", 40, UiStyle.TEXT, true)
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_child(top)
	var title := UiStyle.label("REMPART", 84, UiStyle.NEON, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color(UiStyle.NEON, 0.22))
	title.add_theme_constant_override("outline_size", 18)
	logo.add_child(title)
	var sub := UiStyle.label("·  LE CAMP  ·", 22, UiStyle.MUTED, true)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(sub)

	# Carte du compte : niveau, XP, ferraille
	var lvl := Save.level()
	var acc := _card(UiStyle.NEON)
	var acc_v := acc.get_child(0) as VBoxContainer
	var acc_row := HBoxContainer.new()
	acc_row.add_theme_constant_override("separation", 16)
	acc_v.add_child(acc_row)
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(100, 100)
	var bsb := UiStyle.panel(UiStyle.GREEN_DARK, UiStyle.NEON, 3, 0.35)
	bsb.set_content_margin_all(4)
	badge.add_theme_stylebox_override("panel", bsb)
	acc_row.add_child(badge)
	var bv := VBoxContainer.new()
	bv.alignment = BoxContainer.ALIGNMENT_CENTER
	bv.add_theme_constant_override("separation", -8)
	badge.add_child(bv)
	var bn := UiStyle.label("COMPTE", 16, UiStyle.MUTED, true)
	bn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(bn)
	var bl := UiStyle.label(str(lvl), 46, UiStyle.NEON, true)
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(bl)
	var info_v := VBoxContainer.new()
	info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_v.alignment = BoxContainer.ALIGNMENT_CENTER
	info_v.add_theme_constant_override("separation", 8)
	acc_row.add_child(info_v)
	info_v.add_child(UiStyle.label("Niveau de compte %d" % lvl, 28, Color.WHITE, true))
	var bar := ProgressBar.new()
	UiStyle.style_bar(bar, UiStyle.XP, 20)
	bar.max_value = Save.xp_needed(lvl)
	bar.value = int(Save.data.account_xp)
	info_v.add_child(bar)
	info_v.add_child(UiStyle.label("%d / %d XP" % [int(Save.data.account_xp), Save.xp_needed(lvl)], 20, UiStyle.MUTED))
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 10)
	acc_v.add_child(stats)
	stats.add_child(_stat("ferraille", UiStyle.GOLD, "%d" % int(Save.data.scrap), "ferraille"))
	stats.add_child(_stat("etoile", Color("4cc9ff"), "%d" % Save.passive_slots(), "objets passifs"))
	stats.add_child(_stat("eclat", UiStyle.NEON, "%d" % Save.rerolls(), "relances"))

	# Artéfacts
	var eq := Artifacts.equipped()
	var art := Button.new()
	var names: Array[String] = []
	for id in eq:
		names.append(Artifacts.ARTIFACTS[id].name)
	art.text = "ARTÉFACTS  %d / %d\n%s" % [eq.size(), Artifacts.MAX_EQUIPPED, ", ".join(names) if not names.is_empty() else "Aucun équipé · touche pour équiper"]
	art.custom_minimum_size = Vector2(0, 100)
	art.add_theme_font_size_override("font_size", 24)
	art.add_theme_color_override("font_color", Color("e3ccff"))
	art.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	art.focus_mode = Control.FOCUS_NONE
	UiStyle.style_button(art, UiStyle.ARTIFACT, Color("140b1f"))
	art.pressed.connect(_show_view.bind("artifacts"))
	_content.add_child(art)

	# Héros
	_content.add_child(UiStyle.section("Héros"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_content.add_child(grid)
	if Secrets.is_hero_locked(str(Save.data.hero)):
		Save.data.hero = "leo"
	for id in Heroes.ORDER:
		var h: Dictionary = Heroes.HEROES[id]
		var locked := Secrets.is_hero_locked(id)
		var selected: bool = Save.data.hero == id
		var b := Button.new()
		b.text = "%s\n%s" % [str(h.name).to_upper(), "Verrouillé" if locked else Upgrades.WEAPONS[h.weapon].name]
		b.custom_minimum_size = Vector2(205, 104)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 24)
		b.focus_mode = Control.FOCUS_NONE
		if locked:
			UiStyle.style_button(b, UiStyle.DIM, Color(0.03, 0.04, 0.035))
			b.add_theme_color_override("font_color", UiStyle.DIM)
			var lock := HudIcon.make("cadenas", UiStyle.DIM, 22)
			b.add_child(lock)
			lock.position = Vector2(10, 10)
		elif selected:
			UiStyle.style_button(b, UiStyle.NEON, Color(h.color).darkened(0.6).lerp(UiStyle.GREEN_DARK, 0.4))
			(b.get_theme_stylebox("normal") as StyleBoxFlat).set_border_width_all(4)
			(b.get_theme_stylebox("normal") as StyleBoxFlat).shadow_color = Color(UiStyle.NEON, 0.4)
			(b.get_theme_stylebox("normal") as StyleBoxFlat).shadow_size = 12
		else:
			UiStyle.style_button(b, Color(h.color).lightened(0.2), Color(h.color).darkened(0.72))
		b.pressed.connect(_select_hero.bind(id))
		grid.add_child(b)
	var hero: Dictionary = Heroes.HEROES.get(Save.data.hero, Heroes.HEROES.leo)
	var info_card := _card(UiStyle.LINE)
	var iv := info_card.get_child(0) as VBoxContainer
	if _locked_info != "":
		var li := UiStyle.label(_locked_info, 24, UiStyle.GOLD)
		li.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		iv.add_child(li)
	else:
		iv.add_child(UiStyle.label("%s · %s" % [str(hero.name).to_upper(), hero.title], 26, UiStyle.NEON, true))
		var ab := UiStyle.label("Capacité : %s" % hero.ability, 22, UiStyle.TEXT)
		ab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		iv.add_child(ab)
		var de := UiStyle.label("Défaut : %s" % hero.defect, 22, UiStyle.MUTED)
		de.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		iv.add_child(de)
	_hero_info = iv.get_child(0) as Label

	# Zone
	_content.add_child(UiStyle.section("Zone"))
	var zones := HBoxContainer.new()
	zones.add_theme_constant_override("separation", 12)
	_content.add_child(zones)
	var danger := [UiStyle.NEON, UiStyle.GOLD, UiStyle.DANGER]
	for i in ZombieTypes.ZONES.size():
		var z: Dictionary = ZombieTypes.ZONES[i]
		var b := Button.new()
		b.text = "ZONE %d\n%s\nPV ×%s" % [i + 1, z.name, str(z.hp_mult)]
		b.custom_minimum_size = Vector2(205, 120)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 22)
		b.focus_mode = Control.FOCUS_NONE
		var zc: Color = danger[mini(i, danger.size() - 1)]
		var sel := int(Save.data.zone) == i
		UiStyle.style_button(b, zc if sel else Color(zc, 0.4), Color(zc, 0.16) if sel else Color(0.03, 0.05, 0.04))
		if sel:
			(b.get_theme_stylebox("normal") as StyleBoxFlat).set_border_width_all(4)
		b.pressed.connect(_select_zone.bind(i))
		zones.add_child(b)

	# Menace : difficulté choisie, débloquée en battant le boss de la zone.
	var zone_i := int(Save.data.zone)
	_build_menace(zone_i)

	# Objectifs secrets de la zone choisie : indices, ou titre et récompense une fois réussis.
	var secrets := Secrets.zone_objectives(zone_i)
	if not secrets.is_empty():
		var sc := _card(Color(UiStyle.GOLD, 0.5))
		var sv := sc.get_child(0) as VBoxContainer
		var sh := HBoxContainer.new()
		sh.add_theme_constant_override("separation", 10)
		sv.add_child(sh)
		sh.add_child(HudIcon.make("etoile", UiStyle.GOLD, 28))
		sh.add_child(UiStyle.label("SECRETS DE LA ZONE  %d / %d" % [Secrets.done_count(zone_i), secrets.size()], 24, UiStyle.GOLD, true))
		for d in secrets:
			var t: String
			if Secrets.is_done(d.key):
				t = "Réussi · %s : %s" % [d.title, Secrets.reward_text(d.reward, d.reward_id, d.reward_amount)]
			else:
				t = "? " + str(d.hint)
			var l := UiStyle.label(t, 21, UiStyle.NEON if Secrets.is_done(d.key) else UiStyle.TEXT)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			sv.add_child(l)

	# Améliorations permanentes
	# Deux colonnes de cartes compactes : nom, effet, rangs, bouton d'achat.
	_content.add_child(UiStyle.section("Améliorations", UiStyle.GOLD))
	var ugrid := GridContainer.new()
	ugrid.columns = 2
	ugrid.add_theme_constant_override("h_separation", 12)
	ugrid.add_theme_constant_override("v_separation", 12)
	_content.add_child(ugrid)
	for id in Save.UPGRADES:
		var u: Dictionary = Save.UPGRADES[id]
		var maxed := Save.rank(id) >= Save.max_rank(id)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var csb := UiStyle.panel(Color(0.02, 0.045, 0.03, 0.92), Color(UiStyle.GOLD, 0.45) if maxed else UiStyle.LINE, 2)
		csb.set_content_margin_all(12)
		card.add_theme_stylebox_override("panel", csb)
		ugrid.add_child(card)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		card.add_child(col)
		col.add_child(UiStyle.label(str(u.name).to_upper(), 22, Color.WHITE, true))
		var lab := UiStyle.label(str(u.label), 17, UiStyle.MUTED)
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.custom_minimum_size = Vector2(300, 0)
		col.add_child(lab)
		var pips := HBoxContainer.new()
		pips.add_theme_constant_override("separation", 3)
		col.add_child(pips)
		for i in Save.max_rank(id):
			var pip := ColorRect.new()
			pip.custom_minimum_size = Vector2(minf(26.0, 280.0 / Save.max_rank(id) - 3.0), 7)
			pip.color = UiStyle.GOLD if i < Save.rank(id) else Color(1, 1, 1, 0.12)
			pips.add_child(pip)
		var buy := Button.new()
		buy.custom_minimum_size = Vector2(0, 58)
		buy.add_theme_font_size_override("font_size", 21)
		buy.focus_mode = Control.FOCUS_NONE
		buy.text = "MAX" if maxed else "%d ferraille" % Save.cost(id)
		buy.disabled = not Save.can_buy(id)
		UiStyle.style_button(buy, UiStyle.GOLD, Color(0.1, 0.08, 0.02))
		buy.add_theme_color_override("font_color", UiStyle.GOLD)
		buy.pressed.connect(_buy.bind(id))
		col.add_child(buy)

	# Réglages rapides
	var settings := HBoxContainer.new()
	settings.add_theme_constant_override("separation", 10)
	_content.add_child(settings)
	for key in [["sfx", "Sons"], ["music", "Musique"], ["vibration", "Vibrations"]]:
		var on := Save.setting(key[0])
		var sb := Button.new()
		sb.text = "%s : %s" % [key[1], "oui" if on else "non"]
		sb.custom_minimum_size = Vector2(0, 60)
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.add_theme_font_size_override("font_size", 20)
		sb.focus_mode = Control.FOCUS_NONE
		UiStyle.style_button(sb, UiStyle.NEON if on else UiStyle.DIM, Color(0.02, 0.05, 0.035))
		sb.pressed.connect(_toggle_setting.bind(key[0]))
		settings.add_child(sb)

	var play := Button.new()
	play.text = "PARTIR"
	play.custom_minimum_size = Vector2(0, 120)
	play.add_theme_font_size_override("font_size", 52)
	play.focus_mode = Control.FOCUS_NONE
	UiStyle.style_primary(play)
	play.pressed.connect(_play)
	_content.add_child(play)


## Panneau sombre à coins coupés, avec un VBoxContainer dedans (premier enfant).
func _card(border: Color, pad := 18) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UiStyle.panel(Color(0.02, 0.045, 0.03, 0.92), border, 2)
	sb.set_content_margin_all(pad)
	p.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	_content.add_child(p)
	return p


## Petite case « icône + valeur + légende ».
func _stat(icon: String, color: Color, value: String, caption: String) -> Control:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := UiStyle.panel(Color(0, 0, 0, 0.45), Color(color, 0.35), 2)
	sb.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	p.add_child(h)
	h.add_child(HudIcon.make(icon, color, 30))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	h.add_child(v)
	v.add_child(UiStyle.label(value, 28, color, true))
	v.add_child(UiStyle.label(caption, 16, UiStyle.MUTED))
	return p


## Écran des artéfacts : 3 emplacements, puis la liste avec l'effet et la mission de chacun.
func _build_artifacts() -> void:
	var title := UiStyle.label("ARTÉFACTS", 64, UiStyle.ARTIFACT, true)
	title.add_theme_color_override("font_outline_color", Color(UiStyle.ARTIFACT, 0.22))
	title.add_theme_constant_override("outline_size", 16)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(title)
	var eq := Artifacts.equipped()
	var sub := _label("Équipés : %d / %d   ·   Débloqués : %d / %d" % [eq.size(), Artifacts.MAX_EQUIPPED,
		Artifacts.unlocked().size(), Artifacts.ORDER.size()], 24, UiStyle.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(sub)
	var help := UiStyle.label("Les artéfacts se débloquent en réussissant des missions, jamais en boutique. Touche un artéfact pour l'équiper ou le retirer.", 20, UiStyle.DIM.lightened(0.2))
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(help)
	if _artifact_info != "":
		var info := UiStyle.label(_artifact_info, 24, UiStyle.DANGER)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_content.add_child(info)

	for id in Artifacts.ORDER:
		var a: Dictionary = Artifacts.ARTIFACTS[id]
		var locked := Artifacts.is_locked(id)
		var equipped: bool = id in eq
		var b := Button.new()
		var state := "Verrouillé" if locked else ("Équipé" if equipped else "Disponible")
		var lines := ["%s   ·   %s" % [str(a.name).to_upper(), state.to_upper()], str(a.effect)]
		if locked:
			var p := Artifacts.progress(id)
			var mission := "Mission : " + str(a.mission.text)
			if not a.mission.has("secret"):
				mission += "  (%s / %s)" % [_num(p[0]), _num(p[1])]
			lines.append(mission)
		b.text = "\n".join(lines)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(0, 120)
		b.add_theme_font_size_override("font_size", 24)
		b.focus_mode = Control.FOCUS_NONE
		var c: Color = a.color
		if locked:
			UiStyle.style_button(b, UiStyle.DIM, Color(0.03, 0.04, 0.035))
			b.add_theme_color_override("font_color", UiStyle.MUTED.darkened(0.2))
		else:
			UiStyle.style_button(b, c if equipped else Color(c, 0.45), c.darkened(0.75) if equipped else Color(0.03, 0.05, 0.04))
			if equipped:
				var sb := b.get_theme_stylebox("normal") as StyleBoxFlat
				sb.set_border_width_all(4)
				sb.shadow_color = Color(c, 0.4)
				sb.shadow_size = 12
		b.pressed.connect(_toggle_artifact.bind(id))
		_content.add_child(b)

	if OS.is_debug_build():
		var dbg := Button.new()
		var all: bool = Save.data.get("artifacts_unlocked_all", false)
		dbg.text = "Test : %s tous les artéfacts" % ("reverrouiller" if all else "débloquer")
		dbg.custom_minimum_size = Vector2(0, 72)
		dbg.add_theme_font_size_override("font_size", 22)
		dbg.focus_mode = Control.FOCUS_NONE
		UiStyle.style_button(dbg, UiStyle.DIM, Color(0.03, 0.04, 0.035))
		dbg.pressed.connect(_debug_unlock_all)
		_content.add_child(dbg)

	var back := Button.new()
	back.text = "RETOUR AU CAMP"
	back.custom_minimum_size = Vector2(0, 100)
	back.add_theme_font_size_override("font_size", 36)
	back.focus_mode = Control.FOCUS_NONE
	UiStyle.style_primary(back)
	back.pressed.connect(_show_view.bind("camp"))
	_content.add_child(back)


## 2000000 -> « 2 000 000 »
func _num(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "\u00A0" + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


func _show_view(v: String) -> void:
	_view = v
	_artifact_info = ""
	_build()


func _toggle_artifact(id: String) -> void:
	_artifact_info = ""
	if Artifacts.is_locked(id):
		_artifact_info = "%s est verrouillé : %s." % [Artifacts.ARTIFACTS[id].name, Artifacts.ARTIFACTS[id].mission.text]
	elif not Artifacts.toggle(id):
		_artifact_info = "Déjà %d artéfacts équipés : retires-en un d'abord." % Artifacts.MAX_EQUIPPED
	_build()


func _debug_unlock_all() -> void:
	Save.data.artifacts_unlocked_all = not Save.data.get("artifacts_unlocked_all", false)
	Save.save_data()
	_build()


func _label(text: String, size := 30, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _section(text: String) -> Label:
	var l := _label(text, 34, UiStyle.ACCENT)
	l.add_theme_constant_override("line_spacing", 8)
	return l


func _select_hero(id: String) -> void:
	var lock := Secrets.locking_objective(SecretObjective.Reward.HERO, id)
	if not lock.is_empty():
		var z: Dictionary = ZombieTypes.ZONES[int(lock.zone)]
		_locked_info = "%s est verrouillé.\nTrouve un secret de la zone %d (%s) :\n« %s »" % [
			Heroes.HEROES[id].name, int(lock.zone) + 1, z.name, lock.hint]
		_build()
		return
	_locked_info = ""
	Save.data.hero = id
	Save.save_data()
	_build()


func _select_zone(i: int) -> void:
	Save.data.zone = i
	Save.save_data()
	_build()


func _buy(id: String) -> void:
	if Save.buy(id):
		Sfx.play("pickup")
		_build()


func _toggle_setting(key: String) -> void:
	Save.set_setting(key, not Save.setting(key))
	if key == "music":
		Sfx.music(Save.setting("music"))
	Sfx.play("click")
	_build()


## Sélecteur de Menace (si au moins le niveau 1 est débloqué pour cette zone).
func _build_menace(zone_i: int) -> void:
	var unlocked := Save.menace_unlocked(zone_i)
	if unlocked <= 0:
		var hint := UiStyle.label("Bats le boss de cette zone pour débloquer la Menace (plus dur, plus de récompenses).", 19, UiStyle.DIM.lightened(0.25))
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_content.add_child(hint)
		return
	var cur := Save.menace(zone_i)
	var card := _card(Color(UiStyle.DANGER, 0.6), 14)
	var v := card.get_child(0) as VBoxContainer
	v.add_child(UiStyle.label("MENACE %d" % cur, 26, UiStyle.DANGER, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	for m in unlocked + 1:
		var b := Button.new()
		b.text = str(m)
		b.custom_minimum_size = Vector2(70, 60)
		b.add_theme_font_size_override("font_size", 26)
		b.focus_mode = Control.FOCUS_NONE
		var sel := m == cur
		UiStyle.style_button(b, UiStyle.DANGER if sel else Color(UiStyle.DANGER, 0.4), Color(UiStyle.DANGER, 0.2) if sel else Color(0.04, 0.02, 0.02))
		b.pressed.connect(_select_menace.bind(m))
		row.add_child(b)
	var d := UiStyle.label("Zombies +%d %% PV, +%d %% d'apparitions · ferraille et XP de compte +%d %%" % [25 * cur, 15 * cur, 20 * cur] if cur > 0 else "Difficulté normale.", 19, UiStyle.MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)


func _select_menace(m: int) -> void:
	Save.data.menace_sel = m
	Save.save_data()
	Sfx.play("click")
	_build()


func _play() -> void:
	get_tree().change_scene_to_file(RUN_SCENE)

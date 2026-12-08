extends Control
## Le camp, entre deux parties : niveau de compte, ferraille, améliorations permanentes,
## choix du héros et de la zone (avec les indices des objectifs secrets), puis « Partir ».
## Les héros débloqués par un secret restent verrouillés tant que le secret n'est pas trouvé.

const RUN_SCENE := "res://scenes/main.tscn"

var _content: VBoxContainer
var _hero_info: Label
var _locked_info := ""


func _ready() -> void:
	get_tree().root.size_changed.connect(_adapt_to_orientation)
	_adapt_to_orientation()
	_build()


func _adapt_to_orientation() -> void:
	var win := get_tree().root
	win.content_scale_size = Vector2i(1280, 720) if win.size.x > win.size.y else Vector2i(720, 1280)


func _build() -> void:
	for c in get_children():
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = Color("23221e")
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
	_content.custom_minimum_size = Vector2(660, 0)
	_content.add_theme_constant_override("separation", 16)
	margin.add_child(_content)

	var title := _label("Dernier Rempart", 56, UiStyle.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(title)
	var sub := _label("Le camp", 28, Color(1, 1, 1, 0.6))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(sub)

	# Compte
	var lvl := Save.level()
	_content.add_child(_label("Niveau de compte %d" % lvl, 34))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 20)
	bar.max_value = Save.xp_needed(lvl)
	bar.value = int(Save.data.account_xp)
	_content.add_child(bar)
	_content.add_child(_label("%d / %d XP de compte   ·   %d ferraille" % [int(Save.data.account_xp), Save.xp_needed(lvl), int(Save.data.scrap)], 26, Color(1, 1, 1, 0.75)))
	_content.add_child(_label("Emplacements d'objets passifs : %d   ·   Relances : %d" % [Save.passive_slots(), Save.rerolls()], 24, Color(1, 1, 1, 0.6)))

	# Héros
	_content.add_child(_section("Héros"))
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
		var b := Button.new()
		b.text = "%s\n%s" % [h.name, "Verrouillé" if locked else Upgrades.WEAPONS[h.weapon].name]
		b.custom_minimum_size = Vector2(205, 96)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 24)
		b.focus_mode = Control.FOCUS_NONE
		var selected: bool = Save.data.hero == id
		UiStyle.style_button(b, UiStyle.ACCENT if selected else Color(1, 1, 1, 0.2), Color(0.12, 0.12, 0.11) if locked else h.color.darkened(0.55))
		if locked:
			b.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
		b.pressed.connect(_select_hero.bind(id))
		grid.add_child(b)
	var hero: Dictionary = Heroes.HEROES.get(Save.data.hero, Heroes.HEROES.leo)
	var info := "%s, %s\nCapacité : %s\nDéfaut : %s" % [hero.name, hero.title, hero.ability, hero.defect]
	if _locked_info != "":
		info = _locked_info
	_hero_info = _label(info, 24, Color(1, 1, 1, 0.8))
	_hero_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(_hero_info)

	# Zone
	_content.add_child(_section("Zone"))
	var zones := HBoxContainer.new()
	zones.add_theme_constant_override("separation", 12)
	_content.add_child(zones)
	for i in ZombieTypes.ZONES.size():
		var z: Dictionary = ZombieTypes.ZONES[i]
		var b := Button.new()
		b.text = "%d. %s\nPV ×%s" % [i + 1, z.name, str(z.hp_mult)]
		b.custom_minimum_size = Vector2(205, 96)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 24)
		b.focus_mode = Control.FOCUS_NONE
		UiStyle.style_button(b, UiStyle.ACCENT if int(Save.data.zone) == i else Color(1, 1, 1, 0.2))
		b.pressed.connect(_select_zone.bind(i))
		zones.add_child(b)

	# Objectifs secrets de la zone choisie : indices, ou titre et récompense une fois réussis.
	var zone_i := int(Save.data.zone)
	var secrets := Secrets.zone_objectives(zone_i)
	if not secrets.is_empty():
		_content.add_child(_label("Secrets de la zone : %d / %d" % [Secrets.done_count(zone_i), secrets.size()], 28, Color("f2d64b")))
		for d in secrets:
			var t: String
			if Secrets.is_done(d.key):
				t = "Réussi · %s : %s" % [d.title, Secrets.reward_text(d.reward, d.reward_id, d.reward_amount)]
			else:
				t = "? " + str(d.hint)
			var l := _label(t, 22, Color("5cc26b") if Secrets.is_done(d.key) else Color(1, 1, 1, 0.7))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_content.add_child(l)

	# Améliorations permanentes
	_content.add_child(_section("Améliorations (ferraille)"))
	for id in Save.UPGRADES:
		var u: Dictionary = Save.UPGRADES[id]
		var row := HBoxContainer.new()
		_content.add_child(row)
		var l := _label("%s  %d/%d\n%s" % [u.name, Save.rank(id), Save.MAX_RANK, u.label], 24)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var buy := Button.new()
		buy.custom_minimum_size = Vector2(200, 72)
		buy.add_theme_font_size_override("font_size", 24)
		buy.focus_mode = Control.FOCUS_NONE
		buy.text = "Max" if Save.rank(id) >= Save.MAX_RANK else "%d ferraille" % Save.cost(id)
		buy.disabled = not Save.can_buy(id)
		UiStyle.style_button(buy, Color("5cc26b"))
		buy.pressed.connect(_buy.bind(id))
		row.add_child(buy)

	var play := Button.new()
	play.text = "Partir"
	play.custom_minimum_size = Vector2(0, 110)
	play.add_theme_font_size_override("font_size", 44)
	play.focus_mode = Control.FOCUS_NONE
	UiStyle.style_button(play, UiStyle.ACCENT, Color("5a3218"))
	play.pressed.connect(_play)
	_content.add_child(play)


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
		_build()


func _play() -> void:
	get_tree().change_scene_to_file(RUN_SCENE)

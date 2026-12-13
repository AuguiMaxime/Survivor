class_name LevelUpMenu
extends CanvasLayer
## Écran de choix (montée de niveau ou coffre de boss) : des cartes au hasard, plus des relances.
## Les cartes s'empilent en portrait et s'alignent en paysage.

signal chosen(choice: Dictionary)

var rerolls_left := 1

var _dim: ColorRect
var _title: Label
var _cards: BoxContainer
var _reroll: Button
var _choices: Array[Dictionary] = []
var _roll: Callable
var _sub: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_dim = ColorRect.new()
	_dim.color = Color(0.0, 0.02, 0.01, 0.78)
	add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	_dim.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	center.add_child(v)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 60)
	_title.add_theme_font_override("font", UiStyle.bold_font())
	_title.add_theme_color_override("font_color", UiStyle.NEON)
	_title.add_theme_color_override("font_outline_color", Color(UiStyle.NEON, 0.25))
	_title.add_theme_constant_override("outline_size", 14)
	v.add_child(_title)
	_sub = UiStyle.label("", 26, UiStyle.MUTED)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_sub)
	_cards = BoxContainer.new()
	_cards.add_theme_constant_override("separation", 20)
	v.add_child(_cards)
	_reroll = Button.new()
	_reroll.custom_minimum_size = Vector2(320, 76)
	_reroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_reroll.focus_mode = Control.FOCUS_NONE
	UiStyle.style_button(_reroll, UiStyle.GOLD, Color(0.08, 0.07, 0.02, 0.95))
	_reroll.add_theme_color_override("font_color", UiStyle.GOLD)
	_reroll.pressed.connect(_on_reroll)
	v.add_child(_reroll)
	hide()
	get_viewport().size_changed.connect(_layout)


## roll : fonction sans argument qui tire de nouvelles cartes (utilisée aussi pour la relance).
func open(title: String, subtitle: String, roll: Callable) -> void:
	_title.text = title.to_upper()
	_sub.text = subtitle
	_roll = roll
	_choices = roll.call()
	_build_cards()
	show()


func _build_cards() -> void:
	for c in _cards.get_children():
		c.queue_free()
	for choice in _choices:
		_cards.add_child(_make_card(choice))
	_reroll.text = "RELANCER  ×%d" % rerolls_left
	_reroll.disabled = rerolls_left <= 0
	_layout()


## Couleur et étiquette d'une carte selon sa nature.
static func card_kind(choice: Dictionary) -> Array:
	if choice.type == "weapon" and choice.level == Upgrades.ULTIMATE_LEVEL:
		return [UiStyle.ULTIMATE, "ULTIME"]
	if choice.type == "weapon" and choice.level == 1:
		return [UiStyle.GOLD, "NOUVELLE ATTAQUE"]
	if choice.type == "weapon":
		return [UiStyle.NEON, "ATTAQUE"]
	if choice.type == "passive":
		return [Color("4cc9ff"), "OBJET"]
	if choice.type == "synergy":
		return [Color("ff5fd2"), "SYNERGIE"]
	return [UiStyle.HP, "SOIN"]


## Carte : étiquette, titre, description et pastilles de niveau.
func _make_card(choice: Dictionary) -> Button:
	var kind := card_kind(choice)
	var c: Color = kind[0]
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	UiStyle.style_button(b, c, Color(0.02, 0.05, 0.035, 0.97))
	b.pressed.connect(_on_card_pressed.bind(choice))
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 16)
	b.add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	m.add_child(v)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	head.add_child(UiStyle.tag(kind[1], c))
	var title := Upgrades.title_of(choice)
	if choice.type in ["weapon", "passive"] and choice.level > 1 and choice.level < Upgrades.ULTIMATE_LEVEL:
		title = title.get_slice("  niv.", 0)
	var t := UiStyle.label(title, 30, Color.WHITE, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.clip_text = true
	head.add_child(t)
	var d := UiStyle.label(Upgrades.description_of(choice), 22, UiStyle.MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(d)
	if choice.type in ["weapon", "passive"]:
		var max_lvl := Upgrades.WEAPON_MAX_LEVEL if choice.type == "weapon" else Upgrades.PASSIVE_MAX_LEVEL
		var pips := HBoxContainer.new()
		pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips.add_theme_constant_override("separation", 5)
		v.add_child(pips)
		for i in max_lvl:
			var pip := ColorRect.new()
			pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pip.custom_minimum_size = Vector2(26, 8)
			pip.color = c if i < mini(choice.level, max_lvl) else Color(1, 1, 1, 0.12)
			if i == choice.level - 1:
				pip.color = c.lightened(0.5)
			pips.add_child(pip)
	return b


func _layout() -> void:
	if _cards == null:
		return
	var portrait := UiStyle.is_portrait(self)
	_cards.vertical = portrait
	var n := maxi(_choices.size(), 3)
	var card_size := Vector2(620, 150 if n <= 3 else 126) if portrait else Vector2(360 if n <= 3 else 280, 230)
	for b in _cards.get_children():
		(b as Control).custom_minimum_size = card_size


func _on_card_pressed(choice: Dictionary) -> void:
	hide()
	chosen.emit(choice)


func _on_reroll() -> void:
	if rerolls_left <= 0:
		return
	rerolls_left -= 1
	_choices = _roll.call()
	_build_cards()


## Pour le test automatique : choisit la première carte.
func pick_first() -> void:
	if visible and not _choices.is_empty():
		_on_card_pressed(_choices[0])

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
	_dim.color = Color(0, 0, 0, 0.6)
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
	_title.add_theme_font_size_override("font_size", 52)
	_title.add_theme_color_override("font_color", UiStyle.ACCENT)
	_title.add_theme_color_override("font_outline_color", Color.BLACK)
	_title.add_theme_constant_override("outline_size", 10)
	v.add_child(_title)
	_sub = Label.new()
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_sub)
	_cards = BoxContainer.new()
	_cards.add_theme_constant_override("separation", 20)
	v.add_child(_cards)
	_reroll = Button.new()
	_reroll.custom_minimum_size = Vector2(320, 76)
	_reroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_reroll.focus_mode = Control.FOCUS_NONE
	UiStyle.style_button(_reroll, Color(1, 1, 1, 0.35))
	_reroll.pressed.connect(_on_reroll)
	v.add_child(_reroll)
	hide()
	get_viewport().size_changed.connect(_layout)


## roll : fonction sans argument qui tire de nouvelles cartes (utilisée aussi pour la relance).
func open(title: String, subtitle: String, roll: Callable) -> void:
	_title.text = title
	_sub.text = subtitle
	_roll = roll
	_choices = roll.call()
	_build_cards()
	show()


func _build_cards() -> void:
	for c in _cards.get_children():
		c.queue_free()
	for choice in _choices:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "%s\n%s" % [Upgrades.title_of(choice), Upgrades.description_of(choice)]
		var border := Color("5cc26b") if choice.type == "passive" else UiStyle.ACCENT
		if choice.type == "weapon" and choice.level == 1:
			border = Color("f2d64b")
		if choice.type == "weapon" and choice.level == Upgrades.ULTIMATE_LEVEL:
			border = Color("e0403a")
		UiStyle.style_button(b, border)
		b.pressed.connect(_on_card_pressed.bind(choice))
		_cards.add_child(b)
	_reroll.text = "Relancer (%d)" % rerolls_left
	_reroll.disabled = rerolls_left <= 0
	_layout()


func _layout() -> void:
	if _cards == null:
		return
	var portrait := UiStyle.is_portrait(self)
	_cards.vertical = portrait
	var n := maxi(_choices.size(), 3)
	var card_size := Vector2(600, 150 if n <= 3 else 120) if portrait else Vector2(340 if n <= 3 else 260, 190)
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

class_name MapView
extends CanvasLayer
## Écran « Carte » en partie (met le jeu en pause) : la carte de la zone avec les zones
## des objectifs secrets, et la liste des indices. Carte en haut en portrait, à gauche en paysage.

signal closed

var _dim: ColorRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 15
	hide()


func open(map: GameMap, player: Node2D) -> void:
	close()
	var portrait := UiStyle.is_portrait(self.get_parent())
	_dim = ColorRect.new()
	_dim.color = Color(UiStyle.BG, 0.97)
	add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 28)
	_dim.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	margin.add_child(v)

	var objectives := map.objectives()
	var done := 0
	for o in objectives:
		done += int(o.done)
	var title := Label.new()
	title.text = "%s  ·  SECRETS %d/%d" % [str(map.map_name).to_upper(), done, objectives.size()]
	title.add_theme_font_override("font", UiStyle.bold_font())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", UiStyle.ACCENT)
	v.add_child(title)

	var body: BoxContainer = VBoxContainer.new() if portrait else HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var canvas := MapCanvas.new()
	canvas.map = map
	canvas.player = player
	canvas.custom_minimum_size = Vector2(0, 600) if portrait else Vector2(560, 0)
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas.size_flags_stretch_ratio = 1.2 if portrait else 1.0
	body.add_child(canvas)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	scroll.add_child(list)
	var n := 0
	for o in objectives:
		n += 1
		list.add_child(_entry(n, o, map))
	if objectives.is_empty():
		list.add_child(_text("Aucun secret sur cette carte.", 26, Color(1, 1, 1, 0.6)))

	var close_btn := Button.new()
	close_btn.text = "Fermer"
	close_btn.custom_minimum_size = Vector2(0, 84)
	close_btn.focus_mode = Control.FOCUS_NONE
	UiStyle.style_primary(close_btn)
	close_btn.text = "FERMER"
	close_btn.pressed.connect(func() -> void:
		close()
		closed.emit())
	v.add_child(close_btn)
	show()


func _entry(n: int, o: SecretObjective, map: GameMap) -> Control:
	var panel := PanelContainer.new()
	var sb := UiStyle.panel(Color(0.02, 0.045, 0.03, 0.95), Color(UiStyle.NEON) if o.done else Color(SecretObjective.KIND_COLORS[o.kind], 0.6))
	sb.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	panel.add_child(v)
	if o.done:
		v.add_child(_text("%d. %s · réussi" % [n, o.title], 28, Color("5cc26b")))
		v.add_child(_text(Secrets.reward_text(o.reward, o.reward_id, o.reward_amount), 24, Color(1, 1, 1, 0.75)))
		return panel
	v.add_child(_text("%d. ???" % n, 28, SecretObjective.KIND_COLORS[o.kind]))
	v.add_child(_text(o.hint, 24, Color.WHITE))
	var progress := ""
	match o.kind:
		SecretObjective.Kind.COLLECT:
			progress = "Trouvés : %d / %d" % [int(o.progress), o.goal()]
		SecretObjective.Kind.STAY:
			if o.progress > 0.0:
				progress = "%d / %d s" % [int(o.progress), o.target]
		SecretObjective.Kind.KILL:
			if o.progress > 0.0:
				progress = "%d / %d" % [int(o.progress), o.target]
	if not o.show_on_map:
		progress += ("  ·  " if progress != "" else "") + "Zone cachée"
	if progress != "":
		v.add_child(_text(progress, 22, Color(1, 1, 1, 0.55)))
	return panel


func _text(t: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## Retour (Android), Échap ou M : fermer la carte.
func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var key_m: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M
	if event.is_action_pressed("ui_cancel") or key_m:
		get_viewport().set_input_as_handled()
		close()
		closed.emit()


func close() -> void:
	if _dim:
		_dim.queue_free()
		_dim = null
	hide()

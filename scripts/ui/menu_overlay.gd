class_name MenuOverlay
extends CanvasLayer
## Fenêtre générique (pause, fin de partie) : un titre, un texte et des boutons.

var _dim: ColorRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	hide()


## buttons : tableau de [texte, Callable]
func show_menu(title: String, body: String, buttons: Array) -> void:
	close()
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.65)
	add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_dim.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel())
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 22)
	panel.add_child(v)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 52)
	t.add_theme_color_override("font_color", UiStyle.ACCENT)
	v.add_child(t)
	if body != "":
		var b := Label.new()
		b.text = body
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(b)
	for entry in buttons:
		var btn := Button.new()
		btn.text = entry[0]
		btn.custom_minimum_size = Vector2(420, 84)
		btn.focus_mode = Control.FOCUS_NONE
		UiStyle.style_button(btn)
		btn.pressed.connect(entry[1])
		v.add_child(btn)
	show()


func close() -> void:
	if _dim:
		_dim.queue_free()
		_dim = null
	hide()

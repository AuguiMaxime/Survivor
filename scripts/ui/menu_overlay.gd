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
	_dim.color = Color(0.0, 0.02, 0.01, 0.8)
	add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_dim.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	var sb := UiStyle.panel(Color(0.02, 0.045, 0.03, 0.97), UiStyle.NEON, 3, 0.3)
	sb.set_content_margin_all(36)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 22)
	panel.add_child(v)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.text = title.to_upper()
	t.add_theme_font_size_override("font_size", 56)
	t.add_theme_font_override("font", UiStyle.bold_font())
	var bad := title in ["Tu es tombé"]
	t.add_theme_color_override("font_color", UiStyle.DANGER if bad else UiStyle.NEON)
	v.add_child(t)
	var line := ColorRect.new()
	line.color = Color(UiStyle.DANGER if bad else UiStyle.NEON, 0.5)
	line.custom_minimum_size = Vector2(0, 2)
	v.add_child(line)
	if body != "":
		var b := UiStyle.label(body, 28, UiStyle.TEXT)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(b)
	var first := true
	for entry in buttons:
		var btn := Button.new()
		btn.text = entry[0]
		btn.custom_minimum_size = Vector2(420, 84)
		btn.focus_mode = Control.FOCUS_NONE
		if first:
			UiStyle.style_primary(btn)
		else:
			UiStyle.style_button(btn)
		btn.text = btn.text.to_upper()
		first = false
		btn.pressed.connect(entry[1])
		v.add_child(btn)
	show()


func close() -> void:
	if _dim:
		_dim.queue_free()
		_dim = null
	hide()

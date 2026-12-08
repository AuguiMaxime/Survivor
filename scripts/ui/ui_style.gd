class_name UiStyle
extends RefCounted
## Petits utilitaires de style partagés par les menus (construits en code pour le prototype).

const ACCENT := Color("e07b2a")


static func panel(bg := Color(0.09, 0.09, 0.08, 0.94), border := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(28)
	if border.a > 0.0:
		sb.border_color = border
		sb.set_border_width_all(4)
	return sb


static func style_button(b: Button, border := ACCENT, bg := Color(0.18, 0.17, 0.15)) -> void:
	var normal := panel(bg, border)
	normal.set_content_margin_all(18)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg.lightened(0.12)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = bg.darkened(0.2)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", hover)


static func is_portrait(node: Node) -> bool:
	var s := node.get_viewport().get_visible_rect().size
	return s.y >= s.x

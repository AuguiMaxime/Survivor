@tool
class_name UiStyle
extends RefCounted
## Charte graphique « gaming » noir et vert, partagée par tous les menus et le HUD.
## Le thème global (ui/theme.tres) est généré depuis build_theme() par tests/generer_theme.gd :
##   godot --headless --script res://tests/generer_theme.gd
## Les fonctions ci-dessous donnent les variantes (bouton principal, carte colorée, barres...).

# --- Palette -----------------------------------------------------------------
const BG := Color("050806") # fond des écrans
const BG_2 := Color("0a120d") # fond des panneaux
const PANEL := Color(0.03, 0.06, 0.045, 0.94)
const LINE := Color("1e4d30") # bordures discrètes
const NEON := Color("39ff6e") # vert néon (accent principal)
const GREEN := Color("1fbf55")
const GREEN_DARK := Color("0b2416")
const TEXT := Color("e6f5ea")
const MUTED := Color("86a392")
const DIM := Color("4a5e51")
const GOLD := Color("ffcc3d") # nouveauté, secrets
const DANGER := Color("ff4757") # PV, boss, ultime
const ULTIMATE := Color("ff7a2e")
const ARTIFACT := Color("b46cff")
const XP := Color("39ff6e")
const HP := Color("ff4757")

## Ancien nom de l'accent (orange) : désormais le vert néon.
const ACCENT := NEON

const CHAMFER := 14 # coins coupés : corner_detail = 1 donne un angle à 45°

const FONT_BOLD := "res://ui/fonts/ChakraPetch-Bold.ttf"
const FONT_BODY := "res://ui/fonts/ChakraPetch-SemiBold.ttf"


# --- Boîtes ------------------------------------------------------------------

## Panneau à coins coupés, bordure fine et léger halo vert.
static func panel(bg := PANEL, border := LINE, border_w := 2, glow := 0.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(CHAMFER)
	sb.corner_detail = 1
	sb.set_content_margin_all(24)
	if border.a > 0.0 and border_w > 0:
		sb.border_color = border
		sb.set_border_width_all(border_w)
	if glow > 0.0:
		sb.shadow_color = Color(border, glow)
		sb.shadow_size = 10
	sb.anti_aliasing = true
	return sb


## Bouton standard (fond sombre, bordure colorée). border = couleur d'accent de l'élément.
static func style_button(b: Button, border := GREEN, bg := GREEN_DARK) -> void:
	var normal := panel(bg, Color(border, 0.75), 2)
	normal.set_content_margin_all(16)
	var hover := panel(bg.lightened(0.06), border, 3, 0.25)
	hover.set_content_margin_all(16)
	var pressed := panel(bg.lerp(border, 0.35), border.lightened(0.3), 3, 0.45)
	pressed.set_content_margin_all(16)
	var disabled := panel(Color(BG_2, 0.9), Color(DIM, 0.5), 2)
	disabled.set_content_margin_all(16)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("disabled", disabled)


## Gros bouton d'action (Partir, Reprendre…) : plein vert néon, texte noir.
static func style_primary(b: Button, color := NEON) -> void:
	var normal := panel(color, color.lightened(0.4), 2, 0.35)
	normal.set_content_margin_all(18)
	var pressed := panel(color.darkened(0.25), color, 2, 0.6)
	pressed.set_content_margin_all(18)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color("03140a"))
	b.add_theme_font_override("font", bold_font())


## Barre (PV, XP, boss) en parallélogramme : fond noir, remplissage coloré, liseré.
static func style_bar(bar: ProgressBar, fill_color: Color, height := 22) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.7)
	bg.border_color = Color(fill_color, 0.45)
	bg.set_border_width_all(2)
	bg.skew = Vector2(0.35, 0)
	bg.anti_aliasing = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.border_color = fill_color.lightened(0.45)
	fill.border_width_top = 3
	fill.skew = Vector2(0.35, 0)
	fill.anti_aliasing = false # pas d'ombre ni de lissage : la barre est redessinée à chaque image
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	bar.show_percentage = false
	bar.custom_minimum_size.y = height


static func bold_font() -> Font:
	return load(FONT_BOLD) as Font


## Libellé avec contour noir (lisible par-dessus le jeu).
static func label(text: String, size := 28, color := TEXT, bold := false, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", bold_font())
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("outline_size", outline)
	return l


## Petite étiquette (« NOUVEAU », « ULTIME », « ÉQUIPÉ »…).
static func tag(text: String, color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := panel(Color(color, 0.18), color, 2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)
	var l := label(text, 18, color, true)
	p.add_child(l)
	return p


## Titre de section : barre verticale néon + texte en capitales.
static func section(text: String, color := NEON) -> Control:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 12)
	var bar := ColorRect.new()
	bar.color = color
	bar.custom_minimum_size = Vector2(6, 0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(bar)
	var l := label(text.to_upper(), 30, color, true)
	h.add_child(l)
	var line := ColorRect.new()
	line.color = Color(color, 0.25)
	line.custom_minimum_size = Vector2(0, 2)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(line)
	return h


static func is_portrait(node: Node) -> bool:
	var s := node.get_viewport().get_visible_rect().size
	return s.y >= s.x


# --- Thème global --------------------------------------------------------------

static func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = load(FONT_BODY) as Font
	t.default_font_size = 30

	t.set_color("font_color", "Label", TEXT)

	var normal := panel(GREEN_DARK, Color(GREEN, 0.75), 2)
	normal.set_content_margin_all(16)
	var hover := panel(GREEN_DARK.lightened(0.06), GREEN, 3, 0.25)
	hover.set_content_margin_all(16)
	var pressed := panel(GREEN_DARK.lerp(GREEN, 0.35), NEON, 3, 0.45)
	pressed.set_content_margin_all(16)
	var disabled := panel(Color(BG_2, 0.9), Color(DIM, 0.5), 2)
	disabled.set_content_margin_all(16)
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("hover_pressed", "Button", pressed)
	t.set_stylebox("disabled", "Button", disabled)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", TEXT)
	t.set_color("font_disabled_color", "Button", DIM)

	t.set_stylebox("panel", "PanelContainer", panel())
	t.set_stylebox("panel", "Panel", panel())

	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0, 0, 0, 0.7)
	bar_bg.border_color = Color(NEON, 0.4)
	bar_bg.set_border_width_all(2)
	bar_bg.skew = Vector2(0.35, 0)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = GREEN
	bar_fill.border_color = NEON
	bar_fill.border_width_top = 3
	bar_fill.skew = Vector2(0.35, 0)
	t.set_stylebox("background", "ProgressBar", bar_bg)
	t.set_stylebox("fill", "ProgressBar", bar_fill)

	# Barres de défilement fines et vertes
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = Color(GREEN, 0.6)
	grabber.set_corner_radius_all(4)
	grabber.content_margin_left = 6
	grabber.content_margin_right = 6
	var grabber_hi := grabber.duplicate() as StyleBoxFlat
	grabber_hi.bg_color = NEON
	var scroll_bg := StyleBoxFlat.new()
	scroll_bg.bg_color = Color(0, 0, 0, 0.35)
	scroll_bg.set_corner_radius_all(4)
	scroll_bg.content_margin_left = 6
	scroll_bg.content_margin_right = 6
	t.set_stylebox("grabber", "VScrollBar", grabber)
	t.set_stylebox("grabber_highlight", "VScrollBar", grabber_hi)
	t.set_stylebox("grabber_pressed", "VScrollBar", grabber_hi)
	t.set_stylebox("scroll", "VScrollBar", scroll_bg)
	return t

class_name TouchJoystick
extends Control
## Joystick virtuel flottant : il apparaît là où le pouce touche.
## Zone active : moitié basse en portrait, moitié gauche en paysage.
## Sur ordinateur, la souris émule le toucher (réglage du projet).

@export var base_radius := 110.0
@export var knob_radius := 46.0
@export_range(0.0, 0.5) var dead_zone := 0.12

## Direction voulue, longueur de 0 à 1.
var output := Vector2.ZERO

var _touch_index := -1
var _origin := Vector2.ZERO
var _knob := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var pos := _to_local(event.position)
		if event.pressed and _touch_index == -1 and _in_zone(pos):
			_touch_index = event.index
			_origin = pos
			_knob = pos
			_update()
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == _touch_index:
			reset()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_knob = _to_local(event.position)
		_update()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		reset()


func reset() -> void:
	_touch_index = -1
	output = Vector2.ZERO
	queue_redraw()


func _to_local(screen_pos: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * screen_pos


func _in_zone(pos: Vector2) -> bool:
	var s := size
	if s.y >= s.x:
		return pos.y > s.y * 0.45
	return pos.x < s.x * 0.5


func _update() -> void:
	var d := _knob - _origin
	if d.length() > base_radius:
		d = d.normalized() * base_radius
	output = d / base_radius
	if output.length() < dead_zone:
		output = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	if _touch_index == -1:
		return
	var d := _knob - _origin
	if d.length() > base_radius:
		d = d.normalized() * base_radius
	draw_circle(_origin, base_radius, Color(0, 0.05, 0.02, 0.35))
	draw_arc(_origin, base_radius, 0.0, TAU, 48, Color(UiStyle.NEON, 0.55), 3.0, true)
	draw_arc(_origin, base_radius - 10.0, 0.0, TAU, 48, Color(UiStyle.NEON, 0.15), 2.0, true)
	draw_circle(_origin + d, knob_radius, Color(UiStyle.GREEN, 0.55))
	draw_arc(_origin + d, knob_radius, 0.0, TAU, 32, UiStyle.NEON, 3.0, true)

class_name FirePuddle
extends Node2D
## Bouteille en vol, puis flaque de feu qui brûle les zombies à l'intérieur.

const FLIGHT_TIME := 0.45
const TICK := 0.4

var target := Vector2.ZERO
var radius := 60.0
var tick_damage := 6.0
var duration := 3.0
var grows := false # Napalm : la flaque grandit
var skip_flight := false
var source := "molotov"
var pushes := false # synergie « Cocktail explosif »
var sets_fire := false # synergie « Feu grégeois »

var _start := Vector2.ZERO
var _t := 0.0
var _burning := false
var _tick_left := 0.0


func _ready() -> void:
	_start = global_position
	z_index = -1
	if skip_flight:
		_burning = true


func _physics_process(delta: float) -> void:
	_t += delta
	if not _burning:
		var k := minf(_t / FLIGHT_TIME, 1.0)
		global_position = _start.lerp(target, k)
		if k >= 1.0:
			_burning = true
			_t = 0.0
			Sfx.play("explosion", 1.6)
			Fx.burst(global_position, Color(1.0, 0.6, 0.2), 10, 260.0, 7.0, 0.4)
			if pushes:
				for zz in Horde.in_radius(self, global_position, radius * 1.4):
					zz.push((zz.global_position - global_position).normalized() * 500.0)
	else:
		_tick_left -= delta
		if _tick_left <= 0.0:
			_tick_left = TICK
			_burn()
		if grows:
			radius += 25.0 * delta
		if _t >= duration:
			queue_free()
	queue_redraw()


func _burn() -> void:
	for zz in Horde.in_radius(self, global_position, radius):
		var r := radius + zz.radius * 0.5
		if global_position.distance_squared_to(zz.global_position) <= r * r:
			zz.last_hit_by = source
			zz.take_damage(tick_damage, Vector2.ZERO, 0.0, true)
			if sets_fire:
				zz.ignite(tick_damage, 2.0, source)


func _draw() -> void:
	if not _burning:
		var k := minf(_t / FLIGHT_TIME, 1.0)
		var lift := -sin(k * PI) * 60.0
		AtlasArt.disc(self, Vector2(0, lift), 6.0, Color("7a9a5a"))
		AtlasArt.disc(self, Vector2(0, lift - 7), 3.0, Color("ff9a3c"))
		return
	var fade := clampf((duration - _t) / 0.5, 0.0, 1.0)
	var flicker := 0.9 + 0.1 * sin(_t * 18.0)
	AtlasArt.disc(self, Vector2.ZERO, radius * flicker, Color(0.95, 0.4, 0.1, 0.35 * fade))
	AtlasArt.disc(self, Vector2.ZERO, radius * 0.65 * flicker, Color(1.0, 0.65, 0.2, 0.4 * fade))
	AtlasArt.disc(self, Vector2.ZERO, radius * 0.3, Color(1.0, 0.9, 0.5, 0.35 * fade))

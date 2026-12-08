@tool
class_name SecretObjective
extends Node2D
## Objectif secret d'une carte. La zone (cercle) s'affiche sur la carte du joueur avec son indice.
## Types :
##   Ramasser des objets : ramasser tous les SecretItem enfants (gardés d'une partie à l'autre).
##   Rester dans la zone : y passer « cible » secondes au total pendant une partie.
##   Tuer dans la zone   : y tuer « cible » zombies pendant une partie.
## Récompense : un héros, une attaque ou un artéfact débloqués (verrouillés tant que l'objectif
## n'est pas fait), ou de la ferraille.

signal message(text: String)
signal completed(objective: SecretObjective, reward_text: String)

enum Kind { COLLECT, STAY, KILL }
enum Reward { HERO, WEAPON, SCRAP, ARTIFACT }

const KIND_NAMES := ["Ramasser des objets", "Rester dans la zone", "Tuer dans la zone"]
const KIND_COLORS := [Color("f2d64b"), Color("4aa3e8"), Color("e8604a")]

## Identifiant unique dans la carte : sert à la sauvegarde, ne plus le changer une fois publié.
@export var objective_id := "":
	set(v):
		objective_id = v.strip_edges().to_snake_case()
		queue_redraw()
## Nom révélé au joueur une fois l'objectif réussi.
@export var title := "Objectif secret":
	set(v):
		title = v
		queue_redraw()
## Indice affiché au joueur (carte en jeu, camp, et en entrant dans la zone).
@export_multiline var hint := ""
@export_enum("Ramasser des objets", "Rester dans la zone", "Tuer dans la zone") var kind := 0:
	set(v):
		kind = v
		notify_property_list_changed()
		queue_redraw()
## Rayon de la zone affichée sur la carte.
@export_range(60, 1500, 10) var radius := 240.0:
	set(v):
		radius = v
		queue_redraw()
## Secondes à rester dans la zone, ou zombies à y tuer.
@export var target := 20:
	set(v):
		target = maxi(v, 0)
		queue_redraw()
@export_enum("Héros", "Attaque", "Ferraille", "Artéfact") var reward := 0:
	set(v):
		reward = v
		notify_property_list_changed()
		queue_redraw()
## Héros (leo, bruno, kara, ines, nadia, sam), attaque (pistol, laser, molotov...)
## ou artéfact (voir scripts/data/artifacts.gd) débloqué.
@export var reward_id := "":
	set(v):
		reward_id = v
		queue_redraw()
## Ferraille gagnée.
@export var reward_amount := 300:
	set(v):
		reward_amount = v
		queue_redraw()
## Montrer la zone sur la carte du joueur (sinon seul l'indice est donné).
@export var show_on_map := true

var map: GameMap
var done := false
var progress := 0.0
var _inside := false
var _hint_shown := false
var _t := 0.0


func _validate_property(p: Dictionary) -> void:
	match p.name:
		"target":
			if kind == Kind.COLLECT:
				p.usage &= ~PROPERTY_USAGE_EDITOR
		"reward_id":
			if reward == Reward.SCRAP:
				p.usage &= ~PROPERTY_USAGE_EDITOR
			else:
				p.hint = PROPERTY_HINT_ENUM_SUGGESTION
				var ids: Array = Heroes.ORDER if reward == Reward.HERO else (Artifacts.ORDER if reward == Reward.ARTIFACT else Upgrades.WEAPONS.keys())
				p.hint_string = ",".join(ids)
		"reward_amount":
			if reward != Reward.SCRAP:
				p.usage &= ~PROPERTY_USAGE_EDITOR


func items() -> Array[SecretItem]:
	var result: Array[SecretItem] = []
	for c in get_children():
		if c is SecretItem:
			result.append(c)
	return result


func goal() -> int:
	return items().size() if kind == Kind.COLLECT else target


func key(map_id: String) -> String:
	return "%s:%s" % [map_id, objective_id]


## Résumé utilisé par le camp et la carte du joueur.
func describe(map_id: String, zone_index: int) -> Dictionary:
	return {"key": key(map_id), "zone": zone_index, "title": title, "hint": hint, "kind": kind,
		"reward": reward, "reward_id": reward_id, "reward_amount": reward_amount, "goal": goal(),
		"position": position, "radius": radius, "show_on_map": show_on_map}


func reward_error() -> String:
	match reward:
		Reward.HERO:
			if not Heroes.HEROES.has(reward_id):
				return "héros « %s » inconnu (%s)." % [reward_id, ", ".join(Heroes.ORDER)]
			if reward_id == "leo":
				return "Léo est le héros de départ, il ne peut pas être verrouillé."
		Reward.WEAPON:
			if not Upgrades.WEAPONS.has(reward_id):
				return "attaque « %s » inconnue (%s)." % [reward_id, ", ".join(Upgrades.WEAPONS.keys())]
		Reward.ARTIFACT:
			if not Artifacts.ARTIFACTS.has(reward_id):
				return "artéfact « %s » inconnu (%s)." % [reward_id, ", ".join(Artifacts.ORDER)]
			if not Artifacts.ARTIFACTS[reward_id].mission.has("secret"):
				return "l'artéfact « %s » se débloque déjà par une autre mission." % reward_id
		Reward.SCRAP:
			if reward_amount <= 0:
				return "la ferraille doit être > 0."
	return ""


# --- En partie ----------------------------------------------------------------

func start(m: GameMap) -> void:
	map = m
	var k := key(m.map_id())
	done = Secrets.is_done(k)
	progress = 0.0
	for it in items():
		it.collected = done or Secrets.is_item_collected(k, it.name)
		it.visible = not it.collected
		if it.collected and kind == Kind.COLLECT:
			progress += 1.0


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or map == null or done or map.player == null:
		return
	_t += delta
	var p := map.player.global_position
	var inside := p.distance_to(global_position) < radius
	if inside and not _hint_shown:
		_hint_shown = true
		message.emit("Zone secrète : " + hint)
	_inside = inside
	match kind:
		Kind.COLLECT:
			for it in items():
				if not it.collected and p.distance_to(it.global_position) < SecretItem.PICKUP_RADIUS:
					it.collected = true
					it.visible = false
					Secrets.collect_item(key(map.map_id()), it.name)
					progress += 1.0
					if progress < goal():
						message.emit("%s ramassé (%d/%d)" % [it.item_name, int(progress), goal()])
			if progress >= goal() and goal() > 0:
				complete()
		Kind.STAY:
			if inside:
				progress += delta
				if progress >= target:
					complete()
	queue_redraw()


func on_kill(pos: Vector2) -> void:
	if done or map == null or kind != Kind.KILL:
		return
	if pos.distance_to(global_position) < radius:
		progress += 1.0
		if progress >= target:
			complete()


func complete() -> void:
	if done:
		return
	done = true
	var text := Secrets.complete(key(map.map_id()), self)
	queue_redraw()
	completed.emit(self, text)


# --- Dessin -------------------------------------------------------------------

func _draw() -> void:
	var c: Color = KIND_COLORS[kind]
	var font := ThemeDB.fallback_font
	if Engine.is_editor_hint():
		AtlasArt.disc(self, Vector2.ZERO, radius, Color(c, 0.15))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, c, 6.0)
		var lines := [title, "[%s] %s" % [objective_id, KIND_NAMES[kind]], Secrets.reward_text(reward, reward_id, reward_amount)]
		if kind == Kind.COLLECT:
			lines.append("%d objet(s)" % items().size())
		else:
			lines.append("Cible : %d %s" % [target, "s" if kind == Kind.STAY else "zombies"])
		for i in lines.size():
			draw_string(font, Vector2(-radius, -radius - 20 - (lines.size() - 1 - i) * 40), lines[i],
				HORIZONTAL_ALIGNMENT_LEFT, -1, 36, c if i == 0 else Color.WHITE)
		return
	if done:
		return
	# En jeu : cercle en pointillés au sol, et la progression quand on est dedans.
	var segs := 40
	for i in segs:
		if i % 2 == 0:
			var a := TAU * i / segs + _t * 0.15
			draw_arc(Vector2.ZERO, radius, a, a + TAU / segs, 4, Color(c, 0.45), 4.0)
	AtlasArt.disc(self, Vector2.ZERO, radius, Color(c, 0.05))
	if _inside and kind != Kind.COLLECT:
		var ratio := clampf(progress / maxf(target, 1), 0.0, 1.0)
		draw_arc(Vector2.ZERO, radius - 10.0, -PI / 2, -PI / 2 + TAU * ratio, 64, Color(c, 0.9), 8.0)
		var txt := "%d / %d s" % [int(progress), target] if kind == Kind.STAY else "%d / %d" % [int(progress), target]
		draw_string_outline(font, Vector2(-100, -radius - 16), txt, HORIZONTAL_ALIGNMENT_CENTER, 200, 30, 6, Color.BLACK)
		draw_string(font, Vector2(-100, -radius - 16), txt, HORIZONTAL_ALIGNMENT_CENTER, 200, 30, c)

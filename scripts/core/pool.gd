class_name Pool
extends RefCounted
## Réserve d'objets réutilisables (zombies, éclats d'XP, balles) : au lieu de créer puis détruire
## des centaines de nœuds par minute (allocations, _ready, entrée dans l'espace physique), on les
## retire de l'arbre et on les garde pour la prochaine fois. Sur téléphone, c'est la différence entre
## une partie fluide et des à-coups à chaque vague.
## Les nœuds rendus sont détachés en différé (on peut appeler release() depuis un signal physique).
## Main appelle Pool.clear() en quittant la partie.

static var _free := {} # clé -> Array[Node]
const MAX_PER_KEY := 600


## Un nœud disponible pour cette clé, ou null s'il faut en créer un.
static func acquire(key: String) -> Node:
	var list: Array = _free.get(key, [])
	while not list.is_empty():
		var n: Node = list.pop_back()
		if is_instance_valid(n):
			return n
	return null


## Rend un nœud : il quitte l'arbre (en différé) et sera réutilisé.
static func release(key: String, n: Node) -> void:
	if not is_instance_valid(n) or n.has_meta("_pooled"):
		return
	n.set_meta("_pooled", true)
	if n is CanvasItem:
		(n as CanvasItem).visible = false
	_detach.call_deferred(key, n)


static func _detach(key: String, n: Node) -> void:
	if not is_instance_valid(n):
		return
	var p := n.get_parent()
	if p:
		p.remove_child(n)
	if not _free.has(key):
		_free[key] = []
	if _free[key].size() >= MAX_PER_KEY:
		n.free()
		return
	n.remove_meta("_pooled")
	(n as CanvasItem).visible = true
	_free[key].append(n)


## Libère tout (changement de scène).
static func clear() -> void:
	for key in _free:
		for n in _free[key]:
			if is_instance_valid(n):
				n.free()
	_free.clear()


static func size(key: String) -> int:
	return (_free.get(key, []) as Array).size()

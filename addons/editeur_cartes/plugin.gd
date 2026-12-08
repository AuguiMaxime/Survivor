@tool
extends EditorPlugin
## Panneau « Cartes » (à droite de l'éditeur) pour éditer les cartes de zone de res://maps/.
## Les cartes sont des scènes normales : on déplace les éléments à la souris dans la vue 2D
## et on règle leurs valeurs dans l'inspecteur. Ce panneau ajoute juste des raccourcis.

const MAPS_DIR := "res://maps/"

var _dock: VBoxContainer
var _maps: OptionButton
var _report: RichTextLabel


func _enter_tree() -> void:
	_dock = VBoxContainer.new()
	_dock.name = "Cartes"
	_dock.add_theme_constant_override("separation", 6)

	_dock.add_child(_title("Cartes de zone"))
	var row := HBoxContainer.new()
	_dock.add_child(row)
	_maps = OptionButton.new()
	_maps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_maps)
	row.add_child(_button("Ouvrir", _open_map))
	_dock.add_child(_button("Nouvelle carte…", _new_map))

	_dock.add_child(HSeparator.new())
	_dock.add_child(_title("Ajouter à la carte ouverte"))
	_dock.add_child(_button("+ Objectif secret", _add_objective))
	_dock.add_child(_button("+ Objet à ramasser (dans l'objectif choisi)", _add_item))
	_dock.add_child(_button("+ Obstacle", _add_obstacle))

	_dock.add_child(HSeparator.new())
	_dock.add_child(_button("Vérifier la carte", _check_map))
	_report = RichTextLabel.new()
	_report.fit_content = true
	_report.bbcode_enabled = true
	_report.custom_minimum_size = Vector2(0, 160)
	_report.text = "[i]Les éléments ajoutés apparaissent au centre de la vue. Les zones s'affichent en jeu avec le bouton Carte.[/i]"
	_dock.add_child(_report)

	add_control_to_dock(DOCK_SLOT_RIGHT_UL, _dock)
	_refresh_maps()
	EditorInterface.get_resource_filesystem().filesystem_changed.connect(_refresh_maps)


func _exit_tree() -> void:
	var fs := EditorInterface.get_resource_filesystem()
	if fs.filesystem_changed.is_connected(_refresh_maps):
		fs.filesystem_changed.disconnect(_refresh_maps)
	remove_control_from_docks(_dock)
	_dock.queue_free()


func _title(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", Color("e07b2a"))
	return l


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	return b


func _refresh_maps() -> void:
	_maps.clear()
	var dir := DirAccess.open(MAPS_DIR)
	if dir == null:
		return
	for f in dir.get_files():
		if f.ends_with(".tscn"):
			_maps.add_item(f.get_basename())


func _open_map() -> void:
	if _maps.selected < 0:
		return
	EditorInterface.open_scene_from_path(MAPS_DIR + _maps.get_item_text(_maps.selected) + ".tscn")
	EditorInterface.set_main_screen_editor("2D")


func _new_map() -> void:
	var dlg := EditorFileDialog.new()
	dlg.file_mode = EditorFileDialog.FILE_MODE_SAVE_FILE
	dlg.access = EditorFileDialog.ACCESS_RESOURCES
	dlg.current_dir = MAPS_DIR
	dlg.add_filter("*.tscn", "Carte")
	dlg.file_selected.connect(func(path: String) -> void:
		_create_map(path)
		dlg.queue_free())
	dlg.canceled.connect(dlg.queue_free)
	EditorInterface.get_base_control().add_child(dlg)
	dlg.popup_centered_ratio(0.5)


func _create_map(path: String) -> void:
	var root := GameMap.new()
	root.name = path.get_file().get_basename().to_pascal_case()
	root.map_name = path.get_file().get_basename().capitalize()
	for child_name in ["Obstacles", "Objectifs"]:
		var n := Node2D.new()
		n.name = child_name
		root.add_child(n)
		n.owner = root
	var scene := PackedScene.new()
	scene.pack(root)
	ResourceSaver.save(scene, path)
	root.free()
	EditorInterface.get_resource_filesystem().scan()
	EditorInterface.open_scene_from_path(path)
	_report.text = "Carte créée : %s\nPour la jouer, mettre son chemin dans « map » d'une zone de scripts/data/zombie_types.gd." % path


# --- Ajouts -------------------------------------------------------------------

func _edited_map() -> GameMap:
	var root := EditorInterface.get_edited_scene_root()
	if root is GameMap:
		return root
	_report.text = "[color=#e8604a]Ouvre d'abord une carte (scène dont la racine est un GameMap).[/color]"
	return null


## Centre de la vue 2D, en coordonnées de la carte.
func _view_center(map: GameMap) -> Vector2:
	var vp := EditorInterface.get_editor_viewport_2d()
	var center := vp.global_canvas_transform.affine_inverse() * (vp.get_visible_rect().size * 0.5)
	return map.clamp_point(map.get_global_transform().affine_inverse() * center, 100.0)


func _container(map: GameMap, child_name: String) -> Node2D:
	var c := map.get_node_or_null(child_name) as Node2D
	return c if c else map


func _add(parent: Node, node: Node2D, map: GameMap, action: String) -> void:
	var ur := get_undo_redo()
	ur.create_action(action)
	ur.add_do_method(parent, "add_child", node, true)
	ur.add_do_method(node, "set_owner", map)
	ur.add_do_reference(node)
	ur.add_undo_method(parent, "remove_child", node)
	ur.commit_action()
	EditorInterface.get_selection().clear()
	EditorInterface.get_selection().add_node(node)


func _add_objective() -> void:
	var map := _edited_map()
	if map == null:
		return
	var parent := _container(map, "Objectifs")
	var o := SecretObjective.new()
	var n := map.objectives().size() + 1
	o.name = "Objectif%d" % n
	o.objective_id = "secret_%d" % n
	o.title = "Nouveau secret"
	o.hint = "Indice pour le joueur…"
	o.reward = SecretObjective.Reward.SCRAP
	o.position = parent.get_global_transform().affine_inverse() * map.to_global(_view_center(map))
	_add(parent, o, map, "Ajouter un objectif secret")
	_report.text = "Objectif ajouté. Règle son type, son indice et sa récompense dans l'inspecteur."


func _add_item() -> void:
	var map := _edited_map()
	if map == null:
		return
	var sel := EditorInterface.get_selection().get_selected_nodes()
	var obj: SecretObjective = null
	for s in sel:
		if s is SecretObjective:
			obj = s
		elif s is SecretItem and s.get_parent() is SecretObjective:
			obj = s.get_parent()
	if obj == null:
		_report.text = "[color=#e8604a]Sélectionne d'abord un objectif secret (ou un de ses objets).[/color]"
		return
	var it := SecretItem.new()
	it.name = "Objet%d" % (obj.items().size() + 1)
	it.position = Vector2.RIGHT.rotated(obj.items().size() * 1.1) * (obj.radius + 300.0)
	if obj.kind != SecretObjective.Kind.COLLECT:
		_report.text = "Objet ajouté, mais l'objectif n'est pas de type « Ramasser des objets »."
	_add(obj, it, map, "Ajouter un objet à ramasser")


func _add_obstacle() -> void:
	var map := _edited_map()
	if map == null:
		return
	var parent := _container(map, "Obstacles")
	var o := MapObstacle.new()
	o.name = "Obstacle%d" % (map.obstacles().size() + 1)
	o.position = parent.get_global_transform().affine_inverse() * map.to_global(_view_center(map))
	_add(parent, o, map, "Ajouter un obstacle")


func _check_map() -> void:
	var map := _edited_map()
	if map == null:
		return
	var issues := map.check()
	var used := false
	for z in ZombieTypes.ZONES:
		if z.get("map", "") == map.scene_file_path:
			used = true
	var lines: Array[String] = []
	lines.append("[b]%s[/b] : %d objectif(s), %d obstacle(s)." % [map.map_name, map.objectives().size(), map.obstacles().size()])
	if not used:
		lines.append("[color=#f2d64b]Cette carte n'est utilisée par aucune zone (scripts/data/zombie_types.gd).[/color]")
	if issues.is_empty():
		lines.append("[color=#5cc26b]Aucun problème.[/color]")
	for i in issues:
		lines.append("[color=#e8604a]• %s[/color]" % i)
	_report.text = "\n".join(lines)

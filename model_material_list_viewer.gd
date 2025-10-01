@tool
extends Window

var _resource_previewer : EditorResourcePreview
var _show_hierachical : bool = false
var _selected_scene : Node

var _open_resource_callback : Callable
var _plugin_script_instance : Node

@onready var _tree_view : Tree = $Control/MarginContainer/VBoxContainer/ScrollContainer/tree_view

var _autoclose : bool = true
var _hide_disabled : bool = true

func _ready() -> void:
	move_to_center()
	$Control/MarginContainer/VBoxContainer/options/hierachical.toggled.connect(_toggle_hierarchical)
	$Control/MarginContainer/VBoxContainer/options/autoclose.toggled.connect(func(state : bool): _autoclose = state)
	$Control/MarginContainer/VBoxContainer/options/hide_disabled.toggled.connect(func(state : bool): _hide_disabled = state; _build_tree())
	_tree_view.item_activated.connect(func(): var _item = _tree_view.get_selected(); if _item: if _item.get_metadata(0) != null: _open_resource_callback.call(_item.get_metadata(0)["material_resource"]); if _autoclose: close_requested.emit())
	focus_exited.connect(func(): close_requested.emit())
	
func initialise(scene_to_list : Node) -> void:
	_selected_scene = scene_to_list
	_build_list()
	_build_tree()
	
	if _get_children_of_types_recursive(_selected_scene, ["MeshInstance3D"]).size() > 5:
		$Control/MarginContainer/VBoxContainer/options/hierachical.button_pressed = true

func _toggle_hierarchical(state : bool) -> void:
	_show_hierachical = state
	if state:
		$Control/MarginContainer/VBoxContainer/ScrollContainer/list_view.visible = false
		$Control/MarginContainer/VBoxContainer/ScrollContainer/tree_view.visible = true
		$Control/MarginContainer/VBoxContainer/options/hide_disabled.visible = true
	else:
		$Control/MarginContainer/VBoxContainer/ScrollContainer/list_view.visible = true
		$Control/MarginContainer/VBoxContainer/ScrollContainer/tree_view.visible = false
		$Control/MarginContainer/VBoxContainer/options/hide_disabled.visible = false
		
func _build_list() -> void:
	var _nodes : Array[Node] = _get_children_of_types_recursive(_selected_scene, ["MeshInstance3D"])
	
	if _selected_scene is MeshInstance3D:
		_nodes.insert(0, _selected_scene)
	
	for _child : MeshInstance3D in _nodes:
		if _child.mesh.surface_get_material(0) == null:
			return
		
		var _resource : Material = _child.mesh.surface_get_material(0)
		
		var new_hbox := HBoxContainer.new()
		new_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		$Control/MarginContainer/VBoxContainer/ScrollContainer/list_view.add_child(new_hbox)
		
		var new_label := Label.new()
		new_label.text = _child.name
		new_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		new_hbox.add_child(new_label)
		
		var new_button := Button.new()
		new_button.text = _resource.resource_path.get_file()
		new_button.button_down.connect((func x(): _open_resource_callback.call(_resource); if _autoclose: close_requested.emit()))
		new_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_resource_previewer.queue_resource_preview(_resource.resource_path, self, "_receive_preview_thumbnail", {"mode":"list", "obj": new_button})
		new_hbox.add_child(new_button)
		new_button.expand_icon = true
		
func _build_tree() -> void:
	$Control/MarginContainer/VBoxContainer/ScrollContainer/tree_view.clear()
	
	var _tree_dict : Dictionary = {}
	var _children_to_check : Array[Node] = [_selected_scene]
	
	var _root_item : TreeItem = $Control/MarginContainer/VBoxContainer/ScrollContainer/tree_view.create_item()
	_root_item.set_text(0, _selected_scene.name)
	if _selected_scene is MeshInstance3D:
		if _selected_scene.mesh.surface_get_material(0) != null:
			_resource_previewer.queue_resource_preview(_selected_scene.mesh.surface_get_material(0).resource_path, self, "_receive_preview_thumbnail", {"mode": "tree", "obj": _root_item})
	else:
		_style_disable_item(_root_item)
	
	while _children_to_check.size() > 0:
		for _child in _children_to_check:
			_tree_dict.get_or_add(_child, [])
			for _child_child in _child.get_children():
				_tree_dict[_child].append(_child_child)
				_children_to_check.append(_child_child)
			_children_to_check.erase(_child)
	
	_tree_dict.erase(_selected_scene)
	
	var _tree_items : Dictionary[Node, TreeItem] = {_selected_scene: _root_item}
	
	for _node in _tree_dict:
		var _node_parent_tree_item = _tree_items[_node.get_parent()]
		
		var _new_treeitem : TreeItem = $Control/MarginContainer/VBoxContainer/ScrollContainer/tree_view.create_item(_node_parent_tree_item)
		_new_treeitem.set_text(0,_node.name)
		_new_treeitem.custom_minimum_height = 25
		_new_treeitem.set_icon_max_width(0, 25)
		
		if _node is MeshInstance3D:
			if _node.mesh.surface_get_material(0) != null:
				_resource_previewer.queue_resource_preview(_node.mesh.surface_get_material(0).resource_path, self, "_receive_preview_thumbnail", {"mode": "tree", "obj": _new_treeitem})
			_new_treeitem.set_metadata(0, {"material_resource": _node.mesh.surface_get_material(0)})
		else:
			_new_treeitem.set_metadata(0, {"material_resource": null})
			_style_disable_item(_new_treeitem)
			if _hide_disabled:
				_new_treeitem.visible = false
		
		_tree_items.get_or_add(_node, _new_treeitem)
		
func _style_disable_item(_item : TreeItem) -> void:
	_item.set_custom_color(0, Color(1.0, 1.0, 1.0, 0.4))
	_item.set_custom_bg_color(0, Color(1.0, 1.0, 1.0, 0.03))

func _receive_preview_thumbnail(path : String, preview : Texture2D, thumbnail_preview : Texture2D, userdata : Variant) -> void:
	if userdata.mode == "tree":
		if preview == null:
			userdata.obj.set_icon(0, preload("res://addons/ModelMaterialList/NodeDisabled.svg"))
		else:
			userdata.obj.set_icon(0, preview)
	elif userdata.mode == "list":
		userdata.obj.icon = preview

func _get_children_recursive(node : Node) -> Array[Node]:
	var _result : Array[Node] = []
	var _children_to_be_checked : Array[Node] = []
	
	for _child in node.get_children():
		_children_to_be_checked.append(_child)
	
	while _children_to_be_checked.size() > 0:
		var _child_to_check : Node = _children_to_be_checked[0]
		for _subchild in _child_to_check.get_children():
			_children_to_be_checked.append(_subchild)
		
		_result.append(_child_to_check)
		_children_to_be_checked.erase(_child_to_check)
	
	return _result

func _get_children_of_types_recursive(node : Node, types : Array[String]) -> Array[Node]:
	var result : Array[Node] = []
	
	for child in _get_children_recursive(node):
		if child.get_class() in types:
			result.append(child)
	
	return result

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.keycode == KEY_ESCAPE:
			close_requested.emit()

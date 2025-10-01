@tool
extends EditorPlugin

var model_material_list_viewer_button : Button

var viewer_instance : Window
var viewer_scene : PackedScene = preload("res://addons/ModelMaterialList/model_material_list_viewer.tscn")

var _previous_selection : Array[Node]

func _enable_plugin() -> void:
	# Add autoloads here.
	pass


func _disable_plugin() -> void:
	# Remove autoloads here.
	pass


func _enter_tree() -> void:
	model_material_list_viewer_button = Button.new()
	model_material_list_viewer_button.text = "View material list"
	model_material_list_viewer_button.flat = true
	model_material_list_viewer_button.button_down.connect(_open_viewer)
	add_control_to_container(EditorPlugin.CONTAINER_SPATIAL_EDITOR_MENU, model_material_list_viewer_button)

func _process(delta: float) -> void:
	var _current_selection : Array[Node] = EditorInterface.get_selection().get_selected_nodes()
	
	if _previous_selection != _current_selection:
		model_material_list_viewer_button.visible = _get_first_selected_scene() != null
	
	_previous_selection = _current_selection

func _is_node_selected_scene(_node : Node) -> bool:
	return false

func _get_first_selected_scene_root() -> Node:
	for _node in EditorInterface.get_selection().get_selected_nodes():
		if _node_has_material_property(_node) or _node_has_at_least_one_mesh_instance_child(_node):
			return _node
	return null

func _get_first_selected_scene() -> Node: ##Returns the first scene in the editor selection that contains nodes which posess over the "material" property
	for _node in EditorInterface.get_selection().get_selected_nodes():
		if _node_has_material_property(_node) or _node_has_at_least_one_mesh_instance_child(_node):
			return _node
	return null

func _node_has_at_least_one_mesh_instance_child(_node) -> bool: ##Despite the name, returns true when the node has at least one child which posesses over a material property; this means MeshInstance3Ds, but also Node2Ds and Controls
	for _child : Node in _get_children_recursive(_node):
		if _node_has_material_property(_child):
			return true
	return false

func _node_has_material_property(_node : Node) -> bool:
	return _node is MeshInstance3D or _node is MeshInstance2D or _node is Sprite2D

func _exit_tree() -> void:
	remove_control_from_container(EditorPlugin.CONTAINER_SPATIAL_EDITOR_MENU, model_material_list_viewer_button)

func _open_viewer() -> void:
	viewer_instance = viewer_scene.instantiate()
	viewer_instance.close_requested.connect(_close_viewer)
	add_child(viewer_instance)
	viewer_instance._resource_previewer = EditorInterface.get_resource_previewer()
	viewer_instance._selected_scene = _get_first_selected_scene()
	viewer_instance._open_resource_callback = _edit_resource
	viewer_instance.initialise(_get_first_selected_scene())

func _edit_resource(_resource : Resource) -> void:
	EditorInterface.edit_resource(_resource)

func _close_viewer() -> void:
	viewer_instance.queue_free()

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

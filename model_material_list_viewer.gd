@tool
extends Window

var _resource_previewer : EditorResourcePreview
var _show_hierachical : bool = false
var _selected_scene : Node

var _open_resource_callback : Callable
var _plugin_script_instance : Node

func _ready() -> void:
	move_to_center()
	$Control/MarginContainer/VBoxContainer/options/hierachical.toggled.connect(_toggle_hierarchical)

func initialise(scene_to_list : Node) -> void:
	_selected_scene = scene_to_list
	_build_list()
	_build_tree()

func _toggle_hierarchical(state : bool) -> void:
	_show_hierachical = state
	if state:
		$Control/MarginContainer/VBoxContainer/ScrollContainer/list_view.visible = false
		$Control/MarginContainer/VBoxContainer/ScrollContainer/tree_view.visible = true
	else:
		$Control/MarginContainer/VBoxContainer/ScrollContainer/list_view.visible = true
		$Control/MarginContainer/VBoxContainer/ScrollContainer/tree_view.visible = false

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
		new_button.button_down.connect((func x(): _open_resource_callback.call(_resource); close_requested.emit()))
		new_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_resource_previewer.queue_resource_preview(_resource.resource_path, self, "_receive_preview_thumbnail", {"mode":"list", "obj": new_button})
		new_hbox.add_child(new_button)
		new_button.expand_icon = true
		
func _build_tree() -> void:
	pass

func _receive_preview_thumbnail(path : String, preview : Texture2D, thumbnail_preview : Texture2D, userdata : Variant) -> void:
	if userdata.mode == "tree":
		pass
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

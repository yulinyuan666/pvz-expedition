extends RefCounted

const IDLE_SCALE := "IdleRate/scale"
# Each character scene shares its graph. AnimationTree parameters remain per instance.
static var prepared_graphs: Dictionary = {}


static func install(tree: AnimationTree) -> Array[String]:
	var original := tree.tree_root
	if not prepared_graphs.has(original):
		var paths: Array[String] = []
		var graph := wrap_idle_nodes(original.duplicate(true), "parameters/", paths) as AnimationRootNode
		prepared_graphs[original] = {"graph": graph, "paths": paths}
	var prepared: Dictionary = prepared_graphs[original]
	if prepared.paths.is_empty():
		return prepared.paths

	var authored_values := {}
	for property in tree.get_property_list():
		var parameter: String = property.name
		if parameter.begins_with("parameters/") and property.usage & PROPERTY_USAGE_STORAGE and property.type in [TYPE_FLOAT, TYPE_INT, TYPE_BOOL]:
			authored_values[parameter] = tree.get(parameter)

	tree.tree_root = prepared.graph
	for parameter in authored_values:
		tree.set(parameter, authored_values[parameter])
	return prepared.paths


static func wrap_idle_nodes(node: AnimationNode, path: String, paths: Array[String]) -> AnimationNode:
	if node is AnimationNodeAnimation and is_idle_clip(node.animation):
		var wrapper := AnimationNodeBlendTree.new()
		wrapper.add_node("IdleClip", node, Vector2.ZERO)
		wrapper.add_node("IdleRate", AnimationNodeTimeScale.new(), Vector2(200, 0))
		wrapper.connect_node("IdleRate", 0, "IdleClip")
		wrapper.connect_node("output", 0, "IdleRate")
		paths.append(path + IDLE_SCALE)
		return wrapper
	if node is AnimationNodeBlendTree:
		var connections: Array = node.get("node_connections")
		var replaced := {}
		for child_name in node.get_node_list():
			if child_name == &"output":
				continue
			var child: AnimationNode = node.get_node(child_name)
			var wrapped := wrap_idle_nodes(child, path + String(child_name) + "/", paths)
			if wrapped != child:
				var position: Vector2 = node.get_node_position(child_name)
				node.remove_node(child_name)
				node.add_node(child_name, wrapped, position)
				replaced[child_name] = true
		for i in range(0, connections.size(), 3):
			if replaced.has(connections[i]) or replaced.has(connections[i + 2]):
				node.connect_node(connections[i], connections[i + 1], connections[i + 2])
	elif node is AnimationNodeStateMachine:
		for child_name in node.get_node_list():
			if child_name in [&"Start", &"End"]:
				continue
			var child: AnimationNode = node.get_node(child_name)
			var wrapped := wrap_idle_nodes(child, path + String(child_name) + "/", paths)
			if wrapped != child:
				node.replace_node(child_name, wrapped)
	return node


static func is_idle_clip(animation: StringName) -> bool:
	var name := String(animation).to_lower()
	return "idle" in name or name.ends_with("sleep") or name in ["wallnut_face", "potatomine_armed", "potatomine_light"]

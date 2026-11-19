class_name Components
## Helpers to find component nodes on any entity without hard-coding paths.


## First direct child of `node` that is an instance of `type` (a script class).
static func find(node: Node, type: Variant) -> Node:
	if node == null:
		return null
	for child in node.get_children():
		if is_instance_of(child, type):
			return child
	return null

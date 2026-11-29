extends SceneTree
func _init() -> void:
	var s: Node = load("res://assets/nature/nature.glb").instantiate()
	for n in ["Pine", "Grass"]:
		var node := s.find_child(n, true, false)
		var mi: MeshInstance3D = node if node is MeshInstance3D else node.find_child("*", true, false)
		var arr := mi.mesh.surface_get_arrays(0)
		var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		print(n, " colors:", c.size(), " first:", c[0] if c.size() else null, " mid:", c[c.size() / 2] if c.size() else null)
	quit()

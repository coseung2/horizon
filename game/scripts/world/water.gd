class_name Water
extends RefCounted
## Sea plane at sea level plus one disc per lake at its own water level.

const SHADER := preload("res://shaders/water.gdshader")


static func build(gen: MapGen, parent: Node3D) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	var span := (MapGen.N - 1) * MapGen.CELL * 3.0
	var sea := MeshInstance3D.new()
	sea.name = "Sea"
	var plane := PlaneMesh.new()
	plane.size = Vector2(span, span)
	plane.subdivide_width = 96
	plane.subdivide_depth = 96
	sea.mesh = plane
	sea.material_override = mat
	sea.position.y = MapGen.SEA_LEVEL
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sea)
	for l in gen.def.lakes:
		var lake := MeshInstance3D.new()
		lake.name = "Lake"
		var disc := CylinderMesh.new()
		var r: float = l.r * 1.3 * MapGen.CELL
		disc.top_radius = r
		disc.bottom_radius = r
		disc.height = 0.01
		disc.radial_segments = 48
		disc.rings = 1
		lake.mesh = disc
		lake.material_override = mat
		var w := MapGen.cell_to_world(l.c.x, l.c.y)
		lake.position = Vector3(w.x, l.level, w.y)
		lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(lake)

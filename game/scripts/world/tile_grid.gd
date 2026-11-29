class_name TileGrid
extends MeshInstance3D
## Draws the 5×5 tile borders draped over the terrain. The owned start tile is bright; the rest
## are faint, like the tile-purchase view in Cities: Skylines.

var gen: MapGen
var owned := {MapGen.START_TILE: true}


func setup(g: MapGen) -> void:
	gen = g
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_override = mat
	rebuild()


func rebuild() -> void:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for tz in MapGen.TILES:
		for tx in MapGen.TILES:
			var t := Vector2i(tx, tz)
			var c := Color(1, 0.96, 0.7, 0.95) if owned.has(t) else Color(1, 1, 1, 0.28)
			var x0 := tx * MapGen.TILE
			var z0 := tz * MapGen.TILE
			_edge(im, c, Vector2(x0, z0), Vector2(x0 + MapGen.TILE, z0))
			_edge(im, c, Vector2(x0, z0 + MapGen.TILE), Vector2(x0 + MapGen.TILE, z0 + MapGen.TILE))
			_edge(im, c, Vector2(x0, z0), Vector2(x0, z0 + MapGen.TILE))
			_edge(im, c, Vector2(x0 + MapGen.TILE, z0), Vector2(x0 + MapGen.TILE, z0 + MapGen.TILE))
	im.surface_end()
	mesh = im


func _edge(im: ImmediateMesh, c: Color, a: Vector2, b: Vector2) -> void:
	var steps := int(a.distance_to(b) * 2.0)
	var prev := _point(a)
	for s in range(1, steps + 1):
		var p := _point(a.lerp(b, float(s) / steps))
		im.surface_set_color(c)
		im.surface_add_vertex(prev)
		im.surface_set_color(c)
		im.surface_add_vertex(p)
		prev = p


func _point(cell: Vector2) -> Vector3:
	var w := MapGen.cell_to_world(cell.x, cell.y)
	return Vector3(w.x, maxf(gen.height_at_world(w.x, w.y), MapGen.SEA_LEVEL) + 0.8, w.y)

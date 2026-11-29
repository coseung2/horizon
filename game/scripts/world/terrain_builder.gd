class_name TerrainBuilder
extends RefCounted
## Turns a MapGen heightfield into chunked meshes with biome vertex colours.

const CHUNK := 30  ## cells per chunk side (N-1 = 240 is divisible by 30)

const COLORS := {
	MapGen.Biome.WATER: Color("#b9a77f"),
	MapGen.Biome.SAND: Color("#dcc89a"),
	MapGen.Biome.GRASS: Color("#7fa452"),
	MapGen.Biome.MEADOW: Color("#98b45c"),
	MapGen.Biome.FOREST: Color("#557f3b"),
	MapGen.Biome.ROCK: Color("#8d877b"),
	MapGen.Biome.SNOW: Color("#eef1f2"),
}


static func build(gen: MapGen, parent: Node3D) -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	mat.metallic_specular = 0.15
	var colors := _vertex_colors(gen)
	var normals := _normals(gen)
	var steps := (MapGen.N - 1) / CHUNK
	for cj in steps:
		for ci in steps:
			var mi := MeshInstance3D.new()
			mi.name = "Terrain_%d_%d" % [ci, cj]
			mi.mesh = _chunk(gen, ci * CHUNK, cj * CHUNK, colors, normals)
			mi.material_override = mat
			parent.add_child(mi)


static func _vertex_colors(gen: MapGen) -> PackedColorArray:
	var out := PackedColorArray()
	out.resize(MapGen.N * MapGen.N)
	var tint := FastNoiseLite.new()
	tint.seed = gen.def.seed + 11
	tint.frequency = 1.0 / 9.0
	for j in MapGen.N:
		for i in MapGen.N:
			var k := j * MapGen.N + i
			var b: int = gen.biome[k]
			var c: Color = COLORS[b]
			var h := gen.heights[k]
			if b == MapGen.Biome.WATER:
				c = c.darkened(clampf(-h / 18.0, 0.0, 0.5))
			elif b == MapGen.Biome.GRASS or b == MapGen.Biome.MEADOW or b == MapGen.Biome.FOREST:
				c = c.lerp(COLORS[MapGen.Biome.FOREST], gen.forest[k] * 0.6)
				c = c.lerp(Color("#9a9466"), smoothstep(70.0, 125.0, h) * 0.6)
			var slope := gen.slope_at(i, j)
			c = c.lerp(COLORS[MapGen.Biome.ROCK], smoothstep(0.45, 0.75, slope) * 0.7)
			var n := tint.get_noise_2d(i, j) * 0.07
			out[k] = Color(c.r + n, c.g + n * 1.2, c.b + n * 0.6)
	# Soften biome edges with one box-blur pass.
	var soft := out.duplicate()
	for j in range(1, MapGen.N - 1):
		for i in range(1, MapGen.N - 1):
			var k := j * MapGen.N + i
			var s := out[k] * 4.0 + out[k - 1] + out[k + 1] + out[k - MapGen.N] + out[k + MapGen.N]
			soft[k] = s / 8.0
	return soft


static func _normals(gen: MapGen) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(MapGen.N * MapGen.N)
	var n := MapGen.N
	for j in n:
		for i in n:
			var l := gen.heights[j * n + maxi(i - 1, 0)]
			var r := gen.heights[j * n + mini(i + 1, n - 1)]
			var u := gen.heights[maxi(j - 1, 0) * n + i]
			var d := gen.heights[mini(j + 1, n - 1) * n + i]
			out[j * n + i] = Vector3(l - r, 2.0 * MapGen.CELL, u - d).normalized()
	return out


static func _chunk(gen: MapGen, i0: int, j0: int, colors: PackedColorArray, normals: PackedVector3Array) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var side := CHUNK + 1
	for j in side:
		for i in side:
			var gi := i0 + i
			var gj := j0 + j
			var k := gj * MapGen.N + gi
			var w := MapGen.cell_to_world(gi - MapGen.BORDER, gj - MapGen.BORDER)
			verts.append(Vector3(w.x, gen.heights[k], w.y))
			norms.append(normals[k])
			cols.append(colors[k])
	for j in CHUNK:
		for i in CHUNK:
			var a := j * side + i
			var b := a + 1
			var c := a + side
			var d := c + 1
			idx.append_array([a, b, c, b, d, c])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh

class_name Vegetation
extends RefCounted
## Scatters the Blender nature kit over the map with MultiMeshes, split into regions so the
## camera frustum can cull them. Placement follows MapGen's forest and biome layers, so what you
## see matches the resource map that comes in stage 2.

const KIT := "res://assets/nature/nature.glb"
const REGION := 40  ## cells per region side (visibility range is measured from each region centre)
const FOLIAGE := preload("res://shaders/foliage.gdshader")

const FLOWER_COLORS := [Color("#f4d35e"), Color("#ee6c7a"), Color("#f7f7f2"), Color("#b38df0"), Color("#ff9f43"), Color("#7ec8e3")]

## type -> {sway, range}; range 0 means always drawn.
const TYPES := {
	"Pine": {"sway": 1.0, "range": 0.0},
	"Broadleaf": {"sway": 1.0, "range": 0.0},
	"Bush": {"sway": 6.0, "range": 1000.0},
	"Rock": {"sway": 0.0, "range": 1200.0},
	"Grass": {"sway": 60.0, "range": 460.0},
	"Flower": {"sway": 60.0, "range": 420.0},
}


static func build(gen: MapGen, parent: Node3D) -> Dictionary:
	var meshes := _load_kit()
	var mats := {}
	for t in TYPES:
		var m := ShaderMaterial.new()
		m.shader = FOLIAGE
		m.set_shader_parameter("sway", TYPES[t].sway)
		mats[t] = m
	var rng := RandomNumberGenerator.new()
	rng.seed = gen.def.seed + 99
	var steps := ceili(float(MapGen.N - 1) / REGION)
	var counts := {}
	for rj in steps:
		for ri in steps:
			var buckets := {}
			for t in TYPES:
				buckets[t] = []
			_scatter(gen, rng, ri * REGION, rj * REGION, buckets)
			for t in buckets:
				var items: Array = buckets[t]
				if items.is_empty():
					continue
				counts[t] = counts.get(t, 0) + items.size()
				var centre := MapGen.cell_to_world(ri * REGION + REGION * 0.5 - MapGen.BORDER, rj * REGION + REGION * 0.5 - MapGen.BORDER)
				var node := _multimesh(t, meshes[t], mats[t], items, Vector3(centre.x, 0.0, centre.y))
				parent.add_child(node)
	return counts


static func _load_kit() -> Dictionary:
	var scene: Node = load(KIT).instantiate()
	var out := {}
	for t in TYPES:
		var node := scene.find_child(t, true, false)
		var mi: MeshInstance3D = node if node is MeshInstance3D else node.find_child("*", true, false)
		out[t] = mi.mesh
	scene.free()
	return out


static func _scatter(gen: MapGen, rng: RandomNumberGenerator, i0: int, j0: int, buckets: Dictionary) -> void:
	for j in range(j0, mini(j0 + REGION, MapGen.N - 1)):
		for i in range(i0, mini(i0 + REGION, MapGen.N - 1)):
			var k := j * MapGen.N + i
			var b: int = gen.biome[k]
			if b == MapGen.Biome.WATER or b == MapGen.Biome.SNOW:
				continue
			var f := gen.forest[k]
			var h := gen.heights[k]
			var cx := float(i - MapGen.BORDER)
			var cz := float(j - MapGen.BORDER)
			var near := gen.in_map(cx, cz) or Vector2(cx, cz).distance_to(Vector2(MapGen.MAP, MapGen.MAP) * 0.5) < MapGen.MAP * 0.62
			if b == MapGen.Biome.ROCK:
				if rng.randf() < 0.18:
					_add(gen, rng, buckets.Rock, cx, cz, rng.randf_range(1.2, 3.4), Color(0, 0, 0, rng.randf()))
				continue
			if b == MapGen.Biome.SAND:
				if rng.randf() < 0.03:
					_add(gen, rng, buckets.Rock, cx, cz, rng.randf_range(0.5, 1.2), Color(0, 0, 0, rng.randf()))
				continue
			if f > 0.12:
				var n := int(f * 2.6 + rng.randf())
				for _q in n:
					var pine := h > 55.0 or rng.randf() < 0.35
					var t := "Pine" if pine else "Broadleaf"
					_add(gen, rng, buckets[t], cx, cz, rng.randf_range(0.75, 1.35), Color(0, 0, 0, rng.randf()))
				if f < 0.45 and rng.randf() < 0.35:
					_add(gen, rng, buckets.Bush, cx, cz, rng.randf_range(0.7, 1.4), Color(0, 0, 0, rng.randf()))
				continue
			if rng.randf() < 0.025:
				_add(gen, rng, buckets.Bush, cx, cz, rng.randf_range(0.7, 1.3), Color(0, 0, 0, rng.randf()))
			if rng.randf() < 0.01:
				_add(gen, rng, buckets.Broadleaf, cx, cz, rng.randf_range(0.8, 1.2), Color(0, 0, 0, rng.randf()))
			if not near:
				continue
			for _q in rng.randi_range(0, 3):
				_add(gen, rng, buckets.Grass, cx, cz, rng.randf_range(1.6, 3.0), Color(0, 0, 0, rng.randf()))
			if b == MapGen.Biome.MEADOW:
				var c: Color = FLOWER_COLORS[rng.randi() % FLOWER_COLORS.size()]
				for _q in rng.randi_range(2, 7):
					_add(gen, rng, buckets.Flower, cx, cz, rng.randf_range(2.2, 3.4), Color(c.r, c.g, c.b, rng.randf()))


static func _add(gen: MapGen, rng: RandomNumberGenerator, list: Array, cx: float, cz: float, scale: float, custom: Color) -> void:
	var w := MapGen.cell_to_world(cx + rng.randf(), cz + rng.randf())
	var y := gen.height_at_world(w.x, w.y) - 0.05
	var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * scale)
	list.append([Transform3D(basis, Vector3(w.x, y, w.y)), custom])


static func _multimesh(t: String, mesh: Mesh, mat: Material, items: Array, origin: Vector3) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	# The Compatibility renderer multiplies COLOR by the instance colour, so always provide one.
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = items.size()
	for n in items.size():
		var xf: Transform3D = items[n][0]
		xf.origin -= origin
		mm.set_instance_transform(n, xf)
		mm.set_instance_custom_data(n, items[n][1])
		mm.set_instance_color(n, Color.WHITE)
	var inst := MultiMeshInstance3D.new()
	inst.name = t
	inst.multimesh = mm
	inst.position = origin
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if t in ["Pine", "Broadleaf", "Rock"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if TYPES[t].range > 0.0:
		inst.visibility_range_end = TYPES[t].range
		inst.visibility_range_end_margin = 40.0
	return inst

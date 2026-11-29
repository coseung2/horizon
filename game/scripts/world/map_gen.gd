class_name MapGen
extends RefCounted
## Deterministic continent generator. One map = 5×5 purchasable tiles of 32×32 cells (8 m each).
## A border ring of BORDER cells around the map is generated too so the world never ends in a
## cliff; it is scenery only. There is no river splitting the map.

const CELL := 8.0            ## metres per cell
const TILE := 32             ## cells per tile side
const TILES := 5             ## tiles per map side
const MAP := TILE * TILES    ## 160 cells
const BORDER := 40           ## scenery cells beyond each edge
const N := MAP + BORDER * 2 + 1  ## vertices per side
const SEA_LEVEL := 0.0
const START_TILE := Vector2i(2, 2)

enum Biome { WATER, SAND, GRASS, MEADOW, FOREST, ROCK, SNOW }

var map_id: String
var def: Dictionary
var heights := PackedFloat32Array()   ## N×N vertex heights
var forest := PackedFloat32Array()    ## N×N forest density 0..1
var water_level := PackedFloat32Array()  ## N×N: water surface (sea 0, lake level) or -INF if dry
var biome := PackedByteArray()        ## N×N

var _hills := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _ridge := FastNoiseLite.new()
var _coast := FastNoiseLite.new()
var _wood := FastNoiseLite.new()


func _init(id: String = "green_basin") -> void:
	map_id = id
	def = MapDefs.get_map(id)
	var s: int = def.seed
	_setup(_hills, s, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 1.0 / 70.0, 4)
	_setup(_detail, s + 1, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 1.0 / 12.0, 2)
	_setup(_ridge, s + 2, FastNoiseLite.TYPE_SIMPLEX, 1.0 / 40.0, 5)
	_ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_setup(_coast, s + 3, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 1.0 / 30.0, 3)
	_setup(_wood, s + 4, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 1.0 / 26.0, 3)
	generate()


static func _setup(n: FastNoiseLite, seed: int, type: int, freq: float, octaves: int) -> void:
	n.seed = seed
	n.noise_type = type
	n.frequency = freq
	n.fractal_octaves = octaves


func generate() -> void:
	var count := N * N
	heights.resize(count)
	forest.resize(count)
	water_level.resize(count)
	biome.resize(count)
	for j in N:
		for i in N:
			var cx := float(i - BORDER)
			var cz := float(j - BORDER)
			heights[j * N + i] = _height(cx, cz)
	for j in N:
		for i in N:
			_classify(i, j)


## Height in metres at a cell coordinate (cell 0,0 is the map's north-west corner).
func _height(x: float, z: float) -> float:
	var h: float = def.base_height
	h += (_hills.get_noise_2d(x, z) * 0.5 + 0.5) * def.hill_height
	h += _detail.get_noise_2d(x, z) * 1.2
	for m in def.mountains:
		var d: float = Vector2(x, z).distance_to(m.c) / m.r
		if d < 1.6:
			var mask := 1.0 - smoothstep(0.0, 1.6, d)
			var r := _ridge.get_noise_2d(x, z) * 0.5 + 0.5
			h += m.h * mask * mask * (0.55 + 0.45 * r)
	# Coast: distance inland from each sea edge, wobbled so bays form.
	var inland := INF
	var wob := _coast.get_noise_2d(x, z) * 14.0
	for e in def.coast_edges:
		match e:
			"west": inland = min(inland, x - 8.0 + wob)
			"north": inland = min(inland, z - 8.0 + wob)
			"east": inland = min(inland, MAP - x - 8.0 + wob)
			"south": inland = min(inland, MAP - z - 8.0 + wob)
	if inland < INF:
		var land := smoothstep(-6.0, 14.0, inland)
		h = lerpf(-14.0, h, land)
	# Start tile: gently rolling and buildable.
	var lo := Vector2(START_TILE * TILE)
	var hi := lo + Vector2(TILE, TILE)
	var out := Vector2(maxf(lo.x - x, maxf(0.0, x - hi.x)), maxf(lo.y - z, maxf(0.0, z - hi.y))).length()
	var w := 1.0 - smoothstep(0.0, 22.0, out)
	h = lerpf(h, def.base_height + 2.0 + _hills.get_noise_2d(x, z) * 2.5, w * 0.92)
	# Lakes: bowls carved below their water level.
	for l in def.lakes:
		var d: float = Vector2(x, z).distance_to(l.c) / l.r
		if d < 1.5:
			var bowl: float = l.level - 5.0 * (1.0 - d * d)
			var t := smoothstep(0.75, 1.5, d)
			h = lerpf(minf(h, bowl), h, t)
	return h


func _classify(i: int, j: int) -> void:
	var k := j * N + i
	var h := heights[k]
	var x := float(i - BORDER)
	var z := float(j - BORDER)
	var wl := -INF
	if h < SEA_LEVEL:
		wl = SEA_LEVEL
	for l in def.lakes:
		if Vector2(x, z).distance_to(l.c) < l.r * 1.25 and h < l.level:
			wl = l.level
	water_level[k] = wl
	var slope := slope_at(i, j)
	var b := Biome.GRASS
	if wl > -INF:
		b = Biome.WATER
	elif h < (wl if wl > -INF else SEA_LEVEL) + 1.6 and h < 2.2:
		b = Biome.SAND
	elif h > 135.0:
		b = Biome.SNOW
	elif slope > 0.75:
		b = Biome.ROCK
	var f := 0.0
	if b == Biome.GRASS:
		var n := _wood.get_noise_2d(x, z) * 0.5 + 0.5
		var cover: float = def.forest_cover
		f = smoothstep(1.0 - cover, 1.0 - cover + 0.22, n)
		f *= 1.0 - smoothstep(95.0, 125.0, h)
		if in_start_tile(x, z):
			f *= 0.25
		if f > 0.35:
			b = Biome.FOREST
		elif _detail.get_noise_2d(x * 0.5, z * 0.5) > 0.35:
			b = Biome.MEADOW
	forest[k] = f
	biome[k] = b


func slope_at(i: int, j: int) -> float:
	var a := heights[j * N + clampi(i + 1, 0, N - 1)] - heights[j * N + clampi(i - 1, 0, N - 1)]
	var b := heights[clampi(j + 1, 0, N - 1) * N + i] - heights[clampi(j - 1, 0, N - 1) * N + i]
	return Vector2(a, b).length() / (2.0 * CELL)


func in_start_tile(x: float, z: float) -> bool:
	var lo := Vector2(START_TILE * TILE)
	return x >= lo.x and z >= lo.y and x < lo.x + TILE and z < lo.y + TILE


func in_map(x: float, z: float) -> bool:
	return x >= 0.0 and z >= 0.0 and x < MAP and z < MAP


## Vertex index for a cell coordinate, or -1 if outside the generated area.
func index(cx: int, cz: int) -> int:
	var i := cx + BORDER
	var j := cz + BORDER
	if i < 0 or j < 0 or i >= N or j >= N:
		return -1
	return j * N + i


## World position (metres) of a cell corner. World origin is the map centre.
static func cell_to_world(cx: float, cz: float) -> Vector2:
	return Vector2((cx - MAP * 0.5) * CELL, (cz - MAP * 0.5) * CELL)


static func world_to_cell(wx: float, wz: float) -> Vector2:
	return Vector2(wx / CELL + MAP * 0.5, wz / CELL + MAP * 0.5)


## Bilinear terrain height at a world position.
func height_at_world(wx: float, wz: float) -> float:
	var c := world_to_cell(wx, wz) + Vector2(BORDER, BORDER)
	var i := clampf(c.x, 0.0, N - 1.001)
	var j := clampf(c.y, 0.0, N - 1.001)
	var i0 := int(i)
	var j0 := int(j)
	var fx := i - i0
	var fz := j - j0
	var h00 := heights[j0 * N + i0]
	var h10 := heights[j0 * N + i0 + 1]
	var h01 := heights[(j0 + 1) * N + i0]
	var h11 := heights[(j0 + 1) * N + i0 + 1]
	return lerpf(lerpf(h00, h10, fx), lerpf(h01, h11, fx), fz)


func biome_at_cell(cx: int, cz: int) -> int:
	var k := index(cx, cz)
	return Biome.WATER if k < 0 else biome[k]

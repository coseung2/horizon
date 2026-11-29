extends SceneTree
## Headless tests: godot --headless --path game -s res://tests/run_tests.gd

var failures := 0


func _init() -> void:
	var gen := MapGen.new("green_basin")
	_deterministic(gen)
	_start_tile_buildable(gen)
	_no_river_splits_land(gen)
	_coasts(gen)
	_lakes(gen)
	print("TESTS %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures else 0)


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func _deterministic(gen: MapGen) -> void:
	var again := MapGen.new("green_basin")
	check(gen.heights == again.heights and gen.biome == again.biome, "same map id gives identical terrain")


func _start_tile_buildable(gen: MapGen) -> void:
	var lo := MapGen.START_TILE * MapGen.TILE
	var water := 0
	var steep := 0
	for z in range(lo.y, lo.y + MapGen.TILE):
		for x in range(lo.x, lo.x + MapGen.TILE):
			var k := gen.index(x, z)
			if gen.biome[k] == MapGen.Biome.WATER:
				water += 1
			if gen.slope_at(x + MapGen.BORDER, z + MapGen.BORDER) > 0.2:
				steep += 1
	check(water == 0, "start tile has no water (got %d cells)" % water)
	check(steep == 0, "start tile is gently sloped (got %d steep cells)" % steep)


## Flood-fill dry land from the start tile: almost all dry map cells must be reachable,
## so no river or channel cuts the map in two.
func _no_river_splits_land(gen: MapGen) -> void:
	var seen := {}
	var start := MapGen.START_TILE * MapGen.TILE + Vector2i(16, 16)
	var queue := [start]
	seen[start] = true
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n) or not gen.in_map(n.x, n.y):
				continue
			if gen.biome_at_cell(n.x, n.y) == MapGen.Biome.WATER:
				continue
			seen[n] = true
			queue.append(n)
	var dry := 0
	for z in MapGen.MAP:
		for x in MapGen.MAP:
			if gen.biome_at_cell(x, z) != MapGen.Biome.WATER:
				dry += 1
	var share := float(seen.size()) / dry
	check(share > 0.97, "dry land is one connected continent (%.1f%% reachable)" % (share * 100.0))


func _coasts(gen: MapGen) -> void:
	var west := 0
	var north := 0
	for n in MapGen.MAP:
		west += int(gen.biome_at_cell(0, n) == MapGen.Biome.WATER)
		north += int(gen.biome_at_cell(n, 0) == MapGen.Biome.WATER)
	check(west > MapGen.MAP * 0.8, "west edge is mostly sea (%d/%d)" % [west, MapGen.MAP])
	check(north > MapGen.MAP * 0.8, "north edge is mostly sea (%d/%d)" % [north, MapGen.MAP])
	check(gen.biome_at_cell(159, 80) != MapGen.Biome.WATER, "east edge continues as land")
	check(gen.biome_at_cell(80, 159) != MapGen.Biome.WATER, "south edge continues as land")


func _lakes(gen: MapGen) -> void:
	for l in gen.def.lakes:
		var c: Vector2 = l.c
		check(gen.biome_at_cell(int(c.x), int(c.y)) == MapGen.Biome.WATER, "lake at %s holds water" % c)

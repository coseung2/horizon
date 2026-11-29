class_name MapDefs
extends RefCounted
## Hand-tuned parameters for each playable map. The generator turns one of these plus its seed
## into the same terrain every time, so maps are never saved, only their id.

const MAPS := {
	"green_basin": {
		"name": "Green Basin",
		"seed": 20261129,
		"base_height": 10.0,
		"hill_height": 22.0,
		# Sea comes in from these edges (west, north). East and south continue as continent.
		"coast_edges": ["west", "north"],
		# Mountains: centre in map cells, radius in cells, peak height in metres.
		"mountains": [
			{"c": Vector2(150, 150), "r": 55.0, "h": 170.0},
			{"c": Vector2(30, 150), "r": 30.0, "h": 70.0},
		],
		# Lakes: centre, radius in cells, water level in metres. Never inside the start tile.
		"lakes": [
			{"c": Vector2(34, 104), "r": 11.0, "level": 7.0},
			{"c": Vector2(124, 58), "r": 9.0, "level": 9.0},
		],
		"forest_cover": 0.5,
	},
}


static func get_map(id: String) -> Dictionary:
	return MAPS[id]

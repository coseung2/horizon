extends Node3D
## Stage 1 world: generated continent, water, vegetation, tile grid, camera and debug HUD.

@export var map_id := "green_basin"


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	var gen := MapGen.new(map_id)
	var t_gen := Time.get_ticks_msec() - t0
	_environment()
	var world := Node3D.new()
	world.name = "World"
	add_child(world)
	TerrainBuilder.build(gen, world)
	Water.build(gen, world)
	var counts := Vegetation.build(gen, world)
	var grid := TileGrid.new()
	grid.name = "TileGrid"
	world.add_child(grid)
	grid.setup(gen)
	var rig := RtsCamera.new()
	rig.name = "CameraRig"
	add_child(rig)
	rig.setup(gen)
	var hud := DebugHud.new()
	add_child(hud)
	hud.setup(gen, rig, counts)
	print("Horizon stage1 ok: gen %d ms, total %d ms, vegetation %s" % [t_gen, Time.get_ticks_msec() - t0, counts])


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#3f7fc4")
	sky_mat.sky_horizon_color = Color("#bcd6e6")
	sky_mat.ground_horizon_color = Color("#bcd6e6")
	sky_mat.ground_bottom_color = Color("#5a6f7a")
	sky_mat.sun_angle_max = 20.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.08
	env.fog_enabled = true
	env.fog_light_color = Color("#c4d8e4")
	env.fog_density = 0.00018
	env.fog_sky_affect = 0.3
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-42, -35, 0)
	sun.light_color = Color("#fff3df")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 900.0
	add_child(sun)

extends Node3D
## 0단계 자리 표시 장면. 1단계에서 대륙 지형 생성기로 바뀐다.

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)

	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200, 200)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#7fa65a")
	ground.material_override = mat
	add_child(ground)

	var cam := Camera3D.new()
	cam.position = Vector3(0, 60, 80)
	add_child(cam)
	cam.look_at(Vector3.ZERO)
	print("Horizon boot ok")

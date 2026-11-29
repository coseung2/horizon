class_name RtsCamera
extends Node3D
## City-builder camera: a pivot that slides over the terrain with a camera on a boom.
## WASD/arrows pan, Q/E rotate, wheel zooms, right-drag rotates and tilts, middle-drag pans.

@export var min_distance := 25.0
@export var max_distance := 1400.0
@export var pan_speed := 0.9        ## fraction of the view distance per second
@export var rotate_speed := 1.6     ## radians per second for Q/E

var gen: MapGen
var yaw := deg_to_rad(-30.0)
var pitch := deg_to_rad(-48.0)
var distance := 420.0
var _target_distance := 420.0
var _target := Vector3.ZERO
var cam := Camera3D.new()


func setup(g: MapGen) -> void:
	gen = g
	cam.near = 0.5
	cam.far = 9000.0
	cam.fov = 50.0
	add_child(cam)
	_apply(1.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_target_distance = maxf(min_distance, _target_distance * 0.88)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_target_distance = minf(max_distance, _target_distance / 0.88)
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			yaw -= event.relative.x * 0.005
			pitch = clampf(pitch - event.relative.y * 0.004, deg_to_rad(-85.0), deg_to_rad(-12.0))
		elif event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			var right := Vector3(cos(yaw), 0, -sin(yaw))
			var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
			var k := distance * 0.0016
			_target += (-right * event.relative.x + fwd * event.relative.y) * k


func _process(delta: float) -> void:
	var move := Vector2(
		Input.get_axis(&"ui_left", &"ui_right") + _key(KEY_D) - _key(KEY_A),
		Input.get_axis(&"ui_up", &"ui_down") + _key(KEY_S) - _key(KEY_W))
	if move != Vector2.ZERO:
		move = move.limit_length(1.0)
		var right := Vector3(cos(yaw), 0, -sin(yaw))
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		_target += (right * move.x - fwd * move.y) * distance * pan_speed * delta
	yaw += (_key(KEY_Q) - _key(KEY_E)) * rotate_speed * delta
	_apply(delta)


func _key(k: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(k) else 0.0


func _apply(delta: float) -> void:
	var half := MapGen.MAP * 0.5 * MapGen.CELL
	_target.x = clampf(_target.x, -half, half)
	_target.z = clampf(_target.z, -half, half)
	distance = lerpf(distance, _target_distance, 1.0 - exp(-10.0 * delta))
	var ground := maxf(gen.height_at_world(_target.x, _target.z), MapGen.SEA_LEVEL)
	_target.y = lerpf(_target.y, ground, 1.0 - exp(-6.0 * delta))
	position = _target
	var offset := Vector3(0, 0, distance).rotated(Vector3.RIGHT, pitch).rotated(Vector3.UP, yaw)
	var p := _target + offset
	var floor_y := maxf(gen.height_at_world(p.x, p.z), MapGen.SEA_LEVEL) + 6.0
	if p.y < floor_y:
		p.y = floor_y
	cam.global_position = p
	cam.look_at(_target, Vector3.UP)


## Point on the terrain under a screen position, or null.
func ground_under(screen: Vector2) -> Variant:
	var o := cam.project_ray_origin(screen)
	var d := cam.project_ray_normal(screen)
	var t := 0.0
	var step := 4.0
	while t < cam.far:
		var p := o + d * t
		var g := maxf(gen.height_at_world(p.x, p.z), MapGen.SEA_LEVEL)
		if p.y <= g:
			return p
		t += step
		step = minf(step * 1.04, 24.0)
	return null

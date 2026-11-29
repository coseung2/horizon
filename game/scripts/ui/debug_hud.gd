class_name DebugHud
extends CanvasLayer
## Top-left readout: map, frame rate, draw calls, and what is under the cursor.

const BIOME_NAMES := ["물", "모래", "초원", "꽃밭", "숲", "바위", "눈"]

var gen: MapGen
var rig: RtsCamera
var label := Label.new()
var counts := {}


func setup(g: MapGen, camera: RtsCamera, veg_counts: Dictionary) -> void:
	gen = g
	rig = camera
	counts = veg_counts
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.1, 0.72)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)
	label.add_theme_font_size_override("font_size", 15)
	panel.add_child(label)
	add_child(panel)


func _process(_delta: float) -> void:
	var lines := PackedStringArray()
	lines.append("%s  ·  seed %d" % [gen.def.name, gen.def.seed])
	lines.append("%d fps  ·  draw %d  ·  tris %dk" % [
		Engine.get_frames_per_second(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	var hit: Variant = rig.ground_under(get_viewport().get_mouse_position())
	if hit != null:
		var c := MapGen.world_to_cell(hit.x, hit.z)
		var ci := Vector2i(floori(c.x), floori(c.y))
		var b := gen.biome_at_cell(ci.x, ci.y)
		var where := "시작 타일" if gen.in_start_tile(ci.x, ci.y) else ("타일 %d,%d" % [ci.x / MapGen.TILE, ci.y / MapGen.TILE] if gen.in_map(ci.x, ci.y) else "맵 밖")
		var k := gen.index(ci.x, ci.y)
		var f := gen.forest[k] if k >= 0 else 0.0
		lines.append("칸 %d,%d  ·  %s  ·  %s  ·  높이 %.1fm  ·  숲 %d%%" % [ci.x, ci.y, where, BIOME_NAMES[b], hit.y, roundi(f * 100)])
	lines.append("WASD 이동 · Q/E 회전 · 휠 확대 · 우클릭 드래그 시점")
	label.text = "\n".join(lines)

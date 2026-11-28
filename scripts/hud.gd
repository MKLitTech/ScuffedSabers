class_name Hud
extends Node3D
## Scoreboard above the track: score, combo, accuracy, multiplier and a health bar.

var vp: SubViewport
var _score: Label
var _combo: Label
var _acc: Label
var _mult: Label
var _mult_bar: ProgressBar
var _health: ProgressBar
var _health_fill: StyleBoxFlat
var _health_text: Label
var _tag: Label


func _ready() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(1024, 300)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	vp.add_child(root)
	var bg := Panel.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.016, 0.094, 0.62)
	sb.set_corner_radius_all(36)
	sb.set_border_width_all(4)
	sb.border_color = Color(0.63, 0.47, 1.0, 0.7)
	bg.add_theme_stylebox_override("panel", sb)
	root.add_child(bg)

	_label(root, "SCORE", Rect2(0, 8, 1024, 34), 26, Color("b9a6ff"))
	_score = _label(root, "0", Rect2(0, 34, 1024, 100), 84, Color.WHITE)
	_label(root, "COMBO", Rect2(20, 140, 300, 34), 26, Color("ffd34d"))
	_combo = _label(root, "0", Rect2(20, 168, 300, 80), 62, Color("ffe27a"))
	_label(root, "ACCURACY", Rect2(704, 140, 300, 34), 26, Color("8cffc8"))
	_acc = _label(root, "100%", Rect2(704, 168, 300, 80), 62, Color.WHITE)
	_mult = _label(root, "x1", Rect2(412, 146, 200, 70), 52, Color.WHITE)
	_mult_bar = ProgressBar.new()
	_mult_bar.position = Vector2(432, 214)
	_mult_bar.size = Vector2(160, 14)
	_mult_bar.show_percentage = false
	_mult_bar.max_value = 1.0
	var mb := StyleBoxFlat.new()
	mb.bg_color = Color(1, 1, 1, 0.2)
	mb.set_corner_radius_all(7)
	var mf := StyleBoxFlat.new()
	mf.bg_color = Color("ffd34d")
	mf.set_corner_radius_all(7)
	_mult_bar.add_theme_stylebox_override("background", mb)
	_mult_bar.add_theme_stylebox_override("fill", mf)
	root.add_child(_mult_bar)

	_health = ProgressBar.new()
	_health.position = Vector2(112, 250)
	_health.size = Vector2(800, 34)
	_health.show_percentage = false
	_health.max_value = 100.0
	var hb := StyleBoxFlat.new()
	hb.bg_color = Color(1, 1, 1, 0.15)
	hb.set_corner_radius_all(17)
	hb.set_border_width_all(4)
	hb.border_color = Color.WHITE
	_health_fill = StyleBoxFlat.new()
	_health_fill.set_corner_radius_all(17)
	_health.add_theme_stylebox_override("background", hb)
	_health.add_theme_stylebox_override("fill", _health_fill)
	root.add_child(_health)
	_health_text = _label(root, "60%", Rect2(112, 248, 800, 38), 26, Color.WHITE)
	_tag = _label(root, "", Rect2(724, 8, 290, 40), 28, Color("6cc8ff"))
	_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.56, 0.75)
	quad.mesh = qm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = vp.get_texture()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	quad.material_override = mat
	add_child(quad)


func _label(parent: Control, text: String, rect: Rect2, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	parent.add_child(l)
	return l


## d: score, combo, hits, misses, health (0-100), nofail, loop, loop_idx
func set_values(d: Dictionary) -> void:
	if vp == null:
		return
	_score.text = _commas(int(d.get("score", 0)))
	_combo.text = str(int(d.get("combo", 0)))
	var seen := int(d.get("hits", 0)) + int(d.get("misses", 0))
	_acc.text = "%d%%" % (roundi(100.0 * int(d.get("hits", 0)) / seen) if seen > 0 else 100)
	var combo := int(d.get("combo", 0))
	var mult := Chart.multiplier(combo)
	_mult.text = "x%d" % mult
	_mult_bar.value = 1.0 if mult >= 4 else float(combo % 8) / 8.0
	var nofail: bool = d.get("nofail", false)
	var hp := clampf(float(d.get("health", 100.0)), 0.0, 100.0)
	_health.value = 100.0 if nofail else hp
	var p := hp / 100.0
	_health_fill.bg_color = Color("e0324f").lerp(Color("ffd34d"), clampf(p * 2.0, 0.0, 1.0)).lerp(Color("2fdc84"), clampf(p * 2.0 - 1.0, 0.0, 1.0))
	if nofail:
		_health_fill.bg_color = Color(1, 1, 1, 0.12)
	_health_text.text = "NO FAIL" if nofail else "%d%%" % roundi(hp)
	_tag.text = "LOOP %d" % int(d.get("loop_idx", 1)) if d.get("loop", false) else ""
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _commas(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			out += ","
		out += s[i]
	return ("-" if n < 0 else "") + out

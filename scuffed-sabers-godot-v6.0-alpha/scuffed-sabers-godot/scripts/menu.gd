class_name Menu
extends Node3D
## The floating menu. It is ordinary Godot UI drawn into a SubViewport and shown on a panel in front of you.
## You point a controller at it and pull the trigger (the pointer is turned into mouse events).

signal action(name: String, arg: Variant)

const W := 1024
const H := 576
const PANEL_W := 3.2
const PANEL_H := 1.8
const PAGE := 4

var vp: SubViewport
var screens := {}
var current := ""
var quad: MeshInstance3D
var _hover_px := Vector2(-1, -1)
var _down := false

var _start_btn: Button
var _status: Label
var _hint: Label
var _slider: VSlider
var _preview: HeightPreview
var _height_label: Label
var _diff_btns := {}
var _song_btns: Array = []
var _page := 0
var _entries: Array = []
var _diff := "normal"
var _page_label: Label
var _prev_btn: Button
var _next_btn: Button
var _notice: Label
var _mode_btns := {}
var _end_title: Label
var _end_body: Label
var _loading: Label
var _modes_line: Label


func _ready() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.gui_disable_input = false
	add_child(vp)

	var bg := Panel.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_theme_stylebox_override("panel", _box(Color(0.03, 0.016, 0.094, 1.0), 28, Color("7a3cff"), 4))
	vp.add_child(bg)

	_build_menu()
	_build_height()
	_build_select()
	_build_modes()
	_build_paused()
	_build_end()
	_build_loading()
	_build_addsongs()

	quad = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(PANEL_W, PANEL_H)
	quad.mesh = qm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = vp.get_texture()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat.no_depth_test = true
	mat.render_priority = 100
	quad.material_override = mat
	add_child(quad)
	show_screen("menu")


# ---------- small UI helpers ----------
func _box(c: Color, radius: int, border: Color = Color(0, 0, 0, 0), bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.set_border_width_all(bw)
	s.border_color = border
	return s


func _btn(parent: Control, text: String, rect: Rect2, size := 28, color := Color("3a2a6a")) -> Button:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_stylebox_override("normal", _box(color, 16, Color(1, 1, 1, 0.35), 2))
	b.add_theme_stylebox_override("hover", _box(color.lightened(0.25), 16, Color.WHITE, 6))
	b.add_theme_stylebox_override("pressed", _box(color.lightened(0.45), 16, Color.WHITE, 6))
	b.add_theme_stylebox_override("hover_pressed", _box(color.lightened(0.45), 16, Color.WHITE, 6))
	b.add_theme_stylebox_override("disabled", _box(color.darkened(0.5), 16, Color(1, 1, 1, 0.1), 2))
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	parent.add_child(b)
	return b


func _lbl(parent: Control, text: String, rect: Rect2, size := 28, color := Color.WHITE, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_constant_override("outline_size", 3)
		l.add_theme_color_override("font_outline_color", color)
	parent.add_child(l)
	return l


func _screen(name: String) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.visible = false
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp.add_child(c)
	screens[name] = c
	return c


func _act(n: String, arg: Variant = null) -> void:
	action.emit(n, arg)


# ---------- screens ----------
func _build_menu() -> void:
	var s := _screen("menu")
	_lbl(s, "SCUFFED SABERS", Rect2(0, 36, W, 90), 68, Color.WHITE, true)
	_lbl(s, "v6.0 alpha  |  Quest", Rect2(0, 120, W, 34), 24, Color("b9a6ff"))
	_lbl(s, "(plz dont sue beat saber)", Rect2(0, 152, W, 34), 24, Color("ffb04d"))
	_status = _lbl(s, "", Rect2(0, 190, W, 34), 26, Color("cfc4ff"))
	_start_btn = _btn(s, "START", Rect2(312, 240, 400, 120), 60, Color("7a3cff"))
	_start_btn.pressed.connect(func(): _act("start"))
	_hint = _lbl(s, "", Rect2(0, 385, W, 90), 30, Color("cfc4ff"))
	_lbl(s, "Trigger = click   |   A / B / X / Y = pause   |   Hold a grip 1s = recenter", Rect2(0, 510, W, 40), 24, Color("8d7fc7"))


func _build_height() -> void:
	var s := _screen("height")
	_lbl(s, "BLOCK HEIGHT", Rect2(0, 18, W, 56), 44, Color.WHITE, true)
	_lbl(s, "Drag the slider: up = higher blocks, down = lower", Rect2(0, 72, W, 34), 24, Color("cfc4ff"))
	_lbl(s, "HIGHER", Rect2(80, 106, 140, 28), 22, Color("8d7fc7"))
	_lbl(s, "LOWER", Rect2(80, 440, 140, 28), 22, Color("8d7fc7"))
	_slider = VSlider.new()
	_slider.min_value = -0.4
	_slider.max_value = 0.4
	_slider.step = 0.01
	_slider.position = Vector2(120, 136)
	_slider.size = Vector2(60, 300)
	_slider.focus_mode = Control.FOCUS_NONE
	_slider.add_theme_stylebox_override("slider", _box(Color(1, 1, 1, 0.25), 7))
	_slider.add_theme_stylebox_override("grabber_area", _box(Color("2fbf71"), 7))
	_slider.add_theme_stylebox_override("grabber_area_highlight", _box(Color("2fbf71"), 7))
	var knob := _knob(Color("8cffc8"))
	_slider.add_theme_icon_override("grabber", knob)
	_slider.add_theme_icon_override("grabber_highlight", _knob(Color.WHITE))
	_slider.add_theme_icon_override("grabber_disabled", knob)
	_slider.value_changed.connect(_on_height_slider)
	s.add_child(_slider)
	_height_label = _lbl(s, "Default height", Rect2(300, 106, 700, 40), 30, Color("8cffc8"), true)
	_preview = HeightPreview.new()
	_preview.position = Vector2(300, 150)
	_preview.size = Vector2(700, 320)
	s.add_child(_preview)
	var back := _btn(s, "BACK", Rect2(40, 486, 190, 64), 26)
	back.pressed.connect(func(): _act("height_back"))
	var reset := _btn(s, "RESET", Rect2(250, 486, 190, 64), 26)
	reset.pressed.connect(func(): _slider.value = 0.0)
	var ok := _btn(s, "CONTINUE", Rect2(600, 486, 384, 64), 30, Color("2fbf71"))
	ok.pressed.connect(func(): _act("height_ok"))


func _knob(c: Color) -> ImageTexture:
	var img := Image.create(56, 56, false, Image.FORMAT_RGBA8)
	for y in 56:
		for x in 56:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(28, 28))
			img.set_pixel(x, y, Color(c.r, c.g, c.b, clampf(28.0 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _on_height_slider(v: float) -> void:
	_preview.height = v
	var cm := roundi(v * 100.0)
	_height_label.text = "Default height" if cm == 0 else "%s%d cm" % ["+" if cm > 0 else "", cm]
	_act("height_set", v)


func _build_select() -> void:
	var s := _screen("select")
	_lbl(s, "DIFFICULTY", Rect2(0, 12, W, 40), 28, Color("b9a6ff"), true)
	var group := ButtonGroup.new()
	var i := 0
	for k in Chart.DIFF_KEYS:
		var b := _btn(s, Chart.DIFFS[k]["label"], Rect2(40 + i * 243, 58, 225, 62), 30, Chart.DIFFS[k]["color"])
		b.toggle_mode = true
		b.button_group = group
		b.pressed.connect(func(): _act("diff", k))
		_diff_btns[k] = b
		i += 1
	for r in PAGE:
		var sb := _btn(s, "", Rect2(40, 140 + r * 84, 944, 76), 26, Color("3a2a6a"))
		sb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var idx := r
		sb.pressed.connect(func(): _pick_song(idx))
		_song_btns.append(sb)
	var back := _btn(s, "BACK", Rect2(40, 486, 120, 64), 24)
	back.pressed.connect(func(): _act("select_back"))
	var add := _btn(s, "+ ADD SONG", Rect2(172, 486, 200, 64), 22, Color("2a6a5a"))
	add.pressed.connect(func(): _act("add_songs"))
	var hb := _btn(s, "HEIGHT", Rect2(384, 486, 130, 64), 24, Color("5a4a9a"))
	hb.pressed.connect(func(): _act("height_open"))
	var mb := _btn(s, "MODES", Rect2(526, 486, 130, 64), 24, Color("9a4a7a"))
	mb.pressed.connect(func(): _act("modes_open"))
	_prev_btn = _btn(s, "PREV", Rect2(668, 486, 150, 64), 24)
	_prev_btn.pressed.connect(func(): _set_page(_page - 1))
	_next_btn = _btn(s, "NEXT", Rect2(830, 486, 154, 64), 24)
	_next_btn.pressed.connect(func(): _set_page(_page + 1))
	_page_label = _lbl(s, "", Rect2(668, 456, 316, 28), 20, Color("8d7fc7"))
	_modes_line = _lbl(s, "", Rect2(40, 548, 600, 26), 20, Color("6cc8ff"))
	_modes_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_notice = _lbl(s, "", Rect2(480, 548, 504, 26), 20, Color("ffb04d"))
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _pick_song(idx: int) -> void:
	var i := _page * PAGE + idx
	if i < _entries.size():
		_act("play", _entries[i])


func _set_page(p: int) -> void:
	_page = clampi(p, 0, maxi(0, ceili(_entries.size() / float(PAGE)) - 1))
	_refresh_songs()


func _refresh_songs() -> void:
	for r in PAGE:
		var b: Button = _song_btns[r]
		var i := _page * PAGE + r
		if i >= _entries.size():
			b.visible = false
			continue
		b.visible = true
		var e: Dictionary = _entries[i]
		var n: int = int(e["counts"].get(_diff, 0))
		b.text = "%s\n%d BPM   |   %d:%02d   |   %d blocks" % [e["title"], e["bpm"], int(e["duration"]) / 60, int(e["duration"]) % 60, n]
		b.disabled = n == 0
	var pages := maxi(1, ceili(_entries.size() / float(PAGE)))
	_prev_btn.disabled = _page <= 0
	_next_btn.disabled = _page >= pages - 1
	_page_label.text = "page %d / %d" % [_page + 1, pages] if pages > 1 else ""


func _build_modes() -> void:
	var s := _screen("modes")
	_lbl(s, "MODES", Rect2(0, 22, W, 60), 44, Color.WHITE, true)
	_lbl(s, "Turn any of these on or off. They are remembered.", Rect2(0, 80, W, 34), 24, Color("cfc4ff"))
	var defs := [
		["loop", "LOOP SONG", "The song repeats until you run out of health"],
		["nofail", "NO FAIL", "No health bar. Play to the end even if you miss everything"],
		["noarrows", "NO ARROWS", "Plain blocks with a dot. Cut them in any direction"],
	]
	var i := 0
	for d in defs:
		var b := _btn(s, "", Rect2(60, 130 + i * 104, 904, 90), 30)
		b.toggle_mode = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var key: String = d[0]
		b.set_meta("title", d[1])
		b.set_meta("sub", d[2])
		b.toggled.connect(func(on: bool): _mode_toggled(key, on))
		_mode_btns[key] = b
		i += 1
	var back := _btn(s, "BACK", Rect2(372, 470, 280, 64), 28)
	back.pressed.connect(func(): _act("modes_back"))


func _mode_toggled(key: String, on: bool) -> void:
	_mode_text(key, on)
	_act("mode", {"key": key, "on": on})


func _mode_text(key: String, on: bool) -> void:
	var b: Button = _mode_btns[key]
	b.text = "%s      [ %s ]\n%s" % [b.get_meta("title"), "ON" if on else "OFF", b.get_meta("sub")]
	b.add_theme_stylebox_override("normal", _box(Color("2f8f5f") if on else Color("3a2a6a"), 16, Color(1, 1, 1, 0.35), 2))
	b.add_theme_stylebox_override("hover", _box((Color("2f8f5f") if on else Color("3a2a6a")).lightened(0.25), 16, Color.WHITE, 6))
	b.add_theme_stylebox_override("pressed", _box(Color("2f8f5f") if on else Color("3a2a6a"), 16, Color.WHITE, 6))
	b.add_theme_stylebox_override("hover_pressed", _box((Color("2f8f5f") if on else Color("3a2a6a")).lightened(0.25), 16, Color.WHITE, 6))


func _build_paused() -> void:
	var s := _screen("paused")
	_lbl(s, "PAUSED", Rect2(0, 60, W, 100), 72, Color.WHITE, true)
	var r := _btn(s, "RESUME", Rect2(312, 200, 400, 100), 44, Color("2fbf71"))
	r.pressed.connect(func(): _act("resume"))
	var q := _btn(s, "QUIT TO MENU", Rect2(312, 330, 400, 90), 34, Color("7a1d3a"))
	q.pressed.connect(func(): _act("quit"))
	_lbl(s, "Press A / B / X / Y to resume   |   Hold a grip 1s to recenter", Rect2(0, 480, W, 40), 24, Color("8d7fc7"))


func _build_end() -> void:
	var s := _screen("end")
	_end_title = _lbl(s, "SONG COMPLETE", Rect2(0, 40, W, 90), 64, Color.WHITE, true)
	_end_body = _lbl(s, "", Rect2(60, 150, 904, 260), 34, Color("cfc4ff"))
	var b := _btn(s, "BACK TO SONGS", Rect2(312, 440, 400, 90), 36, Color("7a3cff"))
	b.pressed.connect(func(): _act("end_back"))


func _build_loading() -> void:
	var s := _screen("loading")
	_loading = _lbl(s, "LOADING...", Rect2(0, 200, W, 160), 56, Color.WHITE, true)


func _build_addsongs() -> void:
	var s := _screen("addsongs")
	_lbl(s, "ADD YOUR OWN SONGS", Rect2(0, 24, W, 70), 52, Color.WHITE, true)
	_lbl(s, "Make a map for your song with the Scuffed Sabers web tool on a computer (the /songs page), "
		+ "then copy the two files it makes (the .json map and the .mp3 or .ogg song) into this folder on the headset:\n\n"
		+ "Android/data/com.mklittech.scuffedsabers.vr/files/songs\n\n"
		+ "SideQuest's file manager or a USB cable can do the copying. Songs show up here the next time you open the list.",
		Rect2(60, 110, 904, 330), 28, Color("cfc4ff"))
	var b := _btn(s, "BACK", Rect2(372, 470, 280, 64), 28)
	b.pressed.connect(func(): _act("addsongs_back"))


# ---------- public API ----------
func show_screen(n: String) -> void:
	current = n
	for k in screens:
		(screens[k] as Control).visible = (k == n)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func set_open(on: bool) -> void:
	quad.visible = on
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


func set_connected(l: bool, r: bool) -> void:
	_status.text = "L: %s     R: %s" % ["connected" if l else "waiting...", "connected" if r else "waiting..."]
	_start_btn.disabled = not (l or r)
	_hint.text = "Point at START and pull the trigger" if (l or r) else "Pick up a Quest controller first"


func set_library(entries: Array) -> void:
	_entries = entries
	_set_page(_page)


func set_values(diff: String, height: float, modes: Dictionary) -> void:
	_diff = diff
	(_diff_btns[diff] as Button).set_pressed_no_signal(true)
	_slider.set_value_no_signal(height)
	_preview.height = height
	var cm := roundi(height * 100.0)
	_height_label.text = "Default height" if cm == 0 else "%s%d cm" % ["+" if cm > 0 else "", cm]
	for k in _mode_btns:
		(_mode_btns[k] as Button).set_pressed_no_signal(bool(modes.get(k, false)))
		_mode_text(k, bool(modes.get(k, false)))
	var on: Array = []
	for k in ["loop", "nofail", "noarrows"]:
		if modes.get(k, false):
			on.append({"loop": "LOOP", "nofail": "NO FAIL", "noarrows": "NO ARROWS"}[k])
	_modes_line.text = "Modes: " + "  |  ".join(on) if on.size() > 0 else ""
	_refresh_songs()


func set_notice(t: String) -> void:
	_notice.text = t


func set_end(title: String, body: String) -> void:
	_end_title.text = title
	_end_body.text = body


func set_loading(t: String) -> void:
	_loading.text = t


## Where does a controller ray hit the panel? Returns {px, world} or {} if it misses.
func ray_hit(origin: Vector3, dir: Vector3) -> Dictionary:
	var normal := global_transform.basis.z.normalized()
	var plane := Plane(normal, global_position)
	var hit: Variant = plane.intersects_ray(origin, dir)
	if hit == null:
		return {}
	var local := to_local(hit as Vector3)
	var px := Vector2((local.x / PANEL_W + 0.5) * W, (0.5 - local.y / PANEL_H) * H)
	if px.x < 0 or px.y < 0 or px.x > W or px.y > H:
		return {}
	return {"px": px, "world": hit}


func pointer_move(px: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = px
	ev.global_position = px
	ev.relative = px - _hover_px if _hover_px.x >= 0 else Vector2.ZERO
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if _down else 0
	_hover_px = px
	vp.push_input(ev, true)


func pointer_button(pressed: bool, px: Vector2) -> void:
	pointer_move(px)
	_down = pressed
	var ev := InputEventMouseButton.new()
	ev.position = px
	ev.global_position = px
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	vp.push_input(ev, true)

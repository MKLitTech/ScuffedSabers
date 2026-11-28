extends Node3D
## Scuffed Sabers for Meta Quest (Godot + OpenXR).
## Starts VR, builds the world and connects the menu to the game.

const VERSION := "v6.0 alpha"

var xr_interface: XRInterface
var xr_ok := false
var origin: Node3D
var camera: Node3D
var env: Environment
var hands: Hands
var menu: Menu
var hud: Hud
var lights: LightShow
var game: Game
var music: AudioStreamPlayer
var spectrum: AudioEffectSpectrumAnalyzerInstance
var settings := Settings.new()
var library: Array = []
var state := "menu"
var height_back := "menu"
var active_hand := "R"
var _hit := {"L": {}, "R": {}}
var _trigger_down := ""
var _last_px := Vector2.ZERO
var _last_conn := ""
var _sfx_players: Array = []
var _sfx_i := 0
var _tones := {}
var last_entry := {}


func _ready() -> void:
	settings.load_from_disk()
	_setup_xr()
	_build_world()
	_build_audio()

	lights = LightShow.new()
	lights.env = env
	lights.low = OS.get_model_name() == "Quest"      # the original Quest gets lighter graphics
	add_child(lights)

	hud = Hud.new()
	hud.position = Vector3(0, 2.45, -3.0)
	hud.visible = false
	add_child(hud)

	menu = Menu.new()
	menu.position = Vector3(0, 1.7, -3.0)
	add_child(menu)
	menu.action.connect(_on_action)

	game = Game.new()
	add_child(game)
	game.setup(hands, music, hud, lights)
	game.finished.connect(_on_finished)
	game.sfx.connect(_on_sfx)

	hands.trigger_changed.connect(_on_trigger)
	hands.face_pressed.connect(_on_face)
	hands.grip_held.connect(func(_h): _recenter())

	_refresh_library()
	menu.set_open(true)
	_show("menu")
	if xr_ok:
		get_tree().create_timer(1.0).timeout.connect(_recenter)


# ---------- VR ----------
func _setup_xr() -> void:
	xr_interface = XRServer.find_interface("OpenXR")
	if xr_interface != null and xr_interface.is_initialized():
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		get_viewport().use_xr = true
		xr_ok = true
		var oi := xr_interface as OpenXRInterface
		if oi != null:
			var best := 0.0
			for r in oi.get_available_display_refresh_rates():
				if float(r) <= 90.0 and float(r) > best:
					best = float(r)
			if best > 0.0:
				oi.display_refresh_rate = best
			oi.session_visible.connect(_on_xr_unfocused)     # system menu opened, headset taken off...


func _on_xr_unfocused() -> void:
	if state == "play":
		_set_paused(true)


func _recenter() -> void:
	if xr_ok:
		XRServer.center_on_hmd(XRServer.RESET_BUT_KEEP_TILT, true)


func _build_world() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.008, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 20, 0)
	sun.light_energy = 1.0
	add_child(sun)

	if xr_ok:
		var o := XROrigin3D.new()
		add_child(o)
		var c := XRCamera3D.new()
		o.add_child(c)
		origin = o
		camera = c
	else:  # no headset (tests / desktop): a normal camera at head height
		origin = self
		var c := Camera3D.new()
		c.position = Vector3(0, 1.6, 0)
		add_child(c)
		camera = c
	hands = Hands.new()
	add_child(hands)
	hands.setup(xr_ok, origin)

	# floor guides
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.albedo_color = Color(0.29, 0.16, 0.6)
	for x in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.02, 0.01, 60)
		b.mesh = bm
		b.material_override = lm
		b.position = Vector3(x, 0.01, -25)
		add_child(b)
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(0.16, 0.08, 0.31)
	for i in 30:
		var g := MeshInstance3D.new()
		var gb := BoxMesh.new()
		gb.size = Vector3(8, 0.01, 0.02)
		g.mesh = gb
		g.material_override = gm
		g.position = Vector3(0, 0.005, -2.0 * i)
		add_child(g)


func _build_audio() -> void:
	var bus := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus, "Music")
	AudioServer.add_bus_effect(bus, AudioEffectSpectrumAnalyzer.new())
	spectrum = AudioServer.get_bus_effect_instance(bus, 0) as AudioEffectSpectrumAnalyzerInstance
	music = AudioStreamPlayer.new()
	music.bus = "Music"
	add_child(music)
	for i in 4:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_sfx_players.append(p)
	for k in 6:
		_tones["hit%d" % k] = _tone(1200.0 + k * 140.0, 1200.0 + k * 140.0, 0.08, 0.5)
	_tones["miss"] = _tone(110.0, 90.0, 0.15, 0.5, "saw")
	_tones["fail"] = _tone(300.0, 40.0, 0.8, 0.6, "saw")
	_tones["beep"] = _tone(880.0, 880.0, 0.12, 0.4)


func _tone(f0: float, f1: float, dur: float, vol: float, wave := "sine") -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	for i in n:
		var t := float(i) / n
		ph += lerpf(f0, f1, t) / rate
		var s := sin(TAU * ph)
		if wave == "saw":
			s = 2.0 * (ph - floor(ph + 0.5))
		var e := pow(1.0 - t, 2.0)
		data.encode_s16(i * 2, int(clampf(s * e * vol, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


func _on_sfx(kind: String, arg: float) -> void:
	var key := kind if kind != "hit" else "hit%d" % clampi(int(arg / 4.0), 0, 5)
	if not _tones.has(key):
		return
	var p: AudioStreamPlayer = _sfx_players[_sfx_i]
	_sfx_i = (_sfx_i + 1) % _sfx_players.size()
	p.stream = _tones[key]
	p.play()


# ---------- frame loop ----------
func _process(delta: float) -> void:
	hands.update(delta)
	var conn := "%s%s" % [hands.is_online("L"), hands.is_online("R")]
	if conn != _last_conn:
		_last_conn = conn
		menu.set_connected(hands.is_online("L"), hands.is_online("R"))
	lights.update(delta, _levels())
	_pointer()


func _levels() -> Dictionary:
	if state != "play" or not game.active or game.paused or not music.playing or spectrum == null:
		return {}
	return {
		"bass": clampf(spectrum.get_magnitude_for_frequency_range(40.0, 200.0).length() * 4.0, 0.0, 1.0),
		"mid": clampf(spectrum.get_magnitude_for_frequency_range(200.0, 2000.0).length() * 4.0, 0.0, 1.0),
		"high": clampf(spectrum.get_magnitude_for_frequency_range(2000.0, 8000.0).length() * 6.0, 0.0, 1.0),
	}


# ---------- pointing at the menu ----------
func _pointer() -> void:
	if not menu.quad.visible:
		hands.hide_cursors()
		return
	for h in ["L", "R"]:
		_hit[h] = {}
		if hands.is_online(h):
			var st: Dictionary = hands.state[h]
			_hit[h] = menu.ray_hit(st["pos"], st["dir"])
		hands.place_cursor(h, (_hit[h] as Dictionary).get("world", null) if not (_hit[h] as Dictionary).is_empty() else null)
	var other := "L" if active_hand == "R" else "R"
	var drive := active_hand
	if _trigger_down == "" and (_hit[drive] as Dictionary).is_empty() and not (_hit[other] as Dictionary).is_empty():
		drive = other
	if not (_hit[drive] as Dictionary).is_empty():
		_last_px = _hit[drive]["px"]
		menu.pointer_move(_last_px)


func _on_trigger(h: String, pressed: bool) -> void:
	if not menu.quad.visible:
		return
	if pressed:
		active_hand = h
		if not (_hit[h] as Dictionary).is_empty():
			_trigger_down = h
			_last_px = _hit[h]["px"]
			menu.pointer_button(true, _last_px)
	elif _trigger_down == h:
		_trigger_down = ""
		if not (_hit[h] as Dictionary).is_empty():
			_last_px = _hit[h]["px"]
		menu.pointer_button(false, _last_px)


func _on_face(_h: String) -> void:
	if state == "play":
		_set_paused(true)
	elif state == "paused":
		_set_paused(false)


# ---------- screens and actions ----------
func _modes() -> Dictionary:
	return {"loop": settings.loop, "nofail": settings.nofail, "noarrows": settings.noarrows}


func _refresh_library() -> void:
	library = Library.scan()
	menu.set_library(library)
	menu.set_values(settings.diff, settings.height, _modes())


func _show(screen: String) -> void:
	state = screen
	menu.set_open(true)
	menu.show_screen(screen)
	hud.visible = screen == "paused"
	if screen == "select":
		_refresh_library()
		menu.set_notice("")


func _on_action(n: String, arg: Variant) -> void:
	match n:
		"start":
			height_back = "menu"
			_show("height")
		"height_set":
			settings.height = float(arg)
			settings.save_to_disk()
		"height_back":
			_show(height_back)
		"height_ok":
			_show("select")
		"height_open":
			height_back = "select"
			_show("height")
		"diff":
			settings.diff = str(arg)
			settings.save_to_disk()
			menu.set_values(settings.diff, settings.height, _modes())
		"mode":
			settings.set(str(arg["key"]), bool(arg["on"]))
			settings.save_to_disk()
			menu.set_values(settings.diff, settings.height, _modes())
		"modes_open":
			_show("modes")
		"modes_back":
			_show("select")
		"add_songs":
			_show("addsongs")
		"addsongs_back":
			_show("select")
		"select_back":
			_show("menu")
		"play":
			_launch(arg as Dictionary)
		"resume":
			_set_paused(false)
		"quit":
			_quit_to_menu()
		"end_back":
			_show("select")


func _launch(entry: Dictionary) -> void:
	if not hands.any_online():
		menu.set_notice("Pick up a controller first")
		return
	last_entry = entry
	state = "loading"
	menu.set_loading("LOADING...\n%s" % entry["title"])
	menu.show_screen("loading")
	await get_tree().process_frame
	var meta := Library.read_map(entry["file"])
	var audio := Library.load_audio(entry)
	if meta.is_empty() or audio == null:
		_show("select")
		menu.set_notice("Could not load that song (use mp3 or ogg)")
		return
	var raw: Array = meta["diffs"][settings.diff]["notes"]
	if raw.is_empty():
		_show("select")
		menu.set_notice("That song has no blocks on this difficulty")
		return
	var notes := Chart.notes_from_map(raw, settings.height)
	var solo_hand := ""
	if hands.is_online("L") != hands.is_online("R"):
		solo_hand = "L" if hands.is_online("L") else "R"
	_recenter()
	state = "play"
	menu.set_open(false)
	hud.visible = true
	game.start(notes, audio, audio.get_length(), settings.diff, _modes(), solo_hand)


func _set_paused(p: bool) -> void:
	if not game.active:
		return
	game.set_paused(p)
	if p:
		_show("paused")
	else:
		state = "play"
		menu.set_open(false)
		hud.visible = true


func _quit_to_menu() -> void:
	game.stop()
	_show("select")


func _on_finished(failed: bool) -> void:
	music.stop()
	var title := "FAILED" if failed else "SONG COMPLETE"
	var diff_label: String = Chart.DIFFS[settings.diff]["label"]
	menu.set_end(title, "%s  -  %s\n\n%s" % [last_entry.get("title", ""), diff_label, game.results_text()])
	_show("end")

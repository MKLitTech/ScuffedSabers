class_name Game
extends Node3D
## One play session: spawns blocks in time with the music, judges swings, tracks score and health.

signal finished(failed: bool)
signal sfx(kind: String, arg: float)

var hands: Hands
var music: AudioStreamPlayer
var hud: Hud
var lights: LightShow

var active := false
var paused := false
var modes := {"loop": false, "nofail": false, "noarrows": false}
var diff := "normal"
var speed := 8.0
var miss_loss := 8.0
var bad_loss := 10.0
var solo := false

var notes: Array = []       # blocks waiting to spawn (sorted by time)
var template: Array = []    # the song's blocks, copied again for every loop
var live: Array = []        # blocks currently flying
var next_i := 0
var beat_q: Array = []
var cycles := 1
var loop_len := 1.0
var loop_idx := 1

var score := 0
var combo := 0
var hits := 0
var misses := 0
var health := Chart.HEALTH_START
var failed := false

var stream: AudioStream
var audio_started := false
var t0_us := 0
var pause_us := 0
var last_pos := 0.0
var loop_base := 0.0
var end_time := 0.0

# tests can drive the clock themselves
var manual := false
var clock := 0.0

var _parts: Array = []
var _part_mesh: BoxMesh


func setup(h: Hands, m: AudioStreamPlayer, hd: Hud, l: LightShow) -> void:
	hands = h
	music = m
	hud = hd
	lights = l
	_part_mesh = BoxMesh.new()
	_part_mesh.size = Vector3(0.05, 0.05, 0.05)
	for i in 36:
		var mi := MeshInstance3D.new()
		mi.mesh = _part_mesh
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mi.material_override = mat
		mi.visible = false
		add_child(mi)
		_parts.append({"m": mi, "v": Vector3.ZERO, "life": 0.0})


func start(song_notes: Array, audio: AudioStream, length: float, difficulty: String, mode_set: Dictionary, solo_hand: String) -> void:
	stop()
	diff = difficulty
	modes = mode_set.duplicate()
	var d: Dictionary = Chart.DIFFS[diff]
	speed = d["speed"]
	miss_loss = d["miss"]
	bad_loss = d["bad"]
	solo = solo_hand != ""
	var list := song_notes
	if solo:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var height_off: float = float(list[0]["y"]) - float(Chart.ROWS[list[0]["row"]]) if list.size() > 0 else 0.0
		list = Chart.solo_filter(list, solo_hand, rng, height_off)
	if modes.get("noarrows", false):
		Chart.set_all_any(list)
	else:
		Chart.assign_dirs(list, diff)
	template = list
	notes = _clone(template, 0.0)
	next_i = 0
	live.clear()
	beat_q.clear()
	cycles = 1
	loop_len = maxf(length, 1.0)
	loop_idx = 1
	score = 0
	combo = 0
	hits = 0
	misses = 0
	health = Chart.HEALTH_START
	failed = false
	stream = audio
	loop_base = 0.0
	last_pos = 0.0
	audio_started = false
	paused = false
	end_time = loop_len + 1.5
	t0_us = Time.get_ticks_usec()
	clock = -Chart.LEAD
	if stream != null and stream.has_method("set_loop"):
		stream.set("loop", bool(modes.get("loop", false)))
	active = true
	_push_hud()


func stop() -> void:
	active = false
	paused = false
	for n in live:
		_kill(n)
	live.clear()
	notes.clear()
	if music != null:
		music.stop()
		music.stream_paused = false
	for p in _parts:
		p["life"] = 0.0
		(p["m"] as Node3D).visible = false


func _clone(src: Array, offset: float) -> Array:
	var out: Array = []
	for n in src:
		var c: Dictionary = n.duplicate()
		c["t"] = float(n["t"]) + offset
		c["done"] = false
		c["node"] = null
		c["bad_since"] = -1.0
		out.append(c)
	return out


func set_paused(p: bool) -> void:
	if not active or p == paused:
		return
	paused = p
	if p:
		pause_us = Time.get_ticks_usec()
		if music != null:
			music.stream_paused = true
	else:
		t0_us += Time.get_ticks_usec() - pause_us
		if music != null:
			music.stream_paused = false


func song_time() -> float:
	if manual:
		return clock
	if not audio_started:
		return float(Time.get_ticks_usec() - t0_us) / 1000000.0 - Chart.LEAD
	var pos := music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	if pos < last_pos - 1.0:
		loop_base += loop_len
	last_pos = pos
	return loop_base + pos


func _process(delta: float) -> void:
	_update_parts(delta)
	if not active or paused:
		return
	var now := song_time()
	if not manual and not audio_started and now >= 0.0:
		audio_started = true
		if stream != null and music != null:
			music.stream = stream
			music.play()
	# spawn blocks that are close enough to see
	while next_i < notes.size():
		var n: Dictionary = notes[next_i]
		if Chart.HIT_Z - (float(n["t"]) - now) * speed < Chart.SPAWN_Z:
			break
		var node := Blocks.make(n["h"], n["dir"])
		add_child(node)
		n["node"] = node
		live.append(n)
		beat_q.append(float(n["t"]))
		next_i += 1
	while beat_q.size() > 0 and float(beat_q[0]) <= now:
		if lights != null:
			lights.beat(0.6)
		beat_q.pop_front()
	if modes.get("loop", false) and now > cycles * loop_len - 10.0:
		_append_cycle()
	loop_idx = int(floor(maxf(0.0, now) / loop_len)) + 1
	_judge(now)
	if active and not modes.get("loop", false) and now > end_time:
		_finish(false)


func _append_cycle() -> void:
	var off := cycles * loop_len
	cycles += 1
	notes = notes.slice(next_i)
	next_i = 0
	notes.append_array(_clone(template, off))


func _judge(now: float) -> void:
	var i := live.size() - 1
	while i >= 0:
		if not active:
			return
		var n: Dictionary = live[i]
		i -= 1
		if n["done"]:
			live.erase(n)
			continue
		var z: float = Chart.HIT_Z - (float(n["t"]) - now) * speed
		var node: Node3D = n["node"]
		node.position = Vector3(n["x"], n["y"], z)
		var grow := clampf(remap(z, Chart.SPAWN_Z, Chart.SPAWN_Z + 8.0, 0.25, 1.0), 0.25, 1.0)
		node.scale = Vector3.ONE * grow
		if z > 0.8:
			_kill(n)
			_miss(miss_loss)
			continue
		if z < -1.6 or z > -0.1:
			continue
		var hit := ""
		var bad := ""
		for h in ["L", "R"]:
			var st: Dictionary = hands.state[h]
			if not st["online"] or float(st["speed"]) < Chart.MIN_SWING:
				continue
			if Chart.seg_dist(node.position, st["pos"], st["tip"]) > Chart.HIT_RADIUS:
				continue
			if h != n["h"]:
				bad = h                                   # wrong color
			elif Chart.dir_ok(st["vel"], n["dir"]):
				hit = h                                   # right color + right direction
			else:                                         # wrong direction (short grace to line up the swing)
				if float(n["bad_since"]) < 0.0:
					n["bad_since"] = now
				if now - float(n["bad_since"]) > 0.08:
					bad = h
		if hit != "":
			hits += 1
			combo += 1
			if not modes.get("nofail", false):
				health = minf(100.0, health + Chart.HIT_GAIN)
			score += Chart.hit_score(combo)
			sfx.emit("hit", float(mini(combo, 20)))
			hands.haptic(hit, 35.0)
			if lights != null:
				lights.flash(0.4)
			_burst(node.position, Color("ff2a55") if n["h"] == "L" else Color("2a8cff"), 9)
			_kill(n)
			_push_hud()
		elif bad != "":
			_burst(node.position, Color(0.6, 0.6, 0.6), 5)
			hands.haptic(bad, 120.0, 1.0)
			_kill(n)
			_miss(bad_loss)


func _miss(loss: float) -> void:
	combo = 0
	misses += 1
	sfx.emit("miss", 0.0)
	if not modes.get("nofail", false):
		health -= loss
		if health <= 0.0:
			_push_hud()
			_finish(true)
			return
	_push_hud()


func _finish(was_failed: bool) -> void:
	failed = was_failed
	active = false
	for n in live:
		_kill(n)
	live.clear()
	if was_failed:
		if music != null:
			music.stop()
		sfx.emit("fail", 0.0)
	finished.emit(was_failed)


func _kill(n: Dictionary) -> void:
	n["done"] = true
	var node: Variant = n["node"]
	if node != null and is_instance_valid(node):
		(node as Node).queue_free()
	n["node"] = null


func _push_hud() -> void:
	if hud == null:
		return
	hud.set_values({
		"score": score, "combo": combo, "hits": hits, "misses": misses, "health": health,
		"nofail": modes.get("nofail", false), "loop": modes.get("loop", false), "loop_idx": loop_idx,
	})


func results_text() -> String:
	var seen := hits + misses
	var acc := roundi(100.0 * hits / seen) if seen > 0 else 0
	var t := "Score  %s\nAccuracy  %d%%\nHit %d    Missed %d" % [_commas(score), acc, hits, misses]
	if modes.get("loop", false):
		t += "\nLoops  %d" % loop_idx
	return t


func _commas(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			out += ","
		out += s[i]
	return out


func _burst(pos: Vector3, color: Color, count: int) -> void:
	var k := 0
	for p in _parts:
		if p["life"] > 0.0:
			continue
		p["life"] = 0.45
		var mi: MeshInstance3D = p["m"]
		mi.visible = true
		mi.position = pos
		mi.scale = Vector3.ONE
		(mi.material_override as StandardMaterial3D).albedo_color = color
		p["v"] = Vector3(randf() - 0.5, randf() * 0.8, randf() - 0.2) * 2.2
		k += 1
		if k >= count:
			break


func _update_parts(delta: float) -> void:
	for p in _parts:
		if p["life"] <= 0.0:
			continue
		p["life"] -= delta
		var mi: MeshInstance3D = p["m"]
		if p["life"] <= 0.0:
			mi.visible = false
			continue
		p["v"].y -= 4.0 * delta
		mi.position += p["v"] * delta
		var s := maxf(0.1, p["life"] / 0.45)
		mi.scale = Vector3.ONE * s
		var m := mi.material_override as StandardMaterial3D
		m.albedo_color.a = s

class_name LightShow
extends Node3D
## Beat reactive lightshow: side pillars, ceiling strips, neon rings, sweeping lasers, a portal, floor glow.
## update(delta, levels): levels is {bass, mid, high} (0..1) while a song plays, or {} for the calm menu show.

const RED := 0.97
const BLUE := 0.58

var env: Environment
var low := false
var _pulse := 0.0
var _parity := 0
var _phase := 0
var _count := 0
var _t := 0.0
var _last_beat := -9.0
var _energy := 0.0
var _bass_avg := 0.0
var _idle := 0.0
var _pillars: Array = []
var _strips: Array = []
var _rings: Array = []
var _beams: Array = []
var _portal: Array = []
var _core: MeshInstance3D
var _floor: MeshInstance3D
var _ring_n := 0
const RING_GAP := 7.0


func _mat(additive := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if additive:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return m


func _mesh(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func _ready() -> void:
	var n := 6 if low else 12
	var gap := 6.4 if low else 3.2
	var pg := BoxMesh.new()
	pg.size = Vector3(0.14, 5, 0.14)
	var sg := BoxMesh.new()
	sg.size = Vector3(6.6, 0.08, 0.08)
	for i in n:
		for s in [0, 1]:
			_pillars.append({"m": _mesh(pg, _mat(), Vector3(3.3 if s == 1 else -3.3, 2.5, -2.0 - i * gap)), "side": s, "group": (i + s) & 1})
		_strips.append({"m": _mesh(sg, _mat(), Vector3(0, 4.6, -2.0 - i * gap)), "side": i & 1, "group": i & 1})
	_ring_n = 0 if low else 8
	var tor := TorusMesh.new()
	tor.inner_radius = 4.55
	tor.outer_radius = 4.65
	tor.rings = 48
	tor.ring_segments = 6
	for i in _ring_n:
		var r := _mesh(tor, _mat(), Vector3(0, 1.8, -6.0 - i * RING_GAP))
		r.rotation_degrees.x = 90.0
		_rings.append({"m": r, "i": i})
	if not low:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.1, 18, 0.1)
		var xs := [-10, -7, -4, 4, 7, 10]
		for i in xs.size():
			var pivot := Node3D.new()
			pivot.position = Vector3(xs[i], 0, -38)
			add_child(pivot)
			var m := _mesh(bm, _mat(true), Vector3(0, 9, 0))
			m.reparent(pivot, false)
			_beams.append({"pivot": pivot, "m": m, "i": i})
	var radii := [3.0, 5.0] if low else [3.0, 5.0, 7.0, 9.0]
	for i in radii.size():
		var t2 := TorusMesh.new()
		t2.inner_radius = radii[i]
		t2.outer_radius = radii[i] + 0.28
		t2.rings = 48
		t2.ring_segments = 4
		var p := _mesh(t2, _mat(), Vector3(0, 3, -44))
		p.rotation_degrees.x = 90.0
		_portal.append({"m": p, "i": i})
	var cm := SphereMesh.new()
	cm.radius = 2.2
	cm.height = 4.4
	_core = _mesh(cm, _mat(true), Vector3(0, 3, -44.1))
	_core.scale = Vector3(1, 1, 0.02)
	var fm := PlaneMesh.new()
	fm.size = Vector2(6.4, 70)
	_floor = _mesh(fm, _mat(true), Vector3(0, 0.005, -30))


func _hue(side: int) -> float:
	return BLUE if (side ^ _phase) == 1 else RED


func _col(side: int, light: float, a := 1.0) -> Color:
	return Color.from_hsv(_hue(side), 1.0, clampf(light, 0.0, 1.0), a)


func _trigger(s: float) -> void:
	_pulse = maxf(_pulse, s)
	_parity ^= 1
	_count += 1
	_last_beat = _t
	if _count % 8 == 0:
		_phase ^= 1


func beat(s := 0.7) -> void:
	if _t - _last_beat > 0.12:
		_trigger(s)


func flash(s := 0.35) -> void:
	_pulse = maxf(_pulse, s)


func update(dt: float, lv: Dictionary) -> void:
	_t += dt
	var live := not lv.is_empty()
	var mid := 0.2 + 0.08 * sin(_t)
	var high := 0.15
	if live:
		mid = float(lv.get("mid", 0.0))
		high = float(lv.get("high", 0.0))
		var bass := float(lv.get("bass", 0.0))
		_bass_avg += (bass - _bass_avg) * minf(1.0, dt * 3.0)
		if bass - _bass_avg > 0.07 and bass > 0.3 and _t - _last_beat > 0.22:
			_trigger(1.0)
	else:
		_idle += dt
		if _idle > 0.55:
			_idle = 0.0
			_trigger(0.5)
	_energy += ((mid * 0.6 + high * 0.4) - _energy) * minf(1.0, dt * 8.0)
	_pulse = maxf(0.0, _pulse - dt * 3.2)
	var p := _pulse
	var e := _energy
	var dim := 1.0 if live else 0.7
	for o in _pillars:
		var on := 1.0 if o["group"] == _parity else 0.15
		(o["m"].material_override as StandardMaterial3D).albedo_color = _col(o["side"], (0.1 + 0.9 * p * on + 0.25 * e) * dim)
	for o in _strips:
		var on2 := 1.0 if o["group"] == _parity else 0.15
		(o["m"].material_override as StandardMaterial3D).albedo_color = _col(o["side"], (0.1 + 0.9 * p * on2 + 0.25 * e) * dim)
	for o in _rings:
		var m: MeshInstance3D = o["m"]
		var z := m.position.z + dt * (3.0 + 6.0 * e + 4.0 * p)
		m.position.z = z - _ring_n * RING_GAP if z > 3.0 else z
		m.rotation.y += dt * 0.3 * (1.0 if (o["i"] & 1) == 1 else -1.0)
		var sc := 1.0 + 0.1 * p
		m.scale = Vector3(sc, 1.0, sc)
		(m.material_override as StandardMaterial3D).albedo_color = _col(o["i"] & 1, (0.15 + 0.8 * p + 0.2 * e) * dim)
	for o in _beams:
		var pv: Node3D = o["pivot"]
		pv.rotation.z = sin(_t * 0.8 + o["i"] * 1.1) * 0.9
		pv.rotation.x = -0.25 + sin(_t * 0.5 + o["i"]) * 0.2
		(o["m"] as MeshInstance3D).scale = Vector3(1.0 + p * 3.0, 1.0, 1.0 + p * 3.0)
		(o["m"].material_override as StandardMaterial3D).albedo_color = _col(o["i"] & 1, 0.9, (0.18 + 0.5 * p + 0.2 * e) * dim)
	for o in _portal:
		var sp: float = 1.0 + 0.12 * p * (float(o["i"]) + 1.0)
		(o["m"] as MeshInstance3D).scale = Vector3(sp, 1.0, sp)
		(o["m"] as MeshInstance3D).rotation.y += dt * 0.2 * (1.0 if (o["i"] & 1) == 1 else -1.0)
		(o["m"].material_override as StandardMaterial3D).albedo_color = _col(o["i"] & 1, (0.18 + 0.8 * p + 0.2 * e) * dim)
	(_core.material_override as StandardMaterial3D).albedo_color = _col(_parity, 0.9, (0.08 + 0.45 * p) * dim)
	(_floor.material_override as StandardMaterial3D).albedo_color = _col(_parity, 0.9, (0.04 + 0.22 * p + 0.05 * e) * dim)
	if env != null:
		env.background_color = Color.from_hsv(_hue(_parity), 0.8, 0.05 + 0.08 * p)

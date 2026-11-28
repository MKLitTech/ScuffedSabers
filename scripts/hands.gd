class_name Hands
extends Node3D
## The two controllers: tracking, sabers, pointer dots, buttons and vibration.
## With a headset the controllers are XRController3D nodes. Without one (tests) they are plain Node3Ds you can move.

signal trigger_changed(hand: String, pressed: bool)
signal face_pressed(hand: String)
signal grip_held(hand: String)

const GRIP_HOLD := 1.0

var use_xr := false
var nodes := {}      # "L"/"R" -> Node3D
var state := {}      # "L"/"R" -> tracking dictionary
var sabers := {}
var cursors := {}
var _grip_down := {"L": -1.0, "R": -1.0}
var _grip_fired := {"L": false, "R": false}


func setup(xr: bool, parent_for_nodes: Node3D) -> void:
	use_xr = xr
	for h in ["L", "R"]:
		var n: Node3D
		if xr:
			var c := XRController3D.new()
			c.tracker = &"left_hand" if h == "L" else &"right_hand"
			c.pose = &"aim"
			c.button_pressed.connect(_on_button.bind(h, true))
			c.button_released.connect(_on_button.bind(h, false))
			n = c
		else:
			n = Node3D.new()
			n.position = Vector3(-0.2 if h == "L" else 0.2, 1.3, -0.3)
		n.name = "Hand" + h
		parent_for_nodes.add_child(n)
		nodes[h] = n
		state[h] = {"online": false, "pos": Vector3.ZERO, "dir": Vector3(0, 0, -1), "tip": Vector3.ZERO,
			"prev_tip": Vector3.ZERO, "vel": Vector3.ZERO, "speed": 0.0, "init": false}
		var col := Color("ff2a55") if h == "L" else Color("2a8cff")
		var s := Node3D.new()
		var blade := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.012
		cm.bottom_radius = 0.012
		cm.height = Chart.SABER_LEN
		cm.radial_segments = 8
		cm.rings = 1
		blade.mesh = cm
		blade.material_override = _unshaded(col)
		blade.rotation_degrees.x = 90.0
		blade.position.z = -Chart.SABER_LEN * 0.5
		s.add_child(blade)
		var glow := MeshInstance3D.new()
		var gm := CylinderMesh.new()
		gm.top_radius = 0.03
		gm.bottom_radius = 0.03
		gm.height = Chart.SABER_LEN
		gm.radial_segments = 8
		gm.rings = 1
		glow.mesh = gm
		var gmat := _unshaded(Color(col.r, col.g, col.b, 0.25))
		gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glow.material_override = gmat
		glow.rotation_degrees.x = 90.0
		glow.position.z = -Chart.SABER_LEN * 0.5
		s.add_child(glow)
		var hilt := MeshInstance3D.new()
		var hm := CylinderMesh.new()
		hm.top_radius = 0.02
		hm.bottom_radius = 0.02
		hm.height = 0.12
		hilt.mesh = hm
		hilt.material_override = _unshaded(Color(0.8, 0.8, 0.8))
		hilt.rotation_degrees.x = 90.0
		s.add_child(hilt)
		s.visible = false
		n.add_child(s)
		sabers[h] = s
		var cur := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.025
		sm.height = 0.05
		cur.mesh = sm
		var cmat := _unshaded(col.lightened(0.4))
		cmat.no_depth_test = true
		cmat.render_priority = 120
		cur.material_override = cmat
		cur.visible = false
		parent_for_nodes.add_child(cur)
		cursors[h] = cur


func _unshaded(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


func _on_button(button_name: String, pressed: bool, h: String) -> void:
	match button_name:
		"trigger_click":
			trigger_changed.emit(h, pressed)
		"ax_button", "by_button":
			if pressed:
				face_pressed.emit(h)
		"grip_click":
			_grip_down[h] = float(Time.get_ticks_msec()) / 1000.0 if pressed else -1.0
			_grip_fired[h] = false


func is_online(h: String) -> bool:
	return bool(state[h]["online"])


func any_online() -> bool:
	return is_online("L") or is_online("R")


func _tracking(h: String) -> bool:
	var n: Node3D = nodes[h]
	if use_xr:
		return (n as XRController3D).get_has_tracking_data()
	return bool(n.get_meta("online", true))


func update(delta: float) -> void:
	for h in ["L", "R"]:
		var st: Dictionary = state[h]
		var n: Node3D = nodes[h]
		var on := _tracking(h)
		st["online"] = on
		(sabers[h] as Node3D).visible = on
		if not on:
			st["init"] = false
			continue
		var pos := n.global_position
		var dir := (-n.global_transform.basis.z).normalized()
		st["pos"] = pos
		st["dir"] = dir
		st["prev_tip"] = st["tip"]
		st["tip"] = pos + dir * Chart.SABER_LEN
		if not st["init"]:
			st["prev_tip"] = st["tip"]
			st["vel"] = Vector3.ZERO
			st["init"] = true
		var step: Vector3 = (st["tip"] as Vector3) - (st["prev_tip"] as Vector3)
		st["speed"] = step.length() / delta if delta > 0.0 else 0.0
		if delta > 0.0:
			st["vel"] = (st["vel"] as Vector3).lerp(step / delta, 0.6)
		# holding a grip button for a second recenters
		if _grip_down[h] >= 0.0 and not _grip_fired[h] and float(Time.get_ticks_msec()) / 1000.0 - _grip_down[h] >= GRIP_HOLD:
			_grip_fired[h] = true
			grip_held.emit(h)


func place_cursor(h: String, world: Variant) -> void:
	var c: MeshInstance3D = cursors[h]
	if world == null:
		c.visible = false
	else:
		c.visible = true
		c.global_position = world


func hide_cursors() -> void:
	for h in cursors:
		(cursors[h] as Node3D).visible = false


func haptic(h: String, ms: float, amp := 0.7) -> void:
	if use_xr:
		(nodes[h] as XRController3D).trigger_haptic_pulse("haptic", 0.0, amp, ms / 1000.0, 0.0)

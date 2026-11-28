class_name Blocks
extends RefCounted
## Builds the blocks: a rounded, bevelled cube with a soft glow shell and an arrow (or dot) on the front.

static var _ready_done := false
static var _body_mesh: ArrayMesh
static var _face_mesh: QuadMesh
static var _body_mats := {}
static var _glow_mats := {}
static var _arrow_mat: StandardMaterial3D
static var _dot_mat: StandardMaterial3D

const FACES := [
	[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],
	[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
	[Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)],
	[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
	[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
	[Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)],
]


static func _ensure() -> void:
	if _ready_done:
		return
	_ready_done = true
	_body_mesh = rounded_box(Chart.BLOCK, 0.06, 6)
	_face_mesh = QuadMesh.new()
	_face_mesh.size = Vector2(Chart.BLOCK * 0.72, Chart.BLOCK * 0.72)
	for h in ["L", "R"]:
		var body := StandardMaterial3D.new()
		body.albedo_color = Color("e8284f") if h == "L" else Color("2a86ee")
		body.emission_enabled = true
		body.emission = Color("5a0c1c") if h == "L" else Color("0c2a5a")
		body.roughness = 0.45
		_body_mats[h] = body
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		glow.albedo_color = Color(1.0, 0.2, 0.4, 0.28) if h == "L" else Color(0.2, 0.6, 1.0, 0.28)
		glow.cull_mode = BaseMaterial3D.CULL_FRONT
		glow.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_glow_mats[h] = glow
	_arrow_mat = _icon_material("arrow")
	_dot_mat = _icon_material("dot")


static func make(h: String, dir: int) -> Node3D:
	_ensure()
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = _body_mesh
	body.material_override = _body_mats[h]
	root.add_child(body)
	var glow := MeshInstance3D.new()
	glow.mesh = _body_mesh
	glow.material_override = _glow_mats[h]
	glow.scale = Vector3.ONE * 1.18
	root.add_child(glow)
	var face := MeshInstance3D.new()
	face.mesh = _face_mesh
	face.material_override = _dot_mat if dir == 8 else _arrow_mat
	face.position.z = Chart.BLOCK * 0.5 + 0.002
	if dir != 8:
		face.rotation.z = Chart.DIRROT[dir]
	root.add_child(face)
	return root


## A cube with rounded edges: take a finely divided cube and pull every point toward the inner box.
static func rounded_box(size: float, radius: float, seg: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := size * 0.5
	var inner := half - radius
	for f in FACES:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		for i in seg:
			for j in seg:
				var pts: Array = []
				var nrm: Array = []
				for d in [[0, 0], [1, 0], [1, 1], [0, 1]]:
					var a := lerpf(-1.0, 1.0, float(i + d[0]) / seg)
					var b := lerpf(-1.0, 1.0, float(j + d[1]) / seg)
					var p: Vector3 = n * half + u * a * half + v * b * half
					var c := Vector3(clampf(p.x, -inner, inner), clampf(p.y, -inner, inner), clampf(p.z, -inner, inner))
					var nn: Vector3 = (p - c).normalized()
					pts.append(c + nn * radius)
					nrm.append(nn)
				for tri in [[0, 1, 2], [0, 2, 3]]:
					var ia: int = tri[0]
					var ib: int = tri[1]
					var ic: int = tri[2]
					# Godot treats clockwise triangles as the front face: make sure this one faces outward
					var geo: Vector3 = (pts[ic] - pts[ia]).cross(pts[ib] - pts[ia])
					if geo.dot(nrm[ia] + nrm[ib] + nrm[ic]) < 0.0:
						var tmp := ib
						ib = ic
						ic = tmp
					for k in [ia, ib, ic]:
						st.set_normal(nrm[k])
						st.add_vertex(pts[k])
	return st.commit()


static func _in_rrect(p: Vector2, x: float, y: float, w: float, h: float, r: float) -> bool:
	var q := (p - Vector2(x + w * 0.5, y + h * 0.5)).abs() - Vector2(w * 0.5 - r, h * 0.5 - r)
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - r <= 0.0


static func _icon_material(kind: String) -> StandardMaterial3D:
	var S := 128
	var img := Image.create(S, S, true, Image.FORMAT_RGBA8)
	# arrow pointing DOWN (each block rotates it)
	var arrow := PackedVector2Array([Vector2(64, 104), Vector2(20, 56), Vector2(49, 56), Vector2(49, 22), Vector2(79, 22), Vector2(79, 56), Vector2(108, 56)])
	for y in S:
		for x in S:
			var p := Vector2(x + 0.5, y + 0.5)
			var col := Color(0, 0, 0, 0)
			if _in_rrect(p, 6, 6, 116, 116, 26):
				col = Color(0.03, 0.024, 0.08, 0.9)
			if kind == "arrow":
				if Geometry2D.is_point_in_polygon(p, arrow):
					col = Color.WHITE
			elif p.distance_to(Vector2(64, 64)) <= 17.0:
				col = Color.WHITE
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m

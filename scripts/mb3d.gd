class_name MB3D
extends RefCounted
## Small helper that collects colored triangles and turns them into one mesh.
## All 3D art in the game is built from code with this.

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var xf := Transform3D.IDENTITY  # applied to everything added while it is set


func tri(a: Vector3, b: Vector3, d: Vector3, col: Color, ua := Vector2.ZERO, ub := Vector2.ZERO, ud := Vector2.ZERO) -> void:
	a = xf * a
	b = xf * b
	d = xf * d
	var nn := (d - a).cross(b - a).normalized()
	v.append(a); v.append(b); v.append(d)
	n.append(nn); n.append(nn); n.append(nn)
	c.append(col); c.append(col); c.append(col)
	uv.append(ua); uv.append(ub); uv.append(ud)


## Four corners going around the quad.
func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, ua := Vector2.ZERO, ub := Vector2.ZERO, ud := Vector2.ZERO, ue := Vector2.ZERO) -> void:
	tri(a, b, d, col, ua, ub, ud)
	tri(a, d, e, col, ua, ud, ue)


## Adds a ready-made mesh (sphere, cylinder, box...) moved by `t` and painted one color.
func add(mesh: Mesh, t: Transform3D, col: Color) -> void:
	var arr := mesh.surface_get_arrays(0)
	var mv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var mn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var mi: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var full := xf * t
	var nb := full.basis.inverse().transposed()
	for i in mi:
		v.append(full * mv[i])
		n.append((nb * mn[i]).normalized())
		c.append(col)
		uv.append(Vector2.ZERO)


func ball(center: Vector3, radius: Vector3, col: Color, detail := 8) -> void:
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = detail
	m.rings = maxi(3, detail / 2)
	add(m, Transform3D(Basis.from_scale(radius), center), col)


## A cylinder or cone standing on `base`, optionally tilted by `rot` (euler angles).
func cyl(base: Vector3, r_bot: float, r_top: float, height: float, col: Color, rot := Vector3.ZERO, sides := 7) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = r_bot
	m.top_radius = r_top
	m.height = height
	m.radial_segments = sides
	m.rings = 0
	var b := Basis.from_euler(rot)
	add(m, Transform3D(b, base + b * Vector3(0, height * 0.5, 0)), col)


func box(center: Vector3, size: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	var m := BoxMesh.new()
	m.size = size
	add(m, Transform3D(Basis.from_euler(rot), center), col)


func torus(center: Vector3, inner: float, outer: float, col: Color, rot := Vector3.ZERO, scale := Vector3.ONE, segs := 20) -> void:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = segs
	m.ring_segments = 6
	add(m, Transform3D(Basis.from_euler(rot) * Basis.from_scale(scale), center), col)


func is_empty() -> bool:
	return v.is_empty()


func mesh() -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## One shared material that shows the colors given to each triangle.
static func material(glow := false, alpha := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	if glow:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func instance(glow := false, alpha := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh()
	mi.material_override = material(glow, alpha)
	return mi

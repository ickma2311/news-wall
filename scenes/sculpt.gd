extends Node3D
## All model dimensions use the wall's design units. The wall converts them to metres.
const INK = "101829"
const METAL = "8099b2"
const ICE = "ceecfc"
const LIME = "d1ff67"
var materials := {}
var subject: Node3D
var accent := "ffcc5b"
var active := [false, false]
var elapsed := 0.0


func group(parent: Node3D, at := Vector3.ZERO) -> Node3D:
	var part := Node3D.new()
	parent.add_child(part)
	part.position = at
	return part


func paint(color: String) -> StandardMaterial3D:
	if color in materials:
		return materials[color]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.trim_prefix("+"))
	if color.begins_with("+"):
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if mat.albedo_color.a < 1:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.46
	materials[color] = mat
	return mat


func shape(parent: Node3D, mesh: Mesh, at: Vector3, color: String) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = paint(color)
	piece.position = at
	parent.add_child(piece)
	return piece


func box(parent: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return shape(parent, mesh, at, color)


func cylinder(
	parent: Node3D,
	at: Vector3,
	radius: float,
	height: float,
	color: String,
	sides := 32,
	top := -1.0
) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if top < 0 else top
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 0
	return shape(parent, mesh, at, color)


func ball(parent: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 32
	mesh.rings = 16
	var item := shape(parent, mesh, at, color)
	item.scale = size
	return item


func rod(parent: Node3D, a: Vector3, b: Vector3, radius: float, color: String) -> MeshInstance3D:
	var piece := cylinder(parent, (a + b) * 0.5, radius, a.distance_to(b), color, 10)
	piece.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	return piece


# Extrude a side elevation in the XY plane. Concave outlines work too.
func profile(
	parent: Node3D, points: PackedVector2Array, z: float, depth: float, color: String
) -> MeshInstance3D:
	var triangles := Geometry2D.triangulate_polygon(points)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in range(0, triangles.size(), 3):
		for side in [-1, 1]:
			for j in [0, 1, 2] if side == -1 else [2, 1, 0]:
				var p := points[triangles[i + j]]
				st.add_vertex(Vector3(p.x, p.y, depth * side / 2))
	if Geometry2D.is_polygon_clockwise(points):
		points.reverse()
	for i in points.size():
		var a := points[i - 1]
		var b := points[i]
		var v := Vector3(a.x, a.y, -depth / 2)
		var w := Vector3(b.x, b.y, -depth / 2)
		var h := Vector3(0, 0, depth)
		for p in [v, v + h, w + h, v, w + h, w]:
			st.add_vertex(p)
	st.generate_normals()
	return shape(parent, st.commit(), Vector3(0, 0, z), color)


func plinth(width: float, depth: float):
	subject = group(self)
	for layer in [
		[-52, 14, .78, "0b162f"],
		[-43, 5, .88, "+" + accent],
		[-29, 24, .94, "132742"],
		[-17, 5, .996, "+" + accent],
		[-9, 11, 1., "386182"],
		[-2, 3, .999, "203955"]
	]:
		var base := cylinder(self, Vector3(0, layer[0], 0), 1, layer[1], layer[3], 96)
		base.scale = Vector3(width * layer[2], 1, depth * layer[2])
	for j in 48:
		var a := j * TAU / 48
		var stud := box(
			self,
			Vector3(.94 * width * cos(a), -29, .94 * depth * sin(a)),
			Vector3(4, 9, 4),
			"+" + accent if j % 6 == 0 else "5483a1"
		)
		stud.rotation.y = -a


func tree(at: Vector3, height: float):
	cylinder(self, at + Vector3.UP * height * .26, 3, height * .52, "353850", 8)
	ball(self, at + Vector3.UP * height * .69, Vector3(.53, .75, .53) * height, "348f86")
	ball(self, at + Vector3(-.14, .78, .11) * height, Vector3(.32, .46, .32) * height, "69bca0")


func building(at: Vector3, width: float, height: float, color: String):
	var block := group(self, at)
	box(block, Vector3.UP * height * .5, Vector3(width, height, width * .77), color)
	box(block, Vector3.UP * height, Vector3(width + 2, 3, width * .77 + 2), "89a4bd")
	box(block, Vector3.UP * (height + 5), Vector3(width * .59, 8, width * .45), "4d698e")
	for i in range(12, int(height) - 4, 16):
		box(block, Vector3(0, i, width * .39), Vector3(width * .86, 7, 1), "234462")
		if i % 3 != 0:
			box(
				block,
				Vector3(-width * .19 if i % 5 < 3 else width * .2, i, width * .39 + 1),
				Vector3(width * .29, 5, 1),
				"+fcdaa0"
			)
	for x in [-.27, 0, .27]:
		box(block, Vector3(x * width, height * .5, width * .4 + 2), Vector3(2, height, 1), color)


func action(_index: int):
	pass


func advance(dt: float):
	elapsed += dt

extends "sculpt.gd"
## Shared 3D parts, drawn and picked in their own local coordinate systems.
const FOCUS = "acffdd"
const PALE = "e7f5ff"
var targets: Dictionary = {}
var typeface := FontVariation.new()


func _init():
	typeface.base_font = preload("res://assets/type/SpaceGrotesk.ttf")
	typeface.variation_opentype = {"weight": 650}


func tag(parent: Node3D, at: Vector3, words: String, size: float, color := PALE) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.font = typeface
	label.font_size = 64
	label.pixel_size = size / 64.
	label.modulate = Color(color)
	label.outline_size = 7
	label.outline_modulate = Color("020f26d9")
	label.position = at
	label.double_sided = true
	label.extra_cull_margin = 2.
	parent.add_child(label)
	return label


func halo(parent: Node3D, at: Vector3, radius: float, color: String, edge := 0.) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2 * radius
	var glow := shape(parent, quad, at, "ffffff")
	var shader := ShaderMaterial.new()
	shader.shader = preload("halo.gdshader")
	shader.set_shader_parameter("tint", Color(color))
	shader.set_shader_parameter("edge", edge)
	glow.material_override = shader
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return glow


# A thin ribbon that follows a curve in world space. No screen-space lines.
func ribbon(parent: Node3D, points: PackedVector3Array, width: float, color: String):
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in points.size():
		var tangent := points[mini(i + 1, points.size() - 1)] - points[maxi(0, i - 1)]
		var normal := tangent.cross(Vector3.BACK).normalized() * width * .5
		strip.add_vertex(points[i] + normal)
		strip.add_vertex(points[i] - normal)
	var mesh := shape(parent, strip.commit(), Vector3.ZERO, "+" + color)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paint("+" + color).cull_mode = BaseMaterial3D.CULL_DISABLED
	return mesh


func arc(
	parent: Node3D, radius: float, width: float, color: String, start := 0., end := TAU
) -> MeshInstance3D:
	var points := PackedVector3Array()
	var count := maxi(12, ceili((end - start) * 24))
	for i in count + 1:
		var a := lerpf(start, end, i / float(count))
		points.append(Vector3(cos(a), sin(a), 0) * radius)
	return ribbon(parent, points, width, color)


func target(node: Node3D, id: String, bounds: AABB):
	targets[node] = [id, bounds]


func pick(origin: Vector3, ray: Vector3) -> Dictionary:
	var best := {"id": "", "point": origin + ray * 2.5, "distance": INF}
	for node in targets:
		if not node.is_visible_in_tree():
			continue
		var xf: Transform3D = node.global_transform.affine_inverse()
		var local := xf * origin
		var direction := xf.basis * ray
		var box_hit = targets[node][1].intersects_ray(local, direction)
		if box_hit == null:
			continue
		var id: String = targets[node][0]
		if id == "earth":
			var axis := direction.normalized()
			var along := -local.dot(axis)
			var gap: float = targets[node][1].end.x ** 2 - (local + axis * along).length_squared()
			if gap < 0 or along < 0:
				continue
			box_hit = local + axis * (along - sqrt(gap))
		var point: Vector3 = node.global_transform * box_hit
		var distance := point.distance_to(origin)
		if distance < best.distance:
			best = {"id": id, "point": point, "distance": distance}
	return best


func letters(parent: Node3D, at: Vector3, words: String, size: float, tone: String):
	var mesh := TextMesh.new()
	mesh.font = typeface
	mesh.font_size = 64
	mesh.pixel_size = size / 64.
	mesh.depth = 4.
	mesh.text = words
	return shape(parent, mesh, at, "+" + tone)

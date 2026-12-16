extends "space.gd"
const RADIUS = 806.
var sphere := MeshInstance3D.new()
var yaw := 0.
var pitch := 0.
var goal_yaw := 0.
var goal_pitch := 0.
var beacons: Array[Node3D] = []
var rings: Array[Node3D] = []
var paths: Array[Node3D] = []
var sparks: Array[MeshInstance3D] = []
var time := 0.
var selected := 0


func _ready():
	var mesh := SphereMesh.new()
	mesh.radius = RADIUS
	mesh.height = RADIUS * 2
	mesh.radial_segments = 128
	mesh.rings = 64
	sphere.mesh = mesh
	var shader := ShaderMaterial.new()
	shader.shader = preload("earth.gdshader")
	var land := Image.create_from_data(
		2048, 1024, false, Image.FORMAT_R8, FileAccess.get_file_as_bytes("res://data/land.bin")
	)
	land.generate_mipmaps()
	shader.set_shader_parameter("land", ImageTexture.create_from_image(land))
	sphere.material_override = shader
	add_child(sphere)
	var glow := halo(self, Vector3.ZERO, 1310, "3998ff", .646)
	glow.rotation.x = .10
	# Inclined routes pass behind the planet and emerge on the opposite side.
	for angle in [-.32, .25]:
		var orbit := group(self)
		orbit.rotation = Vector3(1.28, 0, angle)
		orbit.rotation_order = EULER_ORDER_ZXY
		arc(orbit, 1130, 3.5, "4289c499")
		arc(orbit, 1130, 5.0, "91dfff", 1.1, 1.6)
		var satellite := group(orbit)
		var dot := ball(satellite, Vector3(1130, 0, 0), Vector3.ONE * 17, "+a4efff")
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rings.append(satellite)


func mount(stories: Array, space: Node3D):
	space.target(sphere, "earth", AABB(-Vector3.ONE * RADIUS, Vector3.ONE * RADIUS * 2))
	for i in stories.size():
		var coords: Array = stories[i].coords
		var lat := deg_to_rad(coords[0])
		var lon := deg_to_rad(coords[1])
		var normal := Vector3(sin(lon) * cos(lat), sin(lat), cos(lon) * cos(lat))
		var marker := group(sphere, normal * (RADIUS + 18))
		var color: String = stories[i].color
		arc(marker, 29, 3.5, color)
		ball(marker, Vector3.ZERO, Vector3.ONE * 26, "+" + color)
		halo(marker, Vector3.ZERO, 127, color)
		beacons.append(marker)
		space.target(marker, "pin" + str(i), AABB(Vector3(-55, -55, -15), Vector3(110, 110, 40)))
	# Connect the actual latitude/longitude anchors with raised great-circle arcs.
	for i in beacons.size():
		var p := PackedVector3Array()
		for step in 97:
			var u := step / 96.
			var n := beacons[i].position.slerp(beacons[(i + 1) % beacons.size()].position, u)
			p.append(n.normalized() * (RADIUS + 12 + 260 * sin(u * PI)))
		paths.append(ribbon(sphere, p, 4.4, "79deffcf"))
		sparks.append(ball(sphere, p[0], Vector3.ONE * 15, "+ceffff"))


func focus(index: int, coords: Array, snap := false):
	selected = index
	goal_yaw = -deg_to_rad(coords[1])
	goal_pitch = deg_to_rad(coords[0]) - .17
	if snap:
		yaw = goal_yaw
		pitch = goal_pitch
	advance(0.)


func advance(dt: float):
	time += dt
	var decay := 1. - exp(-dt * 5.3)
	yaw = lerp_angle(yaw, goal_yaw, decay)
	pitch = lerp_angle(pitch, goal_pitch, decay)
	sphere.basis = Basis(Vector3.RIGHT, pitch) * Basis(Vector3.UP, yaw)
	for i in rings.size():
		rings[i].rotation.z = (time * .153 + 1.1) * (1 if i == 0 else -1)
	for i in beacons.size():
		var beacon := beacons[i]
		beacon.basis = sphere.basis.inverse()
		beacon.visible = (sphere.basis * beacon.position).z > RADIUS * .25
		# De-clutter adjacent locations while their selected neighbor has a larger pin.
		if i != selected and beacon.position.distance_to(beacons[selected].position) < 65.:
			beacon.visible = false
		var factor := 1. if i == selected else .46
		beacon.scale = Vector3.ONE * factor
		var u := fmod(time * .17 + .32 * i, 1.)
		var n := beacon.position.slerp(beacons[(i + 1) % beacons.size()].position, u)
		sparks[i].position = n.normalized() * (RADIUS + 12 + 260 * sin(u * PI))

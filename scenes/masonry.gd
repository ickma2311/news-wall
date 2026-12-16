extends "space.gd"
## A walk-around cylinder of staggered masonry with an opening onto the globe.
const R = 2230.
const HALF = 11
const WIDTH = .188
const SHADES = ["152440", "182945", "1b2e4b", "162846", "132542", "1a2d48"]
var ledges := {}
var masonry_materials := {}
var washes := {}
var backlights := {}


func brick(parent: Node3D, w: float, h: float, d: float, color: String):
	var c := 7.
	var poly := PackedVector2Array(
		[
			Vector2(-w / 2 + c, h / 2),
			Vector2(w / 2 - c, h / 2),
			Vector2(w / 2, h / 2 - c),
			Vector2(w / 2, -h / 2 + c),
			Vector2(w / 2 - c, -h / 2),
			Vector2(-w / 2 + c, -h / 2),
			Vector2(-w / 2, -h / 2 + c),
			Vector2(-w / 2, h / 2 - c)
		]
	)
	var block := profile(parent, poly, 0, d, color)
	block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cache_key := color + str(roundi(w))
	if not masonry_materials.has(cache_key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("ceramic.gdshader")
		mat.set_shader_parameter("stone", Color(color))
		mat.set_shader_parameter("half_size", Vector2(w, h) * .5)
		masonry_materials[cache_key] = mat
	block.material_override = masonry_materials[cache_key]


func _ready():
	# Dark backing behind the mortar gaps.
	for side in [-1, 1]:
		for j in 10:
			var a: float = side * (.434 + j * .199)
			var backing := box(
				self, Vector3(0, 0, -2300).rotated(Vector3.UP, a), Vector3(463, 3060, 20), "+070e1b"
			)
			backing.rotation.y = a
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for row in range(-9, 10):
		for j in range(-HALF, HALF + 1):
			var angle := (j + (.5 if row % 2 == 0 else 0.)) * WIDTH
			var y := row * 158.
			var size := WIDTH
			var edge := .334
			# Cut each course to the jamb on either side of the central opening.
			if absf(y) < 806.:
				if absf(angle) + WIDTH * .5 <= edge:
					continue
				size = minf(WIDTH, absf(angle) + WIDTH * .5 - edge)
				angle += signf(angle) * (WIDTH - size) * .5
			var depth := rng.randf_range(64., 103.)
			var section := group(self, Vector3(0, y, -R).rotated(Vector3.UP, angle))
			section.rotation.y = angle
			brick(
				section,
				2. * (R - depth * .5) * tan(size / 2.) - 8.,
				151.,
				depth,
				SHADES[rng.randi_range(0, 5)]
			)
	# The two side bays bend inward. Both rows share the same wall and shelves.
	for side in [-1, 1]:
		for level in [1, -1]:
			var anchor := group(self, Vector3(side * 984, 98 if level == 1 else -494, -1776))
			var slot: int = side * (1 if level == 1 else 2)
			anchor.rotation.y = -side * .507
			ledges[slot] = anchor
			box(anchor, Vector3(0, -17, 7), Vector3(700, 57, 476), "111f35")
			box(anchor, Vector3(0, 14, 10), Vector3(703, 11, 486), "2d4361")
			var front := group(anchor, Vector3(0, -54, 176))
			brick(front, 700, 105, 146, "132544")
			box(anchor, Vector3(0, -107, 179), Vector3(682, 5, 137), "293e55")
			var lip := box(anchor, Vector3(0, 4, 256), Vector3(682, 6, 5), "+9ed5ff")
			lip.name = "Strip"
			# Color washes up the wall from a concealed light behind each model.
			var quad := QuadMesh.new()
			quad.size = Vector2(803, 452)
			var wash := shape(anchor, quad, Vector3(0, 245, -64), "ffffff")
			var mat := ShaderMaterial.new()
			mat.shader = preload("wash.gdshader")
			wash.material_override = mat
			wash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			washes[slot] = mat
			var trim := halo(anchor, Vector3(0, 4, 260), 347, "41e7ff")
			trim.scale.y = .080
			backlights[slot] = trim.material_override
			for x in [-1, 1]:
				box(anchor, Vector3(274 * x, -86, -56), Vector3(33, 130, 162), "18283f")
	# Outer arch with separated illuminated segments.
	var frame := group(self, Vector3(0, 188, -1980))
	for side in [-1, 1]:
		for k in 6:
			var a: float = side * PI / 2. + (k - 3) * .35
			arc(frame, 731, 6, "4ab5d8", a + .06, a + .30)
	# Overhead ribs carry through to the floor outside the center of view.
	for side in [-1, 1]:
		for k in 6:
			var angle: float = side * (.793 + k * .228)
			var spine := group(self, Vector3(0, 0, -2104).rotated(Vector3.UP, angle))
			spine.rotation.y = angle
			box(spine, Vector3.ZERO, Vector3(48, 2440, 66), "102039")
			box(spine, Vector3(0, 0, 34), Vector3(6, 2200, 4), "+4877a3")
			for n in range(-2, 3):
				box(spine, Vector3(0, 320 * n, 36), Vector3(7, 103, 7), "+84d6fa")
	for spec in [[718., 34., "14263e"], [698., 7., "48789e"], [688., 2., "98dfff"]]:
		arc(frame, spec[0], spec[1], spec[2])
	for i in 80:
		var a := i * TAU / 80.
		var length := 22 if i % 5 == 0 else 9
		var tick := box(
			frame, Vector3(718 * cos(a), 718 * sin(a), 5), Vector3(length, 3, 3), "+669dc5"
		)
		tick.rotation.z = a
	# Walk-in footprint, marked by concentric strips on the floor.
	var floor_base := cylinder(self, Vector3(0, -858, 0), 3700, 52, "0a1427", 96)
	floor_base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for r in [520, 1100, 1600, 1650, 1950]:
		var stripe := arc(self, r, 5, "224969")
		stripe.position.y = -830
		stripe.rotation.x = PI / 2
	for j in 32:
		var edge := group(self)
		edge.rotation.y = j * TAU / 32
		box(edge, Vector3(0, -829, -1075), Vector3(2, 2, 2120), "+213653")


func set_topic(slot: int, tint: String):
	ledges[slot].get_node("Strip").material_override = paint("+" + tint)
	washes[slot].set_shader_parameter("accent", Color(tint))
	backlights[slot].set_shader_parameter("tint", Color(tint))


func highlight(slot: int, weight: float):
	washes[slot].set_shader_parameter("brightness", .83 + weight * 1.24)

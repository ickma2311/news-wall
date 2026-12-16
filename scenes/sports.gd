extends "space.gd"
## An illustrative shot into a miniature stadium. No likenesses or team marks.
var football: Node3D
var progress := 0.
var scored := false
var trail: Array[MeshInstance3D] = []
var score: Label3D


func _ready():
	plinth(414, 212)
	for j in 11:
		box(self, Vector3((j - 5) * 55, 6, 0), Vector3(55, 9, 254), "279078" if j % 2 else "2ba373")
	for z in [-118, 118]:
		box(self, Vector3(0, 12, z), Vector3(592, 2, 4), "+c4ffdd")
	for x in [-294, 0, 294]:
		box(self, Vector3(x, 12, 0), Vector3(3, 2, 237), "+d5ffe5")
	for side in [-1, 1]:
		var goal := group(self, Vector3(292 * side, 12, 0))
		for z in [-61, 61]:
			box(goal, Vector3(0, 41, z), Vector3(5, 82, 5), "+f2fbff")
			box(goal, Vector3(-side * 60, 1, z * 1.4), Vector3(121, 2, 3), "+d5ffe5")
		box(goal, Vector3(-side * 120, 1, 0), Vector3(3, 2, 174), "+d5ffe5")
		box(goal, Vector3(0, 82, 0), Vector3(6, 6, 126), "+ffffff")
		for k in 8:
			box(goal, Vector3(side * 37, k * 11, 0), Vector3(2, 1.5, 124), "+91bbcf")
		for k in 10:
			box(goal, Vector3(side * 37, 41, k * 13 - 58), Vector3(1.5, 82, 2), "+91bbcf")
		rod(self, Vector3(221 * side, 0, -114), Vector3(221 * side, 198, -114), 5, METAL)
		box(self, Vector3(221 * side, 200, -114), Vector3(86, 34, 12), INK)
		for k in 5:
			box(self, Vector3(221 * side + 16 * k - 32, 200, -106), Vector3(13, 24, 4), "+edfff5")
		halo(self, Vector3(221 * side, 200, -100), 80, "98deff")
	for row in 4:
		box(self, Vector3(0, 25 + 21 * row, -134 - 11 * row), Vector3(420, 27, 20), "233666")
		for k in 18:
			box(
				self,
				Vector3(-192 + 23 * k, 38 + 21 * row, -126 - 11 * row),
				Vector3(17, 13, 12),
				"ec605c" if k < 9 else "80dbfe"
			)
	box(self, Vector3(0, 147, -156), Vector3(215, 74, 15), INK)
	score = tag(self, Vector3(0, 147, -141), "SYD 1–0 AKL", 31, "fcf2db")
	var circle := arc(self, 51, 3, "d5ffe5")
	circle.rotation.x = -PI / 2
	circle.position.y = 13
	football = group(subject)
	var leather := ball(football, Vector3.ZERO, Vector3.ONE * 76, "fffef1")
	var material := ShaderMaterial.new()
	material.shader = preload("ball.gdshader")
	leather.material_override = material
	for i in range(1, 19):
		var p := ball(self, trajectory(i / 19.), Vector3.ONE * 7, "+ffcb78")
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		trail.append(p)
	advance(0)


func trajectory(t: float) -> Vector3:
	# Illustrate the deflection with two arcs. This is not tracking data.
	var start := Vector3(-182, 51, 73)
	var glance := Vector3(122, 117, -32)
	var net := Vector3(325, 51, 0)
	if t < .61:
		var u := t / .61
		return start.lerp(glance, u) + Vector3.UP * 256 * u * (1. - u)
	var v := (t - .61) / .39
	return glance.lerp(net, v) + Vector3.UP * 211 * v * (1. - v)


func action(index: int):
	active[index] = not active[index]
	if index == 0:
		progress = 0.
		scored = false
		score.text = "63′" if active[0] else "SYD 1–0 AKL"


func advance(dt: float):
	super(dt)
	if active[0]:
		progress = minf(1., progress + dt * (.23 if active[1] else .64))
		if progress >= 1.:
			active[0] = false
			scored = true
			score.text = "SYD 1–0 AKL"
	var t := progress
	football.position = trajectory(t)
	for j in trail.size():
		trail[j].visible = (active[0] or scored) and (j + 1) / 19. < t - .08
	football.rotation.z = -t * TAU * 1.73

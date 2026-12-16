extends "sculpt.gd"

var plans: Node3D
var roofs: Array[Node3D] = []
var pulses: Array[Node3D] = []
var wires: Array[Node3D] = []
var expansion := 0.0
var reveal := 0.0


func _ready():
	plinth(411, 210)
	for i in [-1, 1]:
		for x in [216, 266, 309]:
			tree(Vector3(i * x, 4, 62), 47 + int(x) % 17)
		for x in [75, 121]:
			tree(Vector3(i * x, 4, -123), 61)
		box(self, Vector3(i * 214, 7, 4), Vector3(169, 12, 136), "395777")
	plans = group(self)
	hall(subject, Vector3(0, 8, 28), 1.24, "37d2ba")
	for side in [-1, 1]:
		hall(plans, Vector3(side * 215, 14, -9), .91, "ffb447")
		var wire := box(self, Vector3(side * 165, 4, 91), Vector3(110, 6, 5), "+" + LIME)
		wire.position.y = 16
		wires.append(wire)
		for j in 3:
			var pulse := ball(self, Vector3(side * 110, 16, 91), Vector3.ONE * 11, "+ffffff")
			pulses.append(pulse)
		for x in [130, 215]:
			box(self, Vector3(side * x, 16, 70), Vector3(5, 5, 41), "+" + LIME)
	for i in 3:
		var pole := group(self, Vector3(-179 + i * 155, 4, -124))
		var height := 161 if i == 1 else 127
		cylinder(pole, Vector3.UP * height / 2, 9, height, ICE, 12, 4)
		var blades := group(pole, Vector3(0, height, 8))
		blades.add_to_group("turbines")
		for j in 3:
			var arm := group(blades)
			arm.rotation.z = j * TAU / 3
			cylinder(arm, Vector3.UP * 33, 6, 66, ICE, 8, 1)
		ball(blades, Vector3.ZERO, Vector3.ONE * 17, "93bace")
	advance(0)


func hall(parent: Node3D, pos: Vector3, factor: float, trim: String):
	var base := group(parent, pos)
	base.scale = Vector3.ONE * factor
	box(base, Vector3.ZERO, Vector3(170, 12, 132), METAL)
	for x in [-1, 1]:
		box(base, Vector3(x * 80, 46, 0), Vector3(8, 90, 124), "9fb6c9")
	for row in 2:
		for i in 6:
			var rack := group(base, Vector3(-60 + i * 24, 46, 39 - row * 61))
			box(rack, Vector3.ZERO, Vector3(21, 79, 31), INK)
			for k in range(-28, 36, 12):
				box(rack, Vector3(0, k, 16), Vector3(15, 3, 1), "+" + trim)
	var roof := group(base)
	roofs.append(roof)
	box(roof, Vector3(0, 97, 0), Vector3(179, 12, 138), "c4e2f4")
	box(roof, Vector3(0, 47, 63), Vector3(160, 87, 7), "618aa4")
	for i in range(-70, 75, 12):
		box(roof, Vector3(i, 46, 68), Vector3(4, 77, 4), "aacedd")
	box(roof, Vector3(0, 88, 69), Vector3(164, 10, 6), "+" + trim)
	for x in [-50, 0, 50]:
		box(roof, Vector3(x, 111, -15), Vector3(43, 15, 67), METAL)
		for z in [0, -29]:
			cylinder(roof, Vector3(x, 120, z), 13, 4, INK)


func action(index: int):
	active[index] = not active[index]


func advance(dt: float):
	super(dt)
	expansion = move_toward(expansion, float(active[0]), dt * 1.5)
	plans.visible = expansion > 0
	plans.scale.y = maxf(.001, smoothstep(0, 1, expansion))
	reveal = move_toward(reveal, float(active[1]), dt * 1.8)
	for roof in roofs:
		roof.position.y = smoothstep(0, 1, reveal) * 75
		roof.rotation.x = -reveal * 1.48
		roof.position.z = -reveal * 149
	for j in pulses.size():
		pulses[j].visible = expansion > .6
		pulses[j].position.x = (
			(-1 if j < 3 else 1) * (110 + 109 * fmod(elapsed * .54 + (j % 3) / 3., 1.))
		)
	for wire in wires:
		wire.visible = expansion > .25
	for blades in get_tree().get_nodes_in_group("turbines"):
		blades.rotation.z = elapsed * 1.33

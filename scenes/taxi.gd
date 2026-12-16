extends "space.gd"

const GOLD = "ffb937"
const TRIM = "ffe58d"
var car: Node3D
var contact: MeshInstance3D
var doors: Array[Node3D] = []
var wheels: Array[Node3D] = []
var lift := 0.0
var travel := 0.0
var start_x := 0.0
var scanners: Node3D
var lanes: Array[Node3D] = []


func _ready():
	plinth(415, 208)
	var road := group(self)
	box(road, Vector3(0, 3, 0), Vector3(690, 6, 197), "303e55")
	for i in [-1, 1]:
		box(road, Vector3(0, 7, i * 88), Vector3(679, 2, 3), "+a2bcd0")
	for x in range(-310, 320, 64):
		lanes.append(box(road, Vector3(x, 7, 66), Vector3(30, 1.5, 4), "+dceaf5"))
	for z in range(-70, 61, 22):
		box(road, Vector3(-278, 7, z), Vector3(53, 1, 12), "c1d0e1")
	box(self, Vector3(0, 6, -116), Vector3(626, 13, 37), "a8b6cd")
	building(Vector3(196, 6, -122), 61, 231, "5677a1")
	building(Vector3(250, 6, -100), 43, 170, "6882a8")
	building(Vector3(135, 6, -134), 49, 139, "435e91")
	building(Vector3(-160, 6, -129), 66, 134, "6c8db9")
	building(Vector3(-220, 6, -111), 50, 185, "455f93")
	building(Vector3(23, 3, -151), 62, 148, "597e9a")
	building(Vector3(-51, 2, -148), 52, 187, "596bad")
	for x in [-286, -121, 87, 286]:
		tree(Vector3(x, 11, -105), 64 if abs(x) < 200 else 86)
	for x in [-243, 251]:
		rod(self, Vector3(x, 9, -85), Vector3(x, 194, -85), 3, "93aac6")
		rod(self, Vector3(x, 194, -85), Vector3(x, 194, -49), 3, "93aac6")
		box(self, Vector3(x, 192, -46), Vector3(13, 5, 27), "+fff6c7")
	car = group(subject, Vector3(10, 8, 6))
	contact = ball(car, Vector3(0, 1, 0), Vector3(427, 3, 176), "080e1b")
	# Wheel arches, a low nose, a continuous canopy and a tapered tail.
	profile(
		car,
		[
			Vector2(-207, 24),
			Vector2(-194, 55),
			Vector2(-129, 78),
			Vector2(164, 77),
			Vector2(205, 67),
			Vector2(203, 24),
			Vector2(177, 18),
			Vector2(169, 48),
			Vector2(150, 68),
			Vector2(113, 68),
			Vector2(91, 45),
			Vector2(88, 17),
			Vector2(-91, 17),
			Vector2(-94, 45),
			Vector2(-113, 68),
			Vector2(-151, 68),
			Vector2(-174, 46),
			Vector2(-179, 20)
		],
		0,
		151,
		GOLD
	)
	var windshield := profile(
		car,
		[
			Vector2(-133, 76),
			Vector2(-46, 123),
			Vector2(-23, 128),
			Vector2(-23, 120),
			Vector2(-110, 74)
		],
		0,
		137,
		"253954"
	)
	var glaze := ShaderMaterial.new()
	glaze.shader = preload("glazing.gdshader")
	windshield.material_override = glaze
	var rear := profile(
		car,
		[Vector2(51, 122), Vector2(72, 124), Vector2(184, 75), Vector2(130, 75)],
		0,
		138,
		"1a2d44"
	)
	rear.material_override = glaze
	box(car, Vector3(16, 125, 0), Vector3(88, 6, 135), "142334")
	box(car, Vector3(0, 78, 0), Vector3(174, 5, 137), INK)
	box(car, Vector3(-69, 93, 0), Vector3(9, 17, 53), "+78d9f6").rotation.z = -.27
	for side in [-1, 1]:
		var seat := group(car, Vector3(19, 80, 34 * side))
		box(seat, Vector3(0, 4, 0), Vector3(53, 8, 42), "e7dccc")
		box(seat, Vector3(25, 18, 0), Vector3(10, 36, 44), "ebe1ce").rotation.z = -.14
		box(seat, Vector3(30, 34, 0), Vector3(9, 10, 32), "fff3de")
		for k in range(-1, 2):
			box(seat, Vector3(19, 21, k * 10), Vector3(2, 23, 1.7), "aa9b92").rotation.z = -.14
		var door := group(car, Vector3(-97, 76, side * 76))
		doors.append(door)
		var shell := group(door, Vector3(97, -76, 0))
		profile(
			shell,
			[Vector2(-86, 22), Vector2(77, 22), Vector2(87, 81), Vector2(-101, 81)],
			0,
			5,
			GOLD
		)
		profile(
			shell,
			[Vector2(-103, 81), Vector2(-37, 124), Vector2(63, 123), Vector2(94, 81)],
			0,
			4,
			"182e47"
		)
		profile(
			shell,
			[Vector2(-79, 87), Vector2(-32, 119), Vector2(51, 117), Vector2(70, 88)],
			side * 2.2,
			1,
			"33546a"
		)
		profile(
			shell,
			[Vector2(-60, 89), Vector2(-29, 117), Vector2(-6, 117), Vector2(-37, 89)],
			side * 3,
			1,
			"527688"
		)
		rod(shell, Vector3(-91, 75, side * 3), Vector3(86, 79, side * 3), 1.8, TRIM)
		# The checkered door trim and reading lamp move with their hinge.
		for k in 9:
			box(shell, Vector3(-66 + k * 9, 37 + (k % 2) * 8, side * 3), Vector3(8, 8, 1), INK)
		box(shell, Vector3(0, 50, -side * 3), Vector3(116, 19, 2), "343349")
		box(shell, Vector3(12, 56, -side * 5), Vector3(83, 2, 2), "+ffe5a1")
		rod(shell, Vector3(-77, 86, side * 3), Vector3(-68, 86, side * 18), 2.3, INK)
		ball(shell, Vector3(-66, 87, side * 19), Vector3(17, 9, 12), GOLD)
		box(shell, Vector3(59, 68, side * 3), Vector3(19, 3, 2), "976229")
		rod(car, Vector3(-127, 78, side * 68), Vector3(-39, 124, side * 68), 3, TRIM)
		rod(car, Vector3(63, 124, side * 68), Vector3(185, 74, side * 68), 3, GOLD)
		box(car, Vector3(0, 17, side * 74), Vector3(176, 7, 5), INK)
		for x in [-133, 132]:
			var wheel := group(car, Vector3(x, 34, side * 68))
			wheels.append(wheel)
			for layer in [
				[36, 23, 0, "101525"],
				[27, 24, side * 2, "283245"],
				[23, 25, side * 3, "e1a039"],
				[16, 26, side * 4, INK],
				[6, 27, side * 5, TRIM]
			]:
				cylinder(wheel, Vector3(0, 0, layer[2]), layer[0], layer[1], layer[3]).rotation.x = (
					PI / 2
				)
			for i in 7:
				var spoke := group(wheel)
				spoke.rotation.z = TAU * i / 7
				box(spoke, Vector3(0, 14, side * 18), Vector3(5, 18, 2), TRIM).rotation.z = .34
	cylinder(car, Vector3(0, 136, 0), 21, 12, "293955")
	cylinder(car, Vector3(0, 145, 0), 19, 7, "+88eafa")
	scanners = group(car, Vector3(0, 145, 0))
	for j in 2:
		ball(scanners, Vector3(0, 0, 20 if j else -20), Vector3(6, 5, 5), "+ffffff")
	for j in range(-2, 3):
		box(car, Vector3(-64, 93, j * 8), Vector3(2, 8, 4), "+254c85")
		box(car, Vector3(207, 37, j * 7), Vector3(3, 3, 4), "293851")
	box(car, Vector3(206, 47, 0), Vector3(3, 11, 35), "152737")
	box(car, Vector3(-202, 30, 0), Vector3(12, 16, 142), INK)
	box(car, Vector3(-199, 50, 0), Vector3(6, 6, 145), "+fff8d9")
	box(car, Vector3(205, 55, 0), Vector3(4, 7, 148), "+ff6132")
	box(car, Vector3(-205, 23, 0), Vector3(9, 4, 152), "8095a5")
	box(car, Vector3(0, 25, 0), Vector3(345, 10, 112), INK)
	for side in [-1, 1]:
		box(car, Vector3(-201, 38, side * 52), Vector3(10, 7, 24), "+c9fffc")
		box(car, Vector3(200, 35, side * 52), Vector3(12, 7, 25), INK)
		var beam := halo(car, Vector3(-210, 45, side * 54), 26, "7bdcff")
		beam.rotation.y = -PI / 2
		var headlight := SpotLight3D.new()
		car.add_child(headlight)
		headlight.position = Vector3(-212, 38, 54 * side)
		headlight.rotation = Vector3(-.33, PI / 2, 0)
		headlight.light_color = Color("b5eaff")
		headlight.light_energy = .3
		headlight.spot_range = .23
		headlight.spot_angle = 20


func action(index: int):
	if index == 0:
		active[0] = not active[0]
		active[1] = false
		travel = 0
		start_x = car.position.x
	else:
		active[0] = false
		active[1] = not active[1]


func advance(dt: float):
	super(dt)
	scanners.rotation.y = elapsed * 2.4
	lift = move_toward(lift, 1.0 if active[1] else 0.0, dt * 1.35)
	for i in 2:
		doors[i].rotation.y = (1 if i == 0 else -1) * smoothstep(0.0, 1.0, lift) * .94
	if active[0] and lift == 0:
		travel = minf(travel + dt, 3.4)
		var phase := travel / 3.4
		# Scroll the lane as the car approaches the passenger, then ease to a stop.
		var progress := smoothstep(0., 1., phase)
		car.position.x = lerpf(start_x, -107., progress)
		car.position.z = 6 + sin(phase * PI) * 26
		car.rotation.y = cos(phase * PI) * sin(phase * PI) * .24
		for i in lanes.size():
			lanes[i].position.x = wrapf(-310 + i * 64 + progress * 640, -320., 320.)
		for wheel in wheels:
			wheel.rotation.z = (640 * progress + start_x - car.position.x) / 36.0
		if travel >= 3.4:
			active = [false, true]
	elif not active[0] and lift == 0:
		var old := car.position.x
		car.position.x = move_toward(old, 10., dt * 110)
		car.position.z = move_toward(car.position.z, 6., dt * 60)
		car.rotation.y = move_toward(car.rotation.y, 0., dt)
		for wheel in wheels:
			wheel.rotation.z -= (car.position.x - old) / 36.

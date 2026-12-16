extends "space.gd"
## One coin per quarter point of the upper bound, grouped by percentage point.
var coins: Array[Node3D] = []
var rate: Label3D
var badges: Array[Label3D] = []
var after := 1.
var spread := 0.


func _ready():
	plinth(405, 207)
	# Colonnade and pediment of a central bank.
	box(self, Vector3(0, 15, -97), Vector3(520, 30, 113), "58748a")
	box(self, Vector3(0, 36, -97), Vector3(497, 14, 104), "bad4db")
	box(self, Vector3(0, 117, -140), Vector3(468, 149, 14), "3b5676")
	for x in range(-210, 211, 60):
		cylinder(self, Vector3(x, 118, -66), 15, 153, "e1e1cf", 12, 12)
		for y in [51, 184]:
			cylinder(self, Vector3(x, y, -66), 20, 16, "b8c8cc", 12)
	box(self, Vector3(0, 201, -95), Vector3(520, 20, 127), "7599a9")
	profile(self, [Vector2(-263, 210), Vector2(263, 210), Vector2(0, 293)], -95, 129, "cad9d2")
	profile(self, [Vector2(-197, 220), Vector2(197, 220), Vector2(0, 278)], -28, 5, "537585")
	rate = tag(self, Vector3(0, 240, -20), "4–4.25%", 36, "ffffff")
	for i in 17:
		var disc := group(subject)
		var tone := "ffc445" if i < 16 else "63ebb7"
		cylinder(disc, Vector3.ZERO, 83, 10, tone, 48)
		cylinder(disc, Vector3.UP * 5, 77, 1.6, "ffdc81" if i < 16 else "99ffe0", 48)
		cylinder(disc, Vector3.DOWN * 4, 84, 2, "bd7127" if i < 16 else "138f71", 48)
		var ring := arc(disc, 69, 2.3, "db8b2f" if i < 16 else "139f7a")
		ring.rotation.x = PI / 2
		ring.position.y = 6.6
		var mark := tag(
			disc,
			Vector3.UP * 7.,
			"$" if i < 16 else "+0.25",
			72 if i < 16 else 36,
			"73481e" if i < 16 else "086548"
		)
		mark.outline_size = 0
		badges.append(mark)
		mark.rotation.x = -PI / 2
		coins.append(disc)
	advance(0)


func action(index: int):
	active[index] = not active[index]
	rate.text = "3.75–4%" if active[0] else "4–4.25%"
	for j in [3, 7, 11, 15]:
		badges[j].text = "1%" if active[1] else "$"
		badges[j].pixel_size = .79 if active[1] else 1.125


func advance(dt: float):
	super(dt)
	after = move_toward(after, float(not active[0]), dt * 1.4)
	spread = move_toward(spread, float(active[1]), dt * 1.8)
	for j in coins.size():
		var disc := coins[j]
		var k := minf(j, 15.)
		var row := Vector3((floorf(k / 4.) - 1.5) * 172, 10 + (j % 4) * 11, 54)
		var stack := Vector3(0, 10 + j * 11, 60)
		if j == 16:
			row = Vector3(0, 129, 52)
			disc.visible = after > .001
			disc.scale = Vector3.ONE * maxf(.001, after)
			stack.y += (1. - after) * 78
		disc.position = stack.lerp(row, smoothstep(0., 1., spread))

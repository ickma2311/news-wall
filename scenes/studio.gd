extends "space.gd"

var record: Node3D
var center_label: MeshInstance3D
var bars: Array[Node3D] = []
var players: Array[AudioStreamPlayer] = []
var muted := false:
	set(value):
		muted = value
		_mix()


func _ready():
	plinth(393, 194)
	for side in [-1, 1]:
		var speaker := group(self, Vector3(side * 237, 124, -57))
		speaker.rotation.y = -side * .26
		box(speaker, Vector3.ZERO, Vector3(131, 231, 112), "505177")
		box(speaker, Vector3(0, 0, 57), Vector3(113, 216, 9), INK)
		for spec in [[52, 32], [-43, 49]]:
			for layer in [
				[0, 1.0, "bd9afe"], [4, .92, "373555"], [9, .68, "151733"], [12, .36, "ac9ad9"]
			]:
				cylinder(speaker, Vector3(0, spec[0], 64 + layer[0]), spec[1] * layer[1], 6, layer[2]).rotation.x = (
					PI / 2
				)
	box(subject, Vector3(0, 36, 32), Vector3(315, 48, 227), "9572eb")
	box(subject, Vector3(0, 63, 32), Vector3(308, 9, 217), "c2b9ed")
	record = group(subject, Vector3(-35, 75, 27))
	for r in [99, 86, 75, 63, 47, 34, 7]:
		cylinder(
			record,
			Vector3(0, (100 - r) * .08, 0),
			r,
			10,
			{99: INK, 34: LIME, 7: ICE}.get(r, "282b48" if r % 2 else "353956"),
			64
		)
	for r in [50, 54, 59, 65, 72, 79, 84, 90, 96]:
		var groove := arc(record, r, .78, "55677f")
		groove.rotation.x = PI / 2
		groove.position.y = 10
	center_label = cylinder(record, Vector3(0, 11, 0), 33, 1, "+" + LIME, 48)
	cylinder(record, Vector3(0, 13, 0), 5, 4, ICE, 16)
	for j in 3:
		cylinder(subject, Vector3(51 + 35 * j, 72, -51), 10, 15, INK, 24)
		box(subject, Vector3(51 + 35 * j, 80, -54), Vector3(2, 1, 8), "+e4fbff")
	for i in 10:
		box(
			subject,
			Vector3(-118 + 18 * i, 42, 146),
			Vector3(11, 6, 3),
			"+" + (LIME if i < 6 else "e7eeff")
		)
	rod(record, Vector3(0, 14, 12), Vector3(0, 14, 27), 3, INK)
	cylinder(subject, Vector3(104, 81, -31), 21, 21, INK)
	rod(subject, Vector3(104, 96, -31), Vector3(45, 96, 66), 5, INK)
	for i in 4:
		box(
			subject,
			Vector3(105, 72, 34 + i * 24),
			Vector3(52, 10, 16),
			"+" + (LIME if i < 2 else "fb827b")
		)
	for i in 13:
		var bar := box(
			self,
			Vector3((i - 6) * 21, 119, -104),
			Vector3(12, 1, 13),
			"+" + (LIME if i % 2 else "ae99ff")
		)
		bars.append(bar)
	for track in [preload("res://assets/beat0.ogg"), preload("res://assets/beat1.ogg")]:
		var player := AudioStreamPlayer.new()
		track.loop = true
		player.stream = track
		add_child(player)
		players.append(player)
	_mix()


# Start both loops together. Switching gain preserves the playhead and avoids
# seeking or replacing a live stream at the four-second boundary on PICO.
func _mix():
	for i in players.size():
		players[i].volume_db = -5 if not muted and i == int(active[1]) else -80


func action(index: int):
	active[index] = not active[index]
	if index == 1:
		active[0] = true
	center_label.material_override = paint("+ff8566" if active[1] else "+" + LIME)
	_mix()
	for player in players:
		if active[0] and not player.playing and not player.stream_paused:
			player.play()
		player.stream_paused = not active[0]


func advance(dt: float):
	super(dt)
	if active[0]:
		record.rotation.y -= dt * 2
	for i in bars.size():
		var height := 22 + 23 * absf(sin(i * .72))
		if active[0]:
			height += 75 * absf(sin(i * 1.3 + elapsed * (8.4 if active[1] else 6.28)))
		bars[i].scale.y = height
		bars[i].position.y = 79 + height * .5

extends "space.gd"
## Sculpted controls between the viewer and the nearest island.
var buttons := {}
var labels := {}
var faces := {}
var selected := ""
var toggles := []
var marks := {}
var color := FOCUS
var lighting: MeshInstance3D
var base_plate: MeshInstance3D
var down_id := ""
var desk: Node3D
var explorer: Node3D
var edition_date: MeshInstance3D
var played_bar: MeshInstance3D
var track: Node3D
var hint: Label3D
var hint_time := 0.


func _ready():
	# A small physical console, angled up toward the viewer.
	var deck := group(self, Vector3(0, -287, -716))
	deck.rotation.x = -.32
	base_plate = capsule(deck, 551, 76, -15, 8, "+476688")
	capsule(deck, 548, 73, -10, 5, "+061025")
	lighting = halo(deck, Vector3(-194, -36, -8), 83, "ffc352")
	lighting.scale.y = .06
	desk = group(deck)
	button(desk, "listen", -196, 0, 130, "Listen", "play")
	button(desk, "info", -66, 0, 116, "Read", "article")
	button(desk, "explore", 43, 0, 88, "3D", "cube")
	button(desk, "next", 145, 0, 102, "Next", "next")
	button(desk, "save", 234, 0, 54, "", "bookmark")
	explorer = group(deck)
	button(explorer, "back", -200, 0, 122, "News", "back")
	button(explorer, "primary", -61, 0, 140, "Drive", "play")
	button(explorer, "secondary", 82, 0, 128, "Doors", "double")
	button(explorer, "inspect", 208, 0, 110, "Lift", "lift")
	for id in ["primary", "listen"]:
		var pause := group(buttons[id], marks[id].position)
		pause.name = "Pause"
		for s in [-1, 1]:
			box(pause, Vector3(s * 3.5, 0, 0), Vector3(4, 16, 2), "+0c192a")
	track = group(deck, Vector3(0, -37, 1))
	box(track, Vector3.ZERO, Vector3(406, 4, 2), "+425877")
	played_bar = box(track, Vector3(-203, 0, 1), Vector3(406, 4, 2), "+" + FOCUS)
	var utilities := group(self, Vector3(735, 454, -1110))
	utilities.rotation.y = -.48
	utilities.rotation.x = .26
	utilities.scale = Vector3.ONE * 1.08
	button(utilities, "saved", -191, 0, 164, "Saved  0", "bookmark")
	button(utilities, "sound", -70, 0, 54, "", "sound")
	button(utilities, "home", 0, 0, 54, "", "reset")
	hint = tag(utilities, Vector3(-136, -49, 0), "Bookmark a story to save it", 21, FOCUS)
	hint.visible = false
	var logo := group(self, Vector3(-747, 476, -1110))
	logo.rotation = Vector3(.25, .48, 0)
	for row in 3:
		for k in 2:
			var brick := box(
				logo,
				Vector3((k - .5) * 18 + (row % 2) * 6, (row - 1) * 12, 0),
				Vector3(15, 9, 5),
				"+" + FOCUS
			)
	letters(logo, Vector3(96, 0, 0), "News", 46, PALE)
	letters(logo, Vector3(217, 0, 0), "Wall", 46, FOCUS)
	edition_date = letters(logo, Vector3(120, -46, 0), "", 26, "cfdef6")
	for part in find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func capsule(parent: Node3D, width: float, h: float, z: float, depth: float, tone: String):
	var pts := PackedVector2Array()
	for side in [1, -1]:
		for k in 21:
			var a := (k / 20. - .5) * PI
			pts.append(
				Vector2(side * (width - h + cos(a) * (h - .01)), sin(a) * side * (h - .01)) * .5
			)
	return profile(parent, pts, z, depth, tone)


func button(
	parent: Node3D, id: String, x: float, y: float, width: float, title: String, symbol: String
):
	var part := group(parent, Vector3(x, y, 0))
	buttons[id] = part
	capsule(part, width, 54, -6, 12, "1c354d")
	capsule(part, width, 54, .3, 2, "+6f94b4")
	faces[id] = capsule(part, width - 2, 52, 2, 2, "+102339")
	if title:
		labels[id] = tag(part, Vector3(13, 0, 4), title, 21)
	marks[id] = group(part, Vector3(0 if title == "" else -width * .5 + 27, 0, 4))
	icon(marks[id], symbol)
	target(part, id, AABB(Vector3(-width * .5, -29, -5), Vector3(width, 58, 12)))


func icon(p: Node3D, symbol: String):
	var ink := "+ebf5ff"
	match symbol:
		"play":
			profile(p, [Vector2(-6, -9), Vector2(-6, 9), Vector2(9, 0)], 0, 1, ink)
		"double":
			for s in [-1, 1]:
				for v in [-1, 1]:
					box(p, Vector3(s * 5, v * 8, 0), Vector3(7, 2, 1), ink)
					box(p, Vector3(s * 5 + v * 3.5, 0, 0), Vector3(2, 18, 1), ink)
		"lift":
			rod(p, Vector3(-8, 0, 0), Vector3(0, 8, 0), 1.5, ink)
			rod(p, Vector3(8, 0, 0), Vector3(0, 8, 0), 1.5, ink)
			box(p, Vector3(0, 1, 0), Vector3(3, 15, 1), ink)
			box(p, Vector3(0, -10, 0), Vector3(19, 2, 1), ink)
		"article":
			for j in range(-1, 2):
				box(
					p,
					Vector3(-2 if j == -1 else 0, j * 7, 0),
					Vector3(15 if j == -1 else 19, 3, 2),
					ink
				)
		"next", "back":
			for side in [-1, 1]:
				rod(p, Vector3(-4, side * 9, 0), Vector3(5, 0, 0), 2, ink)
			if symbol == "back":
				p.rotation.z = PI
		"bookmark":
			profile(
				p,
				[
					Vector2(-8, 11),
					Vector2(8, 11),
					Vector2(8, -11),
					Vector2(0, -6),
					Vector2(-8, -11)
				],
				0,
				2,
				ink
			)
		"cube":
			for i in 6:
				var a = TAU * i / 6.
				var b = TAU * (i + 1) / 6.
				var v = Vector3(sin(a), cos(a), 0) * 11.
				rod(p, v, Vector3(sin(b), cos(b), 0) * 11., 1.35, ink)
				if i % 2 == 1:
					rod(p, Vector3.ZERO, v, 1.35, ink)
		"sound":
			for j in 5:
				box(p, Vector3((j - 2) * 5, 0, 0), Vector3(2.5, [7, 16, 25, 14, 8][j], 1), ink)
		"reset":
			arc(p, 11, 2.5, "ebf5ff", -.6, 3.4)
			arc(p, 11, 2.5, "ebf5ff", 3.4, 5.1)
			profile(p, [Vector2(6, 4), Vector2(14, 4), Vector2(10, 12)], 0, 1, ink)


func update_state(
	story: Dictionary,
	flags: Array,
	inspect: bool,
	info: bool,
	muted: bool,
	exploring: bool,
	listening: bool,
	paused: bool,
	saved: bool,
	count: int
):
	desk.visible = not exploring
	explorer.visible = exploring
	labels.info.text = "Close" if info else "Read"
	labels.listen.text = "Pause" if listening else ("Resume" if paused else "Listen")
	labels.listen.position.x = 0 if paused else 13
	marks.listen.visible = not listening and not paused
	buttons.listen.get_node("Pause").visible = listening
	labels.saved.text = "Saved  " + str(count)
	if count > 0:
		hint_time = 0.

	track.visible = listening or paused
	lighting.position.x = -61 if exploring else -196
	color = story.color
	lighting.material_override.set_shader_parameter("tint", Color(color))
	labels.primary.text = story.actions[0][int(flags[0])]
	labels.secondary.text = story.actions[1][int(flags[1])]
	marks.secondary.visible = story.scene == "taxi"
	labels.secondary.position.x = 13 if marks.secondary.visible else 0
	marks.primary.visible = story.scene != "finance" and story.scene != "campus"
	labels.primary.position.x = 13 if marks.primary.visible else 0
	labels.inspect.text = "Drop" if inspect else "Lift"
	marks.inspect.rotation.z = PI if inspect else 0.
	toggles = ["primary", "listen"]
	if saved:
		toggles.append("save")
	if info:
		toggles.append("info")
	if inspect:
		toggles.append("inspect")
	if flags[1]:
		toggles.append("secondary")
	for j in 5:
		marks.sound.get_child(j).scale.y = .18 if muted else 1.
	marks.primary.scale.x = .01 if flags[0] else 1.
	buttons.primary.get_node("Pause").visible = flags[0] and marks.primary.visible
	for id in buttons:
		var on: bool = id in toggles
		if id in labels:
			labels[id].modulate = Color("071a2a" if on else PALE)
			labels[id].outline_size = 0
		for item in marks[id].get_children():
			item.material_override = paint("+081b2c" if on else "+eff8ff")
	set_hover(selected)


func progress(fraction: float):
	played_bar.scale.x = clampf(fraction, .001, 1.)
	played_bar.position.x = 203 * (played_bar.scale.x - 1.)


func set_hover(id: String):
	selected = id
	for name_id in faces:
		var tint := color if name_id in toggles else "102339"
		if selected == name_id:
			tint = Color(color).lightened(.3).to_html(false) if name_id in toggles else "324f73"
		faces[name_id].material_override = paint("+" + tint)


func explain_bookmark():
	hint_time = 3.


func advance(dt: float):
	hint_time = maxf(0., hint_time - dt)
	hint.visible = hint_time > 0.
	for id in buttons:
		var part: Node3D = buttons[id]
		var depth := -3. if down_id == id else (6. if selected == id else 0.)
		part.position.z = lerpf(part.position.z, depth, 1. - exp(-dt * 25.))

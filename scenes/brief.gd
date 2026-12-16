extends "space.gd"
## An expandable headline attached to the wall. Its entire surface is a read target.
var kicker: Label3D
var title: Label3D
var attribution: Label3D
var copy: Label3D
var plate: MeshInstance3D
var rule: MeshInstance3D
var edge: MeshInstance3D
var read_area: Node3D


func _ready():
	position = Vector3(0, 442, -1280)
	scale = Vector3.ONE * .858
	rotation.x = .31
	plate = box(self, Vector3(0, 0, -13), Vector3(954, 192, 12), "+081a32")
	edge = box(self, Vector3(-473, 0, -4), Vector3(8, 192, 4), "+ffcc5b")
	kicker = tag(self, Vector3(0, 60, 0), "", 33)
	title = tag(self, Vector3(0, 3, 2), "", 56, "ffffff")
	attribution = tag(self, Vector3(0, -59, 0), "", 33, "cbddef")
	read_area = group(self)
	rule = box(read_area, Vector3(0, -99, -3), Vector3(846, 3, 2), "+2a4662")
	copy = tag(read_area, Vector3(0, -197, 1), "", 38)
	copy.line_spacing = 7
	for label in [kicker, title, attribution, copy]:
		label.outline_size = 0


func fit(label: Label3D, words: String, size: float):
	label.text = words
	var width := 1.
	for line in words.split("\n"):
		width = maxf(width, typeface.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
	label.pixel_size = minf(size / 64., 893. / width)


func show_story(story: Dictionary, index: int, total: int, reading: bool, exploring: bool, space):
	kicker.modulate = Color(story.color)
	kicker.text = (
		"%02d / %02d     %s    ·    %s"
		% [index + 1, total, story.category.to_upper(), story.city.to_upper()]
	)
	fit(title, story.title, 57.)
	attribution.text = (story.caption if exploring else story.source + "    /    " + story.date)
	read_area.visible = reading
	fit(copy, story.summary, 38.)
	var height := 382. if reading else 192.
	for part in [plate, edge]:
		part.scale.y = height / 192.
		part.position.y = 96. - height * .5
	edge.material_override = paint("+" + story.color)
	space.target(self, "info", AABB(Vector3(-477, 96. - height, -20), Vector3(954, height, 25)))

extends "space.gd"
## Each island stays alive and retains its own interaction state as it moves.
const MODELS = {
	"taxi": preload("taxi.gd"),
	"studio": preload("studio.gd"),
	"campus": preload("campus.gd"),
	"finance": preload("finance.gd"),
	"sports": preload("sports.gd")
}
var model
var story: Dictionary
var caption: Node3D
var caption_title: MeshInstance3D
var bookmark: MeshInstance3D
var pieces := []
var held_pieces := []
var transfer := 0.
var departure := Transform3D.IDENTITY
var target_slot := 0
var item_id := ""
var age := 0.
var yaw := 0.
var tilt := .28
var emphasis := 0.
var halo_ring: Node3D
var raise := 0.
var held := false
var reading := false

var subject_pose := Transform3D.IDENTITY


func setup(data: Dictionary, index: int, space):
	story = data
	item_id = "scene" + str(index)
	model = MODELS[story.scene].new()
	model.accent = story.color
	add_child(model)
	model.subject.name = "Subject"
	# Pick each actual mesh, with a broad phase for the whole island.
	space.target(self, item_id, AABB(Vector3(-424, -64, -228), Vector3(848, 385, 464)))
	caption = group(space)
	caption_title = letters(caption, Vector3(0, -18, 0), story.short, 38, PALE)
	caption_title.scale.x = minf(1., 610. / caption_title.get_aabb().size.x)
	var section = letters(
		caption,
		Vector3(18, 23, 0),
		story.category.to_upper() + "    /    " + story.date.to_upper(),
		27,
		story.color
	)
	var symbol := group(caption, Vector3(-section.get_aabb().size.x * .5 - 10, 23, 4))
	symbol.scale = Vector3.ONE * .55
	section_icon(symbol)
	bookmark = profile(
		caption,
		[Vector2(-10, 12), Vector2(10, 12), Vector2(10, -14), Vector2(0, -8), Vector2(-10, -14)],
		0,
		3,
		"+" + story.color
	)
	bookmark.position = Vector3(288, 22, 4)
	bookmark.visible = false
	space.target(caption, item_id, AABB(Vector3(-312, -54, -16), Vector3(624, 108, 32)))
	pieces = model.find_children("*", "MeshInstance3D", true, false)
	held_pieces = model.subject.find_children("*", "MeshInstance3D", true, false)
	halo_ring = group(self, Vector3(0, -64, 0))
	halo_ring.rotation.x = PI / 2
	halo_ring.scale.y = .515
	arc(halo_ring, 427, 2.3, story.color + "a8")
	var glow := halo(self, Vector3(0, -50, 0), 504, story.color)
	glow.scale.y = .26
	reset_rotation()


func reset_rotation():
	yaw = .55 if story.scene == "taxi" else -.29
	tilt = .38 if story.scene in ["studio", "sports"] else .275


func dock(slot: int):
	if target_slot != slot:
		departure = transform
		transfer = 1.
		target_slot = slot


func slot_pose(slot: int) -> Transform3D:
	var center := slot == 0
	var side := signi(slot)
	var base := (
		Vector3(side * 941., 185 if absi(slot) == 1 else -378, -1710.)
		if not center
		else Vector3(0, -118, -955)
	)
	var spin := yaw if center else -side * .51 + .24 * sin(age * .38 + slot)
	var pitch := tilt if center else (.3 if absi(slot) == 1 else .137)
	var scale_factor := .96 if center else .69
	if center:
		var reach := Vector2(415 * sin(spin), 210 * cos(spin)).length()
		# Preserve the gap between the nearest platform rim and the controls.
		var limit := .30
		var room := -limit * base.z + base.y
		var extension := (
			reach * (sin(pitch) + limit * cos(pitch)) + 59 * (cos(pitch) - limit * sin(pitch))
		)
		scale_factor = minf(scale_factor, room / extension)
		base += raise * Vector3(0, 10, -720)
		scale_factor *= 1. - raise * .31
		# Lower the scenery to clear the type on the expanded story.
		if reading:
			base.y -= 16.
			scale_factor *= .81
	else:
		base += Vector3(0, 6 * sin(age * .72 + slot), 0)
		scale_factor += emphasis * .065
	var orientation := Basis(Vector3.RIGHT, pitch) * Basis(Vector3.UP, spin)
	return Transform3D(orientation.scaled(Vector3.ONE * scale_factor), base)


func rest_pose() -> Transform3D:
	var factor: float = {"taxi": .95, "studio": 1.07, "campus": 1.0, "sports": 3.12, "finance": .68}[
		story.scene
	]
	var basis_local := Basis(Vector3.RIGHT, tilt) * Basis(Vector3.UP, yaw)
	var y: float = {"taxi": 77., "studio": 66., "campus": 60., "sports": 51., "finance": 90.}[
		story.scene
	]
	var center := Vector3(0, -18, -689)
	if story.scene == "campus":
		center.y = -35.
	if story.scene == "finance":
		center.y = -12.
	var pivot := Vector3(0, y, 0)
	if story.scene == "studio":
		pivot.z = 32.
	if story.scene == "sports":
		pivot = model.football.position
	# Keep the entire model above the console even at a steep viewing angle.
	# Each bound covers all stages of the model's articulation.
	var bounds: AABB = {
		"taxi": AABB(Vector3(-213, 0, -84), Vector3(426, 154, 168)),
		"studio": AABB(Vector3(-159, 8, -83), Vector3(318, 96, 234)),
		"campus": AABB(Vector3(-111, 0, -89), Vector3(222, 163, 205)),
		"finance": AABB(Vector3(-343, 4, -32), Vector3(686, 192, 167)),
		"sports": AABB(pivot - Vector3.ONE * 38, Vector3.ONE * 76)
	}[story.scene]
	for corner in 8:
		var v := basis_local * (bounds.get_endpoint(corner) - pivot)
		factor = minf(factor, (center.y - center.z * .302) / maxf(.01, .302 * v.z - v.y))
	return Transform3D(
		basis_local.scaled(Vector3.ONE * factor), center - basis_local * pivot * factor
	)


func animate(delta: float, lifted: bool, hover: bool, snap := false):
	age += delta
	emphasis = move_toward(emphasis, float(hover), delta * 6)
	var selected := target_slot == 0
	model.advance(delta)
	var blend := 1. - exp(-delta * 8.) if not snap else 1.
	raise = lerpf(raise, float(lifted and selected), blend)
	var goal := slot_pose(target_slot)
	if snap:
		transform = goal
		transfer = 0.
	elif transfer > 0.:
		transfer = move_toward(transfer, 0., delta * 1.35)
		var progress := smoothstep(0., 1., 1. - transfer)
		transform = departure.interpolate_with(goal, progress)
		var curve := sin(PI * progress)
		position.y += curve * (173. if selected else -128.)
		position.z += curve * (125. if selected else -125.)
	else:
		transform = transform.interpolate_with(goal, blend)
	# Lift the main object alone. The remaining environment recedes in depth.
	if not held:
		subject_pose = rest_pose()
	if raise > .0001 or held:
		var in_world := transform.interpolate_with(subject_pose, raise)
		model.subject.transform = transform.affine_inverse() * in_world
	else:
		model.subject.transform = Transform3D.IDENTITY
	if story.scene == "taxi":
		model.contact.visible = raise < .04
	halo_ring.visible = hover and not selected
	caption.visible = not selected and transfer < .56
	caption.position = Vector3(
		signi(target_slot) * 850, 43 if absi(target_slot) == 1 else -549, -1537
	)
	caption.rotation.y = -signi(target_slot) * .507
	if absi(target_slot) == 2:
		caption.translate_object_local(Vector3(signi(target_slot) * 34, 0, 0))
	caption_title.material_override = paint("+" + (story.color if hover else PALE))


func mesh_hit(origin_world: Vector3, direction_world: Vector3, lifted: bool) -> Dictionary:
	var best := {"id": "", "distance": INF, "point": Vector3.ZERO}
	# Intersect in local mesh space, including independently moving doors and roofs.
	for part in held_pieces if lifted else pieces:
		if not part.is_visible_in_tree():
			continue
		var xf: Transform3D = part.global_transform.affine_inverse()
		var hit = part.get_aabb().intersects_ray(xf * origin_world, xf.basis * direction_world)
		if hit == null:
			continue
		var point: Vector3 = part.global_transform * hit
		var dist := point.distance_to(origin_world)
		if dist < best.distance:
			var subject: bool = model.subject.is_ancestor_of(part)
			best = {"id": "object" if subject else item_id, "distance": dist, "point": point}
	return best


func section_icon(symbol: Node3D):
	var hue: String = story.color
	var pigment: String = "+" + hue
	match story.scene:
		"finance":
			for i in 3:
				box(
					symbol,
					Vector3(-15 + i * 15, -10 + 5 * i, 0),
					Vector3(9, 17 + 10 * i, 3),
					pigment
				)
		"sports":
			arc(symbol, 20, 4, hue)
			cylinder(symbol, Vector3.ZERO, 9, 3, pigment, 5).rotation.x = PI / 2
			for i in 5:
				var bar := group(symbol)
				bar.rotation.z = TAU * i / 5
				box(bar, Vector3(0, 13, 0), Vector3(3, 12, 2), pigment)
		"studio":
			for i in 5:
				box(
					symbol,
					Vector3((i - 2) * 9, 0, 0),
					Vector3(5, [14, 29, 42, 24, 12][i], 3),
					pigment
				)
		"campus":
			for i in [-1, 0, 1]:
				box(symbol, Vector3(0, i * 14, 0), Vector3(40, 9, 2), pigment)
				box(symbol, Vector3(12, i * 14, 2), Vector3(5, 4, 2), "+13243c")
		"taxi":
			for i in [-1, 1]:
				arc(group(symbol, Vector3(i * 14, -9, 0)), 6, 3, hue)
				rod(symbol, Vector3(i * 21, 0, 0), Vector3(i * 9, 11, 0), 2.5, pigment)
			box(symbol, Vector3.ZERO, Vector3(47, 6, 2), pigment)
			box(symbol, Vector3(0, 11, 0), Vector3(20, 5, 2), pigment)

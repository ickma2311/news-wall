extends "space.gd"
## Device-independent controller model. Dimensions in metres, pose supplied by OpenXR.
var shell := Node3D.new()
var thumb: Node3D
var trigger_piece: Node3D
var tip := Node3D.new()
var pulse: MeshInstance3D
var ray_core: MeshInstance3D
var ray_glow: MeshInstance3D
var lamp: MeshInstance3D
var press_time := 0.
var trigger_down := false
var idle := 0.
var prior := Vector3.ZERO
var eye_aim := false
var aim_anchor := Vector3.ZERO
var highlight := StandardMaterial3D.new()
var beam := StandardMaterial3D.new()
var haze := StandardMaterial3D.new()


func _ready():
	add_child(shell)
	add_child(tip)
	# Smooth ivory grip with a dark inset and a tilted thumb deck.
	var handle := group(shell, Vector3(0, -.041, .029))
	handle.rotation.x = -.57
	cylinder(handle, Vector3.ZERO, .018, .09, "b9cada", 32, .024)
	ball(handle, Vector3(0, -.044, 0), Vector3(.036, .030, .036), "b9cada")
	ball(handle, Vector3(0, -.002, .011), Vector3(.036, .097, .025), "28334b")
	cylinder(handle, Vector3(0, -.038, 0), .0189, .003, "28334b")
	trigger_piece = group(shell, Vector3(0, -.017, -.005))
	ball(trigger_piece, Vector3(0, -.009, -.013), Vector3(.029, .04, .025), "34445e")
	var face := group(shell)
	face.rotation.x = .63
	ball(face, Vector3(0, -.006, 0), Vector3(.086, .056, .095), "b7c9df")
	cylinder(face, Vector3(0, .008, 0), .041, .016, "e0ebff", 48, .039)
	cylinder(face, Vector3(0, .016, 0), .037, .005, "111b2c", 48)
	cylinder(face, Vector3(0, .019, 0), .034, .003, "212c3d", 48)
	thumb = group(face, Vector3(-.011, .021, -.010))
	cylinder(thumb, Vector3.ZERO, .0135, .002, "080d14")
	cylinder(thumb, Vector3(0, .004, 0), .006, .007, "54637c")
	cylinder(thumb, Vector3(0, .009, 0), .011, .006, "101825")
	cylinder(thumb, Vector3(0, .012, 0), .009, .001, "53657f")
	for i in 2:
		var button := Vector3(.010 + .011 * i, .022, .016 - .022 * i)
		cylinder(face, button, .0076, .004, "99aab9")
		cylinder(face, button + Vector3.UP * .002, .0071, .006, "+172337")
		var letter := tag(face, button + Vector3.UP * .0051, "A" if i == 0 else "B", .008)
		letter.rotation.x = -PI / 2
		letter.outline_size = 0
	var ring := group(face, Vector3(0, .0186, 0))
	ring.rotation.x = PI / 2
	lamp = arc(ring, .0374, .0017, "99ffed")
	lamp.material_override = highlight
	var loop := group(shell, Vector3(0, .003, -.019))
	loop.rotation.x = .24
	var band := TorusMesh.new()
	band.inner_radius = .048
	band.outer_radius = .055
	band.rings = 48
	band.ring_segments = 10
	shape(loop, band, Vector3.ZERO, "d3e8f8")
	var ringlight := group(loop, Vector3(0, .003, 0))
	ringlight.rotation.x = PI / 2
	arc(ringlight, .051, .0016, "89f6ff").material_override = highlight
	for mat in [beam, haze, highlight]:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for mat in [beam, haze]:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ray_core = cylinder(self, Vector3.ZERO, .001, 1, "ffffff", 8)
	ray_glow = cylinder(self, Vector3.ZERO, .001, 1, "ffffff", 8)
	ray_core.material_override = beam
	ray_glow.material_override = haze
	ball(tip, Vector3.ZERO, Vector3.ONE * .006, "+ffffff")
	arc(tip, .013, .0025, "aaffff").material_override = highlight
	pulse = arc(tip, .017, .0015, "ffffff")
	pulse.material_override = highlight
	for item in find_children("*", "MeshInstance3D", true, false):
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


# PICO Emulator may supply a head-origin ray. Give this mode a virtual grip
# below the sight line, while keeping selection on the actual XR input ray.
func update_pointer(
	pose: Transform3D,
	contact: Vector3,
	view: Transform3D,
	color: String,
	down: bool,
	has_target: bool,
	dt: float,
	left: bool
):
	var eye := view.origin
	var origin := pose.origin
	# On an emulator camera move the input ray can stay at its original anchor.
	# Do not change input mode just because the viewpoint moved.
	if eye.distance_to(origin) < .12:
		eye_aim = true
		aim_anchor = origin
	elif origin.distance_to(aim_anchor) > .10:
		eye_aim = false
	if eye_aim:
		var aim := view.affine_inverse() * contact
		var side := -1. if left else 1.
		var x := clampf(aim.x / maxf(.2, -aim.z), -.72, .72)
		var y := clampf(aim.y / maxf(.2, -aim.z), -.5, .5)
		var offset := Vector3(side * .33 + x * .077, -.271 + y * .015, -.503)
		var target := view * offset
		origin = shell.global_position.lerp(target, 1. - exp(-dt * 15.)) if visible else target
		if origin.distance_to(contact) < .11:
			visible = false
			return
		var facing := Basis.looking_at(origin.direction_to(contact), view.basis.y)
		shell.global_transform = Transform3D(
			(facing * Basis(Vector3.FORWARD, side * .16)).scaled(Vector3.ONE * .88), origin
		)
	else:
		shell.global_transform = pose
	visible = true
	if prior.distance_to(contact) > .003 or down:
		idle = 0.
	else:
		idle += dt
	prior = contact
	var dir := origin.direction_to(contact)
	var length := origin.distance_to(contact)
	if down and not trigger_down:
		press_time = .38
	trigger_down = down
	press_time = maxf(0., press_time - dt)
	var strength := (1. if has_target else .19) if not down else 1.32
	strength *= 1. - .50 * smoothstep(.5, 1.45, idle)
	trigger_piece.rotation.x = lerpf(
		trigger_piece.rotation.x, -.27 if down else 0., 1 - exp(-dt * 24)
	)
	var tint := Color(color if has_target else "99ccff")
	highlight.albedo_color = Color.WHITE if down else tint
	beam.albedo_color = Color(tint.lightened(.32), strength * .81)
	haze.albedo_color = Color(tint, strength * .115)
	var offset := minf(.071, length * .5)
	var end := contact - dir * .015
	var source := origin + dir * offset
	for part in [ray_core, ray_glow]:
		part.visible = length > .095
		if not part.visible:
			continue
		part.global_position = (source + end) * .5
		part.quaternion = Quaternion(Vector3.UP, dir)
		var radius := 1.18 if part == ray_core else 4.15
		part.scale = Vector3(radius, source.distance_to(end), radius)
	tip.visible = has_target and length > .095
	if tip.visible:
		tip.global_position = end
		if absf(eye.direction_to(end).dot(Vector3.UP)) < .999:
			tip.look_at(eye, Vector3.UP, true)
		tip.scale = Vector3.ONE * clampf(eye.distance_to(contact) * .61, .6, 2.8)
		pulse.visible = press_time > 0.
		pulse.scale = Vector3.ONE * (1. + 2.1 * (1. - press_time / .38))

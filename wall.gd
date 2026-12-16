extends Node3D
## Coordinates inside the exhibit are model units. The XR camera stays in metres.
const UNIT = .00168
const Space = preload("res://scenes/space.gd")
const Island = preload("res://scenes/island.gd")
var world := Space.new()
var masonry := preload("res://scenes/masonry.gd").new()
var earth := preload("res://scenes/map.gd").new()
var controls := preload("res://scenes/controls.gd").new()
var stories: Array
var islands: Array[Island] = []
var current := 0
var focus: Island
var lifted := false
var info := false
var muted := false
var headline := preload("res://scenes/brief.gd").new()
var exploring := false
var report := AudioStreamPlayer.new()
var saved := {}
var remember := true
const READING_LIST := "user://saved.json"
var camera: Camera3D
var controllers: Array[XRController3D] = []
var hand_owner: XRController3D
var xr := false
var anchored := false
var pointer := preload("res://scenes/handset.gd").new()

var ping := AudioStreamPlayer.new()
var hover := ""
var pressed := ""
var press_ray := Vector3.ZERO
var last_ray := Vector3.ZERO
var dragging := false
var tracking_grip := false
var grab_offset := Transform3D.IDENTITY
var flags := []
var cursor_offset := Vector2.ZERO
var spinning := false
var drift := Vector2.ZERO
var queued_primary := false


func _ready():
	var edition: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://data/edition.json")
	)
	stories = edition.stories
	if remember and FileAccess.file_exists(READING_LIST):
		var stored = JSON.parse_string(FileAccess.get_file_as_string(READING_LIST))
		if stored is Array:
			for story in stories:
				if story.reference in stored:
					saved[story.reference] = true
	world.scale = Vector3.ONE * UNIT
	add_child(world)
	_setup_view()
	_light()
	world.add_child(masonry)
	world.add_child(earth)
	earth.position = Vector3(0, 253, -2530)
	earth.mount(stories, world)
	world.add_child(controls)
	controls.edition_date.mesh.text = "WORLD   /   " + edition.date
	for i in stories.size():
		var island := Island.new()
		world.add_child(island)
		island.setup(stories[i], i, world)
		island.target_slot = stories[i].slot
		island.bookmark.visible = saved.has(stories[i].reference)
		islands.append(island)
	world.add_child(headline)
	add_child(report)
	report.finished.connect(refresh)
	add_child(ping)
	ping.stream = _click()
	select(0, true)


func _setup_view():
	var runtime := XRServer.find_interface("OpenXR")
	xr = runtime != null and runtime.is_initialized()
	if xr:
		var origin := XROrigin3D.new()
		add_child(origin)
		camera = XRCamera3D.new()
		origin.add_child(camera)
		for hand in ["left_hand", "right_hand"]:
			var controller := XRController3D.new()
			controller.tracker = hand
			controller.pose = "aim"
			origin.add_child(controller)
			controllers.append(controller)
		get_viewport().use_xr = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		add_child(pointer)
	else:
		add_child(pointer)
		camera = Camera3D.new()
		add_child(camera)
		get_viewport().size_changed.connect(_fit)
		_fit()
	camera.near = .035
	camera.current = true


func _fit():
	var size := get_viewport().get_visible_rect().size
	camera.fov = rad_to_deg(2 * atan(maxf(.48, .795 * size.y / size.x)))


func _light():
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("030619")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c0d7ff")
	env.environment.ambient_light_energy = .48
	add_child(env)
	for spec in [
		[Vector3(-43, -38, 0), Color("fff1db"), 1.45], [Vector3(20, 155, 0), Color("57b6ff"), 1.45]
	]:
		var light := DirectionalLight3D.new()
		light.light_specular = .52
		light.rotation_degrees = spec[0]
		light.light_color = spec[1]
		light.light_energy = spec[2]
		if spec[0].x < 0:
			light.shadow_enabled = true
			light.shadow_opacity = .6
			light.directional_shadow_max_distance = 3.7
			light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		add_child(light)
	var sky := world.ball(world, Vector3.ZERO, Vector3.ONE * 36000, "ffffff")
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://scenes/sky.gdshader")
	sky.material_override = shader
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Stars at varying distances add motion parallax when leaning in.
	var stars := MultiMeshInstance3D.new()
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.mesh = SphereMesh.new()
	field.mesh.radial_segments = 6
	field.mesh.rings = 3
	field.instance_count = 750
	var rng := RandomNumberGenerator.new()
	rng.seed = 470
	for i in field.instance_count:
		var p := (
			Vector3(rng.randf_range(-1.6, 1.6), rng.randf_range(-.95, .95), -1)
			* rng.randf_range(3800, 12500)
		)
		field.set_instance_transform(
			i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * rng.randf_range(3, 13)), p)
		)
	stars.multimesh = field
	stars.material_override = world.paint("+92badc")
	stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(stars)


func select(index: int, snap := false):
	var next := wrapi(index, 0, islands.size())
	if current != next:
		report.stop()
		report.stream_paused = false
	current = next
	exploring = false
	tracking_grip = false
	if focus and focus != islands[current]:
		focus.reading = false
		focus.dock(islands[current].target_slot)
		islands[current].dock(0)
	focus = islands[current]
	queued_primary = false
	lifted = false
	info = false
	spinning = false
	drift = Vector2.ZERO
	for i in islands.size():
		var island := islands[i]
		if island.target_slot != 0:
			masonry.set_topic(island.target_slot, island.story.color)
		island.held = false
		if snap:
			island.animate(0, false, false, true)
	earth.focus(current, focus.story.coords, snap)
	refresh()


func refresh():
	var story := focus.story
	var playing := report.playing and not report.stream_paused
	focus.reading = info and not lifted
	headline.show_story(story, current, stories.size(), info, exploring, world)
	flags = focus.model.active.duplicate()
	controls.update_state(
		story,
		flags,
		lifted,
		info,
		muted,
		exploring,
		playing,
		report.stream_paused,
		saved.has(story.reference),
		saved.size()
	)
	for item in islands:
		if item.story.scene == "studio":
			item.model.muted = muted or item != focus or playing


func toggle_saved():
	var url: String = focus.story.reference
	if saved.has(url):
		saved.erase(url)
	else:
		saved[url] = true
	focus.bookmark.visible = saved.has(url)
	if remember:
		var f := FileAccess.open(READING_LIST, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(saved.keys()))


func listen():
	if report.stream_paused:
		muted = false
		report.stream_paused = false
	elif report.playing:
		report.stream_paused = true
	else:
		muted = false
		report.stream = load("res://assets/report_" + focus.story.scene + ".ogg")
		controls.progress(0.)
		report.play()


func activate(id: String):
	if id.is_empty():
		return
	queued_primary = false
	if not muted and id != "sound":
		ping.play()
	if id.begins_with("pin") or id.begins_with("scene"):
		var index := int(id.right(1))
		if current != index or id.begins_with("pin"):
			select(index)
		else:
			focus.model.action(0)
	elif id == "listen":
		listen()
	elif id == "next":
		select(current + 1)
	elif id == "save":
		toggle_saved()
	elif id == "saved":
		if saved.is_empty():
			controls.explain_bookmark()
		for step in range(1, stories.size() + 1):
			var i := (current + step) % stories.size()
			if saved.has(stories[i].reference):
				select(i)
				info = true
				break
	elif id == "explore":
		exploring = true
		info = false
	elif id == "back":
		if lifted:
			lifted = false
			focus.reset_rotation()
		exploring = false
	elif id == "home":
		focus.reset_rotation()
		select(current)
	elif id == "sound":
		muted = not muted
		if muted and report.playing:
			report.stream_paused = true
	elif id == "info":
		if spinning:
			select(current)
		exploring = false
		info = not info
	elif id == "earth":
		select(current)
	elif id == "object" and lifted:
		focus.model.action(1)
	elif id in ["inspect", "object"]:
		info = false
		exploring = true
		lifted = not lifted
		focus.held = false
		if lifted:
			focus.yaw = .46 if focus.story.scene == "taxi" else -.31
			focus.tilt = .31 if focus.story.scene == "taxi" else .55
		else:
			focus.reset_rotation()
	elif id in ["primary", "secondary"]:
		if focus.story.scene == "studio" and report.playing:
			report.stream_paused = true
		if lifted and id == "primary" and focus.story.scene in ["sports", "taxi", "campus"]:
			lifted = false
			focus.reset_rotation()
			queued_primary = true
		else:
			focus.model.action(int(id == "secondary"))
	refresh()


func _process(dt: float):
	if xr:
		_track()
	else:
		# The desktop view mimics a small head movement. XR always uses the tracked pose.
		var head := Vector3(cursor_offset.x * .064, cursor_offset.y * .04, 0)
		camera.position = camera.position.lerp(head, 1. - exp(-dt * 5.))
		camera.look_at(Vector3(0, 0, -1.9))
	if spinning and not dragging:
		earth.goal_yaw += drift.x * dt
		earth.goal_pitch = clampf(earth.goal_pitch + drift.y * dt, -1.27, 1.27)
		drift *= exp(-dt * 4.)
	earth.advance(dt)
	headline.visible = not spinning and (info or not lifted)
	if queued_primary and focus.raise < .04:
		queued_primary = false
		focus.model.action(0)
	for island in islands:
		island.animate(
			dt, lifted, hover == island.item_id or (island == focus and hover == "object")
		)
		if island.target_slot != 0:
			masonry.highlight(island.target_slot, island.emphasis)
	if report.playing:
		controls.progress(report.get_playback_position() / report.stream.get_length())
	controls.down_id = pressed
	controls.advance(dt)
	if flags != focus.model.active:
		refresh()


# Each controller ray is tested against independently transformed volumes.
func pick(origin: Vector3, ray: Vector3) -> Dictionary:
	var result := controls.pick(origin, ray)
	var hit := world.pick(origin, ray)
	if hit.id == focus.item_id:
		hit = focus.mesh_hit(origin, ray, false)
	if hit.distance < result.distance:
		result = hit
	if lifted:
		var held_hit := focus.mesh_hit(origin, ray, true)
		if held_hit.distance < result.distance:
			result = held_hit
	return result


func _hover(id: String):
	if hover == id:
		return
	hover = id
	controls.set_hover(id)
	if not xr:
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if id else Input.CURSOR_ARROW)


func down(id: String, ray: Vector3):
	pressed = id
	press_ray = ray
	last_ray = ray
	dragging = false


func move(ray: Vector3):
	if pressed.is_empty():
		return
	dragging = dragging or ray.angle_to(press_ray) > .012
	if dragging:
		var local := world.global_basis.orthonormalized().inverse()
		var diff := local * (ray - last_ray)
		if pressed == "earth" or pressed.begins_with("pin"):
			spinning = true
			var turn := Vector2(diff.x, -diff.y) * 4.5
			earth.goal_yaw += turn.x
			earth.goal_pitch = clampf(earth.goal_pitch + turn.y, -1.27, 1.27)
			drift = (turn * 31.).limit_length(2.)
		elif pressed in ["object", focus.item_id]:
			focus.yaw += diff.x * 6.
			focus.tilt = clampf(focus.tilt - diff.y * 3.8, .03, 1.18 if lifted else .63)
		elif pressed.begins_with("scene") and ray.angle_to(press_ray) > .085:
			select(int(pressed.right(1)))
			pressed = focus.item_id
	last_ray = ray


func up(id: String):
	if (
		not dragging
		and pressed != ""
		and (
			id == pressed
			or (id in [focus.item_id, "object"] and pressed in [focus.item_id, "object"])
		)
	):
		activate(pressed)
	pressed = ""
	dragging = false


func begin_grip(hand: Transform3D):
	if hover not in ["object", focus.item_id]:
		return
	tracking_grip = true
	lifted = true
	focus.held = true
	focus.subject_pose = focus.rest_pose()
	grab_offset = hand.affine_inverse() * world.global_transform * focus.subject_pose
	refresh()


func grip_move(hand: Transform3D):
	if not tracking_grip:
		return
	var pose := world.global_transform.affine_inverse() * hand * grab_offset
	pose.origin.z = clampf(pose.origin.z, -1250., -420.)
	focus.subject_pose = pose


func release_grip():
	tracking_grip = false
	focus.held = false
	lifted = false
	focus.reset_rotation()
	refresh()


func _track():
	if not anchored and XRServer.get_tracker(&"head") != null:
		var forward := -camera.global_basis.z
		forward.y = 0
		if forward.length_squared() > .01:
			world.position = camera.global_position
			world.rotation.y = atan2(-forward.x, -forward.z)
			anchored = true
	var hand: XRController3D
	for h in controllers:
		if h.get_is_active() and h.get_has_tracking_data() and (not hand_owner or hand_owner == h):
			hand = h
			if _trigger(h) or _grip(h):
				break
	pointer.visible = false
	if not hand:
		pointer.visible = false
		hand_owner = null
		if tracking_grip:
			release_grip()
		pressed = ""
		dragging = false
		_hover("")
		return
	var ray := -hand.global_basis.z
	var hit := pick(hand.global_position, ray)
	_hover(hit.id)
	var hue: String = focus.story.color
	if hover.begins_with("scene") or hover.begins_with("pin"):
		hue = stories[int(hover.right(1))].color
	pointer.update_pointer(
		hand.global_transform,
		hit.point,
		camera.global_transform,
		hue,
		_trigger(hand) or _grip(hand),
		not hover.is_empty(),
		get_process_delta_time(),
		hand.tracker == &"left_hand"
	)
	if tracking_grip:
		if _grip(hand):
			grip_move(hand.global_transform)
		else:
			release_grip()
			hand_owner = null
	elif not hand_owner and _grip(hand):
		begin_grip(hand.global_transform)
		if tracking_grip:
			hand_owner = hand
	elif not hand_owner and _trigger(hand):
		hand_owner = hand
		down(hover, ray)
	elif hand_owner:
		move(ray)
		if not _trigger(hand):
			hand_owner = null
			up(hover)


func _trigger(hand: XRController3D) -> bool:
	return (
		hand.is_button_pressed("trigger_click")
		or hand.get_float("trigger") > .65
		or hand.is_button_pressed("select_button")
	)


func _grip(hand: XRController3D) -> bool:
	return hand.is_button_pressed("grip_click") or hand.get_float("grip") > .65


func _input(event: InputEvent):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
				select(event.keycode - KEY_1)
			KEY_LEFT:
				select(current - 1)
			KEY_RIGHT:
				select(current + 1)
			KEY_SPACE:
				activate("primary")
			KEY_D:
				activate("secondary")
			KEY_L:
				activate("inspect")
			KEY_R, KEY_ESCAPE:
				activate("home")
			KEY_B:
				activate("save")
			KEY_P:
				activate("listen")
			KEY_E:
				activate("back" if exploring else "explore")
			KEY_I:
				activate("info")
			KEY_M:
				activate("sound")
	if not xr and (event is InputEventMouseButton or event is InputEventMouseMotion):
		var ray := camera.project_ray_normal(event.position)
		var hit := pick(camera.global_position, ray)
		_hover(hit.id)
		var pose := Transform3D(Basis.IDENTITY, camera.global_position + ray * 1.25)
		if event is InputEventMouseMotion:
			if tracking_grip:
				grip_move(pose)
			else:
				move(ray)
			cursor_offset = (
				(event.position / get_viewport().get_visible_rect().size - Vector2.ONE * .5)
				* Vector2(2, -2)
			)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				down(hover, ray)
			else:
				up(hover)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				begin_grip(pose)
			elif tracking_grip:
				release_grip()


func _click() -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.mix_rate = 22050
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	var bytes := PackedByteArray()
	bytes.resize(4000)
	for i in 2000:
		var t := i / 22050.
		bytes.encode_s16(2 * i, int(3400 * sin(TAU * 740 * t) * exp(-60 * t)))
	sound.data = bytes
	return sound

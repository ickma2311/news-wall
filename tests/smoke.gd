extends SceneTree
## Use the same 3D hit tests, transitions and commands as the headset.
var app
var checks := 0
var failures := 0


func _initialize():
	call_deferred("run")


func expect(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", message)


func tick(seconds: float):
	for i in roundi(seconds * 30):
		app._process(1. / 30.)


func aim(node: Node3D) -> String:
	return app.pick(Vector3.ZERO, node.global_position.normalized()).id


func press(id: String):
	var node = app.controls.buttons[id]
	var ray: Vector3 = node.global_position.normalized()
	var selected = aim(node)
	expect(id == selected, "pick " + id + " got " + selected)
	app.down(selected, ray)
	app.up(selected)


func run():
	app = preload("res://wall.tscn").instantiate()
	app.remember = false
	root.add_child(app)
	app.set_process(false)
	await process_frame
	await process_frame
	var islands = app.islands
	expect(islands.size() == 5, "five topics")
	expect(app.masonry.ledges.size() == 4, "four wall mounts")
	expect(app.find_children("*", "SubViewport").is_empty(), "no flat overlay")
	for i in islands.size():
		var item = islands[i]
		expect(item.story.reference.begins_with("https://"), "source " + str(i))
		expect(item.caption_title.mesh.text == item.story.short, "shelf headline " + str(i))
		expect(
			ResourceLoader.exists("res://assets/report_" + item.story.scene + ".ogg"),
			"recorded story " + str(i)
		)
		if i > 0:
			expect(aim(item) == item.item_id, "mesh on shelf " + str(i))
			expect(aim(item.caption) == item.item_id, "select caption " + str(i))
	for id in ["info", "sound", "home"]:
		expect(aim(app.controls.buttons[id]) == id, "control " + id)
	expect(aim(app.earth.beacons[0]) == "pin0", "pin in 3D")
	var handset = app.pointer
	var point = Vector3(0, -.1, -1.2)
	var pose = Transform3D(Basis.IDENTITY, Vector3(-.032, 0, 0))
	handset.update_pointer(pose, point, Transform3D.IDENTITY, "ffffff", false, true, .016, false)
	expect(handset.eye_aim and handset.shell.position.z < -.35, "virtual grip clears the eye")
	expect(handset.tip.global_position.distance_to(point) < .03, "beam ends on actual hit")
	handset.update_pointer(pose, point, Transform3D.IDENTITY, "ffffff", true, true, .016, false)
	expect(handset.pulse.visible, "trigger feedback")
	handset.update_pointer(
		pose,
		point,
		Transform3D(Basis.IDENTITY, Vector3(.28, 0, 0)),
		"ffffff",
		false,
		true,
		.2,
		false
	)
	expect(handset.eye_aim and handset.visible, "camera travel preserves emulator grip")
	pose.origin = Vector3(-.21, -.16, -.46)
	handset.update_pointer(pose, point, Transform3D.IDENTITY, "ffcc33", false, true, .5, true)
	expect(
		not handset.eye_aim and handset.shell.global_transform.is_equal_approx(pose),
		"physical pose preserved"
	)
	expect(not handset.pulse.visible, "pulse expires")
	handset.visible = false
	expect(app.headline.title.text == app.focus.story.title, "lead headline")
	press("listen")
	expect(app.report.playing and not app.muted, "report starts")
	press("listen")
	expect(app.report.stream_paused, "report pauses")
	press("listen")
	expect(app.report.playing and not app.report.stream_paused, "report resumes")
	press("sound")
	expect(app.report.stream_paused and app.muted, "mute pauses the bulletin")
	press("listen")
	expect(app.report.playing and not app.muted, "explicit listen unmutes")
	press("saved")
	tick(.1)
	expect(app.controls.hint.visible, "empty bookmark help")
	press("save")
	expect(app.saved.size() == 1, "saved a story")
	press("next")
	tick(1.)
	expect(
		not app.report.playing and not app.report.stream_paused,
		"old audio stops when changing story"
	)
	expect(app.current == 1 and islands[0].bookmark.visible, "next and saved marker")
	press("saved")
	tick(1.)
	expect(app.current == 0 and app.info, "open saved article")
	expect(app.focus.reading, "scene clears the text")
	press("next")
	tick(.9)
	press("save")
	press("saved")
	expect(app.current == 0 and app.info, "saved stories cycle in edition order")
	press("saved")
	expect(app.current == 1 and app.info, "second saved story")
	press("save")
	press("saved")
	tick(.9)
	press("save")
	expect(app.saved.is_empty(), "unsave")
	press("info")
	press("explore")
	var car = app.focus.model
	press("primary")
	tick(2.)
	expect(car.car.position.x < 0 and not car.active[1], "drives")
	tick(2.4)
	expect(car.lift == 1. and not car.active[0], "park and open doors")
	press("secondary")
	tick(2.)
	expect(car.lift == 0, "close doors")
	var object_ray = car.car.to_global(Vector3(0, 53, 0)).normalized()
	expect(app.pick(Vector3.ZERO, object_ray).id == "object", "direct taxi hit")
	app.down("object", object_ray)
	app.move(Vector3(.3, .2, -1).normalized())
	app.up("object")
	expect(not app.lifted and app.focus.yaw > .6, "drag distinct from tap")
	app.activate("home")
	app._hover("object")
	app.begin_grip(Transform3D.IDENTITY)
	var initial: Vector3 = app.focus.subject_pose.origin
	app.grip_move(Transform3D(Basis(Vector3.UP, .02), Vector3(.05, 0, .08)))
	expect(
		app.focus.held and app.focus.subject_pose.origin.distance_to(initial) > 20,
		"controller pose moves model"
	)
	app.release_grip()
	expect(not app.lifted and not app.tracking_grip, "grip release")
	var unchanged = islands[2].target_slot
	app.activate("scene1")
	press("explore")
	tick(1.3)
	expect(
		islands[0].target_slot == -1 and unchanged == islands[2].target_slot,
		"only two positions change"
	)
	press("secondary")
	press("primary")
	tick(2.)
	expect(app.focus.model.football.position.y > 135, "slow motion shot")
	tick(2.6)
	expect(app.focus.model.scored, "goal")
	expect(app.focus.model.trail[0].visible, "visible shot path")
	app.activate("scene3")
	press("explore")
	tick(1.)
	press("primary")
	tick(1.)
	expect(not app.focus.model.coins[-1].visible, "previous upper bound")
	press("secondary")
	press("primary")
	tick(1.)
	expect(app.focus.model.coins[-1].visible and app.focus.model.spread == 1, "quarter point raise")
	app.activate("scene2")
	press("explore")
	tick(1.)
	press("primary")
	press("secondary")
	expect(
		app.focus.model.center_label.material_override.albedo_color.is_equal_approx(
			Color("ff8566")
		),
		"record side B indicator"
	)
	var players = app.focus.model.players
	expect(players[1].playing and players[1].volume_db > players[0].volume_db, "record side B")
	press("sound")
	expect(players[1].volume_db < -70, "mute")
	press("sound")
	app.activate("scene4")
	press("explore")
	tick(1.)
	expect(players[1].volume_db < -70, "leave turntable")
	press("primary")
	press("secondary")
	tick(1.)
	expect(app.focus.model.reveal == 1. and app.focus.model.expansion == 1., "campus cutaway")
	expect(app.focus.model.pulses[0].visible, "expansion path illuminated")
	for i in islands.size():
		app.select(i, true)
		tick(.1)
		press("info")
		expect(
			(
				app.headline.read_area.visible
				and app.focus.story.source in app.headline.attribution.text
			),
			"source " + str(i)
		)
		expect(app.headline.copy.text == app.focus.story.summary, "brief " + str(i))
		press("explore")
		expect(not app.info and app.exploring, "explorer replaces text")
		press("inspect")
		tick(1.2)
		var object_node = (
			app.focus.model.football
			if app.focus.story.scene == "sports"
			else app.focus.model.subject
		)
		expect(app.focus.raise > .99 and object_node.global_position.z > -1.45, "lift " + str(i))
		for angle in [.1, .55, 1.1]:
			app.focus.tilt = angle
			tick(.23)
			expect(aim(app.controls.buttons.inspect) == "inspect", "drop visible " + str(i))
		press("inspect")
		tick(.7)
		expect(app.focus.raise < .01, "return " + str(i))
		press("back")
		expect(not app.exploring, "return to news")
	var lon = app.earth.yaw
	app.down("earth", Vector3.FORWARD)
	app.move(Vector3(.2, .1, -1).normalized())
	app.up("earth")
	tick(1.)
	expect(absf(app.earth.yaw - lon) > .5, "turn globe")
	press("info")
	expect(app.info and app.headline.copy.text != "" and not app.spinning, "source on demand")
	press("home")
	expect(not app.info and not app.lifted, "restore")
	app.queue_free()
	await process_frame
	await create_timer(.3).timeout
	print("News Wall: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

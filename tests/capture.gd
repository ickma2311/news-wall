extends SceneTree
## Local desktop review. Capture emulator footage separately for Devpost.
var app


func _initialize():
	call_deferred("review")


func shot(id: String):
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png("res://build/" + id + ".png")
	assert(result == OK)


func review():
	app = load("res://wall.tscn").instantiate()
	root.add_child(app)
	for i in 5:
		app.select(i, true)
		var id: String = app.focus.story.scene
		await shot(id)
		app.activate("inspect")
		app.activate("secondary")
		for j in 60:
			app._process(1. / 60.)
		await shot(id + "-lift")
		app.activate("inspect")
		app.activate("info")
		app.activate("primary")
		for j in 60:
			app._process(1. / 60.)
		await shot(id + "-info")
	app.queue_free()
	await create_timer(.25).timeout
	quit()

extends SceneTree

func _initialize():
	call_deferred("check")

func check():
	change_scene_to_file("res://prologue/player.tscn")
	await scene_changed
	var scene = current_scene
	scene.set_process(false)
	scene._process(15.)
	assert(scene.title and scene.index == 0 and scene.elapsed == 0.)
	assert(not scene.audio.voices.has("alarm") and not scene.get_node("SpaceHint").visible)
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("user://title.png")
	var key = InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	root.push_input(key)
	scene._process(.4)
	root.push_input(key)
	scene._process(.55)
	assert(not scene.title and scene.index == 0 and scene.requested == 0)
	assert(scene.audio.voices.alarm.playing and scene.get_node("SpaceHint").visible)
	key.echo = true
	root.push_input(key)
	scene._process(.4)
	assert(scene.index == 0)
	key.echo = false
	root.push_input(key)
	scene._process(.1)
	assert(scene.index == 1)
	scene.queue_free()
	await create_timer(.4).timeout
	print("TITLE PASS")
	quit()

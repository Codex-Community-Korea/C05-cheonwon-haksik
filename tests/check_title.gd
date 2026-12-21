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
	assert(scene.audio.voices.keys() == ["game_start"] and not scene.get_node("SpaceHint").visible)
	var music = scene.audio.voices.game_start
	assert(music.playing and music.stream.loop)
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("user://title.png")
	var key = InputEventKey.new()
	key.keycode = KEY_P
	key.pressed = true
	root.push_input(key)
	await process_frame
	assert(current_scene == scene and scene.title and not scene.starting)
	key.keycode = KEY_SPACE
	root.push_input(key)
	scene._process(.4)
	root.push_input(key)
	await create_timer(.95).timeout
	assert(not is_instance_valid(music))
	scene._process(.55)
	assert(scene.audio.voices.wind.playing)
	assert(not scene.title and scene.index == 0 and scene.requested == 0)
	key.keycode = KEY_P
	root.push_input(key)
	await process_frame
	assert(current_scene == scene and scene.requested == 0)
	key.keycode = KEY_SPACE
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

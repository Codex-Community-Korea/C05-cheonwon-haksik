extends SceneTree

func _initialize():
	call_deferred("check")

func check():
	for version in [1,2]:
		await check_version(version)
	print("COOKIE PASS")
	quit()

func check_version(version):
	if version == 1:
		change_scene_to_file("res://game/spring.tscn")
		await scene_changed
		var game = current_scene
		game.set_physics_process(false)
		game.phase = game.Phase.CITY
		game.ending_time = game.BLOOM_END
		for i in 4:
			game.advance_ending(.5)
			assert(game.sketch_index() == i and current_scene == game)
		game.advance_ending(.26+game.SKETCH_FADE)
	else:
		change_scene_to_file("res://epilouge/ending.tscn")
	await scene_changed
	var end = current_scene
	assert(end.scene_file_path == "res://epilouge/ending.tscn" and end.index == 0)
	end.cookie_version = version
	end.set_process(false)
	var music = end.audio.voices.ending
	assert(music.playing and not end.audio.voices.has("suspense"))
	for i in 14:
		end._process(3.6)
	end._process(1.)
	assert(end.index == 14 and not end.cookie)
	end._process(1.5)
	await create_timer(1.65).timeout
	assert(not is_instance_valid(music))
	end._process(1.8)
	assert(end.audio.voices.suspense.playing and end.audio.voices.alarm.playing)
	var shot = end.cookie
	shot.set_process(false)
	if version == 2:
		assert(shot.transform == Transform2D.IDENTITY)
		assert(not shot.is_physics_processing() and not shot.is_processing_unhandled_key_input())
	for moment in [.7,2.95,3.7,4.6,7.,7.5,10.4]:
		shot._process(moment-shot.time)
		var key = InputEventKey.new()
		key.keycode = KEY_SPACE
		key.pressed = true
		root.push_input(key)
		await process_frame
		await process_frame
		if version == 2:
			assert(shot.transform == Transform2D.IDENTITY)
		assert(current_scene == end and end.index == 14)
		if moment == 7.5:
			assert(end.audio.voices.message.playing)
		if DisplayServer.get_name() != "headless":
			root.get_texture().get_image().save_png("user://cookie%d-%s.png"%[version,moment])
	assert(shot.time == shot.HOLD_AT)
	end.queue_free()
	await create_timer(.45).timeout

extends SceneTree

func _initialize():
	call_deferred("check")

func check():
	change_scene_to_file("res://game/spring.tscn")
	await scene_changed
	var outro = current_scene
	outro.set_physics_process(false)
	outro.phase = outro.Phase.CITY
	outro.ending_time = outro.BLOOM_END
	for i in 4:
		var start = outro.SKETCH_START + i
		outro.advance_ending(start + .01 - outro.ending_time)
		assert(outro.sketch_index() == i and current_scene == outro)
		outro.advance_ending(.98)
		assert(outro.sketch_index() == i and outro.sketch_material.get_shader_parameter("ink_strength") == 1.)
	outro.advance_ending(.02 + outro.SKETCH_FADE)
	await scene_changed
	var end = current_scene
	assert(end.scene_file_path == "res://epilouge/ending.tscn" and end.index == 0)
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
	assert(not shot.is_physics_processing() and not shot.is_processing_unhandled_key_input())
	for moment in [.7,2.95,3.7,4.6,7.,7.5,10.4,11.2,11.7,12.3,12.8,13.2]:
		shot._process(moment-shot.time)
		var key = InputEventKey.new()
		key.keycode = KEY_SPACE
		key.pressed = true
		root.push_input(key)
		await process_frame
		await process_frame
		assert(shot.transform == Transform2D.IDENTITY)
		assert(current_scene == end and end.index == 14)
		if moment == 7.5:
			assert(end.audio.voices.message.playing)
		if DisplayServer.get_name() != "headless":
			root.get_texture().get_image().save_png("user://cookie-%s.png"%moment)
	shot._process(shot.LEAVE_AT-shot.time+.01)
	await scene_changed
	var game = current_scene
	game.set_physics_process(false)
	assert(game.phase == game.Phase.EXIT and game.fade_from_cookie)
	for i in 60:
		game.advance_intro(1./60.,0.,false)
	assert(game.door_opening(true) > .8 and game.audio.voices.door.playing)
	for i in 105:
		game.advance_intro(1./60.,0.,false)
	assert(game.phase == game.Phase.ROAD and not game.met and game.carrying_lantern)
	var x = game.hero
	for i in 20:
		game.advance_intro(1./60.,1.,false)
	assert(game.hero > x)
	game.queue_free()
	await create_timer(.45).timeout
	print("COOKIE PASS")
	quit()

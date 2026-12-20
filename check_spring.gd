extends SceneTree

func _initialize():
	call_deferred("check")

func check():
	var game = load("res://spring.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	await process_frame
	snapshot("start")
	var key = InputEventKey.new()
	key.pressed = true
	for code in [KEY_2,KEY_3,KEY_4]:
		key.keycode = code
		game._unhandled_key_input(key)
		game._physics_process(.016)
		await process_frame
		await process_frame
		snapshot("vista"+str(game.preview))
	key.keycode = KEY_1
	game._unhandled_key_input(key)
	assert(game.preview == -1 and game.hero == 340)
	key.keycode = KEY_SPACE
	game._unhandled_key_input(key)
	walk(game,27,false)
	assert(game.altitude > 150)
	await process_frame
	await process_frame
	snapshot("jump")
	walk(game,27,false)
	assert(game.altitude == 0 and game.landing > 0)
	await process_frame
	await process_frame
	snapshot("land")
	walk(game,200,false)
	assert(not game.met and game.hero == 785)
	walk(game,1,true)
	walk(game,18,false)
	await process_frame
	await process_frame
	snapshot("wave")
	walk(game,200,false)
	assert(game.met and game.bottle == 1640)
	key.keycode = KEY_UP
	game._unhandled_key_input(key)
	walk(game,35,true)
	assert(game.altitude > 0 and not game.push and game.bottle == 1640 and is_equal_approx(game.hero,game.bottle-game.BOTTLE_STOP))
	walk(game,28,false)
	walk(game,40,true)
	await process_frame
	await process_frame
	snapshot("brace")
	var pos = game.bottle
	walk(game,45,false)
	assert(game.bottle == pos and pos > 1640)
	await process_frame
	await process_frame
	snapshot("push")
	game.reset_checkpoint()
	assert(game.met and not game.filled and game.bottle == 1640)
	walk(game,600,true)
	assert(game.box == game.BEAM_X and not game.reflected and not game.done)
	game.reset_checkpoint()
	assert(game.box == game.BOX_START and game.blink > 0 and game.met)
	walk(game,440,true)
	assert(game.box > game.BOX_START and game.box < game.BEAM_X)
	assert(is_equal_approx(game.hero,game.box-game.BOX_STOP))
	await process_frame
	await process_frame
	snapshot("crate")
	var paused = game.box
	walk(game,20,false)
	assert(game.box == paused)
	walk(game,200,true)
	assert(not game.reflected)
	walk(game,1,false)
	walk(game,1,true)
	assert(game.reflected)
	walk(game,150,false)
	assert(game.done and game.filled and game.fall == 1)
	await process_frame
	await process_frame
	snapshot("finish")
	await create_timer(1.1).timeout
	game.queue_free()
	await process_frame
	print("SPRING PASS")
	quit()

func walk(game,frames,action):
	for i in frames:
		game.step(1.0/60,1,action)

func snapshot(label):
	if DisplayServer.get_name() != "headless":
		var img = root.get_texture().get_image()
		img.resize(800,450)
		img.save_png("user://"+label+".png")

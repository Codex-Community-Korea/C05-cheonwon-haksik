extends SceneTree

func _initialize():
	call_deferred("check")

func check():
	var game = load("res://spring.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	await process_frame
	assert(game.phase == game.Phase.EXIT and game.carrying_lantern)
	snapshot("door")
	for i in 24:
		game.advance_intro(1.0/60,1,true)
	assert(game.hero == 240)
	for i in 136:
		game.advance_intro(1.0/60,1,true)
	assert(game.phase == game.Phase.ROAD)
	await process_frame
	await process_frame
	snapshot("dark")
	for i in 500:
		game.advance_intro(1.0/60,1,true)
	assert(not game.met)
	assert(not game.show_controls and game.hero-game.camera>1400)
	await process_frame
	await process_frame
	snapshot("phone")
	game.advance_intro(.016,0,false)
	game.advance_intro(.016,0,true)
	for i in 40:
		game.advance_intro(.016,1,true)
	assert(game.met and game.phase == game.Phase.ROAD)
	game.advance_intro(.016,0,false)
	game.advance_intro(.016,0,true)
	assert(game.phase == game.Phase.LIGHT)
	for i in 53:
		game.advance_intro(.016,0,false)
	await process_frame
	await process_frame
	snapshot("bloom")
	for i in 180:
		if game.phase == game.Phase.LIGHT:
			game.advance_intro(.016,0,false)
	assert(game.phase == game.Phase.SPRING and game.met)
	for i in 54:
		game._physics_process(1.0/60)
	await process_frame
	await process_frame
	snapshot("reveal")
	for i in 200:
		game._physics_process(1.0/60)
	assert(not game.overlay.visible)
	assert(is_equal_approx(game.hero,212-(game.POST-game.departure_hero)))
	# Restore the normal starting position for the existing spring play tests.
	game.hero = 340
	game.friend_x = game.hero-game.FOLLOW_GAP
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
	for i in 24:
		game.step(1.0/60,1,false,true)
	assert(game.motion.run == 0)
	await process_frame
	await process_frame
	snapshot("walk")
	walk(game,22,false)
	assert(game.motion.run > .95)
	await process_frame
	await process_frame
	snapshot("jog")
	game.reset_checkpoint()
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
	assert(game.met and game.hero > 870)
	walk(game,18,false)
	await process_frame
	await process_frame
	snapshot("joined")
	walk(game,200,false)
	assert(game.met and game.bottle == 1640)
	assert(game.friend_x < game.hero)
	for i in 65:
		var previous = game.friend_x
		game.step(1.0/60,-1,false)
		if game.friend_x < previous:
			assert(game.friend_x > game.hero)
	assert(game.friend_x > game.hero)
	for i in 80:
		var previous = game.friend_x
		game.step(1.0/60,1,false)
		if game.friend_x > previous:
			assert(game.friend_x < game.hero)
	assert(game.friend_x < game.hero)
	key.keycode = KEY_UP
	game._unhandled_key_input(key)
	walk(game,35,true)
	assert(game.altitude > 0 and not game.push and game.bottle == 1640 and is_equal_approx(game.hero,game.bottle-game.BOTTLE_STOP))
	walk(game,28,false)
	walk(game,40,true)
	await process_frame
	await process_frame
	snapshot("brace")
	assert(game.friend_assist > .9)
	var left = false
	var right = false
	for i in 48:
		walk(game,1,true)
		var pose = game.motion.pose(game.clock,game.effort,0,0,0,0)
		left = left or pose[3].x > pose[6].x+15
		right = right or pose[6].x > pose[3].x+15
	assert(left and right)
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
		var game = root.get_child(0)
		if game.preview < 0:
			var center = Vector2(game.hero-game.camera,game.GROUND-game.altitude*game.ACTOR_SCALE)
			var pixel = Vector2i(center*Vector2(img.get_size())/Vector2(1920,1080))
			var detail = img.get_region(Rect2i(pixel-Vector2i(84,114),Vector2i(168,132)))
			detail.resize(336,264,Image.INTERPOLATE_NEAREST)
			detail.save_png("user://detail-"+label+".png")
		img.resize(800,450)
		img.save_png("user://"+label+".png")

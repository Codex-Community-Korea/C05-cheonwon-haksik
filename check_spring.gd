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
	walk(game,200,false)
	assert(not game.met and game.hero == 785)
	walk(game,1,true)
	walk(game,200,false)
	assert(game.met and game.bottle == 1640)
	walk(game,40,true)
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

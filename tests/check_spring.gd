extends SceneTree

class StageFixture extends "res://game/opening.gd":
	func skip_stage():
		var to_lamp = phase == Phase.CITY
		if to_lamp and (door_time >= 0 or ending_time >= 0):
			return
		if not to_lamp and fade == 0:
			phase = next_stage()
		reset_library()
		if phase != Phase.ROAD:
			audio.fade("wind",1.)
		reset_lab(false)
		reset_city(false)
		ending_time = -1.0
		overlay.material = shade
		shade.set_shader_parameter("whiteout",-1.0)
		door_time = -1.0
		door_depth = 0
		preview = -1
		met = true
		saved = false
		done = false
		carrying_lantern = false
		lantern_lower = 0
		reset_checkpoint()
		blink = 0
		fade = 0
		overlay.visible = false
		passage_time = 0
		warmth = 1
		resting_at = START_LAMP
		hero = START_HERO
		if to_lamp:
			# Keep cleared gates from clamping the player back to an earlier puzzle.
			toppled.fill(true)
			clearance.fill(true)
			admitted = true
			reader_on = true
			file_bridge = 1
			pass_found = true
			offer_taken = true
			city_saved = true
			hero = FINAL_LAMP
			camera = room_width()-1920
			face = 1
			friend_face = 1
		friend_x = hero - FOLLOW_GAP
		held = Input.is_key_pressed(KEY_E)
		queue_redraw()

func _initialize():
	call_deferred("check")

func check():
	var game = StageFixture.new()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	await process_frame
	assert(game.phase == game.Phase.EXIT and game.carrying_lantern)
	snapshot("door")
	for i in 24:
		game.advance_intro(1.0/60,1,true)
	assert(game.hero == 240)
	assert(game.door_opening(true) == 0)
	await process_frame
	await process_frame
	snapshot("opening-panel")
	for i in 136:
		if i == 22:
			await process_frame
			await process_frame
			snapshot("leaving-home")
		game.advance_intro(1.0/60,1,true)
		if game.phase == game.Phase.EXIT and game.elapsed >= 2.1:
			assert(game.hero == 436)
	assert(game.phase == game.Phase.ROAD)
	assert(game.door_opening(true) == 0)
	assert(game.surface_y(1240) == game.FLOOR-122 and game.surface_y(3610) == game.FLOOR)
	await process_frame
	await process_frame
	snapshot("dark")
	# Walking into the first gap should return to the safe path.
	for i in 125:
		game.advance_intro(1.0/60,1,false)
	assert(game.hero < game.ROAD_GAPS[0].x)
	for i in 650:
		for gap in game.ROAD_GAPS:
			if game.hero >= gap.x-50 and game.hero < gap.x-34 and game.altitude == 0 and game.windup == 0:
				game.jump_buffer = .13
		game.advance_intro(1.0/60,1,true)
		assert(game.dropping == 0)
	assert(not game.met)
	assert(game.road_retry_x == game.ROAD_GAPS[2].y+35)
	assert(not game.show_controls and game.hero-game.camera>1400)
	await process_frame
	await process_frame
	snapshot("phone")
	assert(game.friend_opacity() == 1.)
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
	assert(is_equal_approx(game.friend_opacity(),1.))
	assert(game.surface_y(1240) < game.FLOOR and game.surface_y(3610) < game.FLOOR)
	for i in 54:
		game._physics_process(1.0/60)
	await process_frame
	await process_frame
	snapshot("reveal")
	assert(game.friend_opacity() == 1.)
	for i in 200:
		game._physics_process(1.0/60)
	assert(is_equal_approx(game.friend_opacity(),1.))
	assert(not game.overlay.visible)
	assert(is_equal_approx(game.hero,game.START_HERO))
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
	assert(game.BOTTLE_HEIGHT > game.altitude*game.ACTOR_SCALE)
	assert(game.GAP_RADIUS == 32*game.BOTTLE_SCALE.x)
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
	assert(game.memory_age < 0)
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
	assert(game.memory_age < 0)
	await process_frame
	await process_frame
	snapshot("push")
	for tick in 240:
		assert(game.memory_age < 0)
		walk(game,1,true)
		if game.fall == 1:
			break
	assert(game.fall == 1 and game.memory_age == 0)
	assert(game.memory_source == Vector2(game.GAP,game.GROUND))
	walk(game,24,true)
	assert(game.hero > game.GAP and game.memory_age > 0)
	await process_frame
	await process_frame
	snapshot("memory-bottle")
	walk(game,52,true)
	assert(game.memory_age > game.MEMORY_FLIGHT+game.MEMORY_STAGGER and game.memory_age < game.MEMORY_END)
	await process_frame
	await process_frame
	snapshot("memory-glow")
	walk(game,58,true)
	assert(game.memory_age == game.MEMORY_END)
	game.reset_checkpoint()
	assert(game.met and not game.filled and game.bottle == 1640 and game.hero == game.START_LAMP)
	walk(game,750,true)
	assert(game.box > game.BEAM_X+game.BEAM_HALF_WIDTH and not game.reflected and not game.done)
	game.reset_checkpoint()
	assert(game.box == game.BOX_START and game.blink > 0 and game.met)
	walk(game,545,true)
	assert(game.box > game.BOX_START and game.box < game.BEAM_X)
	assert(is_equal_approx(game.hero,game.box-game.BOX_STOP))
	await process_frame
	await process_frame
	snapshot("crate")
	var paused = game.box
	walk(game,20,false)
	assert(game.box == paused)
	walk(game,300,true)
	assert(not game.reflected)
	assert(game.reflected_direction().x < -.99)
	game.step(1.0/60,0,false)
	game.step(1.0/60,0,true)
	for i in 680:
		game.step(1.0/60,0,false)
	assert(game.mirror_spin > 0 and not game.reflected and not game.mirror_lit())
	for i in 55:
		game.step(1.0/60,-1,true)
	assert(game.mirror_lit() and not game.reflected)
	assert(game.pulling_box and game.face == 1)
	await process_frame
	await process_frame
	snapshot("pull")
	walk(game,1,false)
	assert(not game.pulling_box)
	for i in 680:
		if game.sensor_hit():
			break
		game.step(1.0/60,0,false)
	assert(game.reflected_path().size() == 3 and game.sensor_hit() and game.sensor_charge == 0)
	game.step(1.0/60,0,true)
	assert(game.sensor_charge > 0 and not game.reflected)
	for i in 155:
		game.step(1.0/60,0,false)
	assert(game.reflected and not game.saved)
	walk(game,50,false)
	assert(game.gate == 1 and not game.saved)
	await process_frame
	await process_frame
	snapshot("passage")
	walk(game,150,false)
	assert(game.hero == game.HURDLES[0]-42)
	assert(game.surface_y(game.hero) <= game.GROUND-140)
	await process_frame
	await process_frame
	snapshot("deck")
	jump(game)
	walk(game,120,false)
	assert(game.hero == game.BRIDGE-95)
	walk(game,55,true)
	var progress = game.bridge
	walk(game,20,false)
	assert(progress > game.bridge and game.bridge > 0)
	game.reset_checkpoint()
	assert(game.saved and game.reflected and game.bridge == 0 and game.blink > 0)
	# All hazards use the same middle lamp, even after the swing.
	for obstacle in [4430,5030,6110,7000,game.SPIKES.x+1,game.LAST_PIT.x+8]:
		game.hero = obstacle
		game.bridge = 1
		game.unlocked = true
		game.door_lift = 1
		game.swing_passed = obstacle > game.SWING_GAP.y
		for i in 125:
			game.step(1.0/60,0,false)
			if game.dropping > 0:
				break
		assert(game.dropping > 0,str(obstacle))
		for i in 27:
			game.step(1.0/60,0,false)
		assert(game.hero == game.LAMP_X-70 and game.blink > 0 and game.saved)
		assert(game.bridge == 0 and not game.unlocked and not game.swing_passed)
	run_to(game,game.HURDLES[0]-42)
	jump(game)
	run_to(game,game.BRIDGE-95)
	walk(game,115,true)
	assert(game.bridge == 1)
	run_to(game,4350)
	jump(game)
	walk(game,100,false)
	assert(game.hero == game.LOCK-85)
	game.clock = 0
	walk(game,1,true)
	assert(not game.unlocked)
	jump(game)
	walk(game,22,false)
	game.clock = PI/3.8
	walk(game,1,true)
	assert(game.miss > 0 and not game.unlocked)
	await process_frame
	await process_frame
	snapshot("lock")
	game.clock = 0
	walk(game,1,false)
	walk(game,1,true)
	assert(game.unlocked)
	run_to(game,4950)
	jump(game)
	run_to(game,5250)
	jump(game)
	run_to(game,6030)
	assert(game.surface_y(game.hero) < game.GROUND-220)
	jump(game)
	walk(game,25,false)
	await process_frame
	await process_frame
	snapshot("hill")
	run_to(game,7000)
	run_to(game,game.ROPE_GATE_STOP)
	assert(game.rope_gate_clearance() < 116)
	walk(game,20,false)
	assert(game.hero == game.ROPE_GATE_STOP and game.balance_time > 0 and game.dropping == 0)
	run_to(game,game.ROPE_GATE+55)
	assert(game.hero > game.ROPE_GATE)
	run_to(game,game.SPIKES.x-68)
	jump(game)
	run_to(game,game.SPIKES.y+25)
	assert(game.dropping == 0, str(game.hero)+" altitude "+str(game.altitude))
	run_to(game,game.SWING_GRAB_START-45)
	walk(game,15,true)
	assert(game.swinging)
	var swing_start = game.hero
	for i in 120:
		walk(game,1,false)
		if game.hero >= game.SWING_GAP.y:
			break
	assert(game.hero > swing_start and game.hero >= game.SWING_GAP.y)
	await process_frame
	await process_frame
	snapshot("swing")
	assert(game.friend_x < game.SWING_GAP.x)
	jump(game)
	var saw_friend_on_rope = false
	for i in 300:
		walk(game,1,false)
		if game.friend_x > game.SWING_GAP.x and game.friend_x < game.SWING_GAP.y:
			assert(game.friend_air > 0 and is_equal_approx(game.friend_x,game.swing_grip().x))
			saw_friend_on_rope = true
	assert(saw_friend_on_rope and game.friend_crossed)
	assert(game.swing_passed and not game.swinging)
	assert(game.hero == game.HURDLES[2]-42)
	jump(game)
	run_to(game,game.LAST_PIT.x-68)
	jump(game)
	run_to(game,game.LOWER_GATE-42)
	assert(game.lower_gate_open == 0 and game.upper_step < 0)
	for i in 240:
		if game.hero <= 9092:
			break
		game.step(1.0/60,-1,false)
	for i in 12:
		game.step(1.0/60,0,false)
	for step_index in game.UPPER_STEPS.size():
		jump(game)
		run_to(game,game.UPPER_STEPS[step_index].x+40)
		for i in 48:
			game.step(1.0/60,0,false)
		assert(game.upper_step == step_index,str(game.hero)+" step "+str(game.upper_step))
	await process_frame
	await process_frame
	snapshot("upper-steps")
	assert(game.drop_box_x == game.DROP_BOX_START)
	walk(game,25,false)
	assert(game.hero == game.drop_box_x-game.DROP_BOX_STOP and game.drop_box_x == game.DROP_BOX_START)
	var contact = game.hero
	game.step(1.0/60,0,true)
	assert(game.hero == contact and game.drop_box_x == game.DROP_BOX_START)
	walk(game,10,true)
	var paused_box = game.drop_box_x
	walk(game,10,false)
	assert(game.drop_box_x == paused_box and paused_box > game.DROP_BOX_START)
	walk(game,130,true)
	assert(game.box_dropped and game.drop_box_x == game.DROP_BOX_EDGE)
	walk(game,85,false)
	assert(game.lower_gate_open == 1)
	run_to(game,game.HURDLES[3]-42)
	jump(game)
	walk(game,200,false)
	assert(game.warmth == 1)
	assert(game.hero == game.END and not game.done)
	game.step(1.0/60,0,true)
	assert(game.done and game.filled and game.fall == 1)
	await process_frame
	await process_frame
	snapshot("finish")
	assert(game.hero-game.camera > 1450)
	for i in 217:
		game._physics_process(1.0/60)
	await process_frame
	await process_frame
	var screen_x = game.hero-game.camera
	game._physics_process(1.0/60)
	assert(game.phase == game.Phase.LIBRARY)
	assert(game.friend_opacity() > .99)
	assert(is_equal_approx(game.hero,screen_x))
	assert(game.hero == game.START_HERO and game.friend_x == game.START_HERO-game.FOLLOW_GAP)
	for i in 260:
		game._physics_process(1.0/60)
	assert(is_equal_approx(game.friend_opacity(),.8))
	assert(not game.overlay.visible)
	for i in 90:
		game.advance_room(1.0/60,1,false)
	assert(game.hero > screen_x+300 and game.friend_x < game.hero)
	await process_frame
	await process_frame
	snapshot("library")
	var before_board = game.hero
	for index in 2:
		game.delivered = index
		game.hero = game.boarding_center(index).x+85
		assert(not game.library_step(1.0/60,Vector2.ZERO,true))
		assert(game.flight == -1)
	game.hero = before_board
	game.delivered = 0
	for i in 400:
		if game.hero >= game.boarding_center(0).x:
			break
		game.advance_room(1.0/60,1,false)
	assert(game.flight == -1 and game.above_sheet(0))
	game.advance_room(1.0/60,0,true)
	assert(game.flight == 0)
	var start = game.glider
	for i in 100:
		game.advance_room(1.0/60,0,i%2 == 0)
	assert(game.page == 0 and game.glider == start)
	for i in 90:
		game.advance_room(1.0/60,1,false)
		if game.return_time > 0:
			break
	assert(game.return_time > 0 and game.page == 0 and game.lights == 0)
	for i in 30:
		game.advance_room(1.0/60,0,false)
	var path = [1,2,4,3,4,5]
	for next in path:
		if game.page == 4 and game.lights != game.GOAL:
			steer_to(game,5)
			assert(game.page == 4 and game.flight == 0)
		steer_to(game,next)
		assert(game.page == next)
		if next == 1:
			game.queue_redraw()
			await process_frame
			await process_frame
			snapshot("paper0")
	check_dismount(game,0)
	assert(game.flight == -1 and game.delivered == 1 and game.memory_age < 0)
	game.course_rng.seed = 1024
	var previous_lane = -1.
	for attempt in 4:
		for i in 300:
			if game.hero >= game.boarding_center(1).x:
				break
			game.advance_room(1.0/60,1,false)
		assert(game.flight == -1)
		game.advance_room(1.0/60,0,true)
		assert(game.flight == 1 and game.library_saved)
		assert(game.pencil_x(0) == game.INK_START)
		assert(game.pencil_lane != previous_lane)
		previous_lane = game.pencil_lane
		for i in 520:
			var vertical = 0
			var aim = game.pencil_lane+40
			if attempt == 0:
				aim = 814
			elif game.glider.x > 3550:
				aim = 798 if attempt == 1 else game.opening_center(false).y+40
				if game.glider.x > 4140:
					aim = 225 if attempt == 2 else game.opening_center(true).y+40
				if game.glider.x > 4680:
					aim = 800
			if absf(game.glider.y-aim) > 18:
				vertical = signf(aim-game.glider.y)
			game.clock += 1.0/60
			var early_e = attempt == 3 and game.glider.x >= 4510 and game.glider.x < 4516
			game.advance_room(1.0/60,1,early_e,vertical)
			if i == 125 and attempt == 2:
				game.queue_redraw()
				await process_frame
				await process_frame
				snapshot("dodge")
			if game.docked or game.flight < 0:
				break
		if attempt == 0:
			assert(game.flight_time < 1.0)
		if attempt < 3:
			assert(game.hero == game.DESK_LAMP and game.delivered == 1)
		else:
			assert(game.dismount_buffer > 0 and not game.docked)
			assert(game.delivered == 2 and game.flight == -1)
			assert(game.glider.y < game.GROUND-155)
			assert(game.memory_age == 0 and game.memory_source.is_equal_approx(Vector2(game.hero-45,game.GROUND-game.paper_height)))
	for i in 65:
		game.advance_room(1.0/60,0,false)
		if i in [24,62]:
			game.queue_redraw()
			await process_frame
			await process_frame
			snapshot("memory-sheet-"+str(i))
	assert(game.friend_x >= game.CHASMS[1].y and game.dropping == 0)
	for i in 160:
		game.advance_room(1.0/60,1,false)
	assert(not game.done and game.hero-game.camera > 1450)
	game.advance_room(1.0/60,0,true)
	assert(game.done)
	for i in 217:
		game._physics_process(1.0/60)
	await process_frame
	await process_frame
	assert(game.hero-game.camera == game.START_HERO)
	for i in 265:
		game._physics_process(1.0/60)
	assert(game.phase == game.Phase.LAB and not game.overlay.visible)
	assert(is_equal_approx(game.friend_opacity(),.6))
	assert(game.hero == game.START_HERO and game.friend_x == game.hero-game.FOLLOW_GAP)
	game.advance_room(1.0/60,1,false)
	assert(game.hero > game.START_HERO)
	await process_frame
	await process_frame
	snapshot("lab")
	game.phase = game.Phase.LIBRARY
	game.skip_stage()
	assert(game.phase == game.Phase.LAB and game.hero == game.START_HERO)
	for gap in game.SKY_BREAKS:
		game.hero = gap.x-2
		game.speed = 260
		game.advance_room(1.0/60,1,false)
		if gap.x > game.WIND_GAP.y:
			assert(game.altitude > 0 and game.dropping == 0)
		else:
			assert(game.dropping > 0)
		assert(game.lab_flash == 0)
		for frame in 45:
			game.advance_room(1.0/60,1,false)
			if game.lab_flash > 0:
				assert(frame >= 8 and frame < 40)
				break
		assert(game.lab_flash > 0 and game.hero == (game.LAB_SAVE if gap.x > game.LAB_SAVE else game.START_HERO))
		game.reset_lab(false)
		game.reset_lab(true)
	for gap in game.SKY_BREAKS:
		if gap.x < game.WIND_GAP.y:
			continue
		game.hero = gap.x-3
		game.speed = 260
		game.jump_buffer = .13
		for frame in 70:
			game.advance_room(1.0/60,1 if frame < 49 else 0,false)
			assert(game.lab_flash == 0 and game.dropping == 0)
		assert(game.hero > gap.y and game.altitude == 0)
		game.reset_lab(false)
		game.reset_lab(true)
	for i in game.DRIP_GAPS.size():
		game.hero = game.drip_x(i)
		game.altitude = (game.lab_floor(game.hero)-390)/game.ACTOR_SCALE
		game.lab_time = game.DRIP_RELEASE+.48-i*.38
		game.advance_room(1.0/60,0,false)
		assert(game.lab_flash > 0 and game.hero == game.LAB_SAVE)
		game.reset_lab(false)
		game.reset_lab(true)
	game.hero = game.BELT_START+250
	game.camera = game.hero-740
	for frame in 60:
		game.advance_room(1.0/60,0,false)
	assert(absf(game.hero-(game.BELT_START+250-game.BELT_SPEED)) < .1)
	game.queue_redraw()
	await process_frame
	await process_frame
	snapshot("lab-belt")
	for frame in 90:
		game.advance_room(1.0/60,0,false)
	assert(game.hero == game.BELT_START)
	game.reset_lab(false)
	game.reset_lab(true)
	game.hero = game.ACID_PITS[0]
	game.advance_room(1.0/60,1,false)
	assert(game.lab_flash > 0 and game.hero == game.START_HERO)
	game.reset_lab(true)
	game.hero = game.ROBOT_X-117
	game.camera = game.hero-740
	game.friend_x = game.hero-game.FOLLOW_GAP
	game.lab_time = 1.15
	for i in 16:
		game.advance_room(1.0/60,0,false)
		if game.grab_time >= 0:
			break
	assert(game.grab_time >= 0)
	var caught_x = game.hero
	for i in 19:
		game.advance_room(1.0/60,1,true)
	assert(game.altitude > 0)
	game.queue_redraw()
	await process_frame
	await process_frame
	snapshot("robot-grab")
	for i in 33:
		game.advance_room(1.0/60,0,false)
	assert(game.grab_time < 0 and game.hero < caught_x and game.hero > game.LEVERS[0] and game.altitude == 0 and game.lab_flash == 0)
	for i in 75:
		game.advance_room(1.0/60,1,false)
	assert(game.hero > game.ROBOT_X and game.lab_flash == 0)
	game.reset_lab(false)
	game.reset_lab(true)
	for duct in game.DUCTS:
		for direction in [-1,1]:
			game.reset_lab(true)
			game.hero = duct-direction*60
			for i in 30:
				game.advance_room(1.0/60,direction,false)
			assert(game.hero == duct-direction*game.DUCT_HALF and game.speed == 0 and game.lab_flash == 0)
			game.begin_lab_slide()
			for i in 22:
				game.advance_room(1.0/60,direction,false)
			assert((game.hero-duct)*direction > game.DUCT_HALF and game.lab_flash == 0)
	game.reset_lab(false)
	game.reset_lab(true)
	game.camera = game.PRESSES[0]-740
	game.hero = game.PRESSES[0]-86
	game.lab_time = .90
	game.advance_room(1.0/60,0,false)
	assert(game.position == Vector2.ZERO)
	game.advance_room(1.0/60,0,false)
	assert(game.position != Vector2.ZERO)
	for i in 6:
		game.advance_room(1.0/60,0,false)
	game.queue_redraw()
	await process_frame
	await process_frame
	snapshot("lab-impact")
	for i in 10:
		game.advance_room(1.0/60,0,false)
	assert(game.position == Vector2.ZERO and game.scale == Vector2.ONE)
	game.lab_time = 1.0
	game.advance_room(1.0/60,1,false)
	assert(game.hero == game.PRESSES[0]-86 and game.lab_flash == 0)
	game.hero = game.PRESSES[0]
	game.lab_time = .82
	game.advance_room(1.0/60,0,false)
	assert(game.lab_flash > 0)
	game.reset_lab(false)
	game.reset_lab(true)
	game.hero = 6700
	game.camera = game.hero-740
	for frame in 190:
		if frame == 48:
			assert(game.throw_time >= game.CARD_LOCK and not game.card_flying)
			game.queue_redraw()
			await process_frame
			await process_frame
			snapshot("lab-aim")
		game.advance_room(1.0/60,0,false)
		if game.card_warning > 0:
			break
	assert(game.hero == 6700 and game.card_warning > 0 and game.lab_flash == 0)
	for frame in 190:
		game.advance_room(1.0/60,0,false)
		if game.lab_flash > 0:
			break
	assert(game.lab_flash > 0 and game.hero == game.LAB_SAVE and not game.card_flying)
	game.reset_lab(false)
	game.reset_lab(true)
	game.hero = 5790
	game.speed = 260
	game.friend_x = game.hero-game.FOLLOW_GAP
	var launches = [5810,6030,6290,6480,6870,7180]
	var reached = []
	for frame in 425:
		if not launches.is_empty() and game.hero >= launches[0]:
			game.jump_buffer = .13
			launches.pop_front()
		game.advance_room(1.0/60,1,false)
		assert(game.lab_flash == 0,"upper route interrupted at frame "+str(frame))
		if game.upper_step >= 0 and not reached.has(game.upper_step):
			reached.append(game.upper_step)
			if game.upper_step == 3:
				game.queue_redraw()
				await process_frame
				await process_frame
				snapshot("lab-decks")
	assert(reached == [0,1,2,3,4,5],str(reached))
	game.reset_lab(false)
	game.reset_lab(true)
	# Recover from the floor under the gap between the two highest decks.
	for direction in [-1,1]:
		game.reset_lab(false)
		game.reset_lab(true)
		game.hero = 6655
		game.friend_x = game.hero-game.FOLLOW_GAP
		for deck in [6,7,2 if direction < 0 else 3]:
			game.jump_buffer = .13
			for frame in 48:
				var axis = direction if deck in [2,3] and frame < 18 else 0
				game.advance_room(1.0/60,axis,false)
			assert(game.upper_step == deck and game.lab_flash == 0,"return deck "+str(deck))
	game.reset_lab(false)
	game.reset_lab(true)
	game.hero = 6460
	game.speed = 260
	game.friend_x = game.hero-game.FOLLOW_GAP
	game.jump_buffer = .13
	for i in 54:
		game.advance_room(1.0/60,1,false)
	assert(game.upper_step == 6)
	for i in 35:
		game.advance_room(1.0/60,1,false)
	game.jump_buffer = .13
	for i in 46:
		game.advance_room(1.0/60,1,false)
	assert(game.upper_step == 4)
	game.reset_lab(false)
	game.reset_lab(true)
	game.hero = game.FAN_START-12
	game.camera = game.hero-740
	for frame in 170:
		game.advance_room(1.0/60,0,false)
		if frame == 46:
			assert(game.professor_scale().x == -1 and game.card_target.x > game.PROFESSOR.x)
			game.queue_redraw()
			await process_frame
			await process_frame
			snapshot("lab-aim-right")
		if game.card_warning > 0:
			break
	assert(game.card_warning > 0)
	for frame in 90:
		game.advance_room(1.0/60,0,false)
	assert(game.card_flying)
	game.hero = game.FAN_START
	game.advance_room(1.0/60,1,false)
	assert(game.throw_time == 0 and not game.card_flying and game.lift > 0)
	game.reset_lab(false)
	game.reset_lab(true)
	game.hero = 8320
	game.advance_room(1.0/60,1,false)
	assert(game.dropping > 0 and game.lab_flash == 0)
	for frame in 30:
		game.advance_room(1.0/60,1,false)
		if game.dropping == 0:
			break
	assert(game.lab_flash > 0 and game.hero == game.LAB_SAVE)
	game.reset_lab(false)
	game.reset_lab(true)
	var fan_landed = false
	var returning = false
	var reached_gate = false
	var lever_tested = false
	var wrench_light = false
	for frame in 3400:
		var axis = 1
		var action = false
		for gap in game.SKY_BREAKS:
			if game.hero >= gap.x-46 and game.hero < gap.x-32 and game.altitude == 0:
				game.jump_buffer = .13
		for i in game.DRIP_GAPS.size():
			var edge = game.SKY_BREAKS[game.DRIP_GAPS[i]].x
			if game.hero >= edge-92 and game.hero < edge-62 and game.drip_phase(i) < 1.35:
				axis = 0
		for x in game.ACID_PITS:
			if game.hero >= x-94 and game.hero < x-80 and game.altitude == 0:
				game.jump_buffer = .13
		for x in game.DUCTS:
			if game.hero >= x-95 and game.hero < x-76:
				game.begin_lab_slide()
		for x in game.LEVERS:
			if game.hero > x-140 and game.hero < x+60:
				action = true
				if not lever_tested and game.lever_pull > .45:
					assert(game.memory_age < 0)
					game.queue_redraw()
					await process_frame
					await process_frame
					snapshot("lab-gate")
					var previous = game.lever_pull
					game.advance_room(1.0/60,0,false)
					assert(game.lever_pull < previous)
					lever_tested = true
		for i in game.PRESSES.size():
			var d = game.PRESSES[i]-game.hero
			var t = fposmod(game.lab_time+i*.83,2.55 if i<2 else 2.15)
			if d > 84 and d < 115 and t > .01 and t < 1.54:
				axis = 0
		if game.hero >= game.LOAD_START-106 and game.hero < game.LOAD_START-98 and not returning and not reached_gate:
			game.jump_buffer = .13
		if game.hero == game.SENSOR_GATE-36 and not reached_gate:
			assert(game.sensor_open == 0)
			reached_gate = true
			returning = true
		if returning:
			if game.load_x == game.SENSOR_X:
				returning = false
			else:
				axis = -1
				action = true
				if game.load_x < 4140 and game.load_x >= 4137.6:
					game.queue_redraw()
					await process_frame
					await process_frame
					snapshot("lab-weight")
		var old_x = game.hero
		var was_grabbed = game.grab_time >= 0
		if old_x >= 9310 and old_x < 9314.34:
			game.queue_redraw()
			await process_frame
			await process_frame
			snapshot("lab-jump-chain")
		if old_x >= 8390 and old_x < 8394.34:
			assert(game.altitude*game.ACTOR_SCALE > 400)
			game.queue_redraw()
			await process_frame
			await process_frame
			snapshot("lab-wind")
		if old_x > 8540 and old_x < 8770 and game.altitude == 0:
			fan_landed = true
		if old_x >= 6600 and old_x < 6604.34:
			game.queue_redraw()
			await process_frame
			await process_frame
			snapshot("sky-lab")
		if old_x >= 2310 and old_x < 2314.33:
			await process_frame
			await process_frame
			snapshot("lab-press")
		game.advance_room(1.0/60,axis,action)
		if not wrench_light and game.memory_age >= .4:
			assert(absf(game.memory_source.x-game.LEVERS[0]) < 65)
			wrench_light = true
			game.queue_redraw()
			await process_frame
			await process_frame
			snapshot("memory-wrench")
		assert(((returning or was_grabbed) and game.lab_flash == 0) or game.hero >= old_x,"lab hit at "+str(old_x))
		if game.hero >= game.room_lamp()-75:
			break
	assert(game.lab_saved and lever_tested and wrench_light and fan_landed and reached_gate and game.sensor_open == 1)
	for i in 80:
		game.advance_room(1.0/60,0,false)
	assert(not game.done and game.hero-game.camera > 1450)
	game.advance_room(1.0/60,0,true)
	assert(game.done)
	for i in 217:
		game._physics_process(1.0/60)
	await process_frame
	await process_frame
	for i in 265:
		game._physics_process(1.0/60)
	assert(game.phase == game.Phase.CITY and game.hero == game.START_HERO)
	assert(is_equal_approx(game.friend_opacity(),.4))
	var saved_friend_x = game.friend_x
	game.friend_x = game.SKY_ROPES[0].x+1
	assert(game.city_handhold(true))
	game.phase = game.Phase.LAB
	assert(not game.city_handhold(true))
	game.phase = game.Phase.CITY
	game.friend_x = saved_friend_x
	await run_city(game)
	assert(game.hero == game.DOOR_STOP and game.door_time >= 0)
	assert(game.rush_strength() == 0 and game.rush_seconds_left() > 0)
	jump(game)
	for i in 65:
		game.advance_room(1.0/60,-1,true)
	assert(game.friend_x > game.hero and game.friend_x < game.ROOM_EXIT)
	await process_frame
	await process_frame
	snapshot("dining-door")
	for i in 108:
		game.advance_room(1.0/60,0,false)
		if absf(game.door_time-2.13)<.009 or absf(game.door_time-2.96)<.009:
			game.queue_redraw()
			await process_frame
			await process_frame
			snapshot("inside-door" if game.door_time<2.6 else "closing-panel")
	game.queue_redraw()
	await process_frame
	await process_frame
	snapshot("threshold")
	assert(game.door_depth > 0 and game.door_depth < 1)
	for i in 78:
		assert(game.friend_x > game.ROOM_EXIT)
		if game.door_time >= 3.7:
			assert(game.friend_x == game.FRIEND_WAIT_X and game.friend_face == -1 and game.friend_rig.weight == 0)
		game.advance_room(1.0/60,0,false)
	assert(game.door_opening(false) == 0)
	for i in 120:
		game.advance_room(1.0/60,0,false)
	assert(game.friend_x == game.FRIEND_WAIT_X and game.friend_face == -1)
	game.queue_redraw()
	await process_frame
	await process_frame
	snapshot("friend-wait")
	assert(game.door_depth == 1 and game.hero == game.DOOR_STOP and game.altitude == 0)
	game.advance_room(1.0/60,-1,false)
	assert(game.hero < game.DOOR_STOP)
	for i in 45:
		game.advance_room(1.0/60,1,false)
	assert(game.hero == game.DOOR_CONTACT and game.ending_time >= 0)
	await process_frame
	await process_frame
	assert(game.face == 1)
	var knuckles = 0
	for i in 406:
		var last = game.ending_time
		game.advance_room(1.0/60,1,true)
		assert(game.door_opening(false) == 0)
		if i == 24:
			assert(game.blocked_hand().y > .99)
			game.queue_redraw()
			await process_frame
			await process_frame
			snapshot("blocked-hand")
		assert(game.hero >= game.DOOR_CONTACT-game.STEP_BACK and game.hero <= game.DOOR_CONTACT)
		for hit in game.KNOCKS:
			if last < hit and game.ending_time >= hit:
				knuckles += 1
				assert(game.hero == game.DOOR_CONTACT and game.raised_fist() == 1.)
				assert(is_equal_approx(game.blocked_hand().x,game.ROOM_EXIT-game.camera-5))
				game.queue_redraw()
				await process_frame
				await process_frame
				snapshot("knock")
		if last < game.GASP_AT and game.ending_time >= game.GASP_AT:
			assert(game.audio.voices.male_gasp.playing)
		if last < game.GASP_AT+.22 and game.ending_time >= game.GASP_AT+.22:
			assert(knuckles == 0 and game.hero < game.DOOR_CONTACT)
			assert(game.DOOR_CONTACT-game.hero < 5.)
			assert(is_equal_approx(game.door_reaction().y,.28))
			assert(game.audio.voices.male_gasp.volume_db <= -18.)
			game.queue_redraw()
			await process_frame
			await process_frame
			snapshot("gasp")
		if i == 45:
			assert(game.friend_x == game.FRIEND_WAIT_X and game.friend_face == -1)
			game.queue_redraw()
			await process_frame
			await process_frame
			snapshot("friend-exit")
		if last < game.LAMP_ON and game.ending_time >= game.LAMP_ON:
			assert(game.resting_at == game.FINAL_LAMP and game.face == 1)
			assert(game.TURN_START > game.ending_time)
		if game.ending_time < game.TURN_START:
			assert(game.face == 1)
		if last < game.TURN_END and game.ending_time >= game.TURN_END:
			assert(game.face == -1 and game.ending_time < game.BLOOM_START)
			assert(game.shade.get_shader_parameter("whiteout") == 0.)
	game.queue_redraw()
	await process_frame
	await process_frame
	snapshot("closed")
	assert(knuckles == 7)
	assert(game.friend_x == game.FRIEND_WAIT_X and game.friend_face == -1 and game.door_opening(false) == 0)
	for i in 175:
		game._physics_process(1.0/60)
	await process_frame
	await process_frame
	snapshot("bloom-final")
	for i in 246:
		game._physics_process(1.0/60)
	assert(game.hero == game.DOOR_CONTACT-game.STEP_BACK and game.shade.get_shader_parameter("whiteout") == 1.0)
	await process_frame
	await process_frame
	snapshot("whiteout")
	assert(game.ending_time < game.SKETCH_START)
	for i in 4:
		var middle = game.SKETCH_START + (i + .5)*game.SKETCH_DURATION
		game.advance_ending(middle-game.ending_time)
		assert(game.sketch_index() == i and game.overlay.material == game.sketch_material)
		assert(game.sketch_material.get_shader_parameter("ink_strength") == 1.)
		game.queue_redraw()
		await process_frame
		await process_frame
		snapshot("ending-sketch-"+str(i))
	game.advance_ending((game.SKETCH_DURATION + game.SKETCH_FADE)*.5)
	assert(game.sketch_index() == 3 and is_equal_approx(game.sketch_material.get_shader_parameter("ink_strength"),.5))
	game.queue_redraw()
	await process_frame
	await process_frame
	snapshot("ending-sketch-fade")
	game.phase = game.Phase.LIBRARY
	game.skip_stage()
	# Stop or reverse while the companion is over a pit.
	for reverse in [false,true]:
		game.phase = game.Phase.LAB
		game.reset_lab(false)
		game.reset_lab(true)
		game.hero = 960
		game.friend_x = 678
		for i in 18:
			game.advance_room(1.0/60,1,false)
		assert(game.friend_height > 40 and game.hop_duration > 0)
		for i in 60:
			game.advance_room(1.0/60,-1 if reverse and i < 8 else 0,false)
		assert(game.friend_x >= 880 and game.friend_height == 0)
		assert(game.friend_rig.jump_time == 0 and game.hop_duration == 0)
	game.phase = game.Phase.SPRING
	game.reset_checkpoint()
	game.filled = true
	game.fall = 1
	game.reflected = true
	game.gate = 1
	game.hero = 3900
	game.friend_x = 3504
	for i in 18:
		game.step(1.0/60,1,false)
	assert(game.friend_height > 40)
	for i in 60:
		game.step(1.0/60,0,false)
	assert(game.friend_x >= 3715 and game.friend_height == 0 and game.friend_rig.jump_time == 0)
	game.phase = game.Phase.LAB
	game.skip_stage()
	assert(game.phase == game.Phase.CITY and game.hero == game.START_HERO)
	var skip = InputEventKey.new()
	skip.keycode = KEY_P
	skip.pressed = true
	for phase in range(game.Phase.EXIT, game.Phase.CITY + 1):
		game.phase = phase
		var before = game.hero
		game._unhandled_key_input(skip)
		assert(game.phase == phase and game.hero == before)
	game.city_rope = 0
	game.skip_stage()
	assert(game.hero == game.FINAL_LAMP and game.friend_x == game.hero-game.FOLLOW_GAP)
	assert(game.city_rope == -1 and game.camera == game.room_width()-1920)
	for i in 30:
		game.advance_room(1./60,0,false)
	assert(game.hero == game.FINAL_LAMP and game.door_time < 0)
	for i in 50:
		game.advance_room(1./60,1,false)
	assert(game.hero == game.DOOR_STOP and game.door_time >= 0)
	game._unhandled_key_input(skip)
	assert(game.hero == game.DOOR_STOP)
	await create_timer(1.1).timeout
	game.queue_free()
	# Allow the audio mixer to release streams after scene teardown.
	await create_timer(.4).timeout
	print("SPRING PASS")
	quit()

func check_dismount(game,index):
	assert(game.docked and game.flight == index)
	assert(game.glider.x < game.CHASMS[index].y+40)
	var x = game.glider.x
	for i in 45:
		game.advance_room(1.0/60,1,false)
	assert(game.glider.x == x and game.flight == index)
	var tap = InputEventKey.new()
	tap.keycode = KEY_E
	tap.pressed = true
	game._unhandled_key_input(tap)
	tap.pressed = false
	game._unhandled_key_input(tap)
	game.advance_room(1.0/60,0,false)
	assert(game.flight == -1 and not game.docked)

func steer_to(game,number):
	var origin = game.sheet_position(game.page)
	var end = game.sheet_position(number)
	var locked = not game.open_route(number)
	for target in [game.route_curve(origin,end,.5),end]:
		for i in 150:
			if game.flight < 0 or game.docked:
				return
			if game.return_time > 0:
				assert(locked)
				for j in 30:
					game.advance_room(1.0/60,0,false)
				return
			var delta = target-game.glider
			if delta.length() < 15:
				break
			var direction = Vector2(signf(delta.x) if absf(delta.x)>10 else 0,signf(delta.y) if absf(delta.y)>10 else 0)
			game.clock += 1.0/60
			game.advance_room(1.0/60,direction.x,false,direction.y)

func jump(game):
	var input = InputEventKey.new()
	input.pressed = true
	input.keycode = KEY_SPACE
	game._unhandled_key_input(input)

func run_to(game,x):
	for i in 240:
		if game.hero >= x or game.dropping > 0:
			return
		walk(game,1,false)
	assert(false,"Blocked before "+str(x)+" at "+str(game.hero))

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



func run_city(game):
	var dt = 1.0/60
	for i in 400:
		game.advance_room(dt,1,true)
	assert(game.pressure == 0 and not game.toppled[0] and game.hero == game.DESKS[0]-76)
	game.advance_room(dt,1,false)
	game.advance_room(dt,1,true)
	var tapped = game.pressure
	game.advance_room(dt,1,true)
	assert(tapped > game.pressure and game.pressure > 0)
	for tick in 60:
		game.advance_room(dt,1,true)
	assert(game.pressure == 0 and not game.toppled[0])
	for tick in 120:
		game.advance_room(dt,1,tick%20 == 0)
	assert(game.pressure < .13 and not game.toppled[0])
	game.toppled = [true,true,false]
	var first_tab = game.FILE_TABS[0]
	game.hero = (first_tab.x+first_tab.y)*.5
	game.altitude = (first_tab.z+1)/game.ACTOR_SCALE
	game.lift = -300
	game.advance_room(dt,0,false)
	assert(game.upper_step == 0 and game.paper_landings.size() == 1)
	for tick in 14:
		game.advance_room(dt,0,false)
	game.queue_redraw()
	await process_frame
	await process_frame
	snapshot("landing-papers")
	game.reset_city(true)
	for index in [0,1,2]:
		await check_loose_tab(game,index,game.START_HERO)
	for shutter in game.LOW_SHUTTERS:
		game.hero = shutter-110
		for tick in 45:
			game.advance_room(dt,1,false)
		assert(game.hero == shutter-game.SHUTTER_HALF and game.speed == 0)
		game.begin_city_slide()
		for tick in 48:
			game.advance_room(dt,1,false)
		assert(game.hero > shutter+game.SHUTTER_HALF)
	game.hero = game.FILE_PITS[0].x+8
	for i in 26:
		game.advance_room(dt,0,false)
	assert(game.hero == game.START_HERO and game.dropping == 0)
	# A running jump cannot pass either closed shutter.
	for i in 2:
		game.clearance[0] = i == 1
		game.admitted = i == 1
		game.hero = game.TURN_GATES[i]-30
		game.speed = 230
		game.altitude = 560/game.ACTOR_SCALE
		game.lift = 200
		for tick in 12:
			game.advance_room(dt,1,false)
		assert(game.hero == game.TURN_GATES[i]-18 and not game.clearance[i])
	game.admitted = false
	game.lift = 0
	game.city_saved = true
	game.reader_on = true
	game.file_bridge = 1
	game.friend_x = game.READERS[0]
	game.hero = game.SCANNERS[2]
	game.city_time = 2.18-2*.63
	game.altitude = 210/game.ACTOR_SCALE
	game.advance_room(dt,0,false)
	assert(game.hero == game.CITY_SAVE and not game.reader_on and game.file_bridge == 0)
	assert(game.friend_x == game.hero-game.FOLLOW_GAP and game.toppled[1])
	game.admitted = true
	game.reader_on = true
	game.file_bridge = 1
	# Only the last step before each tie wears down.
	assert(game.LOOSE_TABS == [0,1,2,11,14])
	game.hero = 6520
	game.upper_step = 10
	game.altitude = game.FILE_TABS[10].z/game.ACTOR_SCALE
	for tick in 150:
		game.advance_room(dt,0,false)
	assert(game.upper_step == 10 and game.layers_left(10) == 5)
	for index in [11,14]:
		game.clearance[1] = index == 14
		await check_loose_tab(game,index,game.CITY_SAVE)
	game.hero = 6900
	game.altitude = 0
	for tick in 26:
		game.advance_room(dt,0,false)
	assert(game.hero == game.CITY_SAVE and game.admitted and game.city_rope < 0)
	# A late release still carries the player across without holding right.
	for i in game.SKY_ROPES.size():
		var r = game.SKY_ROPES[i]
		game.clearance[1] = i == 1
		var launch = [11,14][i]
		game.hero = r.x
		game.upper_step = launch
		game.altitude = r.y/game.ACTOR_SCALE
		game.lift = 0
		game.speed = 0
		for tick in 30:
			game.advance_room(dt,0,false)
		assert(game.layers_left(launch) == 3)
		game.advance_room(dt,0,true)
		for tick in 90:
			game.advance_room(dt,0,false)
		assert(game.city_rope == i and game.layers_left(launch) == 3)
		game.rope_clock = PI+.65
		game.advance_room(dt,0,false)
		jump(game)
		for tick in 60:
			game.advance_room(dt,0,false)
		assert(game.city_rope < 0 and game.upper_step >= 0 and game.hero > r.x+2*r.z)
	# The descent and the countdown both reset after missing the deadline.
	game.reset_city(true)
	for index in [18,19,20]:
		assert(not game.tab_available(index))
	game.hero = game.OFFER.x
	game.altitude = game.OFFER.y/game.ACTOR_SCALE
	game.advance_room(dt,0,false)
	assert(game.offer_taken and game.memory_age == 0 and game.memory_source == game.offer_center())
	for index in [18,19,20]:
		assert(game.tab_available(index))
	game.upper_step = -1
	game.altitude = 0
	game.toppled[2] = true
	game.hero = game.CLOCK_APPROACH
	game.advance_room(dt,0,false)
	assert(game.rush_seconds_left() == 10)
	for tick in 599:
		game.advance_room(dt,0,false)
	assert(game.rush_seconds_left() == 1 and game.timeout_left == 0)
	game.advance_room(dt,0,false)
	assert(game.rush_seconds_left() == 0 and game.timeout_left > 0)
	for tick in 45:
		game.advance_room(dt,1,false)
	assert(game.hero < game.CITY_SAVE+30 and game.rush_start < 0 and not game.offer_taken and game.memory_age < 0)
	assert(not game.tab_available(18) and game.door_time < 0)
	game.reset_city(false)
	game.reset_city(true)
	for i in 400:
		game.advance_room(dt,1,true)
	var route_step = 0
	var turns = game.OFFICE_STAIRS + game.ROOF_STAIRS
	var shots = [1400,2370,2650,4200,4760,6890,7320,8160,9080,9330,10540,10950,11800]
	var charge_shot = false
	var pile_shot = false
	var walked_on_paper = false
	var jumped_from_paper = false
	for frame in 4800:
		var x = game.hero
		var axis = 1
		var edge = INF
		if game.upper_step >= 0:
			edge = game.FILE_TABS[game.upper_step].y
			if edge == game.ROOF_STAIRS[0].y and game.clearance[1]:
				edge = 7840
		elif game.altitude == 0:
			for pit in game.FILE_PITS:
				if pit.x >= x:
					edge = pit.x
					break
		var grip = false
		for r in game.SKY_ROPES:
			if absf(x-r.x) < 40:
				grip = true
		if game.city_rope >= 0:
			assert(game.friend_x <= game.SKY_ROPES[game.city_rope].x)
			if game.rope_clock >= .95 and not game.release_pending:
				jump(game)
		elif not grip and edge-x < (80 if 7150 < x and x < 7460 and game.clearance[1] else 45) and game.windup == 0:
			for i in game.SCANNERS.size():
				var distance = game.SCANNERS[i]-x
				if distance > 120 and distance < 260:
					var period = 2.6-i*.21
					var arrival = fposmod(game.scan_phase(i)+distance/230.0,period)
					if arrival < .9 or arrival > period-.25:
						axis = 0
			if axis == 1:
				jump(game)
		for i in game.SCANNERS.size():
			var dx = game.SCANNERS[i]-x
			var period = 2.6-i*.21
			if dx > 45 and dx < 64 and game.altitude == 0:
				var t = game.scan_phase(i)
				if t < .72 or t > period-.6:
					axis = 0
		var returning = false
		var roof = route_step >= game.OFFICE_STAIRS.size()
		if route_step < turns.size() and ((not roof and x >= 3760 and game.toppled[1]) or (roof and x >= 7510) or (route_step != 0 and route_step != 7)):
			returning = true
			var target = turns[route_step]
			var dx = (target.x+target.y)*.5-x
			axis = signf(dx) if absf(dx) > 15 else 0
			if game.upper_step == game.BASE_TABS.size()+route_step:
				if absf(dx) < 20:
					route_step += 1
					if route_step in [4,10]:
						game.queue_redraw()
						await process_frame
						await process_frame
						snapshot("turn-"+str(route_step))
			elif absf(dx) < 164 and game.windup == 0 and game.lift == 0:
				jump(game)
		for shutter in game.LOW_SHUTTERS:
			if shutter-x > 70 and shutter-x < 85 and game.slide_left == 0:
				game.begin_city_slide()
		var tap = frame%8 == 0 and (x < 800 or (x > 3600 and x < 3810) or x > 10400)
		var old_friend_x = game.friend_x
		var old_stride = game.friend_rig.phase
		game.advance_room(dt,axis,grip or tap)
		# The long landing after the second swing is followed by a running jump.
		if game.friend_x > 8460 and game.friend_x < 8840:
			if is_equal_approx(game.friend_height,435.0) and game.friend_x > old_friend_x:
				assert(game.friend_on_platform and game.friend_rig.jump_time == 0)
				assert(game.friend_rig.phase != old_stride)
				if not walked_on_paper and game.friend_landing == 0:
					walked_on_paper = true
					game.queue_redraw()
					await process_frame
					await process_frame
					snapshot("city-friend-stride")
			elif game.friend_height > 440:
				assert(not game.friend_on_platform and game.friend_rig.jump_time > 0)
				jumped_from_paper = true
		if game.pressure > .6 and not charge_shot:
			charge_shot = true
			game.queue_redraw()
			await process_frame
			await process_frame
			snapshot("pile-charge")
		if game.fall_time > .35 and not pile_shot:
			assert(game.hero == game.DESKS[0]-76 and not game.toppled[0])
			pile_shot = true
			game.queue_redraw()
			await process_frame
			await process_frame
			snapshot("pile-fall")
		if x > game.DESKS[2]:
			assert(game.altitude == 0 and game.hero > x)
			if game.hero < game.CLOCK_APPROACH:
				assert(game.rush_start < 0 and game.speed == game.ROOM_SPEED[game.phase])
				assert(game.rush_strength() == 0)
			else:
				assert(game.rush_start >= 0)
				if game.hero > game.CLOCK_X and game.door_time < 0:
					assert(game.speed == game.RUSH_SPEED and game.rush_strength() == 1)
		if game.hero > 4400 and not game.admitted:
			assert(game.friend_x == game.READERS[0] and game.file_bridge == 1)
		if not shots.is_empty() and game.hero > shots[0]:
			game.queue_redraw()
			await process_frame
			await process_frame
			snapshot("city-"+str(shots.pop_front()))
		assert((returning or game.hero >= x-4) and game.dropping == 0,"city obstacle "+str(x)+" at "+str(frame))
		if game.door_time >= 0:
			break
	assert(walked_on_paper and jumped_from_paper)
	assert(route_step == 10 and game.clearance == [true,true], str([route_step,game.hero,game.upper_step]))
	assert(game.offer_taken and game.admitted and game.shared_push and game.city_saved and not game.toppled.has(false), str([game.friend_x,game.toppled,game.admitted,game.shared_push]))


func check_loose_tab(game,index,spawn_x):
	var dt = 1.0/60
	var tab = game.FILE_TABS[index]
	game.upper_step = -1
	game.hero = (tab.x+tab.y)*.5
	game.altitude = (tab.z+1)/game.ACTOR_SCALE
	game.lift = -300
	game.advance_room(dt,0,false)
	assert(game.upper_step == index and game.layers_left(index) == 5)
	for tick in 36:
		game.advance_room(dt,0,false)
	assert(game.layers_left(index) == 3 and game.upper_step == index)
	game.queue_redraw()
	await process_frame
	await process_frame
	snapshot("loose-tab-"+str(index))
	for tick in 35:
		game.advance_room(dt,0,false)
	assert(game.layers_left(index) == 1 and game.upper_step == index)
	for tick in 3:
		game.advance_room(dt,0,false)
	assert(not game.tab_available(index) and game.upper_step == -1 and game.lift < 0)
	for tick in 75:
		game.advance_room(dt,0,false)
	assert(game.hero == spawn_x and game.tab_available(index) and game.layers_left(index) == 5)

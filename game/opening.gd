extends "res://game/city.gd"

enum Phase { EXIT, ROAD, LIGHT, SPRING, LIBRARY, LAB, CITY }
const POST = 2680.0
const FLOOR = 844
const ROAD_GAPS = [
	Vector2(740,830), Vector2(1030,1130), Vector2(1320,1420),
	Vector2(1610,1720), Vector2(1900,2010), Vector2(2190,2310)
]
const ROAD_HEIGHTS = [0, 58, 122, 186, 130, 65, 0]
var gap_level := 0.0
const NIGHT = Color("101010")
const SCREEN = Rect2(0,0,1920,1080)
const TRANSITION_TIME = 3.6
const SPRING_REVEAL_TIME = 4.2
const ROOM_LENGTH = 13100.0
const ROOM_SPEED = {Phase.LIBRARY: 300, Phase.LAB: 260, Phase.CITY: 230}
const ROOM_EXIT = ROOM_LENGTH - 335.0
const FRIEND_WAIT_X = ROOM_EXIT+46.0
const DOOR_STOP = ROOM_EXIT - 165.0
const HOME_EXIT = 272.0
const LEAF_WIDTH = 64.0
const DOOR_CONTACT = ROOM_EXIT - 36.0
const FINAL_LAMP = DOOR_STOP - 155.0
const KNOCKS = [2.13,2.39,2.62,3.06,3.28,3.48,3.67]
const GASP_AT = 1.03
const STEP_BACK = 34.
const LAMP_ON = 5.10
const TURN_START = LAMP_ON + .40
const TURN_END = TURN_START + 1.10
const BLOOM_START = TURN_END + .62
const BLOOM_END = BLOOM_START+6.5
const SKETCH_START = BLOOM_END + .25
const SKETCH_DURATION = 1.0
const SKETCH_CENTERS = [Vector2(480,270),Vector2(1440,810),Vector2(480,810),Vector2(1440,270)]
const SKETCH_FADE = .38
const ENDING_CUT = SKETCH_START + SKETCH_DURATION*4 + SKETCH_FADE
var sketch_material := ShaderMaterial.new()
var ending_time := -1.0
var door_time := -1.0
var door_friend_start := 0.0
var door_depth := 0.0
var passage_time := 0.0
var fade_from_cookie := false
var phase := Phase.EXIT
var elapsed := 0.0
var fade := 0.0
var departure_camera := 0.0
var departure_hero := 0.0
var departure_friend := 0.0
var show_controls := true
var lantern_ground_x := 0.0
var lantern_placed := false
var road_retry_x := 436.0
var overlay := ColorRect.new()
var shade := ShaderMaterial.new()

func room_width() -> float:
	if phase == Phase.LAB:
		return LAB_WIDTH
	return LIBRARY_WIDTH if phase == Phase.LIBRARY else ROOM_LENGTH

func room_lamp() -> float:
	return room_width()-335

func city_handhold(companion:bool) -> bool:
	return phase == Phase.CITY and super(companion)

func surface_y(wx:float) -> float:
	if phase == Phase.LIBRARY:
		return library_floor(wx)
	if phase == Phase.LAB:
		return lab_floor(wx)
	if phase == Phase.CITY:
		return GROUND
	if phase != Phase.SPRING:
		for i in ROAD_GAPS.size():
			if wx <= ROAD_GAPS[i].x:
				return FLOOR-ROAD_HEIGHTS[i]
			if wx < ROAD_GAPS[i].y:
				return gap_level
		return FLOOR
	return super(wx)

func _ready():
	super()
	setup_opening()

func setup_opening():
	chime_worker.start(prepare_chimes,Thread.PRIORITY_LOW)
	audio.cue("theme",0.,1.2)
	audio.cue("wind",0.,1.5)
	hero = 240
	carrying_lantern = true
	friend_x = POST-22
	overlay.size = SCREEN.size
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.z_index = 5
	sketch_material.shader = preload("res://game/memory_sketch.gdshader")
	shade.shader = Shader.new()
	shade.shader.code = """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec2 center;
uniform vec2 bulb;
uniform float whiteout = -1.0;
uniform float reveal = -1.0;
uniform float dim;
uniform float lamp_power;
uniform sampler2D previous_scene : filter_linear;
uniform float dissolve = 1.0;
void fragment(){
	vec3 c = texture(screen,SCREEN_UV).rgb;
	float r = length((UV-center)*vec2(1920.,1080.));
	float illumination = 1.-smoothstep(55.,365.,r);
	float grey = dot(c,vec3(.299,.587,.114));
	float lamp_distance = length((UV-bulb)*vec2(1920.,1080.));
	float lamp_light = exp(-lamp_distance*lamp_distance/135000.)*lamp_power;
	COLOR = vec4(vec3(clamp(grey*max(illumination,lamp_light)+lamp_light*.12,0.,1.)*(1.-dim)),1.);
	if(whiteout >= 0.){
		float radius = mix(-530.,2360.,whiteout);
		float light = 1.-smoothstep(radius-530.,radius+530.,lamp_distance);
		COLOR = vec4(mix(c,vec3(1.),light),1.);
	}else if(reveal >= 0.){
		float d = length((UV-bulb)*vec2(1920.,1080.));
		float front = mix(-100.,2350.,reveal);
		float visible = 1.-smoothstep(front-470.,front+370.,d);
		float glow = exp(-d/175.)*(1.-reveal);
		vec3 monochrome = vec3(dot(c,vec3(.299,.587,.114)))*.43;
		vec3 next_scene = mix(monochrome,c,visible)+vec3(1.,.88,.59)*glow*.32;
		COLOR = vec4(mix(texture(previous_scene,UV).rgb,next_scene,dissolve),1.);
	}
}
"""
	overlay.material = shade
	add_child(overlay)

func _unhandled_key_input(event):
	if phase == Phase.LIBRARY and flight >= 0 and event.keycode == KEY_E and event.pressed and not event.echo:
		# Preserve taps that begin and end between two physics ticks.
		dismount_buffer = DISMOUNT_WINDOW
		return
	if event.keycode == KEY_P and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		skip_stage()
		return
	if (phase == Phase.SPRING and fade == 0 and not done) or (event is InputEventKey and event.keycode == KEY_F11):
		super(event)
	elif flight < 0 and dropping == 0 and ending_time < 0 and (door_time < 0 or door_depth == 1) and phase in [Phase.ROAD, Phase.LIBRARY, Phase.LAB, Phase.CITY] and not done and fade == 0 and event is InputEventKey and event.pressed and not event.echo:
		if phase == Phase.LAB and grab_time >= 0:
			return
		if phase == Phase.LAB and event.keycode == KEY_R:
			reset_lab(true)
		elif event.keycode == KEY_DOWN:
			if phase == Phase.LAB:
				begin_lab_slide()
			elif phase == Phase.CITY:
				begin_city_slide()
			else:
				begin_slide()
		elif event.keycode in [KEY_UP,KEY_SPACE]:
			jump_buffer = .13

func start_road():
	phase = Phase.ROAD
	hero = 436
	elapsed = 0
	queue_redraw()

func next_stage():
	match phase:
		Phase.SPRING:
			return Phase.LIBRARY
		Phase.LIBRARY:
			return Phase.LAB
		Phase.LAB:
			return Phase.CITY
		_:
			return Phase.SPRING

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

var glass_stage := -1
var glass_time := -1.0
var second_bottle := false
const THROW_DURATION = 1.15

func advance_glass(dt:float):
	if glass_stage != phase:
		glass_stage = phase
		second_bottle = false
		glass_time = -1.
	if fade > 0 or preview >= 0 or phase not in [Phase.SPRING,Phase.LAB]:
		return
	if phase == Phase.SPRING and not second_bottle and hero >= 1220 and glass_time > THROW_DURATION+.9:
		second_bottle = true
		glass_time = 0.
	if glass_time < 0:
		if hero < 470:
			return
		glass_time = 0.
	var previous = glass_time
	glass_time += dt
	if previous < THROW_DURATION and glass_time >= THROW_DURATION:
		audio.cue("glass")

func draw_glass_throw():
	if glass_stage != phase or glass_time < 0 or glass_time > THROW_DURATION+.64:
		return
	var flask = phase == Phase.LAB
	var target = 1010. if flask else (1860. if second_bottle else 1090.)
	var floor_y = surface_y(target)
	var t = glass_time/THROW_DURATION
	if t < 1.:
		var arc = 495. if second_bottle else 860.
		var center = Vector2(target+955*(1.-t),floor_y-28-195*(1.-t)-arc*t*(1.-t))
		var angle = -t*TAU*1.36
		if flask:
			var base = center+Vector2(0,30).rotated(angle)
			lab_flask(base.x,base.y,.84,angle)
		else:
			draw_set_transform(center-Vector2(camera,0),angle)
			draw_rect(Rect2(-6,-41,12,32),Color("18332d"))
			draw_rect(Rect2(-8,-42,16,5),Color("b99c69"))
			draw_circle(Vector2(0,-10),13,Color("18332d"))
			draw_rect(Rect2(-13,-10,26,48),Color("18332d"))
			draw_rect(Rect2(-12,0,24,21),Color("ccc4a2"))
			draw_line(Vector2(-8,-16),Vector2(-8,31),Color(1,1,1,.4),2,true)
			draw_set_transform(Vector2.ZERO)
		return
	var age = (glass_time-THROW_DURATION)/.64
	for i in 16:
		var u = minf(1.,age*(1.+.12*(i%5)))
		var offset = Vector2((i-8)*15*u,-(96+42*(i%6))*u*(1.-u))
		draw_set_transform(Vector2(target-camera,floor_y-3)+offset,i+u*9)
		draw_colored_polygon(PackedVector2Array([Vector2(-5,-3),Vector2(6,0),Vector2(-2,4)]),Color(.72,.94,.85,1.-age))
	draw_set_transform(Vector2.ZERO)

func _physics_process(dt):
	advance_glass(dt)
	if done:
		advance_passage(dt)
		return
	if phase in [Phase.LIBRARY, Phase.LAB, Phase.CITY]:
		clock += dt
		if fade > 0:
			advance_reveal(dt)
		else:
			advance_room(dt,Input.get_axis("ui_left","ui_right"),Input.is_key_pressed(KEY_E),Input.get_axis("ui_up","ui_down"))
		queue_redraw()
		return
	if phase == Phase.SPRING:
		if fade>0:
			advance_reveal(dt)
			var before = hero
			hero = START_HERO
			var old_friend = friend_x
			friend_x = move_toward(friend_x,hero-FOLLOW_GAP,dt*220)
			advance_friend_pose(dt,absf(friend_x-old_friend))
			motion.advance(dt,absf(hero-before),absf(hero-before)/dt,false,false)
			clock += dt
			queue_redraw()
			return
		super(dt)
		return
	advance_intro(dt,Input.get_axis("ui_left","ui_right"),Input.is_key_pressed(KEY_E))

func friend_opacity() -> float:
	if phase <= Phase.SPRING:
		return 1.
	var transitions = phase - Phase.SPRING
	return 1. - .2 * (transitions - smoothstep(0.,1.,fade))

func advance_reveal(dt):
	fade = maxf(0,fade-dt/SPRING_REVEAL_TIME)
	overlay.visible = fade>0
	shade.set_shader_parameter("reveal",smoothstep(0,1,1-fade))
	shade.set_shader_parameter("dissolve",smoothstep(0,.32,1-fade))

func advance_passage(dt):
	if passage_time == 0:
		departure_camera = camera
		departure_hero = hero
		departure_friend = friend_x
		slide_left = 0
		speed = 0
		face = 1
	if passage_time >= TRANSITION_TIME:
		if DisplayServer.get_name() != "headless":
			shade.set_shader_parameter("previous_scene",ImageTexture.create_from_image(get_viewport().get_texture().get_image()))
		phase = next_stage()
		memory_age = -1
		if phase == Phase.CITY:
			reset_city(false)
		passage_time = 0
		hero -= camera
		friend_x -= camera
		camera = 0
		done = false
		resting_at = START_LAMP
		fade = 1
		overlay.visible = true
		shade.set_shader_parameter("reveal",0.0)
		shade.set_shader_parameter("dissolve",0.0)
		shade.set_shader_parameter("bulb",Vector2(START_LAMP,MIRROR_Y)/SCREEN.size)
	else:
		passage_time += dt
		clock += dt
		warmth = minf(1,warmth+dt*.85)
		landing = maxf(0,landing-dt)
		motion.advance(dt,0,0,false,false)
		advance_friend_pose(dt,0)
		var slide = smoothstep(.75,TRANSITION_TIME,passage_time)
		var exit_lamp = END+75 if phase == Phase.SPRING else room_lamp()
		camera = lerpf(departure_camera,exit_lamp-START_LAMP,slide)
		hero = lerpf(departure_hero,exit_lamp-START_OFFSET,slide)
		friend_x = lerpf(departure_friend,exit_lamp-START_OFFSET-FOLLOW_GAP,slide)
	queue_redraw()

func advance_door(dt):
	door_time += dt
	if door_time-dt < 1.74 and door_time >= 1.74:
		audio.cue("door")
	jump_buffer = 0
	windup = 0
	advance_jump(dt)
	motion.advance(dt,0,0,false,altitude>0)
	var old = friend_x
	var approach = smoothstep(.15,1.68,door_time)
	friend_x = lerpf(door_friend_start,ROOM_EXIT-32,approach)
	friend_x += LEAF_WIDTH*smoothstep(1.74,2.52,door_time)
	friend_x += (FRIEND_WAIT_X-ROOM_EXIT-32)*smoothstep(2.38,2.95,door_time)
	friend_face = -1 if door_time >= 3.43 else 1
	door_depth = smoothstep(2.38,4.15,door_time)
	var distance = absf(friend_x-old)
	advance_friend_pose(dt,distance)

func advance_room(dt,axis,action,vertical:=0.0):
	advance_memory(dt)
	if phase == Phase.CITY and timeout_left > 0:
		timeout_left = maxf(0,timeout_left-dt)
		if timeout_left == 0:
			reset_city(true)
		return
	if phase == Phase.CITY and dropping > 0:
		dropping += dt
		if dropping > .35:
			reset_city(true)
		return
	if phase == Phase.LAB and grab_time >= 0:
		advance_robot_throw(dt)
		return
	if phase == Phase.LAB and dropping > 0:
		advance_gear_fall(dt)
		return
	if ending_time >= 0:
		advance_ending(dt)
		return
	if door_time >= 0 and door_depth < 1:
		advance_door(dt)
		return
	var pressed = action and not held
	held = action
	if phase == Phase.LIBRARY and library_step(dt,Vector2(axis,vertical),pressed):
		if flight >= 0:
			var center = (CHASMS[flight].x+CHASMS[flight].y)*.5
			camera = lerpf(camera,center-995,1-exp(-dt*4))
		return
	var before = hero
	var previous_height = altitude*ACTOR_SCALE
	if phase != Phase.CITY or not ride_cable(dt,axis):
		var sliding_under = phase == Phase.CITY and under_shutter(hero)
		if sliding_under:
			jump_buffer = 0
			slide_left = maxf(slide_left,.36)
		advance_jump(dt)
		var target_speed:float = ROOM_SPEED[phase]
		if phase == Phase.CITY and rush_start >= 0 and door_time < 0 and hero >= CLOCK_APPROACH:
			target_speed = lerpf(target_speed,RUSH_SPEED,smoothstep(0,.42,city_time-rush_start))
		if phase == Phase.CITY and cable_landing > 0:
			if hero >= cable_landing or altitude == 0:
				cable_landing = 0
			else:
				axis = 1
				target_speed = 300
		move_runner(dt,axis,target_speed,2200,action and not sliding_under)
	var limit = room_lamp()-75
	if phase == Phase.CITY:
		limit = DOOR_CONTACT if door_depth == 1 else DOOR_STOP
	hero = clampf(hero+speed*dt,90,limit)
	if phase == Phase.CITY:
		if city_step(dt,previous_height,pressed):
			return
		if door_time < 0 and hero < DOOR_STOP and rush_seconds_left() == 0:
			speed = 0
			timeout_left = TIMEOUT_FADE
			return
	if phase == Phase.LAB and lab_step(dt,before,action,previous_height,axis):
		return
	if phase == Phase.LIBRARY:
		check_library_floor()
	if phase != Phase.CITY and pressed and hero >= room_lamp()-120 and altitude == 0 and windup == 0:
		done = true
		arrive(room_lamp())
	motion.advance(dt,absf(hero-before),speed,push,altitude>0 and upper_step < 0 and not standing_on_box)
	if door_depth == 1:
		camera = lerpf(camera,clampf(hero-740,0,room_width()-1920),1-exp(-dt*5))
		if hero >= DOOR_CONTACT:
			ending_time = 0
			audio.fade("theme",1.8)
			audio.cue("suspense")
			speed = 0
			slide_left = 0
			jump_buffer = 0
			windup = 0
			face = 1
		return
	var old = friend_x
	var gap = hero-friend_x
	if phase == Phase.CITY:
		follow_city(dt)
	elif absf(gap)>FOLLOW_GAP and gap*(hero-before)>0:
		friend_x = move_toward(friend_x,hero-signf(gap)*FOLLOW_GAP,dt*380)
	if phase == Phase.LAB:
		follow_lab_route()
	if absf(gap)>12:
		friend_face = signf(gap)
	var height = advance_lab_hop(dt,old) if phase == Phase.LAB else friend_air
	if hop_duration > 0:
		friend_face = signf(hop_end.x-hop_start.x)
	if phase != Phase.CITY:
		advance_friend_pose(dt,absf(friend_x-old),height)
	camera = lerpf(camera,clampf(hero-740,0,room_width()-1920),1-exp(-dt*5))
	if phase == Phase.CITY and hero >= DOOR_STOP:
		door_time = 0
		door_friend_start = friend_x
		speed = 0
		face = 1
		friend_face = 1
		slide_left = 0
		jump_buffer = 0
		windup = 0

func advance_intro(dt,axis,action):
	var pressed = action and not held
	held = action
	clock += dt
	elapsed += dt
	var before = hero
	match phase:
		Phase.EXIT:
			if elapsed-dt < .42 and elapsed >= .42:
				audio.cue("door")
			hero = 240+LEAF_WIDTH*smoothstep(.42,1.12,elapsed)+132*smoothstep(.98,2.1,elapsed)
			if elapsed>=2.65:
				start_road()
		Phase.ROAD:
			blink = maxf(0,blink-dt)
			if dropping > 0:
				dropping += dt
				if dropping >= .55:
					hero = road_retry_x
					blink = .65
					camera = clampf(hero-830,0,POST-1570)
					dropping = 0
					altitude = 0
					lift = 0
					windup = 0
					jump_buffer = 0
					landing = 0
				queue_redraw()
				return
			gap_level = surface_y(hero)
			advance_jump(dt)
			move_runner(dt,axis,305,1900,action)
			hero = clampf(hero+speed*dt,355,POST-START_OFFSET if met else POST-110)
			if surface_y(hero) < gap_level-altitude*ACTOR_SCALE:
				hero = before
				speed = 0
			follow_slope(before)
			for gap in ROAD_GAPS:
				if hero > gap.x and hero < gap.y and altitude == 0:
					slide_left = 0
					dropping = .001
					speed = 0
					windup = 0
					jump_buffer = 0
					chime(130)
					break
				if gap == ROAD_GAPS[2] and hero >= gap.y+35 and altitude == 0:
					road_retry_x = maxf(road_retry_x,gap.y+35)
			if hero>565 or elapsed>4:
				show_controls = false
			if pressed and altitude==0 and windup==0 and dropping==0:
				if not met and hero>=POST-165:
					met = true
					chime(523)
				elif met and hero>=POST-120:
					phase = Phase.LIGHT
					audio.fade("wind",2.4)
					elapsed = 0
					departure_camera = camera
					departure_hero = hero
					departure_friend = friend_x
					chime(784)
			if phase == Phase.ROAD:
				camera = lerpf(camera,clampf(hero-830,0,POST-1570),1-exp(-5*dt))
		Phase.LIGHT:
			lantern_lower = smoothstep(.15,1.05,elapsed)*(1.-smoothstep(1.25,1.9,elapsed))
			if elapsed>=1.05 and not lantern_placed:
				lantern_placed = true
				lantern_ground_x = lantern_hand.x+camera
			if elapsed>=1.25:
				lantern_released = true
			var slide = smoothstep(.65,TRANSITION_TIME-.45,elapsed)
			camera = lerpf(departure_camera,POST-START_LAMP,slide)
			hero = lerpf(departure_hero,POST-START_OFFSET,slide)
			friend_x = lerpf(departure_friend,POST-START_OFFSET-FOLLOW_GAP,slide)
			if elapsed>=TRANSITION_TIME:
				if DisplayServer.get_name() != "headless":
					shade.set_shader_parameter("previous_scene",ImageTexture.create_from_image(get_viewport().get_texture().get_image()))
				phase = Phase.SPRING
				carrying_lantern = false
				lantern_lower = 0
				reset_checkpoint()
				hero = START_HERO
				camera = 0
				friend_x = hero-FOLLOW_GAP
				blink = 0
				fade = 1
				shade.set_shader_parameter("reveal",0.0)
				shade.set_shader_parameter("dissolve",0.0)
				shade.set_shader_parameter("bulb",Vector2(START_LAMP,MIRROR_Y)/SCREEN.size)
				queue_redraw()
				return
	if met and phase != Phase.LIGHT:
		var old = friend_x
		if friend_x > hero or phase == Phase.LIGHT:
			friend_x = move_toward(friend_x,hero-FOLLOW_GAP,dt*260)
		elif hero-friend_x > FOLLOW_GAP:
			friend_x = hero-FOLLOW_GAP
		friend_face = 1 if friend_x<=hero else -1
		advance_friend_pose(dt,absf(old-friend_x))
	motion.advance(dt,absf(hero-before),absf(hero-before)/dt,false,altitude>0)
	queue_redraw()

func sketch_index() -> int:
	return mini(SKETCH_CENTERS.size()-1,floori((ending_time-SKETCH_START)/SKETCH_DURATION))

func draw_ending_sketch():
	actor.visible = false
	draw_rect(SCREEN,Color.WHITE)
	for index in range(sketch_index()+1):
		var center = SKETCH_CENTERS[index]
		match index:
			0:
				draw_push_bottle(center+Vector2(0,BOTTLE_HEIGHT*1.1),2.2)
			1:
				draw_sheet(center,-.13,false,3.2,.65)
			2:
				draw_wrench_tool(center-Vector2.from_angle(-.65)*110,-.65,3.9)
			3:
				draw_offer(center,5.8)

func advance_ending(dt):
	var previous = ending_time
	if altitude <= 0:
		ending_time += dt
	for i in KNOCKS.size():
		if previous < KNOCKS[i] and ending_time >= KNOCKS[i]:
			audio.knock(i)
	if previous < GASP_AT-.02 and ending_time >= GASP_AT-.02:
		audio.cue("male_gasp")
	if previous < ENDING_CUT-3. and ending_time >= ENDING_CUT-3.:
		audio.cue("alarm",-10.,.65,2.78)
	if previous < ENDING_CUT and ending_time >= ENDING_CUT:
		get_tree().change_scene_to_file("res://epilouge/ending.tscn")
		return
	if ending_time >= SKETCH_START:
		overlay.material = sketch_material
		var strength = 1.-smoothstep(ENDING_CUT-SKETCH_FADE,ENDING_CUT,ending_time)
		sketch_material.set_shader_parameter("progress",(ending_time-SKETCH_START)/SKETCH_DURATION)
		sketch_material.set_shader_parameter("ink_strength",strength)
		return
	advance_jump(dt)
	var old = hero
	hero = DOOR_CONTACT-15.*door_recoil()-STEP_BACK*smoothstep(4.06,4.74,ending_time)
	motion.advance(dt,hero-old,(hero-old)/dt,false,altitude>0)
	if ending_time >= (TURN_START+TURN_END)*.5:
		face = -1
	if previous < LAMP_ON and ending_time >= LAMP_ON:
		arrive(FINAL_LAMP)
	if ending_time >= LAMP_ON:
		warmth = minf(1,warmth+dt)
		overlay.visible = true
		shade.set_shader_parameter("bulb",Vector2(FINAL_LAMP-camera,MIRROR_Y)/SCREEN.size)
		shade.set_shader_parameter("whiteout",smoothstep(BLOOM_START,BLOOM_END,ending_time))

func door_opening(home:bool) -> float:
	if home:
		return smoothstep(.42,1.12,elapsed)*(1.-smoothstep(1.75,2.5,elapsed)) if phase == Phase.EXIT else 0.
	return smoothstep(1.74,2.52,door_time)*(1.-smoothstep(2.97,4.04,door_time))

# The free edge travels right in profile. Both actors use that same point for the palm.
func door_hand(home:bool) -> Vector2:
	var weight = smoothstep(.03,.42,elapsed)*(1.-smoothstep(.91,1.26,elapsed)) if home else smoothstep(1.31,1.74,door_time)*(1.-smoothstep(2.31,2.64,door_time))
	return Vector2((HOME_EXIT if home else ROOM_EXIT)-camera+LEAF_WIDTH*door_opening(home),weight)

func knock_force() -> float:
	var strike = 0.
	for hit in KNOCKS:
		var t = ending_time-hit
		strike = maxf(strike,smoothstep(-.082,0.,t)*(1.-smoothstep(.025,.117,t)))
	return strike

func raised_fist() -> float:
	return smoothstep(1.65,2.,ending_time)*(1.-smoothstep(3.83,4.24,ending_time))

func blocked_hand() -> Vector2:
	var push = smoothstep(.05,.42,ending_time)*(1.-smoothstep(.93,1.13,ending_time))
	var raised = raised_fist()
	return Vector2(ROOM_EXIT-camera-5-22*raised*(1.-knock_force()),maxf(push,raised))

func door_recoil() -> float:
	var t = ending_time-GASP_AT
	return .28*smoothstep(0.,.22,t)*(1.-smoothstep(.31,.77,t))

func door_reaction() -> Vector3:
	var glance = smoothstep(4.26,4.72,ending_time)*(1.-smoothstep(5.,5.44,ending_time))
	return Vector3(raised_fist(),door_recoil(),glance+knock_force()*.65)

func draw_entry(home:bool):
	var x = (HOME_EXIT if home else ROOM_EXIT)-camera
	if x < -180 or x > 2160:
		return
	var side = -1. if home else 1.
	var opened = door_opening(home)
	var strength = 1. if home else 1.-smoothstep(.42,1.55,ending_time)
	var warm = Color("efefef") if home else Color("ffdb9c")
	var dark = Color("171717") if home else Color("201f32")
	var light = (.33+.67*opened)*strength
	# Recess behind the side wall, with light spilling along the ground.
	draw_rect(Rect2(x if not home else x-92,GROUND-155,92,155),dark)
	halo(x+side*45,GROUND-67,252,262,Color(warm,.63*light))
	halo(x-side*28,GROUND,355,55,Color(warm,.49*light))
	var spill = PackedVector2Array([Vector2(x+side*66,GROUND),Vector2(x-side*48,GROUND),
		Vector2(x-side*213,GROUND+70),Vector2(x-side*16,GROUND+70)])
	draw_polygon(spill,PackedColorArray([Color(warm,.30*light),Color(warm,.21*light),Color(warm,0),Color(warm,0)]))
	var edge = x+LEAF_WIDTH*opened
	var shade = dark.lerp(warm,.31*strength)
	# Closed, only the vertical edge is visible. The leaf swings away from the viewer.
	if opened > .001:
		var a = Vector2(x,GROUND-150)
		var b = Vector2(edge,GROUND-150+8*opened)
		var c = Vector2(edge,GROUND-8*opened)
		var d = Vector2(x,GROUND)
		draw_polygon(PackedVector2Array([a,b,c,d]),PackedColorArray([dark,shade,shade,dark]))
		draw_line(a,b,Color(warm,.36*strength),2,true)
	draw_line(Vector2(edge,GROUND-150+8*opened),Vector2(edge,GROUND-8*opened),dark,7)
	draw_line(Vector2(edge-3,GROUND-148+8*opened),Vector2(edge-3,GROUND-8*opened),Color(warm,strength),2)
	draw_line(Vector2(edge-6,GROUND-65),Vector2(edge-6,GROUND-55),warm.lerp(dark,1.-strength),3)

func draw_entry_shadow():
	var dim = smoothstep(.42,1.54,ending_time)
	if dim <= 0:
		return
	var x = ROOM_EXIT-camera
	var top = Color(.009,.008,.018,dim)
	var bottom = Color(.018,.014,.027,dim)
	draw_polygon(PackedVector2Array([Vector2(x-4,GROUND-150),Vector2(x+92,GROUND-150),
		Vector2(x+92,GROUND),Vector2(x-4,GROUND)]),PackedColorArray([top,top,bottom,bottom]))

func draw_facade(home:bool):
	var x = (HOME_EXIT if home else ROOM_EXIT)-camera
	if x < -180 or x > 2160:
		return
	# Mirror the architecture, keeping both walks left-to-right.
	draw_set_transform(Vector2(x,GROUND),0,Vector2(-1 if home else 1,1))
	var wall = Color("292929") if home else Color("302e44")
	var trim = Color("141414") if home else Color("1d1c31")
	var stone = Color("444444") if home else Color("514960")
	var glow_color = Color("bababa") if home else Color("e4bc89")
	var roof = -287 if home else -462
	draw_rect(Rect2(0,roof,440,-roof-150),wall)
	draw_rect(Rect2(90,-151,350,152),wall)
	for y in range(roof+12,0,18):
		var start = 93 if y > -150 else 3
		draw_line(Vector2(start,y),Vector2(440,y),Color(trim,.43),1)
		for col in 6:
			var bx = start+col*65+(int(y/18)&1)*32
			draw_line(Vector2(bx,y),Vector2(bx,y+17),Color(trim,.32),1)
	if home:
		draw_rect(Rect2(222,roof-108,37,89),wall)
		draw_rect(Rect2(217,roof-112,47,9),trim)
		draw_colored_polygon(PackedVector2Array([Vector2(-24,roof),Vector2(161,roof-104),Vector2(346,roof)]),trim)
		draw_line(Vector2(-24,roof),Vector2(161,roof-104),stone,6,true)
	else:
		draw_rect(Rect2(26,roof-34,409,34),wall)
		draw_rect(Rect2(-15,roof-11,450,12),Color("b6adbd"))
	for y in range(roof,-245,150):
		draw_rect(Rect2(-7,y,448,9),trim)
		draw_rect(Rect2(-8,y,448,2),stone)
		for col in 3:
			var wx = 34+col*103
			draw_rect(Rect2(wx-5,y+26,73,83),trim)
			for pane in 4:
				var lit = (col+int(y/150)+pane)%3 != 0
				var glass = glow_color if lit else stone
				draw_rect(Rect2(wx+(pane%2)*33,y+31+int(pane/2)*37,29,33),glass.darkened(.23 if pane>1 else .07))
			draw_rect(Rect2(wx-10,y+107,83,6),stone)
	draw_rect(Rect2(90,-153,12,153),trim)
	draw_rect(Rect2(106,-23,334,23),trim)
	draw_rect(Rect2(-33,-162,185,13),trim)
	draw_rect(Rect2(-35,-165,190,4),stone if home else Color("bdb4c6"))
	draw_rect(Rect2(-18,-150,64,3),glow_color)
	draw_rect(Rect2(143,-121,105,78),trim)
	for col in 3:
		draw_rect(Rect2(149+col*32,-115,28,65),glow_color.darkened(.26))
	draw_set_transform(Vector2.ZERO)

func _draw():
	if ending_time >= SKETCH_START:
		draw_ending_sketch()
		return
	if phase in [Phase.LIBRARY, Phase.LAB, Phase.CITY]:
		var scroll = clampf(2*camera/(room_width()-1920)-1,-1,1)
		draw_vista(phase-Phase.LIBRARY,scroll,clock)
		if phase == Phase.CITY:
			draw_city()
			lamp(FINAL_LAMP,ending_time >= LAMP_ON)
			draw_entry(false)
		else:
			if phase == Phase.LIBRARY:
				draw_library()
			elif phase == Phase.LAB:
				draw_lab()
				draw_glass_throw()
			lamp(room_lamp(),done)
		lamp(START_LAMP,blink < .2 or blink > .4)
		if phase == Phase.LAB:
			draw_lab_friend()
		elif phase == Phase.CITY:
			var turn = smoothstep(3.08,3.78,door_time)
			if ending_time < 1.54:
				draw_friend(city_friend_crouch(),door_hand(false),turn)
			draw_entry_shadow()
			draw_facade(false)
		else:
			draw_friend()
		draw_hero(smoothstep(TURN_START,TURN_END,ending_time),blocked_hand(),door_reaction())
		if phase == Phase.CITY and door_time < 0:
			draw_rush_timer()
		return
	if phase==Phase.SPRING:
		super()
		if preview < 0:
			draw_glass_throw()
		return
	actor.visible = false
	draw_rect(SCREEN,Color.BLACK)
	var light = Vector2(hero-camera+face*30,surface_y(hero)-32-altitude*ACTOR_SCALE+2300*dropping*dropping)
	if lantern_placed:
		light = Vector2(lantern_ground_x-camera,FLOOR-12)
	var lit = phase==Phase.LIGHT
	shade.set_shader_parameter("bulb",Vector2(POST-camera,MIRROR_Y)/SCREEN.size)
	shade.set_shader_parameter("lamp_power",smoothstep(0,2.7,elapsed) if lit else 0.0)
	var dim = smoothstep(2.85,TRANSITION_TIME,elapsed)*.2 if lit else 0.0
	if fade_from_cookie and phase == Phase.EXIT:
		dim = 1.-smoothstep(0.,.55,elapsed)
	shade.set_shader_parameter("dim",dim)
	road(light,lit)

func draw_street(light):
	halo(light.x,light.y-60,1100,930,Color(.65,.65,.65))
	for i in 38:
		var u = i*96-camera
		draw_rect(Rect2(u,585+(i%4)*33,94,280),Color("565656"))
		draw_rect(Rect2(u+20,725,32,48),Color("373737"))
	for i in 10:
		var u = i*370-camera
		if i < 2 or absf(i*370-POST)<190:
			continue
		line(Vector2(u,850),Vector2(u+4,477),11,NIGHT)
		for j in 5:
			var base = Vector2(u,700-j*40)
			line(base,base+Vector2(98 if j%2 else -88,-96),5,NIGHT)
	draw_rect(Rect2(0,FLOOR,1920,240),Color.BLACK)
	draw_road_platform(-1920,ROAD_GAPS[0].x)
	for i in range(1,ROAD_GAPS.size()):
		draw_ruin(i)
	draw_road_platform(ROAD_GAPS[-1].y,POST+1920)
	draw_entry(true)

func road(light,lit):
	var x = hero-camera
	draw_street(light)
	if lit:
		halo(POST-camera,FLOOR-203,615,615,Color(1,1,1,smoothstep(0,2.7,elapsed)))
	halo(light.x,light.y,165,155,Color(1,1,1,.82))
	checkpoint_lantern(ROAD_GAPS[2].y+35,road_retry_x > 436 and blink < .32)
	lamp(POST,false)
	if lit:
		halo(POST-camera,MIRROR_Y,310,310,Color(1,1,1,smoothstep(0,2.7,elapsed)))
	if met:
		draw_friend()
	else:
		draw_phone_pose(.16)
	draw_hero(0,door_hand(true) if phase == Phase.EXIT else Vector2.ZERO)
	if phase == Phase.EXIT:
		# Draw the head in the same canvas pass so the panel covers the whole actor.
		actor.visible = false
		draw_set_transform_matrix(actor.transform)
		draw_texture_rect(profile_texture,Rect2(actor.offset,Vector2(HEAD_REGION.size)),false)
		draw_set_transform(Vector2.ZERO)
	var grip = lantern_hand.lerp(Vector2(lantern_ground_x-camera,FLOOR-28),smoothstep(1.05,1.25,elapsed)) if lantern_placed else lantern_hand
	light = grip+Vector2(0,16)
	if lantern_placed and elapsed>=1.25:
		light = Vector2(lantern_ground_x-camera,FLOOR-12)
	shade.set_shader_parameter("center",light/SCREEN.size)
	halo(light.x,light.y,100,100,Color(1,1,1,.35))
	draw_arc(light+Vector2(0,-8),8,PI,TAU,20,NIGHT,3,true)
	draw_rect(Rect2(light-Vector2(8,12),Vector2(16,24)),NIGHT)
	draw_rect(Rect2(light-Vector2(5,7),Vector2(10,14)),Color.WHITE)
	if not lantern_released:
		draw_circle(lantern_hand,3.0,NIGHT)
	draw_facade(true)
	for i in 60:
		draw_circle(Vector2(fposmod(i*127-camera*.82,1920),fposmod(i*71+clock*12,560)+450),1.6,Color.WHITE)
	if phase==Phase.ROAD:
		var msg = ""
		if not met and hero>=POST-165:
			msg = "E   친구와 합류"
		elif met and hero>=POST-120:
			msg = "E   가로등 켜기"
		elif show_controls:
			msg = "←  →   이동     ↑   점프"
		if msg.is_empty():
			return
		var label_y = surface_y(hero)-153-altitude*ACTOR_SCALE
		halo(x,label_y-9,370,72,Color(0,0,0,.85))
		caption(msg,x,label_y,27,Color.WHITE)

func draw_road_platform(start:float,end:float):
	var left = start-camera
	var right = end-camera
	draw_rect(Rect2(left,FLOOR,right-left,240),Color("242424"))
	draw_rect(Rect2(left,FLOOR,right-left,13),Color("454545"))
	draw_line(Vector2(left,FLOOR),Vector2(right,FLOOR),Color("929292"),3,true)
	draw_line(Vector2(left,FLOOR),Vector2(left,FLOOR+240),Color("555555"),3,true)
	draw_line(Vector2(right,FLOOR),Vector2(right,FLOOR+240),Color("555555"),3,true)
	for i in range(ceili(start/95),floori(end/95)+1):
		var u = i*95-camera
		draw_line(Vector2(u,FLOOR+15),Vector2(u,FLOOR+44),NIGHT,2)

func draw_ruin(index:int):
	var left = ROAD_GAPS[index-1].y-camera
	var right = ROAD_GAPS[index].x-camera
	var top = FLOOR-ROAD_HEIGHTS[index]
	var center = (left+right)*.5
	var width = right-left
	var stone = Color("202020")
	var edge = Color("777777")
	if index % 2 == 0:
		for anchor in [left+20,right-20]:
			draw_line(Vector2(anchor,0),Vector2(anchor,top),Color("272727"),3)
			draw_circle(Vector2(anchor,top-5),6,stone)
		draw_colored_polygon(PackedVector2Array([
			Vector2(left+10,top),Vector2(right-10,top),
			Vector2(right-30,top+35),Vector2(center,top+66),
			Vector2(left+30,top+35)]),stone)
		draw_arc(Vector2(center,top+32),9,0,TAU,24,edge,2,true)
	else:
		var radius = width*.5-40
		var arch = Vector2(center,top+100)
		draw_arc(arch,radius,PI,TAU,48,stone,37,true)
		draw_arc(arch,radius-18,PI,TAU,48,edge,2,true)
		for side in [-1,1]:
			var column = center+side*radius
			draw_rect(Rect2(column-18,top+100,36,360),stone)
			draw_rect(Rect2(column-23,top+97,46,9),Color("414141"))
			draw_line(Vector2(column-10,top+110),Vector2(column-10,1080),Color("454545"),2)
		draw_rect(Rect2(left+14,top,width-28,30),stone)
	draw_rect(Rect2(left,top,width,13),Color("151515"))
	draw_rect(Rect2(left+6,top+13,width-12,5),edge)
	draw_line(Vector2(left,top),Vector2(right,top),Color("ededed"),4,true)
	for side in [left,right]:
		for i in 4:
			var stem = Vector2(side+4*i,top+6)
			var length = 25+17*sin(i*7+index)
			draw_line(stem,stem+Vector2(0,length),stone,2)
			draw_circle(stem+Vector2(0,length),3,edge)

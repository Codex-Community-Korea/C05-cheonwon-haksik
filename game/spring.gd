extends Node2D

const VISTAS = [
	preload("res://assets/backgrounds/02-library-wide.png"),
	preload("res://assets/backgrounds/03-lab-wide.png"),
	preload("res://assets/backgrounds/04-city-wide.png")
]
var preview := -1
var pan := 0.0
var preview_time := 0.0

const SKY = preload("res://assets/backgrounds/01-campus.png")
const TREES = preload("res://assets/backgrounds/near1.png")
const PROP_SHADE = Color("202e33")
const PROP_EDGE = Color("53635f")
const PROP_WOOD = Color("303936")
const INK = Color("111b20")
const GROUND = 844
const GAP = 2130.0
const BOX_START = 2510.0
const BEAM_X = 2870.0
const LAMP_X = 3310.0
const ACTOR_SCALE = .59
const PROP_SCALE = .62
const FOLLOW_GAP = 91.0
const BOTTLE_SCALE = Vector2(1.18,.88)
const BOTTLE_HEIGHT = 172*BOTTLE_SCALE.y
const GAP_RADIUS = 32*BOTTLE_SCALE.x
const BOTTLE_STOP = 81*ACTOR_SCALE+GAP_RADIUS
const START_LAMP = 212.0
const START_OFFSET = 42.0
const START_HERO = START_LAMP - START_OFFSET
const BOX_STOP = 81*ACTOR_SCALE+70*PROP_SCALE
const LAMP_SCALE = .78*PROP_SCALE
const MIRROR_Y = GROUND-420*LAMP_SCALE
const DECK_START = 3350.0
const DECK_END = 3910.0
const BRIDGE = 4000.0
const HURDLES = [3610.0,5410.0,8650.0,10360.0]
const PITS = [Vector2(4420,4560),Vector2(5020,5170)]
const BAR_HEIGHT = 48.0
const ROPE_START = 6930.0
const ROPE_END = 7530.0
const SPIKES = Vector2(7730,7860)
const SPIKE_HEIGHT = 38.0
const ROPE_GATE = 7250.0
const ROPE_GATE_STOP = ROPE_GATE-40.0
var rope_gate_time := -1.0

func rope_gate_clearance() -> float:
	if rope_gate_time < 0:
		return 0
	var phase = fposmod(rope_gate_time,3.0)
	return 165*smoothstep(.68,1.04,phase)*(1-smoothstep(2.22,2.60,phase))

const BALANCE_LIMIT = 1.8
var balance_time := 0.0
var dropping := 0.0
const LOCK = 4850.0
const RECEIVER = 3070.0
const RAMP_START = 5540.0
const RAMP_END = 6810.0
const SKY_GAP = Vector2(6100,6240)
const SWING_GAP = Vector2(8200,8410)
const SWING_GRAB_START = 8080.0
const SWING_PIVOT = Vector2(8305,GROUND-335)
const SWING_LENGTH = 210.0
const LAST_PIT = Vector2(8890,9050)
# Each ledge stores the left edge, right edge and elevation above the tunnel.
const UPPER_STEPS = [
	Vector3(9110,9213,76), Vector3(9250,9353,154),
	Vector3(9390,9493,232), Vector3(9530,9633,310),
	Vector3(9670,9773,388), Vector3(9810,10080,466)
]
const DROP_BOX_START = 9930.0
const DROP_BOX_SIZE = Vector2(72,66)
const DROP_BOX_EDGE = UPPER_STEPS[-1].y+DROP_BOX_SIZE.x*.5+1
const DROP_BOX_STOP = DROP_BOX_SIZE.x*.5+16.0
var standing_on_box := false
const LOWER_GATE = 10190.0
const END = 10690.0
var upper_step := -1
var drop_box_x := DROP_BOX_START
var box_dropped := false
var box_drop_progress := 0.0
var lower_gate_open := 0.0
var swinging := false
var swing_passed := false
var friend_swing := -1.0
var friend_crossed := false
var friend_air := 0.0
var swing_released := false
var swing_phase := 0.0
var swing_angle := -.82

func swing_grip() -> Vector2:
	return SWING_PIVOT+Vector2(sin(swing_angle),cos(swing_angle))*SWING_LENGTH

var saved := false
var bridge := 0.0
var unlocked := false
var door_lift := 0.0
var miss := 0.0
var warmth := 0.0
var resting_at := -2000.0
var box := BOX_START
var reflected := false
const MIRROR_START_ANGLE = -PI/4
var mirror_angle := MIRROR_START_ANGLE
var mirror_spin := 0.0
const BEAM_HALF_WIDTH = 96.0
const SENSOR_HOLD = 2.5
var sensor_charge := 0.0
const SENSOR_RISE = 82.0
const RELAY_MIRROR = Vector2(2970,MIRROR_Y-130)
const DOOR_SENSOR = Vector2(RECEIVER,MIRROR_Y-SENSOR_RISE)
const RELAY_HALF_LENGTH = 23.0

func mirror_lit() -> bool:
	return absf(box-BEAM_X) <= BEAM_HALF_WIDTH

func reflected_direction() -> Vector2:
	return Vector2.from_angle(2*mirror_angle-PI/2)

func relay_tangent() -> Vector2:
	var incoming = (RELAY_MIRROR-Vector2(BEAM_X,MIRROR_Y)).normalized()
	var outgoing = (DOOR_SENSOR-RELAY_MIRROR).normalized()
	return (incoming+outgoing).normalized()

func reflected_path() -> PackedVector2Array:
	var start = Vector2(box,MIRROR_Y)
	var points = PackedVector2Array([start])
	if not mirror_lit():
		return points
	var direction = reflected_direction()
	var tangent = relay_tangent()
	var denominator = direction.cross(tangent)
	if absf(denominator) > .001:
		var to_relay = RELAY_MIRROR-start
		var distance = to_relay.cross(tangent)/denominator
		var along = to_relay.cross(direction)/denominator
		if distance > 0 and absf(along) <= RELAY_HALF_LENGTH:
			start += direction*distance
			points.append(start)
			direction = direction.reflect(tangent)
			var to_sensor = DOOR_SENSOR-start
			if direction.dot(to_sensor) > 0 and absf(direction.cross(to_sensor)) <= 10:
				points.append(DOOR_SENSOR)
				return points
	var length = 1500.0
	if direction.y > .01:
		length = minf(length,(GROUND-start.y)/direction.y)
	points.append(start+direction*length)
	return points

func sensor_hit() -> bool:
	var path = reflected_path()
	return path.size() == 3 and path[-1] == DOOR_SENSOR

var held := false
var gate := 0.0
var hero := 340.0
var carrying_lantern := false
var lantern_lower := 0.0
var lantern_released := false
var lantern_hand := Vector2.ZERO
var friend_x := 870.0
var bottle := 1640.0
var camera := 0.0
var face := 1.0
var speed := 0.0
var clock := 0.0
var met := false
var filled := false
var done := false
var fall := 0.0
var blink := 0.0
var push := false
var pulling_box := false
var altitude := 0.0
var lift := 0.0
var jump_buffer := 0.0
var windup := 0.0
var landing := 0.0
var impact_x := 0.0
var friend_assist := 0.0
var friend_rig = preload("res://game/motion.gd").new()
var effort := 0.0
var friend_height := 0.0
var friend_on_platform := false
var hop_elapsed := 0.0
var hop_duration := 0.0
var hop_start := Vector2.ZERO
var hop_end := Vector2.ZERO
var hop_peak := 0.0
var friend_lift := 0.0
var friend_landing := 0.0
var friend_face := 1.0
var font := SystemFont.new()
var glow := GradientTexture2D.new()
var low_lamp_housing := StyleBoxFlat.new()

const HERO_IDLE = preload("res://assets/characters/hero-idle.png")
const JACKET = preload("res://assets/characters/jacket.png")
var pastel_jacket: ImageTexture
var black_jacket: ImageTexture
const BODY_RECT = Rect2(256,8,400,690)
const UPPER_RECT = Rect2(1024,76,236,590)
const LOWER_RECT = Rect2(1650,160,198,515)
const Motion = preload("res://game/motion.gd")
var motion = Motion.new()
const SLIDE_DURATION = 0.76
var surf := 0.0
var bank := 0.0
var bank_speed := 0.0
var slide_left := 0.0
var slide_direction := 1.0

func begin_slide():
	if slide_left > 0 or absf(speed) < 210 or altitude > 0 or windup > 0:
		return
	if push or held or dropping > 0 or swinging or done or on_rope(hero):
		return
	slide_direction = signf(speed)
	slide_left = SLIDE_DURATION

func slide_weight() -> float:
	return smoothstep(0,.24,slide_left)*smoothstep(0,.18,SLIDE_DURATION-slide_left)

func move_runner(dt:float, axis:float, target:float, acceleration:float, action:bool):
	if action or altitude > 0 or windup > 0 or on_rope(hero):
		slide_left = 0
	slide_left = maxf(0,slide_left-dt)
	if slide_left > .18:
		face = slide_direction
		speed = slide_direction*lerpf(205,415,smoothstep(.18,SLIDE_DURATION,slide_left))
	else:
		speed = move_toward(speed,axis*target,dt*acceleration)
		if axis != 0 and slide_left == 0:
			face = signf(axis)

var actor := Sprite2D.new()
var key_white := ShaderMaterial.new()

const HEAD_REGION = Rect2i(508,218,248,212)
var profile_texture: ImageTexture

var audio = preload("res://game/game_audio.gd").new()

func _ready():
	add_child(audio)
	if FileAccess.file_exists("res://profile_texture.baked"):
		profile_texture = baked_texture("res://profile_texture.baked")
		pastel_jacket = baked_texture("res://pastel_jacket.baked")
		black_jacket = baked_texture("res://black_jacket.baked")
	else:
		var source = HERO_IDLE.get_image()
		if source.is_compressed():
			source.decompress()
		var profile = source.get_region(HEAD_REGION)
		profile.convert(Image.FORMAT_RGBA8)
		for y in profile.get_height():
			for x in profile.get_width():
				var c = profile.get_pixel(x,y)
				var mask = 1.-smoothstep(.94,.99,minf(c.r,minf(c.g,c.b)))
				profile.set_pixel(x,y,Color(c,c.a*mask))
		profile_texture = ImageTexture.create_from_image(profile)
		var fabric = JACKET.get_image()
		fabric.convert(Image.FORMAT_RGBA8)
		var black = fabric.duplicate()
		for y in fabric.get_height():
			for x in fabric.get_width():
				var pixel = fabric.get_pixel(x,y)
				if pixel.a < .01:
					continue
				var luminance = pixel.get_luminance()
				# Keep the collar, snaps, pocket edging and cuff stripes in ivory.
				var trim = x < 900 or (x >= 1650 and y >= 605)
				var sheen = pixel.r if trim else luminance*luminance
				var dye = Color("060607").lerp(Color("353538"),sheen)
				if trim:
					dye = dye.lerp(Color("e7e3d9"),smoothstep(.38,.88,luminance))
				black.set_pixel(x,y,Color(dye,pixel.a))
				var red_weight = smoothstep(.04,.40,pixel.r-maxf(pixel.g,pixel.b))
				var softened = pixel.lerp(Color(luminance,luminance,luminance,pixel.a),.36*red_weight)
				softened = softened.lerp(Color(.71,.65,.65,pixel.a),.19*red_weight)
				softened = softened.lerp(Color(.77,.82,.76,pixel.a),.07)
				fabric.set_pixel(x,y,softened)
		black_jacket = ImageTexture.create_from_image(black)
		pastel_jacket = ImageTexture.create_from_image(fabric)
	actor.centered = false
	actor.region_enabled = true
	actor.region_filter_clip_enabled = true
	add_child(actor)
	key_white.shader = Shader.new()
	key_white.shader.code = """
shader_type canvas_item;
void fragment(){
	vec3 rgb = COLOR.rgb;
	COLOR.a *= 1.0 - smoothstep(0.94,0.99,min(rgb.r,min(rgb.g,rgb.b)));
}
"""

	font.font_names = PackedStringArray(["Malgun Gothic","Apple SD Gothic Neo","Noto Sans CJK KR"])
	font.font_weight = 600
	low_lamp_housing.bg_color = PROP_SHADE
	low_lamp_housing.set_corner_radius_all(5)
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(.5,.5)
	glow.fill_to = Vector2(1,.5)
	glow.width = 256
	glow.height = 256
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0,.22,.55,1])
	glow.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.58),Color(1,1,1,.2),Color.TRANSPARENT])

# Synthesize the short cues off the gameplay thread before the first puzzle.
var chime_worker := Thread.new()
var chimes := {}

static func prepare_chimes() -> Dictionary:
	var sounds := {}
	for hz in [165,523,587,784,880,147,196,294,392,659]:
		sounds[hz] = make_chime(hz)
	return sounds

static func make_chime(hz:float) -> AudioStreamWAV:
	var sound = AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	var baked_path = "res://tone%d.baked" % int(hz)
	if FileAccess.file_exists(baked_path):
		sound.data = FileAccess.get_file_as_bytes(baked_path)
		return sound
	var bytes = PackedByteArray()
	bytes.resize(44100)
	for i in 22050:
		var t = i/22050.0
		var a = TAU*t*hz
		bytes.encode_s16(i*2,int(4300*minf(t*100,1)*exp(-6*t)*(sin(a)+.42*sin(a*1.5)+.16*sin(a*3))))
	sound.data = bytes
	return sound

func _exit_tree():
	if chime_worker.is_started():
		chime_worker.wait_to_finish()

func chime(hz:int):
	if hz == 130:
		audio.cue("fall")
		return
	if chime_worker.is_started() and not chime_worker.is_alive():
		chimes = chime_worker.wait_to_finish()
	if not chimes.has(hz):
		chimes[hz] = make_chime(hz)
	var player = AudioStreamPlayer.new()
	add_child(player)
	player.stream = chimes[hz]
	player.finished.connect(player.queue_free)
	player.play()

func _unhandled_key_input(event):
	if event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_4:
			preview = event.keycode - KEY_2
			pan = 0
		elif preview >= 0 and event.keycode == KEY_ESCAPE:
			preview = -1
		elif preview < 0 and event.keycode in [KEY_SPACE,KEY_UP] and not done:
			if swinging:
				swinging = false
				swing_released = true
				altitude = (GROUND-swing_grip().y-72)/ACTOR_SCALE
				lift = 280
				speed = 330 if swing_angle > 0 else -220
				swing_passed = hero >= SWING_GAP.y
			else:
				jump_buffer = .13
		elif event.keycode == KEY_DOWN and preview < 0:
			begin_slide()
		elif event.keycode == KEY_R and preview < 0:
			if done:
				get_tree().reload_current_scene()
			else:
				reset_checkpoint()
		elif event.keycode == KEY_F11:
			var full = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)

# Grounded patches only, leaving puzzle controls and pit edges unobstructed.
const MEADOWS = [
	Vector2(360,490), Vector2(630,930), Vector2(1040,1180), Vector2(1340,1510),
	Vector2(1750,1830), Vector2(2350,2490), Vector2(3130,3220), Vector2(4565,4690),
	Vector2(5210,5320), Vector2(6830,6900), Vector2(7880,8070), Vector2(8720,8830),
	Vector2(9100,9240), Vector2(9560,9750), Vector2(10410,10520)
]
var meadow_meshes: Array[ArrayMesh] = []

func reset_checkpoint():
	memory_age = -1
	hop_duration = 0
	slide_left = 0
	dropping = 0
	upper_step = -1
	standing_on_box = false
	box_dropped = false
	drop_box_x = DROP_BOX_START
	box_drop_progress = 0
	lower_gate_open = 0
	balance_time = 0
	rope_gate_time = -1
	swinging = false
	swing_passed = false
	friend_swing = -1
	friend_crossed = false
	friend_air = 0
	swing_released = false
	swing_angle = -.82
	altitude = 0
	lift = 0
	jump_buffer = 0
	windup = 0
	landing = 0
	friend_assist = 0
	friend_rig = Motion.new()
	effort = 0
	push = false
	pulling_box = false
	motion = Motion.new()
	friend_height = 0
	friend_on_platform = false
	friend_landing = 0
	friend_face = 1
	bridge = 0
	unlocked = false
	door_lift = 0
	miss = 0
	hero = START_LAMP if met else 340
	friend_x = hero-FOLLOW_GAP if met else 870
	bottle = 1640
	box = BOX_START
	reflected = false
	sensor_charge = 0
	mirror_angle = MIRROR_START_ANGLE
	mirror_spin = 0
	gate = 0
	push = false
	pulling_box = false
	speed = 0
	face = 1
	fall = 0
	filled = false
	if saved:
		hero = LAMP_X-70
		friend_x = LAMP_X+95
		filled = true
		fall = 1
		bottle = GAP
		box = BEAM_X
		reflected = true
		mirror_angle = (PI/2+atan2(RELAY_MIRROR.y-MIRROR_Y,RELAY_MIRROR.x-box))/2
		gate = 1
	blink = .65
	camera = maxf(hero-840,0)

func arrive(at:float):
	resting_at = at
	warmth = 0
	chime(392)
	var notes = create_tween()
	notes.tween_interval(.18)
	notes.tween_callback(chime.bind(494))
	notes.tween_interval(.22)
	notes.tween_callback(chime.bind(587))

func light_offset():
	return 150.0*sin(clock*1.9)

func surface_y(wx:float) -> float:
	var up = smoothstep(RAMP_START,SKY_GAP.x-65,wx)
	var down = smoothstep(SKY_GAP.y+65,RAMP_END,wx)
	# Flat landings on both sides of each gap keep jump distances predictable.
	var lawn = smoothstep(1030,1240,wx)-smoothstep(1300,1540,wx)
	var deck = smoothstep(DECK_START,3550,wx)-smoothstep(3690,DECK_END,wx)
	var terrace = smoothstep(4570,4760,wx)-smoothstep(5180,5380,wx)
	return GROUND-46*lawn-145*deck-88*terrace-235*(up-down)

func follow_slope(prev):
	# Jump height is relative to the path. Keep airborne motion in world space.
	if altitude > 0:
		altitude += (surface_y(hero)-surface_y(prev))/ACTOR_SCALE
		if altitude <= 0:
			altitude = 0
			lift = 0
			landing = .32
			impact_x = hero

func on_rope(wx:float) -> bool:
	return wx >= ROPE_START and wx <= ROPE_END

func update_split_path(dt:float,axis:float,action:bool,previous_altitude:float,prev:float):
	var deck_height = UPPER_STEPS[-1].z
	var top = deck_height+DROP_BOX_SIZE.y
	var feet = altitude*ACTOR_SCALE
	var left = drop_box_x-DROP_BOX_STOP
	var right = drop_box_x+DROP_BOX_STOP
	var landing_width = DROP_BOX_STOP-1
	if not box_dropped:
		if standing_on_box and absf(hero-drop_box_x) > landing_width:
			standing_on_box = false
		if lift <= 0 and previous_altitude*ACTOR_SCALE >= top-.01 and feet <= top and absf(hero-drop_box_x) <= landing_width:
			standing_on_box = true
			altitude = top/ACTOR_SCALE
			lift = 0
		elif maxf(feet,previous_altitude*ACTOR_SCALE) >= deck_height-.1 and feet < top:
			if prev <= left and hero > left:
				hero = left
				speed = 0
			elif prev >= right and hero < right:
				hero = right
				speed = 0
			elif hero > left and hero < right and lift <= 0:
				hero = left if prev < drop_box_x else right
				speed = 0
	if upper_step >= 0:
		var deck = UPPER_STEPS[upper_step]
		if hero < deck.x or hero > deck.y:
			upper_step = -1
			lift = 0
	if upper_step < 0 and lift <= 0:
		for i in range(UPPER_STEPS.size()-1,-1,-1):
			var deck = UPPER_STEPS[i]
			if hero >= deck.x and hero <= deck.y and previous_altitude*ACTOR_SCALE >= deck.z and altitude*ACTOR_SCALE <= deck.z:
				upper_step = i
				altitude = deck.z/ACTOR_SCALE
				lift = 0
				break
	if upper_step == UPPER_STEPS.size()-1 and not box_dropped and windup == 0:
		if action and axis > 0 and absf(hero-left) < 1:
			push = true
			drop_box_x = minf(DROP_BOX_EDGE,drop_box_x+dt*120)
			box_dropped = drop_box_x == DROP_BOX_EDGE
			hero = drop_box_x-DROP_BOX_STOP
			speed = 0
	if box_dropped:
		box_drop_progress = minf(1,box_drop_progress+dt*1.2)
		if box_drop_progress == 1:
			lower_gate_open = minf(1,lower_gate_open+dt*1.8)
	if lower_gate_open < 1 and hero >= LOWER_GATE-42:
		hero = LOWER_GATE-42
		speed = 0

func jump_course(prev):
	if hero > SKY_GAP.x and hero < SKY_GAP.y and altitude == 0:
		dropping = .001
		chime(130)
		return
	var feet = altitude*ACTOR_SCALE
	if hero >= SPIKES.x and hero <= SPIKES.y and feet < SPIKE_HEIGHT:
		dropping = .001
		chime(130)
		return
	for bar in HURDLES:
		if absf(hero-bar) < 42 and feet < BAR_HEIGHT:
			hero = bar + (42 if prev > bar else -42)
			speed = 0
	for pit in PITS+[LAST_PIT]:
		if hero > pit.x and hero < pit.y and altitude == 0:
			dropping = .001
			chime(130)
			return

func crossing(dt,action,pressed):
	if bridge < 1:
		hero = minf(hero,BRIDGE-95)
		var turning = hero >= BRIDGE-210 and action
		bridge = clampf(bridge+dt*(.55 if turning else -.35),0,1)
		if bridge == 1:
			chime(523)
	elif not unlocked:
		hero = minf(hero,LOCK-85)
		if hero >= LOCK-230 and pressed:
			if altitude*ACTOR_SCALE >= 35 and absf(light_offset()) <= 48:
				unlocked = true
				miss = 0
				chime(659)
			else:
				miss = .65
				chime(147)
	else:
		door_lift = minf(1,door_lift+dt*1.7)
		if door_lift < 1:
			hero = minf(hero,LOCK-85)
		if swing_passed and friend_crossed and hero >= END-45 and action and pressed:
			done = true
			arrive(END+75)

func _physics_process(dt):
	var axis = Input.get_axis("ui_left","ui_right")
	if preview >= 0:
		pan = clampf(pan+axis*dt*.65,-1,1)
		preview_time += dt
		queue_redraw()
		return
	step(dt,axis,Input.is_key_pressed(KEY_E),Input.is_key_pressed(KEY_SHIFT))

func advance_jump(dt:float):
	landing = maxf(0,landing-dt)
	if windup > 0:
		windup = maxf(0,windup-dt)
		if windup == 0:
			standing_on_box = false
			lift = 850
			upper_step = -1
	elif jump_buffer > 0 and (altitude == 0 or upper_step >= 0 or standing_on_box) and not push:
		windup = .075
		jump_buffer = 0
		landing = 0
	jump_buffer = maxf(0,jump_buffer-dt)
	if not standing_on_box and upper_step < 0 and (altitude > 0 or lift > 0):
		lift -= dt*(2050 if lift > 0 else 2540)
		altitude = maxf(0,altitude+lift*dt)
		if altitude == 0:
			lift = 0
			landing = .32
			impact_x = hero

func step(dt:float,axis:float,action:bool,walking:=false):
	advance_memory(dt)
	var pressed = action and not held
	held = action
	clock += dt
	if swinging:
		if hop_duration > 0 or friend_landing > 0:
			var last_x = friend_x
			var height = advance_friend_hop(dt)
			advance_friend_pose(dt,absf(friend_x-last_x),height)
		swing_phase += dt*(1.65+axis*.38)
		swing_angle = -.82*cos(swing_phase)
		hero = swing_grip().x
		altitude = (GROUND-swing_grip().y-72)/ACTOR_SCALE
		camera = lerpf(camera,clampf(hero-645,0,END-1510),1-exp(-dt*5))
		queue_redraw()
		return
	if dropping > 0:
		dropping += dt
		if dropping >= .44:
			reset_checkpoint()
		queue_redraw()
		return
	warmth = minf(1,warmth+dt*.85)
	miss = maxf(0,miss-dt)
	blink = maxf(0,blink-dt)
	var previous_altitude = altitude
	if not done:
		advance_jump(dt)
	else:
		landing = maxf(0,landing-dt)
	var grounded = altitude == 0 and windup == 0
	push = false
	pulling_box = false
	if not done:
		var prev = hero
		move_runner(dt,axis,136 if walking else 350,2600 if grounded else 1550,action)
		hero = maxf(110,hero+dt*speed)
		follow_slope(prev)
		if not filled and hero >= bottle-BOTTLE_STOP:
			push = action and axis > 0 and grounded
			if push:
				bottle = minf(GAP,bottle+dt*174*smoothstep(.2,.85,effort))
			speed = 0
			hero = bottle-BOTTLE_STOP
			if bottle >= GAP:
				filled = true
				chime(392)
		if filled:
			if fall < 1:
				fall = minf(1,fall+dt*2.4)
				if fall == 1:
					release_memory(Vector2(bottle,GROUND),Color("b5ffdf"))
				else:
					hero = minf(hero,GAP-BOTTLE_STOP)
			if not reflected:
				var close = hero >= box-BOX_STOP-24 and grounded
				if close and action and axis != 0:
					push = true
					pulling_box = axis < 0
					face = 1
					speed = 0
					box = clampf(box+axis*dt*150*smoothstep(.2,.85,effort),BOX_START,BEAM_X+122)
					hero = box-BOX_STOP
				else:
					hero = minf(hero,box-BOX_STOP)
				if close and pressed and axis == 0:
					mirror_spin = .58 if mirror_spin == 0 else 0.0
				mirror_angle = wrapf(mirror_angle+mirror_spin*dt,-PI,PI)
				var aligned = mirror_spin == 0 and sensor_hit()
				sensor_charge = minf(SENSOR_HOLD,sensor_charge+dt) if aligned else 0.0
				if sensor_charge >= SENSOR_HOLD:
					reflected = true
					chime(659)
			if reflected:
				gate = minf(1,gate+dt*1.25)
				if gate < .45:
					hero = minf(hero,box-BOX_STOP)
				elif gate < 1:
					hero = minf(hero,RECEIVER-55)
			hero = minf(END,hero)
			if not saved and hero >= LAMP_X-100:
				saved = true
				arrive(LAMP_X)
			if saved:
				var near_rope = prev <= SWING_GAP.x and hero >= SWING_GRAB_START
				if near_rope and action and altitude*ACTOR_SCALE <= 95 and not swing_passed:
					jump_buffer = 0
					windup = 0
					lift = 0
					swinging = true
					swing_released = false
					swing_phase = 0
					swing_angle = -.82
					hero = swing_grip().x
					altitude = (GROUND-swing_grip().y-72)/ACTOR_SCALE
					speed = 0
					queue_redraw()
					return
				if not swing_released and not swing_passed:
					hero = minf(hero,SWING_GAP.x)
				if rope_gate_time >= 0 or absf(hero-ROPE_GATE) <= 49:
					rope_gate_time = maxf(0,rope_gate_time)+dt
				if rope_gate_clearance() < 116+altitude*ACTOR_SCALE:
					if prev <= ROPE_GATE_STOP and hero > ROPE_GATE_STOP:
						hero = ROPE_GATE_STOP
						speed = 0
					elif prev >= ROPE_GATE+40 and hero < ROPE_GATE+40:
						hero = ROPE_GATE+40
						speed = 0
				update_split_path(dt,axis,action,previous_altitude,prev)
				jump_course(prev)
				if hero > SWING_GAP.x and hero < SWING_GAP.y and altitude == 0:
					dropping = .001
					chime(130)
				elif hero >= SWING_GAP.y:
					swing_passed = true
				if dropping == 0:
					if on_rope(hero) and altitude == 0 and absf(hero-prev) < .5:
						balance_time += dt
						if balance_time >= BALANCE_LIMIT:
							dropping = .001
							chime(130)
					else:
						balance_time = 0
					crossing(dt,action and grounded,pressed)
		if dropping > 0 or swinging or speed == 0:
			slide_left = 0
		var distance = absf(hero-prev)
		motion.advance(dt,-distance if pulling_box else distance,speed,push,altitude>0)
		var old_friend = friend_x
		if saved:
			follow_friend(hero-95,dt)
		elif met and push:
			friend_x = move_toward(friend_x,hero-18,dt*440)
		elif met:
			# Wait as the player turns back and passes, then follow from behind.
			var gap = hero-friend_x
			if absf(gap)>FOLLOW_GAP and (hero-prev)*gap>0:
				friend_x = move_toward(friend_x,hero-signf(gap)*FOLLOW_GAP,dt*400)
		var height = friend_air
		if hop_duration > 0 or (met and not push and friend_air == 0):
			for center in HURDLES:
				try_friend_hop(old_friend,center-105,center+105,95,.64)
			for gap in PITS+[SKY_GAP,SPIKES,LAST_PIT]:
				try_friend_hop(old_friend,gap.x-42,gap.y+42,95,.69)
			height = advance_friend_hop(dt)
		if old_friend != friend_x:
			friend_face = signf(friend_x-old_friend)
		elif met and absf(hero-friend_x)>12:
			friend_face = signf(hero-friend_x)
		advance_friend_pose(dt,absf(friend_x-old_friend),height,push)
		friend_assist = move_toward(friend_assist,1 if push and upper_step < 0 else 0,dt*7)
	else:
		motion.advance(dt,0,0,false,false)
	effort = move_toward(effort,1 if push else 0,dt*7)
	camera = lerpf(camera,clampf(hero-645,0,END-1510),1-exp(-dt*5))
	queue_redraw()

func halo(x,y,w,h,color):
	draw_texture_rect(glow,Rect2(x-w*.5,y-h*.5,w,h),false,color)

func line(a,b,width,col=INK):
	pose_canvas.draw_line(a,b,col,width,true)
	pose_canvas.draw_circle(a,width*.5,col)
	pose_canvas.draw_circle(b,width*.5,col)

# The torso always uses the same local dimensions. Only sleeve length
# follows the distance between projected shoulder, elbow and wrist.
func garment(root:Transform2D, anchor:Vector2, angle:float, dst:Rect2, src:Rect2, tint:=Color.WHITE, companion:=false):
	pose_canvas.draw_set_transform_matrix(root*Transform2D(angle,anchor))
	pose_canvas.draw_texture_rect_region(black_jacket if companion else pastel_jacket,dst,src,tint)

func sleeve(root,shoulder,elbow,wrist,front,pocket,companion:=false,opacity:=1.0):
	var tint = Color("edece4") if front else Color("b9b7b1")
	tint.a = opacity
	var upper = elbow-shoulder
	var lower = wrist-elbow
	pose_canvas.draw_set_transform_matrix(root)
	if pocket < .8:
		var hand = wrist+lower.normalized()*8*(1-pocket)
		line(wrist,hand,10,Color(0,0,0,opacity) if companion else Color("171619"))
	garment(root,shoulder,upper.angle()-PI/2,Rect2(-11,-9,22,upper.length()+17),UPPER_RECT,tint,companion)
	garment(root,elbow,lower.angle()-PI/2,Rect2(-10,-8,20,lower.length()+10),LOWER_RECT,tint,companion)

func braced_arm(shoulder:Vector2,target:Vector2,upper_length:=42.0,lower_length:=39.0) -> PackedVector2Array:
	var reach = target-shoulder
	var direction = reach.normalized() if reach.length_squared() > .01 else Vector2.RIGHT
	var distance = clampf(reach.length(),upper_length-lower_length+.1,upper_length+lower_length-.1)
	var along = (upper_length*upper_length-lower_length*lower_length+distance*distance)/(2*distance)
	var bend = sqrt(maxf(0,upper_length*upper_length-along*along))
	var elbow = shoulder+direction*along+direction.orthogonal()*bend
	return PackedVector2Array([elbow,shoulder+direction*distance])

# Solve to the fingertips, keeping the wrist on the forearm axis.
func door_arm(shoulder:Vector2,palm:Vector2,elbow:Vector2,wrist:Vector2,weight:float):
	var delta = palm-shoulder
	var distance = clampf(delta.length(),18.,74.9)
	var direction = delta.normalized()
	var along = (distance*distance+36.*36.-39.*39.)/(2.*distance)
	var bend = sqrt(maxf(0.,36.*36.-along*along))
	var upper = direction*along+Vector2(-direction.y,direction.x)*bend
	var lower = direction*distance-upper
	var a = lerp_angle((elbow-shoulder).angle(),upper.angle(),weight)
	var b = lerp_angle((wrist-elbow).angle(),lower.angle(),weight)
	var joint = shoulder+Vector2.from_angle(a)*lerpf(shoulder.distance_to(elbow),36.,weight)
	var cuff = joint+Vector2.from_angle(b)*lerpf(elbow.distance_to(wrist),31.,weight)
	return PackedVector2Array([joint,cuff])

# One pair of lights per interaction. Keep the source fixed in world space.
const MEMORY_FLIGHT = 1.0
const MEMORY_STAGGER = .13
const MEMORY_FADE = 1.05
const MEMORY_END = MEMORY_FLIGHT+MEMORY_STAGGER+MEMORY_FADE
var memory_age := -1.0
var memory_source := Vector2.ZERO
var memory_tint := Color.WHITE

func release_memory(source:Vector2,tint:Color):
	memory_source = source
	memory_tint = tint
	memory_age = 0

func advance_memory(dt:float):
	if memory_age >= 0 and memory_age < MEMORY_END:
		memory_age = minf(MEMORY_END,memory_age+dt)

func draw_memory(chest:Vector2):
	if memory_age < 0 or memory_age >= MEMORY_END:
		return
	var source = memory_source-Vector2(camera,0)
	var core = memory_tint.lerp(Color.WHITE,.82)
	for i in 2:
		var age = memory_age-i*MEMORY_STAGGER
		if age < 0:
			continue
		var side = 1 if i == 0 else -1
		if age < MEMORY_FLIGHT:
			var t = age/MEMORY_FLIGHT
			var start_handle = source+Vector2(side*142,-128)
			var end_handle = chest+Vector2(side*82,-86 if i == 0 else 28)
			# Taper the curved trail behind each round light.
			var last = source
			for j in 13:
				var weight = j/12.0
				var u = maxf(0,t-.34*(1-weight))
				var pos = source.bezier_interpolate(start_handle,end_handle,chest,u)
				if j > 0:
					draw_line(last,pos,Color(memory_tint,.68*weight*weight),.6+weight*2,true)
				last = pos
			halo(last.x,last.y,74,74,Color(memory_tint,.7))
			halo(last.x,last.y,28,28,Color(core,.88))
			draw_circle(last,5.2,core,true,-1,true)
		else:
			var t = (age-MEMORY_FLIGHT)/MEMORY_FADE
			var fade_out = 1.-smoothstep(.06,1.,t)
			halo(chest.x,chest.y,185+100*t,205+110*t,Color(memory_tint,.29*fade_out))
			halo(chest.x,chest.y,68,88,Color(core,.19*fade_out))
			var angle = t*TAU*.78+PI*i
			var orbit = chest+Vector2(cos(angle)*49,sin(angle)*59)*smoothstep(0,.3,t)
			halo(orbit.x,orbit.y,72,72,Color(memory_tint,.40*fade_out))

func draw_hero(turn := 0.0, hand_push := Vector2.ZERO, reaction := Vector3.ZERO):
	var pose_altitude = 0.0 if upper_step >= 0 or standing_on_box else altitude
	var p = motion.pose(clock,effort,windup,landing,pose_altitude,lift)
	var origin = Vector2(hero-camera,surface_y(hero)-altitude*ACTOR_SCALE+2300*dropping*dropping)
	draw_runner(p,origin,pose_altitude,turn,false,0.,hand_push,reaction)
	draw_memory(origin-Vector2(0,62-24*slide_weight()))

func city_handhold(_companion:bool) -> bool:
	return false

func draw_runner(p,origin,pose_altitude,turn,companion:=false,crouch:=0.0,hand_push:=Vector2.ZERO,reaction:=Vector3.ZERO):
	var rig = friend_rig if companion else motion
	var facing = friend_face if companion else face
	var shade_body = Color.BLACK
	var pivot = sin(PI*turn)
	var scale_xy = Vector2(facing*(1.-.24*pivot),1)*ACTOR_SCALE
	if not companion:
		halo(origin.x,surface_y(hero),(144+altitude*.32)*ACTOR_SCALE,17*ACTOR_SCALE,Color(0,0,0,.58-altitude*.0024))
		actor.visible = true
		actor.material = key_white
		actor.texture = HERO_IDLE
	var roll = atan(bank)*surf
	var board_sway = clampf(bank-bank_speed*.22,-.25,.25)
	var root = Transform2D(roll+sin(clock*18)*.14*(balance_time/BALANCE_LIMIT),scale_xy,0,origin)
	pose_canvas.draw_set_transform_matrix(root)
	var slide = crouch if companion else slide_weight()
	var remaining = .4 if companion else slide_left
	if slide > 0:
		rig.slide_pose(p,slide,remaining)
	if surf > 0:
		var stance = [Vector2(0,-64),Vector2(26,-39),Vector2(33,-8),Vector2(48,-4),
			Vector2(-3,-33),Vector2(-31,-8),Vector2(-16,-4)]
		var compression = minf(1.,absf(bank_speed)*2.4)
		stance[0] += Vector2(29*board_sway,7*compression)
		for knee in [1,4]:
			stance[knee] += Vector2(16*board_sway+5*compression,3*compression)
		for i in stance.size():
			p[i] = p[i].lerp(stance[i],surf)
	var hip = p[0]+Vector2(-facing*4,5)*pivot
	if not companion and carrying_lantern:
		hip.y += 49*lantern_lower
		for leg in [1,4]:
			p[leg].x += 24*lantern_lower
			p[leg].y += 12*lantern_lower
	var brace = 0. if companion else smoothstep(0,1,effort)
	var tilt = clampf((p[7].x-hip.x)*.006,-.1,.18)+brace*(-.32 if pulling_box else .14)
	tilt = lerpf(tilt,-.58 + .86*(1.-smoothstep(.08,.33,remaining)),slide)
	tilt = lerpf(tilt,.12-.48*bank-.18*bank_speed,surf)
	tilt += hand_push.y*(.16 if not companion and not carrying_lantern else .075)
	tilt += -.28*reaction.y+.12*reaction.z-.1*reaction.x
	var neck = hip+Vector2(0,-57-4*reaction.y).rotated(tilt)
	var jump = 1.0 if pose_altitude>0 or windup>0 else landing/.32
	if companion:
		jump = 1. if pose_altitude>0 else friend_landing/.32
	var pocket = (1.-surf)*(1.-slide)*(1-rig.weight)*(1-brace)*(1-jump)
	for leg in [1,4]:
		var shade = Color("141417") if leg==1 else Color("29282b")
		if companion:
			shade = Color.BLACK
		var ankle = p[leg+1]
		var toe = p[leg+2]
		if pose_altitude == 0:
			ankle.y = minf(ankle.y,-7)
			toe.y = minf(toe.y,-4)
		line(hip,p[leg],19,shade)
		line(p[leg],ankle,15,shade)
		line(ankle,toe,9,shade if companion else Color("121115"))
		line(toe,toe+(toe-ankle).normalized()*4,7,shade if companion else Color("121115"))

	var reach = 73.0 if fall<1 else (BOX_STOP-70*PROP_SCALE)/ACTOR_SCALE
	if upper_step == UPPER_STEPS.size()-1:
		reach = 16.0/ACTOR_SCALE
	for arm in [8,11]:
		var front = arm==11
		var shoulder = neck+Vector2(-9 if front else 6,11).rotated(tilt)
		var elbow = shoulder+(p[arm+1]-p[arm])*.86
		var wrist = elbow+(p[arm+2]-p[arm+1])*.9
		elbow = elbow.lerp(hip+Vector2(-17 if front else 10,-19),pocket)
		wrist = wrist.lerp(hip+Vector2(6 if front else 19,-9),pocket)
		if pulling_box and not companion:
			var grip = braced_arm(shoulder,wrist.lerp(Vector2(reach-10,-99 if arm==8 else -91),brace),37.0,33.0)
			elbow = grip[0]
			wrist = grip[1]
		else:
			elbow = elbow.lerp(Vector2(reach*.64,hip.y-26 if arm==8 else hip.y-19),brace)
			wrist = wrist.lerp(Vector2(reach,-99 if arm==8 else -91),brace)
		if surf > 0:
			var side = -1 if front else 1
			var balance = -side*clampf(52*bank+18*bank_speed,-14,14)
			elbow = elbow.lerp(shoulder+Vector2(side*27,12+balance),surf)
			wrist = wrist.lerp(shoulder+Vector2(side*52,9+balance*2),surf)
		var holding = not companion and carrying_lantern and front and not lantern_released
		if holding:
			var sway = sin(clock*6)*rig.weight*3
			elbow = shoulder+Vector2(4+sway,29)
			wrist = elbow+Vector2(9+sway,27)
		if slide > 0:
			# Rotate each sleeve around its joint so the arm keeps its length.
			var upper = elbow-shoulder
			var lower = wrist-elbow
			var support = front and not holding
			var upper_angle = 2.32 if support else .48
			var lower_angle = 2.06 if support else -.16
			var recovery = 1.-smoothstep(.10,.34,remaining)
			if support:
				upper_angle -= .48*recovery
				lower_angle -= .62*recovery
			elbow = shoulder+Vector2.from_angle(lerp_angle(upper.angle(),upper_angle,slide))*lerpf(upper.length(),29,slide)
			wrist = elbow+Vector2.from_angle(lerp_angle(lower.angle(),lower_angle,slide))*lerpf(lower.length(),27,slide)
		if city_handhold(companion):
			var hand = braced_arm(shoulder,Vector2(14 if front else -12,-98/ACTOR_SCALE),35,33)
			elbow = hand[0]
			wrist = hand[1]
			pocket = 0
		if reaction.y > 0:
			var arm_target = Vector2(20,-104) if front else Vector2(40,-76)
			var startled = door_arm(shoulder,arm_target,elbow,wrist,reaction.y)
			elbow = startled[0]
			wrist = startled[1]
		var push_arm = front == (companion or not carrying_lantern)
		if hand_push.y > 0 and push_arm:
			var target = root.affine_inverse()*Vector2(hand_push.x,GROUND-60-13*reaction.x)
			var contact = door_arm(shoulder,target,elbow,wrist,hand_push.y)
			elbow = contact[0]
			wrist = contact[1]
		if holding:
			if lantern_lower > 0:
				var grip = braced_arm(shoulder,Vector2(37,-44),35.0,33.0)
				elbow = elbow.lerp(grip[0],lantern_lower)
				wrist = wrist.lerp(grip[1],lantern_lower)
			lantern_hand = root*(wrist+(wrist-elbow).normalized()*5)
			sleeve(root,shoulder,elbow,wrist,true,0)
		else:
			sleeve(root,shoulder,elbow,wrist,front,pocket*(1.-reaction.y)*(1.-hand_push.y if push_arm else 1.),companion,shade_body.a)
		if not front:
			if companion:
				pose_canvas.draw_set_transform_matrix(root)
				line(neck+Vector2(0,13),neck+Vector2(0,-9),16,shade_body)
			garment(root,hip,tilt+.06*slide*sin(remaining*11),Rect2(-21,-63,42,69),BODY_RECT,Color(1,1,1,shade_body.a),companion)
	pose_canvas.draw_set_transform(Vector2.ZERO)
	if companion:
		var nod = tilt*.45+.13*pivot+sin(rig.phase*TAU*2)*.024*rig.weight
		pose_canvas.draw_set_transform_matrix(root*Transform2D(nod,neck+Vector2(0,2)))
		draw_friend_head(Vector2.ZERO)
		pose_canvas.draw_set_transform(Vector2.ZERO)
		return
	actor.region_rect = Rect2(HEAD_REGION)
	actor.offset = Vector2(-99,-210)
	# Look back before the feet finish pivoting.
	var look = face if turn == 0 else (1. if turn < .30 else -1.)
	actor.scale = Vector2(look*(1.-.26*sin(PI*minf(turn/.6,1.))),1)*ACTOR_SCALE*.19
	actor.position = origin+((neck+Vector2(0,2))*scale_xy).rotated(roll)
	if slide > 0:
		for i in 12:
			var age = fposmod((SLIDE_DURATION-slide_left)*2.8+i*.37,1.)
			var offset = Vector2(-face*(9+age*(32+i*3)), -3-sin(age*PI)*(4+i))
			pose_canvas.draw_circle(origin+offset,1+i%3,Color(.88,.86,.8,slide*(1-age)*.42))
	actor.rotation = -.21*reaction.y+.21*reaction.z-.12*look*turn+roll+face*(slide*.09*sin(slide_left*10)+tilt*.45+sin(motion.phase*TAU*2)*.024*motion.weight)

const FRIEND = preload("res://assets/characters/friend.png")


func follow_friend(goal:float,dt:float):
	if friend_crossed:
		var destination = minf(goal,LOWER_GATE-64) if lower_gate_open < 1 else goal
		friend_x = move_toward(friend_x,destination,dt*430)
		return
	if friend_x <= ROPE_GATE_STOP and rope_gate_clearance() < 116:
		goal = minf(goal,ROPE_GATE_STOP)
	var waiting = SWING_PIVOT.x-sin(.82)*SWING_LENGTH
	if friend_swing < 0:
		friend_x = move_toward(friend_x,minf(goal,waiting),dt*430)
		if not swinging:
			swing_angle = move_toward(swing_angle,-.82,dt*2.7)
		if swing_passed and is_equal_approx(friend_x,waiting) and is_equal_approx(swing_angle,-.82):
			friend_swing = 0
		return
	friend_swing += dt
	if friend_swing < 1.55:
		swing_angle = -.82*cos(PI*friend_swing/1.55)
		var grip = swing_grip()
		friend_x = grip.x
		friend_air = GROUND-grip.y-72
	else:
		var landing_progress = clampf((friend_swing-1.55)/.48,0,1)
		var release = SWING_PIVOT+Vector2(sin(.82),cos(.82))*SWING_LENGTH
		friend_x = release.x+landing_progress*96
		friend_air = (GROUND-release.y-72)*(1-landing_progress*landing_progress)
		friend_crossed = landing_progress >= 1
		swing_angle = move_toward(swing_angle,-.82,dt*2.7)

# Once airborne the companion completes the crossing on a timer, even if
# following the player would stop or reverse horizontal movement mid-jump.
func try_friend_hop(old:float,left:float,right:float,peak:float,duration:float):
	if hop_duration > 0 or friend_x <= left or friend_x >= right:
		return
	var forward = old <= left
	if not forward and old < right:
		return
	var target = right if forward else left
	if (hero-(left+right)*.5)*(target-old) <= 0:
		friend_x = left if forward else right
		return
	hop_start = Vector2(old,surface_y(old))
	hop_end = Vector2(target,surface_y(target))
	hop_elapsed = 0
	hop_duration = duration
	hop_peak = peak

func advance_friend_hop(dt:float) -> float:
	if hop_duration <= 0:
		return 0.
	hop_elapsed += dt
	var t = minf(1.,hop_elapsed/hop_duration)
	var pos = hop_start.lerp(hop_end,t)
	friend_x = pos.x
	if t >= 1:
		hop_duration = 0
		return 0.
	return maxf(0,surface_y(friend_x)-pos.y+4*hop_peak*t*(1-t))

func advance_friend_pose(dt:float,distance:float,height:=0.0,assisting:=false,on_platform:=false):
	friend_landing = maxf(0,friend_landing-dt)
	if friend_height > 0 and not friend_on_platform and (height <= 0 or on_platform):
		friend_landing = .12 if on_platform else .32
	friend_on_platform = on_platform
	friend_lift = (height-friend_height)/(dt*ACTOR_SCALE)
	friend_height = height
	var stride = -distance if assisting and pulling_box else distance
	friend_rig.advance(dt,stride,distance/dt,assisting,height>0 and not on_platform)

# Composite the whole pose once so overlapping sleeves and joints fade evenly.
var pose_canvas: Node2D = self
var friend_view: SubViewport
var friend_canvas: Node2D
var friend_crouch := 0.
var friend_push := Vector2.ZERO
var friend_turn := 0.

func friend_opacity() -> float:
	return 1.

func setup_friend_view():
	friend_view = SubViewport.new()
	friend_view.size = Vector2i(192,192)
	friend_view.transparent_bg = true
	friend_view.disable_3d = true
	friend_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(friend_view)
	friend_canvas = Node2D.new()
	friend_view.add_child(friend_canvas)
	friend_canvas.draw.connect(paint_friend)

func draw_friend(crouch := 0.0, hand_push := Vector2.ZERO, turn := 0.0):
	if not met:
		draw_phone_pose()
		return
	if not friend_view:
		setup_friend_view()
	var opacity = friend_opacity()
	var ground = Vector2(friend_x-camera,surface_y(friend_x))
	var origin = ground-Vector2(0,friend_height)
	if friend_assist <= .01:
		halo(ground.x,origin.y if friend_on_platform else ground.y,144*ACTOR_SCALE,17*ACTOR_SCALE,Color(0,0,0,.58*opacity))
	else:
		origin = ground
	friend_crouch = crouch
	friend_push = hand_push
	friend_turn = turn
	var corner = (origin-Vector2(96,144)).floor()
	friend_canvas.position = -corner
	friend_canvas.queue_redraw()
	friend_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	draw_texture(friend_view.get_texture(),corner,Color(1,1,1,opacity))

func paint_friend():
	pose_canvas = friend_canvas
	if friend_assist > .01:
		draw_assisting_friend()
	else:
		var height = 0.0 if friend_on_platform else friend_height/ACTOR_SCALE
		var origin = Vector2(friend_x-camera,surface_y(friend_x)-friend_height)
		var pose = friend_rig.pose(clock,0,0,friend_landing,height,friend_lift)
		draw_runner(pose,origin,height,friend_turn,true,friend_crouch,friend_push)
	pose_canvas = self

func draw_assisting_friend():
	var p = friend_rig.pose(clock,friend_assist,0,0,0,0)
	var hip = p[0]
	var neck = hip+Vector2(-8 if pulling_box else 20,-55)
	var root = Transform2D(0.,Vector2.ONE*ACTOR_SCALE,0.,Vector2(friend_x-camera,surface_y(friend_x)))
	pose_canvas.draw_set_transform_matrix(root)
	for leg in [1,4]:
		line(hip,p[leg],17,Color.BLACK)
		line(p[leg],p[leg+1],13,Color.BLACK)
		line(p[leg+1],p[leg+2],9,Color.BLACK)
	garment(root,hip,(neck-hip).angle()+PI/2,Rect2(-21,-63,42,69),BODY_RECT,Color.WHITE,true)
	pose_canvas.draw_set_transform_matrix(root)
	line(neck+Vector2(0,7),neck+Vector2(0,-8),13,Color.BLACK)
	draw_friend_head(neck)
	var prop_edge = box-70*PROP_SCALE if fall == 1 else bottle-GAP_RADIUS
	var hand_x = (prop_edge-friend_x)/ACTOR_SCALE-(16 if pulling_box else 0)
	for offset in [-5,5]:
		var shoulder = neck+Vector2(0,8+offset*.5)
		var grip = braced_arm(shoulder,Vector2(hand_x,-92+offset),37.0,33.0) if pulling_box else braced_arm(shoulder,Vector2(hand_x,-92+offset))
		sleeve(root,shoulder,grip[0],grip[1],offset>0,0,true)
	pose_canvas.draw_set_transform(Vector2.ZERO)

func draw_friend_head(neck:Vector2,opacity:=1.0):
	var head = Rect2(neck+Vector2(-99,-210)*.19,Vector2(HEAD_REGION.size)*.19)
	pose_canvas.draw_texture_rect(profile_texture,head,false,Color(0,0,0,opacity))

func draw_phone_pose(lean := 0.0):
	var base = Vector2(friend_x-camera,GROUND)
	var flip = Vector2(-1,1)*ACTOR_SCALE
	var unit = 172.0/544
	var nod = sin(clock*1.6)
	var pose = Transform2D(lean,base).scaled_local(flip)
	draw_set_transform_matrix(pose.scaled_local(Vector2.ONE*unit))
	draw_texture_rect_region(FRIEND,Rect2(-61,-456,140,456),Rect2(160,150,140,456),Color.BLACK)
	garment(pose,Vector2(0,-80),0,Rect2(-21,-63,42,69),BODY_RECT,Color.WHITE,true)
	var neck = Vector2(1,-141)
	draw_set_transform_matrix(pose)
	line(Vector2(0,-125),Vector2(2,-149),13,Color.BLACK)
	draw_set_transform_matrix(pose*Transform2D(.38+nod*.035,neck))
	draw_friend_head(Vector2.ZERO)
	draw_set_transform_matrix(pose)
	var phone = Vector2(40,-116+nod*1.4)
	sleeve(pose,Vector2(0,-132),Vector2(9,-99),phone+Vector2(-4,6),true,0,true)
	draw_set_transform_matrix(pose)
	halo(phone.x,phone.y,78,73,Color(.7,.95,1,.43))
	line(phone+Vector2(-4,9),phone+Vector2(4,-10),7,Color.BLACK)
	line(phone+Vector2(-6,5),phone+Vector2(0,-9),3,Color("d4f6ff"))
	line(Vector2(25,-105),phone+Vector2(-7,1+sin(clock*5)*3),4,Color.BLACK)
	draw_set_transform(Vector2.ZERO)

func lamp(wx,on):
	if wx-camera < -500 or wx-camera > 2420:
		return
	var x = 0
	draw_set_transform(Vector2(wx-camera,GROUND*(1-LAMP_SCALE)),0,Vector2.ONE*LAMP_SCALE)
	var y = GROUND-390
	var steel = PROP_SHADE
	var rim = Color("73674b") if on else PROP_EDGE
	draw_rect(Rect2(x-6,y,12,390),steel)
	draw_rect(Rect2(x-14,GROUND-54,28,54),steel)
	draw_rect(Rect2(x-23,GROUND-12,46,12),steel)
	draw_circle(Vector2(x,y-91),8,steel)
	draw_colored_polygon(PackedVector2Array([Vector2(x-45,y-60),Vector2(x,y-91),Vector2(x+45,y-60)]),steel)
	for s in [-1,1]:
		line(Vector2(x+s*32,y-60),Vector2(x+s*19,y),6,steel)
	line(Vector2(x-23,y),Vector2(x+23,y),9,steel)
	draw_line(Vector2(x-22,y),Vector2(x+22,y),rim,2,true)
	if on:
		var bloom = 0.0
		if resting_at == wx:
			bloom = smoothstep(0,1,warmth)*(1.0-smoothstep(170,550,absf(hero-wx)))
		var radius = 530+340*bloom
		halo(x,GROUND-200,radius,920,Color(1,.76,.35,.29+.27*bloom))
		halo(x,GROUND-70,radius,390,Color(1,.84,.51,.23+.27*bloom))
		halo(x,GROUND,radius,100,Color(1,.89,.59,.32+.38*bloom))
		halo(x,y-29,530,530,Color(1,.87,.52,.55))
		halo(x,y-29,180,180,Color(1,.96,.71,.95))
		halo(x,GROUND,490,78,Color(1,.91,.65,.38))
		draw_circle(Vector2(x,y-30),19,Color("fffde0"))
	draw_set_transform(Vector2.ZERO)

func checkpoint_lantern(wx:float,on:bool):
	var x = wx-camera
	var floor_y = surface_y(wx)
	var bulb = Vector2(x,floor_y-48)
	if on:
		var pulse = smoothstep(0,1,warmth) if resting_at == wx else 0.0
		halo(x,floor_y-24,310+150*pulse,172,Color(1,.79,.44,.46+.22*pulse))
		halo(bulb.x,bulb.y,95,95,Color(1,.90,.59,.86))
	draw_rect(Rect2(x-9,floor_y-35,18,34),PROP_SHADE)
	draw_rect(Rect2(x-16,floor_y-6,32,6),PROP_SHADE)
	draw_style_box(low_lamp_housing,Rect2(x-17,bulb.y-16,34,33))
	var glass = Color("fff0b3") if on else Color("3c494a")
	draw_rect(Rect2(x-11,bulb.y-9,22,17),glass)
	draw_line(Vector2(x-11,bulb.y+9),Vector2(x+11,bulb.y+9),PROP_EDGE,2,true)

# Immutable terrain in world coordinates. Camera movement only changes the transform.
var terrain_cache := {}
func path_segment(left:float,right:float):
	if left > camera+1920 or right < camera:
		return
	var key = Vector2(left,right)
	if not terrain_cache.has(key):
		terrain_cache[key] = terrain_geometry(left,right)
	var geometry = terrain_cache[key]
	draw_set_transform(Vector2(-camera,0))
	draw_colored_polygon(geometry[0],Color("09191c"))
	draw_polyline(geometry[1],Color("1e3936"),14,true)
	draw_polyline(geometry[1],Color("628174"),3,true)
	if not geometry[2].is_empty():
		draw_multiline(geometry[2],Color("182f2d"),2,true)
	draw_set_transform(Vector2.ZERO)

func terrain_geometry(left:float,right:float):
	var rim = PackedVector2Array()
	var count = ceili((right-left)/12.0)
	for i in count+1:
		var wx = lerpf(left,right,float(i)/count)
		rim.append(Vector2(wx,surface_y(wx)))
	var bank = rim.duplicate()
	bank.append(Vector2(right,1080))
	bank.append(Vector2(left,1080))
	var blades = PackedVector2Array()
	# Short clumps leave the skyline clean around puzzle silhouettes.
	for i in range(2,count-1,3):
		var pos = rim[i]
		var seed_x = left+i*12
		if sin(seed_x*.012) < .28:
			continue
		for k in 6:
			var root_pt = pos+Vector2(k*2,0)
			var blade = Vector2(sin(seed_x+k)*6,-9-6*cos(seed_x*k))
			blades.append(root_pt)
			blades.append(root_pt+blade)
	return [bank,rim,blades]

func gap_lips(left:float,right:float):
	for wx in [left,right]:
		if wx < camera-45 or wx > camera+1965:
			continue
		var lip = Vector2(wx-camera,surface_y(wx))
		var inward = -1 if wx == left else 1
		draw_line(lip,lip+Vector2(0,49),Color("425b54"),4,true)
		draw_line(lip,lip+Vector2(28*inward,0),Color("dacb9c"),4,true)
		halo(lip.x,lip.y,78,34,Color(1,.92,.65,.57))

# World x, tilt in radians, and height of the exposed lip above the soil.
const BURIED_BOTTLES = [
	Vector3(525,-.55,44), Vector3(586,.34,28), Vector3(986,.74,39),
	Vector3(1200,-.42,55), Vector3(1265,.22,32), Vector3(1320,.87,44),
	Vector3(1860,-.72,40), Vector3(1930,.26,52), Vector3(1980,.58,22),
	Vector3(2260,-.44,32), Vector3(2320,.81,46), Vector3(2640,.25,24),
	Vector3(3925,-.82,33), Vector3(4710,-.52,47), Vector3(4780,.32,28),
	Vector3(5270,.64,37), Vector3(6870,-.62,39), Vector3(7610,.44,26),
	Vector3(8530,-.26,43), Vector3(8580,.62,29), Vector3(10230,.54,33),
	Vector3(10520,-.73,42), Vector3(10580,.26,25)
]

func build_meadow(foreground:bool) -> ArrayMesh:
	var vertices = PackedVector2Array()
	var colors = PackedColorArray()
	var shade = Color("234639") if foreground else Color("284337")
	for patch in MEADOWS:
		for wx in range(int(patch.x),int(patch.y),9):
			var taper = smoothstep(0,35,minf(wx-patch.x,patch.y-wx))
			var height = (29+21*taper if foreground else 48+32*taper)*(.45+.55*taper)
			var base = Vector2(wx,surface_y(wx)+2)
			for k in 4:
				var seed_value = wx*2.37+k*4.1
				var length = height*(.65+.3*sin(seed_value))
				var angle = .48*cos(seed_value)
				var foot = base+Vector2(k*2,0)
				var tip = foot+Vector2(sin(angle),-cos(angle))*length
				vertices.append(foot-Vector2(3,0))
				vertices.append(tip)
				vertices.append(foot+Vector2(3,0))
				colors.append(shade)
				colors.append(shade.lerp(Color("769060"),.35+.2*sin(seed_value)))
				colors.append(shade)
	var data = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_COLOR] = colors
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh

func draw_meadows(foreground:bool):
	# Build after the opening, once the spring landscape is active.
	if meadow_meshes.is_empty():
		meadow_meshes.append(build_meadow(false))
		meadow_meshes.append(build_meadow(true))
	draw_mesh(meadow_meshes[int(foreground)],null,Transform2D(0,Vector2(-camera,0)))

func draw_buried_bottles():
	for entry in BURIED_BOTTLES:
		var x = entry.x-camera
		if x < -100 or x > 2020:
			continue
		var lip = Vector2(x,surface_y(entry.x)-entry.z)
		draw_set_transform(lip,entry.y)
		var glass = Color("18332d")
		draw_rect(Rect2(-7,3,14,32),glass)
		draw_circle(Vector2(0,46),16,glass)
		draw_rect(Rect2(-16,46,32,60),glass)
		draw_rect(Rect2(-10,0,20,7),glass)
		draw_line(Vector2(-9,1),Vector2(9,1),Color("70867a"),2,true)
		draw_line(Vector2(-5,9),Vector2(-5,29),Color("426358"),2,true)
		draw_set_transform(Vector2.ZERO)

func puzzle():
	draw_meadows(false)
	draw_buried_bottles()
	if not filled:
		gap_lips(GAP-GAP_RADIUS,GAP+GAP_RADIUS)
	var pit_left = GAP-camera-GAP_RADIUS
	var floor_y = GROUND+BOTTLE_HEIGHT
	draw_rect(Rect2(pit_left,GROUND,2*GAP_RADIUS,BOTTLE_HEIGHT),Color("101f22"))
	draw_rect(Rect2(pit_left,floor_y,2*GAP_RADIUS,1080-floor_y),Color("09191c"))
	draw_line(Vector2(pit_left,floor_y),Vector2(pit_left+2*GAP_RADIUS,floor_y),PROP_EDGE,4)
	path_segment(-50,GAP-GAP_RADIUS)
	path_segment(GAP+GAP_RADIUS,DECK_START)
	draw_walkway(DECK_START,DECK_END)
	path_segment(DECK_END,BRIDGE)
	var edge = BRIDGE+340
	for pit in PITS:
		path_segment(edge,pit.x)
		gap_lips(pit.x,pit.y)
		edge = pit.y
	path_segment(edge,RAMP_START)
	draw_walkway(RAMP_START,SKY_GAP.x)
	draw_walkway(SKY_GAP.y,RAMP_END)
	path_segment(RAMP_END,ROPE_START)
	draw_rope(ROPE_START,ROPE_END)
	var gate_x = ROPE_GATE-camera
	var bottom = GROUND-rope_gate_clearance()
	line(Vector2(gate_x,GROUND-338),Vector2(gate_x,bottom-108),6,PROP_SHADE)
	line(Vector2(gate_x-40,GROUND-338),Vector2(gate_x+40,GROUND-338),10,PROP_SHADE)
	draw_rect(Rect2(gate_x-23,bottom-108,46,108),PROP_SHADE)
	halo(gate_x,bottom-13,67,54,Color(1,.8,.49,.52))
	path_segment(ROPE_END,SWING_GAP.x)
	var spikes_x = SPIKES.x-camera
	halo(spikes_x+65,GROUND-18,235,105,Color(.86,.65,.48,.30))
	for i in 5:
		var tooth = spikes_x+i*26
		draw_colored_polygon(PackedVector2Array([
			Vector2(tooth,GROUND),Vector2(tooth+13,GROUND-SPIKE_HEIGHT),
			Vector2(tooth+26,GROUND)]),PROP_SHADE)
	gap_lips(SWING_GAP.x,SWING_GAP.y)
	path_segment(SWING_GAP.y,LAST_PIT.x)
	gap_lips(LAST_PIT.x,LAST_PIT.y)
	path_segment(LAST_PIT.y,END+1600)
	var pivot = SWING_PIVOT-Vector2(camera,0)
	var grip = swing_grip()-Vector2(camera,0)
	line(pivot,pivot+Vector2(-88,0),12,PROP_SHADE)
	line(pivot,grip,6,Color("a49a7e"))
	draw_circle(pivot,12,PROP_SHADE)
	line(grip+Vector2(-14,0),grip+Vector2(14,0),8,PROP_SHADE)
	gap_lips(SKY_GAP.x,SKY_GAP.y)
	draw_push_bottle(Vector2(bottle-camera,GROUND+fall*BOTTLE_HEIGHT))

func draw_push_bottle(base:Vector2,zoom:=1.0):
	draw_set_transform(base,0,BOTTLE_SCALE*zoom)
	draw_rect(Rect2(-32,-105,64,105),PROP_SHADE)
	draw_circle(Vector2(0,-105),32,PROP_SHADE)
	draw_rect(Rect2(-13,-161,26,56),PROP_SHADE)
	draw_rect(Rect2(-17,-172,34,14),PROP_SHADE)
	draw_arc(Vector2(0,-105),30,PI+.3,PI*1.47,20,PROP_EDGE,3,true)
	draw_line(Vector2(-12,-166),Vector2(12,-166),PROP_EDGE,2,true)
	draw_set_transform(Vector2.ZERO)

func draw_walkway(left:float,right:float):
	if right < camera or left > camera+1920:
		return
	var top = PackedVector2Array()
	for i in 65:
		var wx = lerpf(left,right,i/64.0)
		var pt = Vector2(wx-camera,surface_y(wx))
		top.append(pt)
	# A vaulted underside makes the upper path read as a stone viaduct.
	var vault = top.duplicate()
	vault.append(Vector2(right-camera,1080))
	for i in range(64,-1,-1):
		var t = i/64.0
		var wx = lerpf(left+44,right-44,t)
		var arch = sqrt(maxf(0,1-pow(2*t-1,2)))
		vault.append(Vector2(wx-camera,surface_y(wx)+61+300*(1-arch)))
	vault.append(Vector2(left-camera,1080))
	draw_colored_polygon(vault,Color("0b1c20"))
	draw_polyline(top,Color("284342"),14,true)
	draw_polyline(top,Color("809786"),3,true)
	var rail = PackedVector2Array()
	for i in top.size():
		rail.append(top[i]+Vector2.UP*50)
		if i%8 == 0:
			draw_line(top[i],rail[i],Color("142528"),5,true)
	draw_polyline(rail,Color("142528"),5,true)

func draw_rope(left:float,right:float):
	if right < camera-80 or left > camera+2000:
		return
	var points = PackedVector2Array()
	for i in 33:
		var wx = lerpf(left,right,i/32.0)
		points.append(Vector2(wx-camera,surface_y(wx)))
	draw_polyline(points,PROP_SHADE,9,true)
	draw_polyline(points,Color("b0a487"),2,true)
	for anchor in [points[0],points[-1]]:
		line(anchor+Vector2.DOWN*27,anchor+Vector2.UP*16,10,PROP_SHADE)
		draw_circle(anchor,8,Color("b0a487"))

func mirror_puzzle():
	var x = box-camera
	var source = BEAM_X-camera
	var center = Vector2(0,-420*.78)
	var black = PROP_SHADE
	var light = Color("fffde0")
	var beam_end = Vector2(x if mirror_lit() else source,MIRROR_Y if mirror_lit() else GROUND)
	var door_x = RECEIVER-camera
	draw_rect(Rect2(source-BEAM_HALF_WIDTH,0,BEAM_HALF_WIDTH*2,GROUND),Color(1,.95,.7,.042))
	var opening = smoothstep(0,1,gate)
	for i in range(-2,3):
		draw_rect(Rect2(door_x+i*16-5,MIRROR_Y-205*opening,10,GROUND-MIRROR_Y),black)
	draw_rect(Rect2(door_x-45,GROUND-205*opening-12,90,12),black)
	draw_rect(Rect2(door_x-55,MIRROR_Y-17,110,34),black)
	var beam_top = Vector2(beam_end.x,0)
	draw_line(beam_top,beam_end,Color(1,.95,.7,.22),30,true)
	draw_line(beam_top,beam_end,light,6,true)
	var relay = RELAY_MIRROR-Vector2(camera,0)
	var relay_edge = relay_tangent()*RELAY_HALF_LENGTH
	line(relay-relay_edge,relay+relay_edge,12,PROP_SHADE)
	draw_line(relay-relay_edge+Vector2.UP*3,relay+relay_edge+Vector2.UP*3,PROP_EDGE,3,true)
	var sensor = DOOR_SENSOR-Vector2(camera,0)
	draw_circle(sensor,27,black)
	draw_arc(sensor,27,0,TAU,44,PROP_EDGE,3,true)
	var path = reflected_path()
	if path.size() > 1:
		for i in path.size():
			path[i].x -= camera
		draw_polyline(path,Color(1,.95,.7,.20),21,true)
		draw_polyline(path,light,4,true)
	if sensor_hit():
		halo(sensor.x,sensor.y,105,105,Color(1,.88,.55,.75))
		draw_circle(sensor,10,light)
	if sensor_charge > 0:
		draw_arc(sensor,34,-PI/2,-PI/2+TAU*sensor_charge/SENSOR_HOLD,48,light,4,true)
	halo(beam_end.x,beam_end.y,180,180,Color(1,.97,.73,.85))
	# The mirror stays on its stand while the crate sinks into the path.
	draw_set_transform(Vector2(x,GROUND),0,Vector2.ONE*PROP_SCALE)
	draw_rect(Rect2(-5,center.y,10,-center.y),black)
	var offset = Vector2.from_angle(mirror_angle)*73
	line(center-offset,center+offset,15,black)
	draw_line(center-offset+Vector2.UP*4,center+offset+Vector2.UP*4,PROP_EDGE,3,true)
	draw_circle(center,13,black)
	draw_rect(Rect2((source-x)/PROP_SCALE-85,0,170,10),black)
	var top = -130*(1-gate)
	draw_rect(Rect2(-70,top,140,130),PROP_WOOD)
	draw_line(Vector2(-70,top+2),Vector2(70,top+2),PROP_EDGE,3,true)
	for side in [-1,1]:
		draw_rect(Rect2(-77,top+12 if side == -1 else top+102,154,16),black)
	draw_set_transform(Vector2.ZERO)


func draw_split_path():
	if camera+1920 < UPPER_STEPS[0].x:
		return
	for step in UPPER_STEPS:
		var left = step.x-camera
		var right = step.y-camera
		if right < -32 or left > 1952:
			continue
		var top = GROUND-step.z
		var width = right-left
		var slab = PackedVector2Array([
			Vector2(left,top),Vector2(right,top),Vector2(right-8,top+15),
			Vector2(right-width*.3,top+21),Vector2(left+width*.4,top+30),
			Vector2(left+12,top+18)])
		draw_colored_polygon(slab,Color("182b30"))
		draw_line(Vector2(left,top+3),Vector2(right,top+3),Color("416052"),7,true)
		draw_line(Vector2(left,top),Vector2(right,top),Color("a5b993"),2,true)
		for j in range(9,int(width)-5,9):
			var grass = Vector2(left+j,top)
			draw_line(grass,grass+Vector2(3,-6-3*sin(j)),Color("516959"),2,true)
		halo(left+width*.5,top+24,width,35,Color(.68,.85,.72,.17))
	var plate = Vector2(DROP_BOX_EDGE-camera,GROUND)
	draw_rect(Rect2(plate.x-DROP_BOX_SIZE.x*.5-5,plate.y-6,DROP_BOX_SIZE.x+10,6),PROP_EDGE)
	var box_y = lerpf(GROUND-UPPER_STEPS[-1].z,GROUND-6,box_drop_progress*box_drop_progress)
	var box_x = drop_box_x-camera
	var crate = Rect2(Vector2(box_x-DROP_BOX_SIZE.x*.5,box_y-DROP_BOX_SIZE.y),DROP_BOX_SIZE)
	draw_rect(crate,PROP_WOOD)
	draw_rect(crate,PROP_EDGE,false,4)
	draw_line(crate.position+Vector2(5,5),crate.end-Vector2(5,5),PROP_EDGE,4,true)
	if box_drop_progress == 1:
		halo(plate.x,plate.y,92,30,Color(1,.83,.48,.60))
	var gate_x = LOWER_GATE-camera
	var gate_bottom = GROUND-175*lower_gate_open
	for i in range(-2,3):
		draw_rect(Rect2(gate_x+i*13-4,gate_bottom-150,8,150),PROP_SHADE)
	draw_rect(Rect2(gate_x-35,gate_bottom-8,70,8),PROP_EDGE)

func draw_crossing():
	draw_split_path()
	if BRIDGE-camera > -380 and BRIDGE-camera < 2050:
		var base = Vector2(BRIDGE-camera,GROUND)
		if bridge < 1:
			gap_lips(BRIDGE,BRIDGE+340)
		var tip = base+Vector2.RIGHT.rotated(-PI*.48*(1-bridge))*340
		line(base,tip,23,PROP_WOOD)
		draw_line(base+Vector2.UP*7,tip+Vector2.UP*7,PROP_EDGE,3,true)
		var wheel = base+Vector2(-58,-104)
		line(wheel,wheel+Vector2(0,104),14,PROP_SHADE)
		draw_arc(wheel,42,0,TAU,48,PROP_SHADE,10,true)
		draw_arc(wheel,44,PI,TAU,24,PROP_EDGE,2,true)
		for i in 6:
			line(wheel,wheel+Vector2.from_angle(i*PI/3+bridge*TAU)*42,7,PROP_SHADE)
		if bridge < 1:
			draw_arc(wheel,54,-PI/2,-PI/2+bridge*TAU,60,Color("fff1be"),5,true)
	for bar in HURDLES:
		var bx = bar-camera
		if bx < -90 or bx > 2010:
			continue
		var floor_y = surface_y(bar)
		halo(bx,floor_y-38,165,140,Color(.84,.94,1,.25))
		var base_pt = Vector2(bx,floor_y)
		var peak = base_pt+Vector2(-11,-BAR_HEIGHT)
		line(base_pt+Vector2(-38,-4),peak,16,PROP_WOOD)
		line(peak,base_pt+Vector2(36,-6),15,PROP_WOOD)
		line(peak+Vector2(10,12),peak+Vector2(36,2),7,PROP_SHADE)
	var x = LOCK-camera
	if x < -240 or x > 2160:
		return
	var target = Vector2(x,surface_y(LOCK)-380)
	var spark = target+Vector2(0 if unlocked else light_offset(),0)
	line(target-Vector2(155,0),target+Vector2(155,0),8,PROP_SHADE)
	draw_arc(target,48,0,TAU,64,PROP_SHADE,12,true)
	halo(spark.x,spark.y,148,148,Color(1,.88,.5,.88))
	draw_circle(spark,13,Color("fff9d8"))
	for i in range(-2,3):
		draw_rect(Rect2(x+i*19-6,surface_y(LOCK)-280*(1-door_lift),12,280*(1-door_lift)),PROP_SHADE)
	draw_rect(Rect2(x-55,surface_y(LOCK)-280*(1-door_lift),110,15),PROP_SHADE)

func caption(msg,x,y,size,color):
	var w = font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	draw_string(font,Vector2(x-w/2,y),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func draw_mist():
	# Wrap only beyond the visible edges, even for the widest wisp.
	for layer in 2:
		var drift = clock * (14.0 if layer == 0 else 27.0)
		var parallax = .22 if layer == 0 else .48
		for i in 9:
			var phase = i * 2.37 + layer * 4.1
			var x = fposmod(i * 420 + drift - camera * parallax + 130 * sin(phase),3780) - 930
			var y = 555 + layer * 165 + 63 * sin(phase + clock * .13)
			var width = 1400 + 320 * cos(phase)
			var height = 340 - layer * 110 + 55 * sin(phase + clock * .21)
			var opacity = .09 + .027 * cos(phase + clock * .24)
			halo(x,y,width,height,Color(.72,.81,.83,opacity))
func draw_vista(scene_index:int, scroll:float, time:float):
	var width = [2112,2448,2352][scene_index]
	var left = (1920-width)*(.5+scroll*.5)
	var tint = [Color("39516b"),Color("754932"),Color("494361")][scene_index]
	draw_texture_rect(VISTAS[scene_index],Rect2(left,0,width,width*809.0/1942),false,Color("dcdbe2"))
	draw_rect(Rect2(0,GROUND,1920,240),tint.darkened(.42))
	halo(960-scroll*310,GROUND,3100,230,tint.lightened(.35)*Color(1,1,1,.45))
	halo(970+sin(time*.19)*145-scroll*210,710,2140,310,Color(1,.95,.94,.15))
	for i in 68:
		var depth = i%4
		var x = fposmod(i*357.1-scroll*(200+depth*95)+sin(i+time*.44)*50,2040)-60
		var y = fposmod(i*93.7+time*(14+depth*8),940)-45
		var color = Color("ffda87") if scene_index == 1 else Color("fff9ed")
		color.a = .48+.29*sin(i+time*.7)
		if depth == 3:
			halo(x,y,36,36,color*Color(1,1,1,.38))
		draw_circle(Vector2(x,y),1+depth*.8,color)
	if scene_index == 2:
		draw_rect(Rect2(0,0,1920,1080),Color(.055,.045,.13,.39))
	elif scene_index == 0:
		draw_rect(Rect2(0,0,1920,1080),Color(.025,.055,.12,.51))
	if preview >= 0:
		caption("←  →   둘러보기       2  3  4   배경 전환       1   게임 복귀",960,1022,23,Color("d8d6df"))

func _draw():
	if preview >= 0:
		actor.visible = false
		draw_vista(preview,pan,preview_time)
		return
	draw_texture_rect(SKY,Rect2(-124-minf(camera*.08,506),-5,2550,1080),false,Color("d8d9e1"))
	halo(840+sin(clock*.18)*180,695,2330,360,Color(1,.98,.91,.49))
	# Keep the near trees at the ends of the walk, clear of the central skyline.
	var edge = TREES.get_width()*.24
	for side in [0,1]:
		var src = Rect2(side*(TREES.get_width()-edge),0,edge,TREES.get_height())
		var dst = Rect2(-48+side*5650-camera*.65,468,222,380)
		var tint = Color("babec3cb")
		var clear = Color(tint,0)
		var points = PackedVector2Array()
		var uv = PackedVector2Array()
		for v in [Vector2.ZERO,Vector2.RIGHT,Vector2(1,.28),Vector2(0,.28)]:
			points.append(dst.position+dst.size*v)
			uv.append((src.position+src.size*v)/TREES.get_size())
		draw_polygon(points,PackedColorArray([clear,clear,tint,tint]),uv,TREES)
		draw_texture_rect_region(TREES,Rect2(points[3],dst.size*Vector2(1,.72)),
			Rect2(uv[3]*TREES.get_size(),src.size*Vector2(1,.72)),tint)
	draw_rect(Rect2(0,0,1920,1080),Color(.012,.045,.095,.64))
	draw_mist()
	# Distant haze is occluded by solid terrain, visible through holes and arches.
	for i in 5:
		var drift_x = fposmod(i*640-camera*.34+clock*19,3200)-640
		halo(drift_x,935+38*sin(i*3.2+clock*.25),1260,535,Color(.55,.73,.74,.23))
	halo(hero-camera,surface_y(hero)-110,610,440,Color(.72,.85,.75,.21))
	puzzle()
	draw_crossing()
	lamp(START_LAMP,saved or blink<.32)
	mirror_puzzle()
	checkpoint_lantern(LAMP_X,saved and blink<.32)
	lamp(END+75,done)
	draw_friend()
	draw_hero()
	draw_meadows(true)
	if landing > 0:
		var age = 1-landing/.32
		for i in 12:
			var offset = (1 if i%2 else -1)*(14+age*(32+i*5))
			var rise = sin(age*PI)*(9+i%5*6)
			draw_circle(Vector2(impact_x-camera+offset*ACTOR_SCALE,surface_y(impact_x)-rise*ACTOR_SCALE),(2+i%3)*ACTOR_SCALE,Color(1,.91,.73,.7*(1-age)))
	for i in 72:
		var k = i%4
		var x = fposmod(i*357.1-camera*(.25+k*.32)-clock*(12+k*4)+34*sin(clock*.7+i),2040)-60
		var y = fposmod(i*93.7+clock*(14+k*8),1190)-56
		if i%3 == 0:
			draw_set_transform(Vector2(x,y),sin(clock+i)*2,Vector2(1,.48))
			draw_circle(Vector2.ZERO,5+k,Color(1,.75,.79,.68))
			draw_set_transform(Vector2.ZERO)
		else:
			halo(x,y,42,42,Color(1,.96,.72,.24))
			draw_circle(Vector2(x,y),1+k,Color(1,.99,.87,.59+.32*sin(clock+i)))
	halo(960,1110,2700,470,Color(.02,.06,.09,.8))
	var msg = ""
	if on_rope(hero):
		var remaining = clampf(1-balance_time/BALANCE_LIMIT,0,1)
		draw_rect(Rect2(865,989,190,5),Color("172526"))
		draw_rect(Rect2(865,989,190*remaining,5),Color("dfb477"))
	if hero >= END and not friend_crossed:
		msg = "친구가 건너오는 중"
	if absf(hero-resting_at)<200 and warmth<1:
		msg = "잠시 숨을 고르자"
	elif done:
		msg = ""
	caption(msg,960,968,31,Color("efeada"))

func baked_texture(path:String) -> ImageTexture:
	var image := Image.new()
	image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
	return ImageTexture.create_from_image(image)

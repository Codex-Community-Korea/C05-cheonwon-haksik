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
const INK = Color("111b20")
const GROUND = 844
const GAP = 2130.0
const BOX_START = 2510.0
const BEAM_X = 2870.0
const LAMP_X = 3310.0
const ACTOR_SCALE = .59
const PROP_SCALE = .62
const FOLLOW_GAP = 91.0
const BOTTLE_STOP = 83*ACTOR_SCALE+13*PROP_SCALE
const BOX_STOP = 81*ACTOR_SCALE+70*PROP_SCALE
const GAP_RADIUS = 61*PROP_SCALE
const LAMP_SCALE = .78*PROP_SCALE
const MIRROR_Y = GROUND-420*LAMP_SCALE
const END = 3180.0
var box := BOX_START
var reflected := false
var held := false
var gate := 0.0
var hero := 340.0
var carrying_lantern := false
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
var altitude := 0.0
var lift := 0.0
var jump_buffer := 0.0
var windup := 0.0
var landing := 0.0
var impact_x := 0.0
var friend_assist := 0.0
var friend_rig = preload("res://motion.gd").new()
var effort := 0.0
var friend_stride := 0.0
var friend_motion := 0.0
var friend_face := 1.0
var font := SystemFont.new()
var glow := GradientTexture2D.new()

const HERO_IDLE = preload("res://assets/characters/hero-idle.png")
const JACKET = preload("res://assets/characters/jacket.png")
const BODY_RECT = Rect2(256,8,400,690)
const UPPER_RECT = Rect2(1024,76,236,590)
const LOWER_RECT = Rect2(1650,160,198,515)
const Motion = preload("res://motion.gd")
var motion = Motion.new()
var actor := Sprite2D.new()
var key_white := ShaderMaterial.new()

func _ready():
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
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(.5,.5)
	glow.fill_to = Vector2(1,.5)
	glow.width = 256
	glow.height = 256
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0,.22,.55,1])
	glow.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.58),Color(1,1,1,.2),Color.TRANSPARENT])

func chime(hz:float):
	var sound = AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	var bytes = PackedByteArray()
	bytes.resize(44100)
	for i in 22050:
		var t = i/22050.0
		var a = TAU*t*hz
		bytes.encode_s16(i*2,int(4300*minf(t*100,1)*exp(-6*t)*(sin(a)+.42*sin(a*1.5)+.16*sin(a*3))))
	sound.data = bytes
	var player = AudioStreamPlayer.new()
	add_child(player)
	player.stream = sound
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
			jump_buffer = .13
		elif event.keycode == KEY_R and preview < 0:
			if done:
				get_tree().reload_current_scene()
			else:
				reset_checkpoint()
		elif event.keycode == KEY_F11:
			var full = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)

func reset_checkpoint():
	altitude = 0
	lift = 0
	jump_buffer = 0
	windup = 0
	landing = 0
	friend_assist = 0
	friend_rig = Motion.new()
	effort = 0
	push = false
	motion = Motion.new()
	friend_motion = 0
	friend_face = 1
	hero = 810 if met else 340
	friend_x = hero-FOLLOW_GAP if met else 870
	bottle = 1640
	box = BOX_START
	reflected = false
	gate = 0
	push = false
	speed = 0
	face = 1
	fall = 0
	filled = false
	blink = .65
	camera = maxf(hero-840,0)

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
			lift = 850
	elif jump_buffer > 0 and altitude == 0 and not push:
		windup = .075
		jump_buffer = 0
		landing = 0
	jump_buffer = maxf(0,jump_buffer-dt)
	if altitude > 0 or lift > 0:
		lift -= dt*(2050 if lift > 0 else 2540)
		altitude = maxf(0,altitude+lift*dt)
		if altitude == 0:
			lift = 0
			landing = .32
			impact_x = hero

func step(dt:float,axis:float,action:bool,walking:=false):
	var pressed = action and not held
	held = action
	clock += dt
	blink = maxf(0,blink-dt)
	if not done:
		advance_jump(dt)
	else:
		landing = maxf(0,landing-dt)
	var grounded = altitude == 0 and windup == 0
	push = false
	if not done:
		var prev = hero
		speed = move_toward(speed,axis*(136 if walking else 350),dt*(2600 if grounded else 1550))
		if axis != 0:
			face = signf(axis)
		hero = maxf(110,hero+dt*speed)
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
			fall = minf(1,fall+dt*2.4)
			if fall < 1:
				hero = minf(hero,GAP-BOTTLE_STOP)
			if box < BEAM_X and hero >= box-BOX_STOP:
				push = action and axis > 0 and grounded
				if push:
					box = minf(BEAM_X,box+dt*150*smoothstep(.2,.85,effort))
					if box == BEAM_X:
						chime(440)
				hero = box-BOX_STOP
			elif box == BEAM_X and not reflected:
				hero = minf(hero,box-BOX_STOP)
				if hero >= box-165*ACTOR_SCALE and pressed and grounded:
					reflected = true
					chime(659)
			if reflected:
				gate = minf(1,gate+dt*2)
				if gate < 1:
					hero = minf(hero,box-BOX_STOP)
			hero = minf(END,hero)
			if hero >= END and grounded:
				done = true
				chime(784)
		motion.advance(dt,absf(hero-prev),speed,push,altitude>0)
		var old_friend = friend_x
		if met and push:
			friend_x = move_toward(friend_x,hero-48,dt*440)
		elif met:
			# Wait as the player turns back and passes, then follow from behind.
			var gap = hero-friend_x
			if absf(gap)>FOLLOW_GAP and (hero-prev)*gap>0:
				friend_x = move_toward(friend_x,hero-signf(gap)*FOLLOW_GAP,dt*400)
		if old_friend != friend_x:
			friend_face = signf(friend_x-old_friend)
		elif met and absf(hero-friend_x)>12:
			friend_face = signf(hero-friend_x)
		friend_rig.advance(dt,absf(friend_x-old_friend),0,push,false)
		friend_assist = move_toward(friend_assist,1 if push else 0,dt*7)
		friend_stride += absf(friend_x-old_friend)*.045
		friend_motion = move_toward(friend_motion,1 if old_friend != friend_x else 0,dt*10)
	else:
		motion.advance(dt,0,0,false,false)
	effort = move_toward(effort,1 if push else 0,dt*7)
	camera = lerpf(camera,clampf(hero-840,0,END-1500),1-exp(-dt*5))
	queue_redraw()

func halo(x,y,w,h,color):
	draw_texture_rect(glow,Rect2(x-w*.5,y-h*.5,w,h),false,color)

func line(a,b,width,col=INK):
	draw_line(a,b,col,width,true)
	draw_circle(a,width*.5,col)
	draw_circle(b,width*.5,col)

# The torso always uses the same local dimensions. Only sleeve length
# follows the distance between projected shoulder, elbow and wrist.
func garment(root:Transform2D, anchor:Vector2, angle:float, dst:Rect2, src:Rect2, tint:=Color.WHITE):
	draw_set_transform_matrix(root*Transform2D(angle,anchor))
	draw_texture_rect_region(JACKET,dst,src,tint)

func sleeve(root,shoulder,elbow,wrist,front,pocket):
	var tint = Color.WHITE if front else Color("b9b0b0")
	var upper = elbow-shoulder
	var lower = wrist-elbow
	draw_set_transform_matrix(root)
	if pocket < .8:
		var hand = wrist+lower.normalized()*8*(1-pocket)
		line(wrist,hand,10,Color("171619"))
	garment(root,shoulder,upper.angle()-PI/2,Rect2(-11,-9,22,upper.length()+17),UPPER_RECT,tint)
	garment(root,elbow,lower.angle()-PI/2,Rect2(-10,-8,20,lower.length()+10),LOWER_RECT,tint)

func draw_hero():
	var p = motion.pose(clock,effort,windup,landing,altitude,lift)
	var origin = Vector2(hero-camera,GROUND-altitude*ACTOR_SCALE)
	var scale_xy = Vector2(face,1)*ACTOR_SCALE
	halo(origin.x,GROUND,(144+altitude*.32)*ACTOR_SCALE,17*ACTOR_SCALE,Color(0,0,0,.58-altitude*.0024))
	actor.visible = true
	actor.material = key_white
	actor.texture = HERO_IDLE
	var root = Transform2D(0,scale_xy,0,origin)
	draw_set_transform_matrix(root)
	var hip = p[0]
	var brace = smoothstep(0,1,effort)
	var tilt = clampf((p[7].x-hip.x)*.006,-.1,.18)+brace*.14
	var neck = hip+Vector2(0,-57).rotated(tilt)
	var jump = 1.0 if altitude>0 or windup>0 else landing/.32
	var pocket = (1-motion.weight)*(1-brace)*(1-jump)
	for leg in [1,4]:
		var shade = Color("141417") if leg==1 else Color("29282b")
		var ankle = p[leg+1]
		var toe = p[leg+2]
		if altitude == 0:
			ankle.y = minf(ankle.y,-7)
			toe.y = minf(toe.y,-4)
		line(hip,p[leg],19,shade)
		line(p[leg],ankle,15,shade)
		line(ankle,toe,9,Color("121115"))
		line(toe,toe+(toe-ankle).normalized()*4,7,Color("121115"))

	var reach = 73.0 if fall<1 else 71.0
	for arm in [8,11]:
		var front = arm==11
		var shoulder = neck+Vector2(-9 if front else 6,11).rotated(tilt)
		var elbow = shoulder+(p[arm+1]-p[arm])*.86
		var wrist = elbow+(p[arm+2]-p[arm+1])*.9
		elbow = elbow.lerp(hip+Vector2(-17 if front else 10,-19),pocket)
		wrist = wrist.lerp(hip+Vector2(6 if front else 19,-9),pocket)
		elbow = elbow.lerp(Vector2(reach*.64,hip.y-26 if arm==8 else hip.y-19),brace)
		wrist = wrist.lerp(Vector2(reach,-99 if arm==8 else -91),brace)
		if carrying_lantern and front:
			elbow = Vector2(9,hip.y-8)
			wrist = Vector2(41,-89)
			sleeve(root,shoulder,elbow,wrist,true,0)
		else:
			sleeve(root,shoulder,elbow,wrist,front,pocket)
		if not front:
			garment(root,hip,tilt,Rect2(-21,-63,42,69),BODY_RECT)
	draw_set_transform(Vector2.ZERO)
	actor.region_rect = Rect2(508,218,248,212)
	actor.offset = Vector2(-99,-210)
	actor.scale = scale_xy*.19
	actor.position = origin+(neck+Vector2(0,2))*scale_xy
	actor.rotation = face*(tilt*.45+sin(motion.phase*TAU*2)*.024*motion.weight)

const FRIEND = preload("res://assets/characters/friend.png")
const FRIEND_ANCHORS = [221,571,923,215,580,928]

func draw_friend():
	if friend_assist > .01:
		draw_assisting_friend()
		return
	var frame = 0
	if friend_motion > .2 and not done:
		frame = [3,4,5,4][int(friend_stride*2/PI)%4]
	var row = 0 if frame < 3 else 1
	var left = [0,400,780][frame%3]
	var src = Rect2(left,row*656,390,656)
	var feet = 606 if row == 0 else 569
	var scale_px = ACTOR_SCALE*172.0/(544 if row == 0 else 520)
	var direction = friend_face
	halo(friend_x-camera,GROUND,144*ACTOR_SCALE,17*ACTOR_SCALE,Color(0,0,0,.58))
	if not met:
		draw_phone_pose()
		return
	draw_set_transform(Vector2(friend_x-camera,GROUND),0,Vector2(direction,1)*scale_px)
	var dst = Rect2(left-FRIEND_ANCHORS[frame],-feet,390,656)
	draw_texture_rect_region(FRIEND,dst,src,Color.BLACK)
	draw_set_transform(Vector2.ZERO)

func draw_assisting_friend():
	var p = friend_rig.pose(clock,friend_assist,0,0,0,0)
	var hip = p[0]
	var neck = hip+Vector2(26,-54)
	draw_set_transform(Vector2(friend_x-camera,GROUND),0,Vector2.ONE*ACTOR_SCALE)
	for leg in [1,4]:
		line(hip,p[leg],17,Color.BLACK)
		line(p[leg],p[leg+1],13,Color.BLACK)
		line(p[leg+1],p[leg+2],9,Color.BLACK)
	line(hip,neck,29,Color.BLACK)
	draw_texture_rect_region(FRIEND,Rect2(neck+Vector2(-14,-37),Vector2(34,39)),Rect2(160,50,175,115),Color.BLACK)
	var hand = Vector2((hero-friend_x)/ACTOR_SCALE-17,-88)
	for offset in [-5,5]:
		var elbow = neck.lerp(hand,.52)+Vector2(0,15+offset)
		line(neck+Vector2(0,8),elbow,12,Color.BLACK)
		line(elbow,hand+Vector2(0,offset),10,Color.BLACK)
	draw_set_transform(Vector2.ZERO)

func draw_phone_pose(lean := 0.0):
	var base = Vector2(friend_x-camera,GROUND)
	var flip = Vector2(-1,1)*ACTOR_SCALE
	var unit = 172.0/544
	var nod = sin(clock*1.6)
	var pose = Transform2D(lean,base).scaled_local(flip)
	draw_set_transform_matrix(pose.scaled_local(Vector2.ONE*unit))
	draw_texture_rect_region(FRIEND,Rect2(-61,-456,140,456),Rect2(160,150,140,456),Color.BLACK)
	var neck = Vector2(1,-141)
	draw_set_transform_matrix(pose)
	line(Vector2(0,-125),Vector2(2,-149),13,Color.BLACK)
	draw_set_transform_matrix(pose*Transform2D(.38+nod*.035,neck).scaled_local(Vector2.ONE*unit))
	draw_texture_rect_region(FRIEND,Rect2(-61,-109,175,115),Rect2(160,50,175,115),Color.BLACK)
	draw_set_transform_matrix(pose)
	var phone = Vector2(40,-116+nod*1.4)
	line(Vector2(0,-132),Vector2(9,-99),13,Color.BLACK)
	line(Vector2(9,-99),phone+Vector2(-4,6),10,Color.BLACK)
	halo(phone.x,phone.y,78,73,Color(.7,.95,1,.43))
	line(phone+Vector2(-4,9),phone+Vector2(4,-10),7,Color.BLACK)
	line(phone+Vector2(-6,5),phone+Vector2(0,-9),3,Color("d4f6ff"))
	line(Vector2(25,-105),phone+Vector2(-7,1+sin(clock*5)*3),4,Color.BLACK)
	draw_set_transform(Vector2.ZERO)

func lamp(wx,on):
	var x = 0
	draw_set_transform(Vector2(wx-camera,GROUND*(1-LAMP_SCALE)),0,Vector2.ONE*LAMP_SCALE)
	var y = GROUND-390
	var steel = Color.BLACK
	draw_rect(Rect2(x-6,y,12,390),steel)
	draw_rect(Rect2(x-14,GROUND-54,28,54),steel)
	draw_rect(Rect2(x-23,GROUND-12,46,12),steel)
	draw_circle(Vector2(x,y-91),8,steel)
	draw_colored_polygon(PackedVector2Array([Vector2(x-45,y-60),Vector2(x,y-91),Vector2(x+45,y-60)]),steel)
	for s in [-1,1]:
		line(Vector2(x+s*32,y-60),Vector2(x+s*19,y),6,steel)
	line(Vector2(x-23,y),Vector2(x+23,y),9,steel)
	if on:
		halo(x,y-29,530,530,Color(1,.87,.52,.55))
		halo(x,y-29,180,180,Color(1,.96,.71,.95))
		halo(x,GROUND,490,78,Color(1,.91,.65,.38))
		draw_circle(Vector2(x,y-30),19,Color("fffde0"))
	draw_set_transform(Vector2.ZERO)

func path_segment(left,right):
	var w = right-left
	draw_rect(Rect2(left-camera,GROUND,w,240),Color("142b2b"))
	draw_rect(Rect2(left-camera,GROUND,w,13),Color("304b40"))
	for i in range(int(left)+10,int(right)-14,8):
		var p = Vector2(i-camera,GROUND)
		draw_line(p,p+Vector2(sin(i)*6,-7+sin(i*12)*7),Color("253d37"),2)

func puzzle():
	var x = GAP-camera
	draw_rect(Rect2(x-GAP_RADIUS,GROUND,2*GAP_RADIUS,240),Color("080f15"))
	path_segment(-50,GAP-GAP_RADIUS)
	path_segment(GAP+GAP_RADIUS,4200)
	var height = .76*PROP_SCALE
	draw_set_transform(Vector2(bottle-camera,GROUND+fall*172*height),0,Vector2((1+fall)*PROP_SCALE,height))
	draw_rect(Rect2(-32,-105,64,105),Color.BLACK)
	draw_circle(Vector2(0,-105),32,Color.BLACK)
	draw_rect(Rect2(-13,-161,26,56),Color.BLACK)
	draw_rect(Rect2(-17,-172,34,14),Color.BLACK)
	draw_set_transform(Vector2.ZERO)

func mirror_puzzle():
	var x = box-camera
	var source = BEAM_X-camera
	var center = Vector2(0,-420*.78)
	var black = Color.BLACK
	var light = Color("fffde0")
	var beam_end = Vector2(source,MIRROR_Y if box == BEAM_X else GROUND)
	var rays = PackedVector2Array([Vector2(source,0),beam_end])
	if box == BEAM_X:
		rays.append(Vector2(LAMP_X-camera if reflected else x-480,MIRROR_Y))
	draw_polyline(rays,Color(1,.95,.7,.22),30,true)
	draw_polyline(rays,light,6,true)
	halo(beam_end.x,beam_end.y,180,180,Color(1,.97,.73,.85))
	# The mirror stays on its stand while the crate sinks into the path.
	draw_set_transform(Vector2(x,GROUND),0,Vector2.ONE*PROP_SCALE)
	draw_rect(Rect2(-5,center.y,10,-center.y),black)
	var offset = Vector2(52,52 if reflected else -52)
	line(center-offset,center+offset,15,black)
	draw_circle(center,13,black)
	draw_rect(Rect2((source-x)/PROP_SCALE-85,0,170,10),black)
	var top = -130*(1-gate)
	draw_rect(Rect2(-70,top,140,130),black)
	for side in [-1,1]:
		draw_rect(Rect2(-77,top+12 if side == -1 else top+102,154,16),black)
	draw_set_transform(Vector2.ZERO)
	if box == BEAM_X and not reflected:
		caption("E  ↻",x,MIRROR_Y-85,32,black)

func caption(msg,x,y,size,color):
	var w = font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	draw_string(font,Vector2(x-w/2,y),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func draw_vista():
	var width = [2112,2448,2352][preview]
	var left = (1920-width)*(.5+pan*.5)
	var tint = [Color("39516b"),Color("754932"),Color("494361")][preview]
	draw_texture_rect(VISTAS[preview],Rect2(left,0,width,width*809.0/1942),false,Color("dcdbe2"))
	draw_rect(Rect2(0,GROUND,1920,240),tint.darkened(.42))
	halo(960-pan*310,GROUND,3100,230,tint.lightened(.35)*Color(1,1,1,.45))
	halo(970+sin(preview_time*.19)*145-pan*210,710,2140,310,Color(1,.95,.94,.15))
	for i in 68:
		var depth = i%4
		var x = fposmod(i*357.1-pan*(200+depth*95)+sin(i+preview_time*.44)*50,2040)-60
		var y = fposmod(i*93.7+preview_time*(14+depth*8),940)-45
		var color = Color("ffda87") if preview == 1 else Color("fff9ed")
		color.a = .48+.29*sin(i+preview_time*.7)
		if depth == 3:
			halo(x,y,36,36,color*Color(1,1,1,.38))
		draw_circle(Vector2(x,y),1+depth*.8,color)
	var title = ["2학년    여름의 열람실","3학년    가을의 연구실","4학년    겨울의 서울"][preview]
	caption(title,960,958,34,Color("fff7ea"))
	caption("←  →   둘러보기       2  3  4   배경 전환       1   게임 복귀",960,1022,23,Color("d8d6df"))

func _draw():
	if preview >= 0:
		actor.visible = false
		draw_vista()
		return
	draw_texture_rect(SKY,Rect2(-124-camera*.215,-5,2550,1080),false,Color("d8d9e1"))
	halo(840+sin(clock*.18)*180,695,2330,360,Color(1,.98,.91,.49))
	# Keep the near trees at the ends of the walk, clear of the central skyline.
	var edge = TREES.get_width()*.24
	for side in [0,1]:
		var src = Rect2(side*(TREES.get_width()-edge),0,edge,TREES.get_height())
		var dst = Rect2(-48+side*3166-camera*.65,468,222,380)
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
	puzzle()
	lamp(212,met or blink<.32)
	lamp(977,met and blink<.32)
	mirror_puzzle()
	lamp(LAMP_X,reflected)
	draw_friend()
	draw_hero()
	if landing > 0:
		var age = 1-landing/.32
		for i in 12:
			var offset = (1 if i%2 else -1)*(14+age*(32+i*5))
			var rise = sin(age*PI)*(9+i%5*6)
			draw_circle(Vector2(impact_x-camera+offset*ACTOR_SCALE,GROUND-rise*ACTOR_SCALE),(2+i%3)*ACTOR_SCALE,Color(1,.91,.73,.7*(1-age)))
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
	if hero > 1250 and not filled:
		msg = "E  +  →    길게 눌러 병 밀기"
	if filled and fall == 1:
		if box < BEAM_X and hero > BOX_START-300:
			msg = "E  +  →    상자를 빛 아래까지 밀기"
		elif box == BEAM_X and not reflected and hero >= box-165*ACTOR_SCALE:
			msg = "E를 놓았다가 다시 눌러 거울 돌리기"
	if done:
		msg = "봄을 지나, 열람실로     ·     R   다시 시작"
	caption(msg,960,968,31,Color("efeada"))
	caption("첫 번째 봄     /     1학년",960,1026,21,Color("9ab5ac"))

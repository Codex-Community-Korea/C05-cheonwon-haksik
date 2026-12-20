extends Node2D

const SKY = preload("res://assets/backgrounds/01-campus.png")
const TREES = preload("res://assets/backgrounds/near1.png")
const INK = Color("111b20")
const GROUND = 844
const GAP = 2130.0
const BOX_START = 2510.0
const BEAM_X = 2870.0
const LAMP_X = 3310.0
const MIRROR_Y = GROUND-420
const END = 3180.0
var box := BOX_START
var reflected := false
var held := false
var gate := 0.0
var hero := 340.0
var friend_x := 855.0
var bottle := 1640.0
var camera := 0.0
var stride := 0.0
var face := 1.0
var speed := 0.0
var clock := 0.0
var met := false
var filled := false
var done := false
var fall := 0.0
var blink := 0.0
var push := false
var font := SystemFont.new()
var glow := GradientTexture2D.new()

func _ready():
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
		if event.keycode == KEY_R:
			if done:
				get_tree().reload_current_scene()
			else:
				reset_checkpoint()
		elif event.keycode == KEY_F11:
			var full = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)

func reset_checkpoint():
	hero = 810 if met else 340
	friend_x = 960 if met else 855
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
	camera = maxf(hero-650,0)

func _physics_process(dt):
	var axis = Input.get_axis("ui_left","ui_right")
	step(dt,axis,Input.is_key_pressed(KEY_E))

func step(dt:float,axis:float,action:bool):
	var pressed = action and not held
	held = action
	clock += dt
	blink = maxf(0,blink-dt)
	push = false
	if not done:
		var prev = hero
		speed = move_toward(speed,axis*350,dt*2600)
		if axis != 0:
			face = signf(axis)
		hero = maxf(110,hero+dt*speed)
		if not met:
			hero = minf(hero,785)
			if hero >= 690 and action:
				met = true
				chime(523)
		if not filled and hero >= bottle-82:
			push = action and axis > 0
			if push:
				bottle = minf(GAP,bottle+dt*174)
			hero = bottle-82
			if bottle >= GAP:
				filled = true
				chime(392)
		if filled:
			fall = minf(1,fall+dt*2.4)
			if fall < 1:
				hero = minf(hero,GAP-82)
			if box < BEAM_X and hero >= box-112:
				push = action and axis > 0
				if push:
					box = minf(BEAM_X,box+dt*150)
					if box == BEAM_X:
						chime(440)
				hero = box-112
			elif box == BEAM_X and not reflected:
				hero = minf(hero,box-112)
				if hero >= box-165 and pressed:
					reflected = true
					chime(659)
			if reflected:
				gate = minf(1,gate+dt*2)
				if gate < 1:
					hero = minf(hero,box-112)
			if hero >= END:
				done = true
				chime(784)
		stride += absf(hero-prev)*.048
		if absf(hero-prev)<.1:
			stride = lerpf(stride,roundf(stride/PI)*PI,dt*12)
		if met:
			var goal = maxf(965,hero+172)
			if hero < GAP+130:
				goal = minf(goal,1430) if hero < 1450 else hero-130
			if filled and gate < 1:
				goal = hero-135
			friend_x = move_toward(friend_x,goal,dt*430)
	camera = lerpf(camera,clampf(hero-645,0,2110),1-exp(-dt*5))
	queue_redraw()

func halo(x,y,w,h,color):
	draw_texture_rect(glow,Rect2(x-w*.5,y-h*.5,w,h),false,color)

func line(a,b,width,col=INK):
	draw_line(a,b,col,width,true)
	draw_circle(a,width*.5,col)
	draw_circle(b,width*.5,col)

func figure(px,friend):
	var wave = friend and not met
	var gait = 0.0 if wave or done else sin(stride+(.6 if friend else 0.0))
	var lean = 9 if push and not friend else 0
	var bob = absf(gait)*4+sin(clock*3)*1.6
	var col = INK if not friend else Color("344648") if met else Color("1e3031")
	if friend and done:
		col = Color("607367")
	draw_set_transform(Vector2(px-camera,GROUND),0,Vector2(-1 if wave else 1 if friend else face,1))
	halo(0,0,144,17,Color(0,0,0,.58))
	for side in [-1,1]:
		var foot = Vector2(side*gait*23,-6-maxf(0,side*cos(stride))*absf(gait)*10)
		var knee = Vector2(4+foot.x*.55,-35)
		line(Vector2(side*6,-65+bob),knee,18,col)
		line(knee,foot,14,col)
		line(foot,foot+Vector2(10,1),10,col)
	var neck = Vector2(lean,-112+bob)
	line(Vector2(0,-69+bob),neck,40,col)
	line(neck+Vector2(-18,8),Vector2(-21,-76+bob),21,col)
	var head = neck+Vector2(3,-28)
	draw_circle(head,23,col)
	draw_circle(head+Vector2(-4,-6),24,col)
	draw_circle(head+Vector2(21,2),4,col)
	if friend:
		draw_circle(head+Vector2(-22,-13),12,col)
		line(head+Vector2(-17,-10),head+Vector2(-33,21),13,col)
	else:
		for j in 5:
			line(head+Vector2(-16+j*8,-17),head+Vector2(-21+j*9,-25-j%2*4),6,col)
		line(neck+Vector2(-14,-1),neck+Vector2(14,1),6,Color("873d47"))
		line(neck+Vector2(-14,0),neck+Vector2(-46,7+sin(clock*5)*4),7,Color("873d47"))
	var elbow = neck+Vector2(-gait*13,27)
	var hand = neck+Vector2(-gait*32+6,48)
	if wave:
		elbow = neck+Vector2(36,-12)
		hand = elbow+Vector2(sin(clock*6)*10,-34)
	elif push and not friend:
		elbow = neck+Vector2(21,9)
		hand = neck+Vector2(43,12)
	line(neck,elbow,18,col)
	line(elbow,hand,14,col)
	line(hand,hand.lerp(elbow,.2),4,col.lightened(.32))
	draw_set_transform(Vector2.ZERO)

func lamp(wx,on):
	var x = wx-camera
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

func path_segment(left,right):
	var w = right-left
	draw_rect(Rect2(left-camera,GROUND,w,240),Color("142b2b"))
	draw_rect(Rect2(left-camera,GROUND,w,13),Color("304b40"))
	for i in range(int(left)+10,int(right)-14,8):
		var p = Vector2(i-camera,GROUND)
		draw_line(p,p+Vector2(sin(i)*6,-7+sin(i*12)*7),Color("253d37"),2)

func puzzle():
	var x = GAP-camera
	draw_rect(Rect2(x-61,GROUND,122,240),Color("080f15"))
	path_segment(-50,GAP-61)
	path_segment(GAP+61,4200)
	draw_set_transform(Vector2(bottle-camera,GROUND+fall*172),0,Vector2(1+fall,1))
	draw_rect(Rect2(-32,-105,64,105),Color.BLACK)
	draw_circle(Vector2(0,-105),32,Color.BLACK)
	draw_rect(Rect2(-13,-161,26,56),Color.BLACK)
	draw_rect(Rect2(-17,-172,34,14),Color.BLACK)
	draw_set_transform(Vector2.ZERO)

func mirror_puzzle():
	var x = box-camera
	var source = BEAM_X-camera
	var center = Vector2(x,MIRROR_Y)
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
	draw_rect(Rect2(x-5,MIRROR_Y,10,420),black)
	var offset = Vector2(52,52 if reflected else -52)
	line(center-offset,center+offset,15,black)
	draw_circle(center,13,black)
	draw_rect(Rect2(source-85,GROUND,170,10),black)
	var top = GROUND-130*(1-gate)
	draw_rect(Rect2(x-70,top,140,130),black)
	for side in [-1,1]:
		draw_rect(Rect2(x-77,top+12 if side == -1 else top+102,154,16),black)
	if box == BEAM_X and not reflected:
		caption("E  ↻",x,MIRROR_Y-85,32,black)

func caption(msg,x,y,size,color):
	var w = font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	draw_string(font,Vector2(x-w/2,y),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _draw():
	draw_texture_rect(SKY,Rect2(-124-camera*.215,-5,2550,1080),false,Color("d8d9e1"))
	halo(840+sin(clock*.18)*180,695,2330,360,Color(1,.98,.91,.49))
	for i in 3:
		draw_texture_rect(TREES,Rect2(-175-camera*.65+i*2260,-74,2260,923),false,Color("c6c4ce"))
	puzzle()
	lamp(212,met or blink<.32)
	lamp(895,met and blink<.32)
	mirror_puzzle()
	lamp(LAMP_X,reflected)
	figure(friend_x,true)
	figure(hero,false)
	for i in 124:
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
	var msg = "←   →    걸어가기"
	if not met and hero >= 650:
		msg = "E    친구에게 인사하기"
	elif met:
		msg = "E  +  →    길게 눌러 병 밀기" if hero > 1250 and not filled else "→    다음 가로등까지"
	if filled and fall == 1:
		if box < BEAM_X:
			msg = "E  +  →    상자를 빛 아래까지 밀기"
		elif not reflected:
			msg = "E를 놓았다가 다시 눌러 거울 돌리기" if hero >= box-165 else "→    거울 가까이 가기"
		else:
			msg = "→    불이 켜진 가로등으로"
	if done:
		msg = "봄을 지나, 열람실로     ·     R   다시 시작"
	caption(msg,960,968,31,Color("efeada"))
	caption("첫 번째 봄     /     1학년",960,1026,21,Color("9ab5ac"))
	if not met:
		halo(friend_x-camera-18,GROUND-240,194,89,Color(1,1,.94,.95))
		caption("여기야!",friend_x-camera-18,GROUND-228,30,INK)

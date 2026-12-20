extends "res://spring.gd"

const LIBRARY_WIDTH = 5550.0
const DESK_LAMP = 2670.0
const CHASMS = [Vector2(900,2260), Vector2(3110,4650)]
const FLIGHT_SECONDS = [5.2,6.4]
var flight := -1
var flight_time := 0.0
var board_from := 0.0
var friend_from := 0.0
var paper_height := 0.0
var bank := 0.0
var library_saved := false
var delivered := 0
var sparks := 0.0

func reset_library():
	flight = -1
	paper_height = 0
	bank = 0
	surf = 0
	sparks = 0
	library_saved = false
	delivered = 0

func dock(index:int) -> float:
	return CHASMS[index].x-100

func library_floor(wx:float) -> float:
	if flight >= 0 and (wx == hero or wx == friend_x):
		return GROUND-paper_height+(wx-hero+45)*bank
	return GROUND

func board_sheet(index:int):
	flight = index
	flight_time = 0
	board_from = hero
	friend_from = friend_x
	face = 1
	friend_face = 1
	speed = 0
	slide_left = 0
	landing = 0
	chime(587)

func hover_offset(index:int) -> Vector2:
	var time = clock+index*2.3
	return Vector2(10*sin(time*1.45),-30-7*sin(time*2.1)-2*sin(time*4.3))

func hover_bank(index:int) -> float:
	return .075*sin(clock*2.1+index*4.83+.9)

func ride_sheet(dt:float,pressed:bool):
	flight_time += dt
	var board = smoothstep(0,.45,flight_time)
	var t = clampf((flight_time-.45)/FLIGHT_SECONDS[flight],0,1)
	var travel = t*t*(3.-2.*t)
	var wave = sin(t*PI)
	var lift_height = 185.+65.*flight+62.*sin(t*TAU*(1+flight))
	var end:float = CHASMS[flight].y+170
	var drift = hover_offset(flight)
	hero = lerpf(board_from,lerpf(dock(flight),end,travel)+drift.x,board)
	friend_x = lerpf(friend_from,hero-FOLLOW_GAP,board)
	paper_height = board*(-drift.y+wave*lift_height)+sin(board*PI)*38.
	bank = board*hover_bank(flight)+wave*.14*sin(t*TAU*(2+flight)-1.4)
	surf = board
	friend_motion = move_toward(friend_motion,0,dt*6)
	motion.advance(dt,0,0,false,false)
	jump_buffer = 0
	if not pressed:
		return
	var complete:bool = hero >= CHASMS[flight].y+110
	altitude = (paper_height-45*bank)/ACTOR_SCALE
	friend_air = paper_height+46*bank
	lift = 235
	if complete:
		delivered = flight+1
		sparks = 1
		chime(784)
	flight = -1
	surf = 0
	paper_height = 0
	bank = 0

func library_step(dt:float,pressed:bool) -> bool:
	blink = maxf(0,blink-dt)
	warmth = minf(1,warmth+dt)
	sparks = maxf(0,sparks-dt)
	friend_air = move_toward(friend_air,0,dt*330)
	if dropping > 0:
		dropping += dt
		if dropping > .55:
			dropping = 0
			hero = DESK_LAMP if library_saved else START_HERO
			friend_x = hero-FOLLOW_GAP
			friend_air = 0
			friend_motion = 0
			speed = 0
			landing = 0
			jump_buffer = 0
			face = 1
			friend_face = 1
			delivered = 1 if library_saved else 0
			camera = maxf(0,hero-740)
			blink = .55
		return true
	if flight >= 0:
		ride_sheet(dt,pressed)
		return true
	if pressed and altitude == 0 and windup == 0:
		for i in CHASMS.size():
			if absf(hero-dock(i)) <= 105:
				board_sheet(i)
				return true
	return false

func check_library_floor():
	if altitude > 0:
		return
	for gap in CHASMS:
		if hero > gap.x and hero < gap.y:
			dropping = .001
			windup = 0
			slide_left = 0
			speed = 0
			chime(130)
			return
	if not library_saved and hero >= DESK_LAMP-55:
		library_saved = true
		arrive(DESK_LAMP)

func draw_library():
	draw_loose_pages()
	for wx in [465,2460,2870,4890,5440]:
		draw_study_desk(wx-camera,wx)

	for i in CHASMS.size():
		var gap:Vector2 = CHASMS[i]
		var left = gap.x-camera
		var right = gap.y-camera
		draw_rect(Rect2(left,GROUND,right-left,240),Color("0c1423"))
		for edge in [left,right]:
			halo(edge,GROUND,185,85,Color(.6,.82,1,.35))
			draw_line(Vector2(edge,GROUND),Vector2(edge,1080),Color("536475"),3)
		for j in 11:
			var x = left+65+j*119
			var y = 957+65*sin(clock*.55+j*2.4)
			draw_set_transform(Vector2(x,y),sin(j+clock*.5)*.55)
			draw_rect(Rect2(-24,-15,48,30),Color(.45,.63,.79,.18))
			for row in 4:
				draw_rect(Rect2(-18,-9+row*5,32,2),Color("132134"))
		draw_set_transform(Vector2.ZERO)
		if flight == i and flight_time >= .45:
			draw_sheet(Vector2(hero-45-camera,GROUND-paper_height),bank,true)
		elif i >= delivered:
			var center = Vector2(dock(i)-45-camera,GROUND)+hover_offset(i)
			draw_sheet(center,hover_bank(i),false)
	checkpoint_lantern(DESK_LAMP,library_saved and (blink < .2 or blink > .4))
	if sparks > 0:
		for i in 3:
			var angle = i*TAU/3.+clock*3.
			var pos = Vector2(hero-camera,GROUND-55)+Vector2.from_angle(angle)*(95*sparks)
			halo(pos.x,pos.y,54,54,Color(1,.83,.44,sparks))
			draw_circle(pos,3,Color(1,.95,.75,sparks))

func draw_sheet(center:Vector2,angle:float,riding:bool):
	var docked:bool = not riding or flight_time >= FLIGHT_SECONDS[flight]+.45
	if docked:
		var pulse = .5+.5*sin(clock*4.)
		var tip = center+Vector2(88,0).rotated(atan(angle))
		halo(tip.x,tip.y,95,68,Color(1,.84,.49,.38+.37*pulse))
		draw_circle(tip,3+2*pulse,Color("ffebad"))
	else:
		for i in 18:
			var age = fposmod(clock*1.4+i*.37,1.)
			var mote = center+Vector2(-95-age*215,18+sin(i*7+age*3)*age*52)
			draw_circle(mote,1+i%3,Color(.78,.91,1,.75*(1-age)))
	halo(center.x,center.y,440,145,Color(.69,.87,1,.43))
	draw_set_transform(center,atan(angle))
	var curl = 7*sin(clock*4)
	var page = PackedVector2Array([Vector2(-124,-9+curl),Vector2(-87,0),Vector2(87,0),
		Vector2(124,-12-curl),Vector2(99,43),Vector2(-92,43)])
	draw_colored_polygon(page,Color.BLACK)
	draw_polyline(page,Color("bfd9eb"),1.6,true)
	draw_line(Vector2(-85,7),Vector2(-34,7),Color("c2cbd4"),3)
	for row in 6:
		for col in 12:
			var start = Vector2(-85+col*14,13+row*5)
			draw_line(start,start+Vector2(6+(row*3+col*5)%8,0),Color("84909d"),1.6)
	draw_colored_polygon(PackedVector2Array([Vector2(99,43),Vector2(78,43),Vector2(99,28)]),Color("a1b2be"))
	draw_set_transform(Vector2.ZERO)

func draw_loose_pages():
	for i in 62:
		var depth = (i%3)*.25
		var time = clock*(.52+depth)+i*2.73
		var x = fposmod(i*383-camera*(.4+depth)+time*13,6400)-140
		if x < -100 or x > 2020:
			continue
		var y = 165+(i*137)%548+44*sin(time)+11*sin(time*2.4)
		var size = .45+depth
		var turn = .68+.32*cos(time*1.8)
		draw_set_transform(Vector2(x+32*sin(time*.75),y),.56*sin(time*.83),Vector2(size*turn,size))
		var curl = sin(time*2.2)*6
		var paper = PackedVector2Array([Vector2(-20,-26),Vector2(16,-26+curl),
			Vector2(21,19),Vector2(12,27),Vector2(-16,27-curl)])
		draw_colored_polygon(paper,Color(.73,.83,.92,.23+depth*.35))
		draw_colored_polygon(PackedVector2Array([paper[2],paper[3],Vector2(12,19)]),Color(.87,.91,1,.52))
		for row in 7:
			var start = Vector2(-13+row*.45,-17+row*5)
			draw_line(start,start+Vector2(17+(row*7)%10,curl*.35),Color(.09,.16,.25,.45),1.3)
	draw_set_transform(Vector2.ZERO)

func draw_study_desk(x:float,seed_value:int):
	if x < -180 or x > 2100:
		return
	var wood = Color("1b2c3c")
	var trim = Color("51647a")
	var y = GROUND-88
	halo(x,GROUND-8,310,40,Color(0,0,0,.32))
	for side in [-1,1]:
		draw_rect(Rect2(x+side*92,y,7,77),wood)
	draw_rect(Rect2(x-110,y,225,10),wood)
	draw_line(Vector2(x-110,y),Vector2(x+115,y),trim,2)
	for pile in 2:
		var base = x-101+pile*56
		for j in 3+(seed_value/10+pile*3)%5:
			var offset = Vector2(base+sin(j*7+seed_value)*5,y-8*(j+1))
			draw_rect(Rect2(offset,Vector2(48,8)),wood)
			draw_rect(Rect2(offset+Vector2(3,2),Vector2(45,4)),trim)
	var lamp_base = Vector2(x+65,y)
	var bulb = lamp_base+Vector2(-13,-61)
	draw_line(lamp_base,lamp_base+Vector2(0,-55),wood,5)
	draw_rect(Rect2(x+45,y-5,40,5),wood)
	halo(bulb.x,bulb.y+23,170,120,Color(1,.79,.48,.34))
	draw_colored_polygon(PackedVector2Array([bulb+Vector2(-20,0),bulb+Vector2(20,0),
		bulb+Vector2(48,61),bulb+Vector2(-55,61)]),Color(1,.86,.61,.09))
	draw_rect(Rect2(bulb-Vector2(22,3),Vector2(44,5)),Color("f2d699"))
	draw_colored_polygon(PackedVector2Array([bulb+Vector2(-27,0),bulb+Vector2(-17,-17),
		bulb+Vector2(16,-17),bulb+Vector2(28,0)]),wood)

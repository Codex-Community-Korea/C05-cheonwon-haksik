extends "res://library.gd"

const LAB_WIDTH = 10300.0
const FAN_START = 8200
const WIND_GAP = Vector2(8280,8540)
const SKY_HEIGHT = 330
const CATWALK = 5760
const SKY_BREAKS = [Vector2(6360,6460),Vector2(7060,7170),Vector2(8840,8940)]
const PROFESSOR = Vector2(7430,360)
const PRESS_HALF = 72.0
var throw_time := 0.0
var card_target := Vector2.ZERO
var card_pos := Vector2.ZERO
var card_flying := false
const LAB_SAVE = 2860.0
const LEVERS = [1220.0, 4160.0]
const PRESSES = [2200.0, 3560.0, 4990.0, 5430.0]
const PIT_HALF = 60.0
const DUCT_HALF = 42.0
const ACID_PITS = [780.0, 1810.0, 3220.0, 4610.0]
const DUCTS = [2560.0, 3900.0]
const STEEL = Color("25232a")
const BRASS = Color("996d48")
const AMBER = Color("ffcb75")
var lab_saved := false
var lab_time := 0.0
var lever_pull := 0.0
var lever_index := -1
var lab_flash := 0.0

func lab_floor(x:float) -> float:
	var bench = smoothstep(350,610,x)-smoothstep(1390,1650,x)
	var rise = smoothstep(2960,3130,x)-smoothstep(3660,3830,x)
	var last = smoothstep(4260,4490,x)-smoothstep(5540,5700,x)
	var walkway = smoothstep(CATWALK,6250,x)-smoothstep(7350,7860,x)
	var sky = smoothstep(8450,WIND_GAP.y,x)-smoothstep(9160,9720,x)
	return GROUND-SKY_HEIGHT*sky-72*bench-115*rise-86*last-258*walkway

func reset_lab(retry:bool):
	if not retry:
		lab_saved = false
		lab_time = 0
	throw_time = 0
	card_flying = false
	lever_pull = 0
	lever_index = -1
	lab_flash = 0
	if retry:
		hero = LAB_SAVE if lab_saved else START_HERO
		friend_x = hero-FOLLOW_GAP
		camera = maxf(0,hero-740)
		speed = 0
		face = 1
		altitude = 0
		lift = 0
		slide_left = 0
		jump_buffer = 0
		windup = 0
		landing = 0
		blink = .55

func previous_clearance(i:int,dt:float) -> float:
	return press_clearance(i,-dt)

func press_clearance(i:int,offset:=0.0) -> float:
	var period = 2.55 if i < 2 else 2.15
	var t = fposmod(lab_time+offset+i*.83,period)
	return 170*(1-smoothstep(.65,.92,t)+smoothstep(1.32,1.72,t))

func begin_lab_slide():
	# Let a stopped player duck under the pipe without a running start.
	for x in DUCTS:
		if absf(absf(hero-x)-DUCT_HALF) < 1 and altitude == 0 and windup == 0 and slide_left == 0 and not held and not done:
			slide_direction = signf(x-hero)
			slide_left = SLIDE_DURATION
			return
	begin_slide()

func lab_step(dt:float,before:float,action:bool):
	lab_time += dt
	blink = maxf(0,blink-dt)
	lab_flash = maxf(0,lab_flash-dt)
	follow_slope(before)
	if hero >= LAB_SAVE and not lab_saved:
		lab_saved = true
		arrive(LAB_SAVE)
	var active = -1
	for i in LEVERS.size():
		var x = LEVERS[i]
		if hero >= x-155 and hero <= x+55:
			active = i
			if action and altitude == 0:
				lever_pull = minf(1,lever_pull+dt*.8)
			else:
				lever_pull = maxf(0,lever_pull-dt*2.4)
			if lever_pull < .94 and before <= x-36:
				hero = minf(hero,x-36)
			if hero <= x-36 and before >= x-36 and lever_pull < .94:
				speed = 0
	if active < 0:
		lever_pull = 0
	elif active != lever_index:
		lever_pull = 0
	lever_index = active
	var hit = false
	for x in ACID_PITS:
		if absf(hero-x) < PIT_HALF and altitude == 0:
			hit = true
	for x in DUCTS:
		if absf(hero-x) < DUCT_HALF and slide_left <= .08:
			hero = x-DUCT_HALF if before < x else x+DUCT_HALF
			speed = 0
	for i in PRESSES.size():
		var dx = hero-PRESSES[i]
		var clearance = press_clearance(i)
		if clearance < 100+altitude*ACTOR_SCALE and absf(dx)<PRESS_HALF+14:
			# A runner outside the platen stops at the side. Only a downstroke crushes.
			if absf(before-PRESSES[i]) >= PRESS_HALF-5:
				hero = PRESSES[i]+signf(before-PRESSES[i])*(PRESS_HALF+14)
				speed = 0
			elif clearance < 100 and clearance < previous_clearance(i,dt):
				hit = true
	for gap in SKY_BREAKS:
		if hero > gap.x and hero < gap.y and altitude == 0:
			hit = true
	if hero >= FAN_START and hero <= WIND_GAP.x and altitude*ACTOR_SCALE < 112 and lift <= 850:
		lift = 1910
		landing = 0
		windup = 0
		jump_buffer = 0
		slide_left = 0
	if hero > WIND_GAP.x and hero < WIND_GAP.y and altitude == 0:
		hit = true
	if update_cards(dt):
		hit = true
	if hit:
		reset_lab(true)
		lab_flash = .4
		chime(147)
	return hit

func update_cards(dt:float) -> bool:
	if hero < 5980 or hero > 7420:
		throw_time = 0
		card_flying = false
		return false
	throw_time += dt
	var origin = PROFESSOR+Vector2(-52,-70)
	if throw_time < .55:
		card_target = Vector2(hero,lab_floor(hero)-54)
	elif throw_time >= 1.15:
		card_flying = true
		var t = (throw_time-1.15)/.85
		card_pos = origin.lerp(card_target,t)
		var feet = lab_floor(hero)-altitude*ACTOR_SCALE
		if absf(card_pos.x-hero)<26 and card_pos.y > feet-(47 if slide_left>.1 else 100) and card_pos.y < feet+6:
			return true
		if t >= 1.1:
			card_flying = false
			throw_time = 0
	return false

func draw_catwalk():
	if camera+1920 < CATWALK:
		return
	for span in [Vector2(CATWALK,6360),Vector2(6460,7060),Vector2(7170,7920),Vector2(WIND_GAP.y,8840),Vector2(8940,9720)]:
		var rail = PackedVector2Array()
		for j in 61:
			var wx = lerpf(span.x,span.y,j/60.0)
			var pt = Vector2(wx-camera,lab_floor(wx))
			rail.append(pt)
			if j%15 == 0:
				draw_line(pt,pt+Vector2.UP*540,Color("42343a"),4)
				draw_circle(pt,10,BRASS)
		draw_polyline(rail,STEEL,23,true)
		draw_polyline(rail,AMBER,3,true)
	var base = PROFESSOR-Vector2(camera,0)
	draw_set_transform(base)
	draw_rect(Rect2(-172,-195,344,195),Color("202933dc"))
	for j in [-1,1]:
		draw_rect(Rect2(j*113-44,-148,88,55),Color("436668"))
		for k in 4:
			draw_line(Vector2(j*113-34,-140+k*11),Vector2(j*113+14+k*4,-140+k*11),Color("8bb3a7"),2)
		line(Vector2(j*11,-39),Vector2(j*14,-5),13,STEEL)
	draw_rect(Rect2(-178,0,356,19),STEEL)
	draw_rect(Rect2(-177,0,354,4),BRASS)
	draw_circle(Vector2(0,-111),19,STEEL)
	draw_arc(Vector2(0,-113),18,PI,TAU,20,Color("aaa599"),8,true)
	draw_circle(Vector2(-13,-111),6,AMBER)
	draw_colored_polygon(PackedVector2Array([Vector2(-18,-93),Vector2(18,-93),Vector2(25,-28),Vector2(-25,-28)]),Color("e3dbc4"))
	line(Vector2(0,-87),Vector2(0,-55),6,Color("783b38"))
	var hand = Vector2(-52,-70-17*sin(minf(throw_time,1.15)*PI))
	line(Vector2(-15,-82),hand,13,Color("e3dbc4"))
	draw_rect(Rect2(hand-Vector2(11,7),Vector2(22,14)),Color.WHITE)
	caption("교수님",0,-156,22,AMBER)
	draw_set_transform(Vector2.ZERO)
	if throw_time >= .55 and not card_flying:
		var target = card_target-Vector2(camera,0)
		draw_dashed_line(base+Vector2(-52,-70),target,Color(1,.52,.29,.75),2,12)
		draw_arc(target,28,0,TAU,32,Color("ff9966"),3,true)
	if card_flying:
		draw_set_transform(card_pos-Vector2(camera,0),lab_time*9)
		draw_rect(Rect2(-18,-11,36,22),Color("fff5db"))
		draw_rect(Rect2(-15,-8,7,16),Color("9e4138"))
		draw_line(Vector2(-5,-4),Vector2(14,-4),STEEL,2)
		draw_set_transform(Vector2.ZERO)

func lab_flask(x:float,y:float,size:float,tilt:float):
	draw_set_transform(Vector2(x-camera,y),tilt,Vector2.ONE*size)
	var glass = Color("242933")
	draw_colored_polygon(PackedVector2Array([Vector2(-8,-49),Vector2(8,-49),Vector2(31,-5),Vector2(27,0),Vector2(-27,0),Vector2(-31,-5)]),glass)
	draw_rect(Rect2(-8,-79,16,35),glass)
	draw_rect(Rect2(-11,-81,22,6),BRASS)
	draw_colored_polygon(PackedVector2Array([Vector2(-15,-26),Vector2(15,-26),Vector2(25,-6),Vector2(-25,-6)]),Color("779181"))
	for j in 3:
		draw_line(Vector2(-10,-40+j*7),Vector2(-4,-40+j*7),AMBER,1.5)
	draw_set_transform(Vector2.ZERO)

func draw_wind_tunnel():
	var x = (FAN_START+WIND_GAP.x)*.5-camera
	if x < -120 or x > 2040:
		return
	var air = Color("a2ece9")
	draw_set_transform(Vector2(x,GROUND))
	for j in 16:
		draw_rect(Rect2(-40,-32*(j+1),80,32),Color(air,.19*(1-j/16.0)))
	for j in 15:
		var t = fposmod(lab_time*1.3+j*.27,1.0)
		var pt = Vector2((j*37)%74-37,-480*t)
		draw_line(pt,pt+Vector2.UP*35,Color(air,.7*sin(PI*t)),2,true)
	for j in 3:
		var pt = Vector2(0,-60-j*43-12*fposmod(lab_time*2,1))
		for side in [-1,1]:
			draw_line(pt,pt+Vector2(side*17,15),Color(air,.95-j*.23),5,true)
	draw_rect(Rect2(-64,0,104,133),STEEL)
	draw_circle(Vector2(-12,65),43,BRASS)
	draw_circle(Vector2(-12,65),39,Color("131722"))
	for j in 6:
		var dir = Vector2.from_angle(lab_time*6+j*TAU/6)
		draw_line(Vector2(-12,65)+dir*9,Vector2(-12,65)+dir.rotated(.32)*34,BRASS,10,true)
	draw_circle(Vector2(-12,65),8,air)
	draw_rect(Rect2(-40,-6,80,12),air)
	for j in 8:
		draw_rect(Rect2(-39+j*10,-6,4,12),STEEL)
	draw_set_transform(Vector2.ZERO)

func draw_lab_friend():
	friend_air = 0
	if friend_x >= FAN_START and friend_x < 8580:
		var t = (friend_x-FAN_START)/(8580.0-FAN_START)
		friend_air = lab_floor(friend_x)-GROUND+SKY_HEIGHT*t+1320*t*(1-t)
	for gap in SKY_BREAKS:
		friend_air = maxf(friend_air,90*(1-pow((friend_x-gap.x-50)/110,2)))
	for x in ACID_PITS:
		friend_air = maxf(friend_air,75*(1-pow((friend_x-x)/107.0,2)))
	var crouch = 0.0
	for x in DUCTS:
		crouch = maxf(crouch,1-smoothstep(32,93,absf(friend_x-x)))
	draw_friend(0,false,crouch)
	friend_air = 0

func draw_lab_bank(start:float, stop:float):
	if start >= stop:
		return
	var top = PackedVector2Array()
	var count = ceili((stop-start)/12)
	for i in count+1:
		var wx = lerpf(start,stop,float(i)/count)
		top.append(Vector2(wx-camera,lab_floor(wx)))
	var body = top.duplicate()
	body.append(Vector2(stop-camera,1080))
	body.append(Vector2(start-camera,1080))
	draw_colored_polygon(body,STEEL)
	draw_polyline(top,BRASS,14,true)
	draw_polyline(top,Color("edb875"),2,true)

func draw_acid_pit(x:float):
	if absf(x-camera-960) > 1100:
		return
	var y = lab_floor(x)
	var sx = x-camera
	var depth = 36
	draw_rect(Rect2(sx-PIT_HALF,y+depth,2*PIT_HALF,1080-y-depth),STEEL)
	draw_rect(Rect2(sx-PIT_HALF,y+depth,2*PIT_HALF,84),Color("375545"))
	for j in 6:
		draw_rect(Rect2(sx-PIT_HALF,y+depth+j*9,2*PIT_HALF,9),Color("b2ef67",.7-j*.11))
	halo(sx,y+depth,175,90,Color(.66,.97,.57,.45))
	draw_line(Vector2(sx-PIT_HALF,y+depth),Vector2(sx+PIT_HALF,y+depth),Color("d5ff82"),5)
	for side in [-1,1]:
		var edge = sx+side*PIT_HALF
		draw_line(Vector2(edge,y),Vector2(edge,y+120),BRASS,6)
		for i in 3:
			var pt = Vector2(edge+side*(6+i*12),y+14)
			draw_line(pt,pt+Vector2(6,-12),AMBER,5)
	for j in 8:
		var t = fposmod(lab_time*.75+j*.41,1)
		draw_circle(Vector2(sx-49+j*14,y+depth+28-t*65),5*(1-t),Color("d6ff96"))

func draw_lab():
	draw_rect(Rect2(0,0,1920,1080),Color(.12,.07,.10,.25))
	for x in [460,950,1490,1950,2360,3030,3370,3710,4350,4790,5210,5610]:
		var y = lab_floor(x)
		lab_flask(x,y+7,.72,-.18)
		lab_flask(x+49,lab_floor(x+49)+6,1.05,.16)
	for x in range(0,10800,360):
		if (x >= CATWALK and x < 7920) or (x >= WIND_GAP.x and x < 9720):
			continue
		var sx = x-camera
		if sx < -380 or sx > 1920:
			continue
		var start = float(x)
		for pit in ACID_PITS:
			if pit+PIT_HALF <= x or pit-PIT_HALF >= x+360:
				continue
			draw_lab_bank(start,pit-PIT_HALF)
			start = pit+PIT_HALF
		draw_lab_bank(start,x+360)
		for j in [0,1]:
			var a = Vector2(sx,955+j*31)
			draw_line(a,a+Vector2(360,0),Color("524145"),16)
			draw_rect(Rect2(a.x+42,a.y-13,12,26),BRASS)
		for j in 7:
			draw_rect(Rect2(sx+185+j*14,lab_floor(x+220)+29,7,27),Color("15151d"))
	draw_catwalk()
	draw_wind_tunnel()
	for x in ACID_PITS:
		draw_acid_pit(x)
	for i in LEVERS.size():
		var x = LEVERS[i]
		var amount = lever_pull if lever_index == i else 0.0
		var clearance = maxf(amount,smoothstep(x-36,x,hero)*(1-smoothstep(x+32,x+82,friend_x)))
		var base = Vector2(x-camera-84,lab_floor(x-84)-25)
		draw_rect(Rect2(base.x-20,base.y-5,40,34),STEEL)
		var handle = base+Vector2.from_angle(-2.25+amount*1.52)*63
		line(base,handle,10,BRASS)
		draw_circle(handle,12,AMBER)
		draw_arc(base,42,-2.25,-2.25+1.52*amount,24,AMBER,4,true)
		var bottom = lab_floor(x)-155*clearance
		draw_rect(Rect2(x-camera-21,bottom-285,42,285),STEEL)
		draw_rect(Rect2(x-camera-23,bottom-11,46,11),AMBER)
	for x in DUCTS:
		var base = Vector2(x-camera,lab_floor(x)-64)
		line(base,base+Vector2.UP*170,47,STEEL)
		line(base+Vector2.UP*170,base+Vector2(-98,-170),47,STEEL)
		draw_rect(Rect2(base.x-29,base.y-6,58,11),BRASS)
	for i in PRESSES.size():
		var x = PRESSES[i]
		var y = lab_floor(x)
		var bottom = y-press_clearance(i)
		var sx = x-camera
		if sx < -130 or sx > 2050:
			continue
		for side in [-1,1]:
			var rail = sx+side*86
			draw_line(Vector2(rail,y),Vector2(rail,0),Color("4c3c38"),12)
			draw_rect(Rect2(rail-10,y-23,20,23),STEEL)
			draw_rect(Rect2(sx+side*37-10,0,20,bottom-90),BRASS)
		draw_rect(Rect2(sx-106,0,212,y-310),STEEL)
		draw_rect(Rect2(sx-78,0,156,y-338),Color("40343a"))
		for slot in 9:
			draw_rect(Rect2(sx-54,y-520+slot*18,108,7),STEEL)
		draw_rect(Rect2(sx-PRESS_HALF,bottom-96,2*PRESS_HALF,96),STEEL)
		for j in 9:
			draw_line(Vector2(sx-69+16*j,bottom-5),Vector2(sx-59+16*j,bottom-22),AMBER,8)
		var warning = press_clearance(i)<120 or fposmod(lab_time+i*.83,2.55 if i<2 else 2.15)<.92
		var color = Color("ff6f4e") if warning else Color("91e5c4")
		halo(sx,bottom-43,80,80,Color(color,.5))
		draw_circle(Vector2(sx,bottom-43),8,color)
	checkpoint_lantern(LAB_SAVE,lab_saved and blink<.3)
	if lab_flash > 0:
		draw_rect(Rect2(0,0,1920,1080),Color(1,.35,.17,lab_flash*.36))

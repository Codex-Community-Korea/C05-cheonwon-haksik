extends "res://spring.gd"

const LIBRARY_WIDTH = 5550.0
const DESK_LAMP = 2670.0
const CHASMS = [Vector2(900,2260), Vector2(3110,4650)]
# Each page links to its neighbours. The last link opens when every seal is lit.
const ROUTES = [
	[[1],[2,3,0],[4,1],[4,1],[5,2,3],[4]],
	[[1],[2,3,0],[4,3,1],[2,1],[5,2],[4]]
]
const SEALS = [[0,0,1,2,0,0],[0,3,6,2,0,0]]
const GOALS = [3,7]
const HEIGHTS = [[30,195,480,91,290,38],[30,330,540,120,265,38]]
const FRACTIONS = [0.,.23,.49,.49,.74,1.]
var page := 0
var target_page := 0
var choice := 0
var lights := 0
var travel_time := 0.0
var previous_axis := 0
var flash := 0.0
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

func hover_offset(index:int) -> Vector2:
	var time = clock+index*2.3
	return Vector2(10*sin(time*1.45),-30-9*sin(time*2.1)-2*sin(time*4.3))

func hover_bank(index:int) -> float:
	return .075*sin(clock*2.1+index*4.83+.9)

func sheet_position(section:int,number:int) -> Vector2:
	var id = section*6+number
	var x = lerpf(dock(section),CHASMS[section].y+125,FRACTIONS[number])
	return Vector2(x,GROUND-HEIGHTS[section][number]+30)+hover_offset(id)

func route_curve(a:Vector2,b:Vector2,t:float) -> Vector2:
	var bend = Vector2(105,0) if absf(a.x-b.x)<80 else Vector2(0,-88)
	return a.lerp(b,t)+bend*sin(PI*t)

func board_sheet(index:int,axis:float):
	flight = index
	flight_time = 0
	board_from = hero
	friend_from = friend_x
	page = 0
	target_page = 0
	lights = 0
	choice = 0
	previous_axis = int(signf(axis))
	face = 1
	friend_face = 1
	speed = 0
	slide_left = 0
	landing = 0
	chime(587)

func select_route(direction:int):
	if flight_time >= .45 and page == target_page:
		choice = posmod(choice+direction,ROUTES[flight][page].size())

func leave_sheet():
	delivered = flight+1
	altitude = (paper_height-45*bank)/ACTOR_SCALE
	friend_air = paper_height+46*bank
	lift = 235
	flight = -1
	surf = 0
	sparks = 1
	chime(784)

func ride_sheet(dt:float,pressed:bool,axis:float):
	flight_time += dt
	var board = smoothstep(0,.45,flight_time)
	var direction = int(signf(axis))
	if direction != 0 and previous_axis != direction:
		select_route(direction)
	previous_axis = direction
	if pressed and board == 1 and page == target_page:
		if page == 5:
			leave_sheet()
			return
		var next:int = ROUTES[flight][page][choice]
		if next == 5 and lights != GOALS[flight]:
			flash = .55
			chime(165)
		else:
			target_page = next
			travel_time = 0
			chime(440)
	travel_time += dt
	var t = smoothstep(0,1.35,travel_time) if page != target_page else 0.
	var arc = sin(PI*t)
	var pos = route_curve(sheet_position(flight,page),sheet_position(flight,target_page),t)
	hero = lerpf(board_from,pos.x,board)
	friend_x = lerpf(friend_from,hero-FOLLOW_GAP,board)
	paper_height = board*(GROUND-pos.y)+sin(board*PI)*38.
	bank = board*lerpf(hover_bank(flight*6+page),hover_bank(flight*6+target_page),t)-.12*arc*cos(PI*t)
	surf = board
	friend_motion = move_toward(friend_motion,0,dt*6)
	motion.advance(dt,0,0,false,false)
	jump_buffer = 0
	if t == 1:
		page = target_page
		choice = 0
		var mask:int = SEALS[flight][page]
		if mask:
			lights = (lights | mask) if flight == 0 else (lights ^ mask)
			sparks = 1
			chime(880 if lights == GOALS[flight] else 659)
		if page == 4 and lights != GOALS[flight]:
			choice = 1

func library_step(dt:float,pressed:bool,axis:float) -> bool:
	flash = maxf(0,flash-dt)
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
		ride_sheet(dt,pressed,axis)
		return true
	if pressed and altitude == 0 and windup == 0:
		for i in CHASMS.size():
			if absf(hero-dock(i)) <= 105:
				board_sheet(i,axis)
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
	draw_floating_supplies()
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
		if i >= delivered and right > -280 and left < 2220:
			draw_routes(i)
	checkpoint_lantern(DESK_LAMP,library_saved and (blink < .2 or blink > .4))
	if sparks > 0:
		for i in 3:
			var angle = i*TAU/3.+clock*3.
			var pos = Vector2(hero-camera,library_floor(hero)-55)+Vector2.from_angle(angle)*(95*sparks)
			halo(pos.x,pos.y,54,54,Color(1,.83,.44,sparks))
			draw_circle(pos,3,Color(1,.95,.75,sparks))

func draw_seals(center:Vector2,section:int,mask:int,goal:bool):
	var count = 2+section
	if goal:
		draw_rect(Rect2(center-Vector2(60,17),Vector2(120,34)),Color(.035,.07,.12,.82))
		draw_line(center+Vector2(-59,17),center+Vector2(59,17),Color("e9c987"),2)
	for i in count:
		var pos = center+Vector2((i-(count-1)*.5)*29,0)
		var active = (mask & (1<<i)) != 0
		var ink = Color("ffe198") if active else Color("70889e")
		if goal and flash > 0 and not active:
			ink = Color("ff9377")
		if active:
			halo(pos.x,pos.y,58,58,Color(1,.72,.3,.75))
		draw_circle(pos,11,Color("101b2a"))
		draw_arc(pos,9,0,TAU,24,ink,1.6,true)
		if active:
			draw_circle(pos,5,ink)

func draw_routes(section:int):
	var points = PackedVector2Array()
	for n in ROUTES[section].size():
		points.append(sheet_position(section,n)-Vector2(camera+45,0))
	var here = flight == section
	var selected = -1
	if here and page == target_page and page != 5:
		selected = ROUTES[flight][page][choice]
	for n in ROUTES[section].size():
		for other in ROUTES[section][n]:
			if other <= n:
				continue
			var chosen = selected >= 0 and ((page == n and selected == other) or (page == other and selected == n))
			var dots = 24
			for j in dots:
				var t = (j+fposmod(clock*4,1.))/dots
				if chosen and page == other:
					t = 1.-t
				var pos = route_curve(points[n],points[other],t)
				draw_circle(pos,3.4 if chosen else 2.,Color("ffe19b") if chosen else Color(.79,.9,1,.72))
	for n in ROUTES[section].size():
		var pos = points[n]
		if n == selected or (n == 0 and not here) or (here and page == 5 and n == 5):
			halo(pos.x,pos.y,345,110,Color(1,.74,.31,.58+.18*sin(clock*4)))
			draw_line(pos+Vector2(-70,25),pos+Vector2(70,25),Color("ffdc8c"),3,true)
		var scale_factor = 1.0
		if here and flight_time >= .45:
			if n == page:
				scale_factor = smoothstep(.25,.85,travel_time) if page != target_page else 0.
			elif n == target_page:
				scale_factor = 1.-smoothstep(.5,1.15,travel_time)
		if scale_factor > .02:
			draw_sheet(pos,hover_bank(section*6+n),false,scale_factor)
		if SEALS[section][n]:
			draw_seals(pos+Vector2(0,49),section,SEALS[section][n],false)
		if n == 4:
			draw_seals(pos+Vector2(0,-167),section,lights if here else 0,true)
		if n == 5 and (not here or lights != GOALS[section]):
			var lock = pos+Vector2(0,-48)
			draw_arc(lock,12,PI,TAU,20,Color("f3ce93"),4,true)
			draw_rect(Rect2(lock-Vector2(16,1),Vector2(32,22)),Color("f3ce93"))
			draw_circle(lock+Vector2(0,8),4,Color("27303e"))
	if here and flight_time >= .45:
		draw_sheet(Vector2(hero-camera-45,GROUND-paper_height),bank,page != target_page)

func draw_sheet(center:Vector2,angle:float,riding:bool,scale_factor:=1.0):
	if riding:
		var trail = (sheet_position(flight,page)-sheet_position(flight,target_page)).normalized()
		for i in 14:
			var age = fposmod(clock*1.4+i*.37,1.)
			var mote = center+trail*(70+age*140)+Vector2(0,18+sin(i*7+age*3)*age*52)
			draw_circle(mote,1+i%3,Color(.78,.91,1,.75*(1-age)))
	draw_set_transform(center,atan(angle),Vector2.ONE*scale_factor)
	var ink = Color("202433")
	var rim = Color("bfd6e5")
	var curl = 6*sin(clock*3.2+angle*8.)
	for i in 22:
		var x = -110+i*10
		var y = -pow(absf(x/110.),4)*(12+curl)+sin(x*.037+clock*3)*1.6
		var end_y = -pow(absf((x+10)/110.),4)*(12+curl)+sin((x+10)*.037+clock*3)*1.6
		var a = Vector2(x,y)
		var b = Vector2(x+10,end_y)
		var offset = Vector2(-8,21)
		draw_colored_polygon(PackedVector2Array([a,b,b+offset,a+offset]),rim)
		draw_line(a,b,Color("edf4ef"),2,true)
		draw_line(a+offset,b+offset,ink,2,true)
		if i > 0 and i < 21:
			for row in 4:
				var start = a+offset*(.24+.17*row)
				draw_line(start,start+Vector2(5+(row+i*3)%5,0),ink,1.4)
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


func draw_floating_supplies():
	for i in 16:
		var depth = (i*7%5)/4.0
		var time = clock*(.33+.13*depth)+i*3.7
		var x = 160+i*355-camera*(.74+.045*depth)+32*sin(time)
		if x < -160 or x > 2080:
			continue
		var y = [203,435,132,568,270,163,460][i%7]+30*cos(time*1.4)
		var size = .61+.35*depth
		var alpha = .43+.23*depth
		var tilt = .23*sin(time*.85)+(.28 if i%2 else -.25)
		halo(x,y,290*size,225*size,Color(.53,.8,1,.17))
		draw_set_transform(Vector2(x,y),tilt,Vector2.ONE*size)
		if i%3 == 1:
			draw_calculator(alpha,time)
		else:
			draw_textbook(alpha,time,i%2)
		draw_set_transform(Vector2.ZERO)

func draw_textbook(alpha:float,time:float,subject:int):
	var paper = Color(.68,.79,.85,alpha)
	var ink = Color(.12,.24,.34,alpha)
	var cover = Color(.26,.37,.51,alpha) if subject else Color(.48,.37,.32,alpha)
	for side in [-1,1]:
		var lift_y = -11+7*sin(time*1.8+side)
		var outer = Vector2(72*side,lift_y)
		var spine = Vector2(0,43)
		var page = PackedVector2Array([spine,Vector2(0,-40),outer+Vector2(0,-43),
			outer+Vector2(0,40)])
		for layer in [3,2,1,0]:
			var offset = Vector2(side*layer,layer*3)
			var sheet = PackedVector2Array()
			for point in page:
				sheet.append(point+offset)
			draw_colored_polygon(sheet,cover if layer==3 else paper)
			draw_polyline(sheet,ink,1.3,true)
		for row in 10:
			if side == 1 and row < 7:
				continue
			var start = Vector2(8*side,-31+row*7)
			var length = .48 if row%4 == 3 else .74
			draw_line(start,start+outer*length,ink,3 if row==0 else 1.5,true)
		var center = Vector2(36,-15+lift_y*.5)
		if side == 1 and subject == 0:
			draw_line(center+Vector2(-24,13),center+Vector2(25,13),ink,2)
			draw_line(center+Vector2(-18,19),center+Vector2(-18,-20),ink,2)
			var curve = PackedVector2Array()
			for u in range(-20,23):
				curve.append(center+Vector2(u,9-u*u*.052))
			draw_polyline(curve,ink,2,true)
		elif side == 1:
			for orbit in 3:
				var ring = PackedVector2Array()
				for step in 33:
					var a = TAU*step/32
					ring.append(center+Vector2(22*cos(a),8*sin(a)).rotated(orbit*PI/3))
				draw_polyline(ring,ink,1.6,true)
			draw_circle(center,3,ink)
	draw_line(Vector2(-6,35),Vector2(-8+6*sin(time*2),75),Color(.91,.64,.36,alpha),6,true)

func draw_calculator(alpha:float,time:float):
	var ink = Color(.07,.14,.24,alpha)
	var rim = Color(.63,.76,.82,alpha)
	draw_rect(Rect2(-39,-73,78,146),ink)
	draw_rect(Rect2(-39,-73,78,146),rim,false,2)
	draw_rect(Rect2(-31,-62,62,25),Color(.58,.79,.74,alpha))
	draw_string(ThemeDB.fallback_font,Vector2(-28,-44),"3.14159",HORIZONTAL_ALIGNMENT_RIGHT,55,14,ink)
	for row in 7:
		for col in 5:
			var key = Vector2(-31+col*13,-28+row*13)
			var color = rim if row >= 2 else Color(.32,.51,.62,alpha)
			if col == 4 and row >= 5:
				color = Color(1,.68,.39,alpha)
			draw_rect(Rect2(key,Vector2(10,8)),color)
			draw_line(key+Vector2(3,4),key+Vector2(7,4),ink,1)
	for i in 4:
		var pos = Vector2(14+17*i+6*sin(time+i),-90-15*i+8*cos(time+i))
		draw_string(ThemeDB.fallback_font,pos,["3","1","4","1"][i],HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color(rim,alpha*(.85-.16*i)))

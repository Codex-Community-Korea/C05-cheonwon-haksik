extends "res://game/spring.gd"

const PAPER_SCALE = .69
const MARK_SCALE = .76
const LIBRARY_WIDTH = 5550.0
const DESK_LAMP = 2670.0
const CHASMS = [Vector2(900,2260), Vector2(3110,4650)]
# Each page links to its neighbours. The last link opens when every seal is lit.
const ROUTES = [[1],[2,3,0],[4,1],[4,1],[5,2,3],[4]]
const SEALS = [0,0,1,2,0,0]
const GOAL = 3
const HEIGHTS = [30,195,480,91,290,38]
const INK_START = 3780.
const DIGITS_X = 3970.
const STORM_X = 4510.
const OPENING_RADIUS = 170.
const EMBER = Color("ffa36b")
const PAPER_GOLD = Color("ffdf94")
const FRACTIONS = [0.,.23,.49,.49,.74,1.]
const LANE_RADIUS = 94.0
const RING_RADIUS = 56.0
var course_rng := RandomNumberGenerator.new()
var pencil_lane := 0.
var pencil_speed := 0.
var pencil_phase := 0.
var launch_time := 0.
var shot_delay := Vector3.ZERO
var dive := false
const DISMOUNT_WINDOW = .85
const LANDING_MARGIN = 24.0
var dismount_buffer := 0.
var gate_heights := Vector2.ZERO
var gate_rates := Vector2.ZERO
var gate_phases := Vector2.ZERO
var linked := -1
var return_time := 0.0
var miss_point := Vector2.ZERO
var page := 0
var lights := 0
var glider := Vector2.ZERO
var glide_velocity := Vector2.ZERO
var trail := Vector2.LEFT
var flash := 0.0
var docked := false
var flight := -1
var flight_time := 0.0
var friend_from := 0.0
var paper_height := 0.0
var library_saved := false
var delivered := 0
var sparks := 0.0

func reset_library():
	memory_age = -1
	docked = false
	flight = -1
	paper_height = 0
	bank = 0
	bank_speed = 0
	surf = 0
	sparks = 0
	library_saved = false
	delivered = 0

func dock(index:int) -> float:
	return CHASMS[index].x-100

func boarding_center(index:int) -> Vector2:
	return Vector2(dock(index)-45,GROUND)+hover_offset(index*6)

func above_sheet(index:int) -> bool:
	var half_span = 110*PAPER_SCALE*cos(atan(hover_bank(index*6)))
	return absf(hero-boarding_center(index).x) <= half_span

func library_floor(wx:float) -> float:
	if flight >= 0 and (wx == hero or wx == friend_x):
		return GROUND-paper_height+(wx-hero+45)*bank
	return GROUND

func hover_offset(index:int) -> Vector2:
	var time = clock+index*2.3
	return Vector2(19*sin(time*1.65)+4*sin(time*3.3),-30-9*sin(time*2.1)-2*sin(time*4.3))

func hover_bank(index:int) -> float:
	var time = clock+index*2.3
	return .115*cos(time*1.65)+.035*sin(time*3.3)

func sheet_position(number:int) -> Vector2:
	if number == 0:
		return boarding_center(0)+Vector2(45,0)
	var x = lerpf(dock(0),CHASMS[0].y+125,FRACTIONS[number])
	return Vector2(x,GROUND-HEIGHTS[number]+30)+hover_offset(number)

func route_curve(a:Vector2,b:Vector2,t:float) -> Vector2:
	var bend = Vector2(105,0) if absf(a.x-b.x)<80 else Vector2(0,-88)
	return a.lerp(b,t)+bend*sin(PI*t)

func board_sheet(index:int):
	docked = false
	linked = -1
	return_time = 0
	flash = 0
	flight_time = 0
	dismount_buffer = 0
	flight = index
	if index == 1:
		roll_wave()
		audio.cue("surprise")
		gate_heights = Vector2(course_rng.randf_range(320,590),course_rng.randf_range(335,625))
		gate_rates = Vector2(course_rng.randf_range(1.1,2.),course_rng.randf_range(1.2,2.1))
		gate_phases = Vector2(course_rng.randf_range(0,TAU),course_rng.randf_range(0,TAU))
	bank = 0
	bank_speed = 0
	glider = Vector2(hero,GROUND-30)
	glide_velocity = Vector2.ZERO
	friend_from = friend_x
	page = 0
	lights = 0
	face = 1
	friend_face = 1
	speed = 0
	slide_left = 0
	landing = 0
	chime(587)

func leave_sheet():
	docked = false
	delivered = flight+1
	altitude = (paper_height-45*bank)/ACTOR_SCALE
	friend_air = maxf(0,paper_height+46*bank)
	lift = 140
	flight = -1
	surf = 0
	if delivered == 2:
		sparks = 0
		release_memory(Vector2(hero-45,GROUND-paper_height),Color("badeff"))
	else:
		sparks = 1
	chime(784)

func touch_page(number:int):
	if number == 5 and lights != GOAL:
		if flash <= 0:
			chime(165)
			flash = .85
		return
	linked = -1
	page = number
	var mask:int = SEALS[page]
	lights |= mask
	sparks = 1
	chime(880 if lights == GOAL else 587)
	if page == 5:
		docked = true

func open_route(number:int) -> bool:
	return number != 5 or lights == GOAL

func inside_lane(start:Vector2,end:Vector2) -> bool:
	var a = start
	for i in range(1,13):
		var b = route_curve(start,end,i/12.)
		if glider.distance_to(Geometry2D.get_closest_point_to_segment(glider,a,b)) <= LANE_RADIUS:
			return true
		a = b
	return false

func steer_sheet(dt:float,steer:Vector2):
	if return_time > 0:
		return_time = maxf(0,return_time-dt)
		glider = sheet_position(page).lerp(miss_point,smoothstep(0,.42,return_time))
		return
	var desired = steer.limit_length()*300.
	glide_velocity = glide_velocity.move_toward(desired,dt*2100)
	if glide_velocity.is_zero_approx():
		return
	glider += glide_velocity*dt
	glider.x = clampf(glider.x,dock(flight)-145,CHASMS[flight].y+150)
	glider.y = clampf(glider.y,GROUND-625,GROUND-30)
	if flight == 1 or (linked == 5 and over_landing()):
		return
	var origin = sheet_position(page)
	if glider.distance_to(origin) < 75 or (page == 0 and glider.x < origin.x and absf(glider.y-origin.y) < 75):
		linked = -1
		return
	var valid = false
	for number in ROUTES[page]:
		if not open_route(number) or (linked >= 0 and linked != number):
			continue
		var destination = sheet_position(number)
		if not inside_lane(origin,destination):
			continue
		valid = true
		if linked < 0 and glider.distance_to(route_curve(origin,destination,.5)) <= RING_RADIUS:
			linked = number
			chime(523)
			break
	if not valid:
		miss_point = glider
		glide_velocity = Vector2.ZERO
		return_time = .42
		linked = -1
		flash = .55
		chime(165)

func over_landing() -> bool:
	# The riders sway up to 16 px. Keep the player over solid ground.
	return glider.x >= CHASMS[flight].y+LANDING_MARGIN

func ride_sheet(dt:float,steer:Vector2):
	flight_time += dt
	var board = smoothstep(0,.35,flight_time)
	if docked:
		glide_velocity = Vector2.ZERO
		glider.y = move_toward(glider.y,GROUND-30,dt*160)
	else:
		steer_sheet(dt,steer)
	# Keep the sway continuous when a new seal lights up.
	var drift = hover_offset(flight*6)+Vector2(0,30)
	hero = glider.x+drift.x*.68*board
	friend_x = lerpf(friend_from,hero-FOLLOW_GAP,board)
	paper_height = board*(GROUND-glider.y-drift.y)+sin(board*PI)*16.
	var target_bank = board*(hover_bank(flight*6)+glide_velocity.y*.00031-glide_velocity.x*.00034)
	bank_speed += (target_bank-bank)*105.*dt
	bank_speed *= exp(-9.*dt)
	bank = clampf(bank+bank_speed*dt,-.26,.26)
	surf = board
	advance_friend_pose(dt,0)
	motion.advance(dt,0,0,false,false)
	jump_buffer = 0
	if glide_velocity.length() > 10:
		trail = -glide_velocity.normalized()
	if docked:
		return
	if flight == 1:
		if pencil_x(2) < dock(1)-400 and hero < INK_START-450:
			roll_wave()
		if hit_supplies():
			dropping = .001
			chime(130)
		elif over_landing():
			docked = true
			chime(587)
	elif linked == 5 and over_landing():
		touch_page(5)
	elif linked >= 0 and glider.distance_to(sheet_position(linked)) <= 68:
		touch_page(linked)

func library_step(dt:float,steer:Vector2,pressed:bool) -> bool:
	flash = maxf(0,flash-dt)
	blink = maxf(0,blink-dt)
	warmth = minf(1,warmth+dt)
	sparks = maxf(0,sparks-dt)
	friend_air = move_toward(friend_air,0,dt*330)
	if dropping > 0:
		dropping += dt
		if dropping > .55:
			memory_age = -1
			dropping = 0
			flight = -1
			surf = 0
			hero = DESK_LAMP if library_saved else START_HERO
			friend_x = hero-FOLLOW_GAP
			friend_air = 0
			advance_friend_pose(dt,0)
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
		dismount_buffer = DISMOUNT_WINDOW if pressed or held else maxf(0,dismount_buffer-dt)
		ride_sheet(dt,steer)
		if docked and dismount_buffer > 0:
			leave_sheet()
		return true
	# A quick dismount can leave the rear rider just behind the ledge.
	if delivered > 0 and hero >= CHASMS[delivered-1].y:
		var edge = CHASMS[delivered-1].y+5
		if friend_x < edge:
			friend_x = move_toward(friend_x,edge,dt*390)
	if delivered < CHASMS.size() and altitude == 0 and windup == 0:
		if pressed and above_sheet(delivered):
			board_sheet(delivered)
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
		if right < -280 or left > 2220:
			continue
		draw_rect(Rect2(left,GROUND,right-left,240),Color("0c1423"))
		for edge in [left,right]:
			halo(edge,GROUND,185,85,Color(.6,.82,1,.35))
			draw_line(Vector2(edge,GROUND),Vector2(edge,1080),Color("536475"),3)
		for j in 11:
			var x = left+65+j*119
			if x < -32 or x > 1952:
				continue
			var y = 957+65*sin(clock*.55+j*2.4)
			draw_set_transform(Vector2(x,y),sin(j+clock*.5)*.55)
			draw_rect(Rect2(-24,-15,48,30),Color(.45,.63,.79,.18))
			for row in 4:
				draw_rect(Rect2(-18,-9+row*5,32,2),Color("132134"))
		draw_set_transform(Vector2.ZERO)
		if i >= delivered:
			if i == 0:
				draw_routes()
			else:
				draw_dodge_course()
	checkpoint_lantern(DESK_LAMP,library_saved and (blink < .2 or blink > .4))
	if sparks > 0:
		for i in 3:
			var angle = i*TAU/3.+clock*3.
			var pos = Vector2(hero-camera,library_floor(hero)-55)+Vector2.from_angle(angle)*(95*sparks)
			halo(pos.x,pos.y,54,54,Color(1,.83,.44,sparks))
			draw_circle(pos,3,Color(1,.95,.75,sparks))

func draw_seals(center:Vector2,mask:int,goal:bool):
	draw_set_transform(center,0,Vector2.ONE*MARK_SCALE)
	center = Vector2.ZERO
	var count = 2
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
	draw_set_transform(Vector2.ZERO)

# A shared radial texture avoids tessellating 144 separate circles every frame.
var route_dot: GradientTexture2D

func draw_routes():
	if not route_dot:
		route_dot = GradientTexture2D.new()
		route_dot.width = 16
		route_dot.height = 16
		route_dot.fill = GradientTexture2D.FILL_RADIAL
		route_dot.fill_from = Vector2(.5,.5)
		route_dot.fill_to = Vector2(1.,.5)
		route_dot.gradient = Gradient.new()
		route_dot.gradient.offsets = PackedFloat32Array([.78,1.])
		route_dot.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	var drift = fposmod(clock*4,1.)

	var points = PackedVector2Array()
	for n in ROUTES.size():
		points.append(sheet_position(n)-Vector2(camera+45,0))
	var here = flight == 0
	for n in ROUTES.size():
		for other in ROUTES[n]:
			if other <= n or maxf(points[n].x,points[other].x) < -170 or minf(points[n].x,points[other].x) > 2040:
				continue
			var chosen = here and (page == n or page == other) and (other != 5 or lights == GOAL)
			var endpoint = other if page == n else n
			chosen = chosen and (linked < 0 or linked == endpoint)
			if chosen:
				var ring = route_curve(points[n],points[other],.5)
				var lit = linked == endpoint
				var tint = Color("a6ffed") if lit else Color("ffdc88")
				halo(ring.x,ring.y,110,110,Color(tint,.48))
				draw_arc(ring,RING_RADIUS,0,TAU,48,Color(tint,.65),2,true)
				draw_arc(ring,RING_RADIUS-6,clock,clock+PI*.7,24,tint,3,true)
			var radius = 3.6 if chosen else 2.2
			var extent = Vector2.ONE*radius
			var color = Color("ffe19b") if chosen else Color(.79,.9,1,.72)
			var start:Vector2 = points[n]
			var finish:Vector2 = points[other]
			var bend := Vector2(105,0) if absf(start.x-finish.x)<80 else Vector2(0,-88)
			var dots = 24
			for j in dots:
				var t = (j+drift)/dots
				if chosen and page == other:
					t = 1.-t
				var pos = start.lerp(finish,t)+bend*sin(PI*t)
				draw_texture_rect(route_dot,Rect2(pos-extent,extent*2),false,color)
	for n in ROUTES.size():
		var pos = points[n]
		if pos.x < -150 or pos.x > 2070:
			continue
		if (here and page == n) or (n == 0 and not here):
			halo(pos.x,pos.y,265,84,Color(1,.74,.31,.58+.18*sin(clock*4)))
			draw_line(pos+Vector2(-53,20),pos+Vector2(53,20),Color("ffdc8c"),3,true)
		var separation = pos.distance_to(Vector2(hero-45-camera,GROUND-paper_height))
		var scale_factor = smoothstep(24,135,separation) if here else 1.
		if scale_factor > .02:
			draw_sheet(pos,hover_bank(n),false,scale_factor)
		if SEALS[n]:
			draw_seals(pos+Vector2(0,38),SEALS[n],false)
		if n == 4:
			draw_seals(pos+Vector2(0,-144),lights if here else 0,true)
		if n == 5 and (not here or lights != GOAL):
			draw_set_transform(pos+Vector2(0,-38),0,Vector2.ONE*MARK_SCALE)
			var lock = Vector2.ZERO
			draw_arc(lock,12,PI,TAU,20,Color("f3ce93"),4,true)
			draw_rect(Rect2(lock-Vector2(16,1),Vector2(32,22)),Color("f3ce93"))
			draw_circle(lock+Vector2(0,8),4,Color("27303e"))
			draw_set_transform(Vector2.ZERO)
	if here:
		var center = Vector2(hero-camera-45,GROUND-paper_height)
		draw_sheet(center,bank,glide_velocity.length()>50)
		draw_circle(center,5,Color("ff9275") if return_time > 0 else Color("fff4bc"))

func draw_sheet(center:Vector2,angle:float,riding:bool,scale_factor:=1.0,sheet_time:float = -1.0):
	if riding:
		for i in 14:
			var age = fposmod(clock*1.4+i*.37,1.)
			var mote = center+trail*(70+age*140)+Vector2(0,18+sin(i*7+age*3)*age*52)
			draw_circle(mote,1+i%3,Color(.78,.91,1,.75*(1-age)))
	draw_set_transform(center,atan(angle),Vector2.ONE*scale_factor*PAPER_SCALE)
	var ink = Color("202433")
	var rim = Color("bfd6e5")
	var wave_time = clock if sheet_time < 0 else sheet_time
	var curl = (9 if riding else 6)*sin(wave_time*4.2+angle*5.+center.y*.015)
	# Sample the same wave once per vertex and submit the paper as one ribbon.
	var top = PackedVector2Array()
	var bottom = PackedVector2Array()
	var marks = PackedVector2Array()
	var offset = Vector2(-8,21)
	for i in 23:
		var x = -110+i*10
		var y = -pow(absf(x/110.),4)*(12+curl)+sin(x*.037+wave_time*3)*1.6
		var a = Vector2(x,y)
		top.append(a)
		bottom.append(a+offset)
		if i > 0 and i < 21:
			for row in 4:
				var start = a+offset*(.24+.17*row)
				marks.append(start)
				marks.append(start+Vector2(5+(row+i*3)%5,0))
	bottom.reverse()
	draw_colored_polygon(top+bottom,rim)
	draw_polyline(top,Color("edf4ef"),2,true)
	draw_polyline(bottom,ink,2,true)
	draw_multiline(marks,ink,1.4)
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
		var rows = PackedVector2Array()
		for row in 7:
			var start = Vector2(-13+row*.45,-17+row*5)
			rows.append(start)
			rows.append(start+Vector2(17+(row*7)%10,curl*.35))
		draw_multiline(rows,Color(.09,.16,.25,.45),1.3)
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

var book_orbits: Array[PackedVector2Array] = []
var book_curve := PackedVector2Array()
func draw_textbook(alpha:float,time:float,subject:int):
	if book_curve.is_empty():
		for u in range(-20,23):
			book_curve.append(Vector2(u,9-u*u*.052))
		for orbit in 3:
			var ring = PackedVector2Array()
			for step in 33:
				var angle = TAU*step/32
				ring.append(Vector2(22*cos(angle),8*sin(angle)).rotated(orbit*PI/3))
			book_orbits.append(ring)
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
			draw_polyline(Transform2D(0,center)*book_curve,ink,2,true)
		elif side == 1:
			for ring in book_orbits:
				draw_polyline(Transform2D(0,center)*ring,ink,1.6,true)
			draw_circle(center,3,ink)
	draw_line(Vector2(-6,35),Vector2(-8+6*sin(time*2),75),Color(.91,.64,.36,alpha),6,true)

func draw_calculator(alpha:float,time:float,decorative:=true):
	var ink = Color(.07,.14,.24,alpha)
	var rim = Color(.63,.76,.82,alpha)
	if not decorative:
		ink = Color("4a2626")
		rim = Color("ffad62")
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
	if not decorative:
		return
	for i in 4:
		var pos = Vector2(14+17*i+6*sin(time+i),-90-15*i+8*cos(time+i))
		draw_string(ThemeDB.fallback_font,pos,["3","1","4","1"][i],HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color(rim,alpha*(.85-.16*i)))


# Roll only between waves so the visible ink and collision curve stay together.
func roll_wave():
	pencil_lane = course_rng.randf_range(555,605)
	pencil_speed = course_rng.randf_range(675,810)
	pencil_phase = course_rng.randf_range(0,TAU)
	launch_time = flight_time
	shot_delay = Vector3(0,course_rng.randf_range(.18,.38),course_rng.randf_range(.78,1.1))
	dive = course_rng.randf() < .5

func ink_y(x:float,row:int) -> float:
	var wave = sin((x-3100)*.011+pencil_phase)
	if row == 0:
		return 775+17*wave
	if row == 1:
		return pencil_lane-155+52*wave
	var sweep = smoothstep(3050,INK_START,x)
	return lerpf(720,816,sweep)+14*wave if dive else lerpf(300,505,sweep)-34*wave

func pencil_x(row:int) -> float:
	var velocity = pencil_speed*[1.,.81,1.08][row]
	return INK_START-velocity*(flight_time-launch_time-shot_delay[row])

func opening_center(storm:bool) -> Vector2:
	var i = int(storm)
	var phase = flight_time*gate_rates[i]+gate_phases[i]
	var x = STORM_X if storm else DIGITS_X+35*sin(phase*.8)
	return Vector2(x,gate_heights[i]+46*cos(phase))

func pencil_direction(tip:float,row:int) -> Vector2:
	var slope = (ink_y(tip+20,row)-ink_y(tip-20,row))/40
	return Vector2(1,slope).normalized()

func hit_supplies() -> bool:
	var feet = GROUND-paper_height
	var riders = Rect2(hero-101,feet-87,114,94)
	var deck = Rect2(hero-111,feet-4,132,15)
	for row in 3:
		var tip = pencil_x(row)
		if tip <= INK_START:
			var center = Vector2(tip,ink_y(tip,row))
			var direction = pencil_direction(tip,row)
			for offset in range(-60,61,10):
				var body_point = center+direction*offset
				if riders.grow(6).has_point(body_point) or deck.grow(6).has_point(body_point):
					return true
			for j in 20:
				var x = tip+60+j*14
				if x > INK_START:
					break
				var point = Vector2(x,ink_y(x,row))
				if riders.grow(4).has_point(point) or deck.grow(4).has_point(point):
					return true
	for storm in [false,true]:
		var gate = opening_center(storm)
		var half_width = 34 if storm else 28
		if gate.x+half_width < deck.position.x or gate.x-half_width > deck.end.x:
			continue
		if riders.position.y < gate.y-OPENING_RADIUS or deck.end.y > gate.y+OPENING_RADIUS:
			return true
	return false

func draw_dodge_course():
	if flight != 1:
		draw_sheet(boarding_center(1)-Vector2(camera,0),hover_bank(6),false)
		return
	draw_deadline_clock()
	draw_ink()
	draw_digit_gate()
	draw_paper_storm()
	if dropping == 0:
		draw_sheet(Vector2(hero-camera-45,GROUND-paper_height),bank,glide_velocity.length()>50)

func draw_deadline_clock():
	var center = Vector2(STORM_X-camera,303)
	var radius = 191.
	var brass = Color(.98,.77,.49,.54)
	draw_circle(center,radius,Color(.035,.07,.13,.46))
	for r in [radius,radius-7,radius-44]:
		draw_arc(center,r,0,TAU,128,brass,1.5,true)
	for i in 60:
		var direction = Vector2.RIGHT.rotated(i*TAU/60)
		var major = i%5 == 0
		draw_line(center+direction*179,center+direction*(154 if major else 170),brass,4 if major else 1,true)
	var rush = smoothstep(3200,STORM_X,hero)
	var minute = Vector2.UP.rotated(flight_time*1.2+TAU*rush)
	var hour = Vector2.UP.rotated(-.8+flight_time*.12)
	draw_line(center-minute*24,center+minute*147,brass,4,true)
	draw_line(center,center+hour*96,brass,8,true)
	draw_circle(center,9,PAPER_GOLD)

func draw_ink():
	for row in 3:
		var tip = pencil_x(row)
		if tip > INK_START:
			continue
		var start = maxf(dock(1)-200,tip)
		var end = minf(INK_START,tip+385)
		var last = Vector2(start-camera,ink_y(start,row))
		var x = start
		while x < end:
			x = minf(end,x+13)
			var pos = Vector2(x-camera,ink_y(x,row))
			var strength = 1.-smoothstep(230,385,x-tip)
			draw_line(last,pos,Color(EMBER,.23*strength),13,true)
			draw_line(last,pos,Color(EMBER,strength),3,true)
			last = pos
		var center = Vector2(tip-camera,ink_y(tip,row))
		halo(center.x,center.y,230,112,Color(1,.39,.18,.55))
		draw_set_transform(center,pencil_direction(tip,row).angle())
		draw_rect(Rect2(-42,-9,98,18),Color("e9a449"))
		draw_rect(Rect2(-42,-7,98,4),Color("ffe7aa"))
		draw_rect(Rect2(43,-10,9,20),Color("8b6356"))
		draw_rect(Rect2(52,-9,13,18),Color("ef8072"))
		draw_colored_polygon(PackedVector2Array([Vector2(-68,0),Vector2(-42,-9),Vector2(-42,9)]),Color("fee0ab"))
		draw_circle(Vector2(-66,0),3,Color.BLACK)
		draw_set_transform(Vector2.ZERO)

func draw_digit_gate():
	var center = opening_center(false)-Vector2(camera,0)
	for side in [-1,1]:
		var source = center+Vector2(0,side*(OPENING_RADIUS+48))
		halo(source.x,source.y,195,190,Color(1,.41,.16,.5))
		for i in 19:
			var offset = fposmod(i*36+flight_time*115,684)
			var pos = source+Vector2(12*sin(offset*.025),side*(50+offset))
			if pos.y < 0 or pos.y > GROUND:
				continue
			var digit = "3141592653589793238"[i]
			draw_string(ThemeDB.fallback_font,pos+Vector2(-12,10),digit,HORIZONTAL_ALIGNMENT_CENTER,24,28,EMBER)
			draw_circle(pos+Vector2(25*side,0),2,PAPER_GOLD)
		draw_set_transform(source,.23*sin(clock*4+side),Vector2.ONE*.72)
		draw_calculator(1,clock,false)
		draw_set_transform(Vector2.ZERO)

func draw_paper_storm():
	var center = opening_center(true)-Vector2(camera,0)
	for side in [-1,1]:
		var edge = center+Vector2(0,side*OPENING_RADIUS)
		halo(edge.x,edge.y,165,80,Color(1,.44,.2,.55))
		for i in 38:
			var depth = i*18.
			var y = edge.y+side*(depth+18)
			if y < -40 or y > GROUND+10:
				continue
			var turn = depth*.039+clock*5*side
			var size = .72+.25*cos(turn)
			var pos = Vector2(center.x+sin(turn)*26,y)
			draw_set_transform(pos,.42*sin(turn*1.4),Vector2.ONE*size)
			draw_rect(Rect2(-28,-18,56,36),Color("dfbc99"))
			draw_rect(Rect2(-28,-18,56,36),EMBER,false,2)
			for line_index in 4:
				draw_rect(Rect2(-21,-12+line_index*6,37-line_index*2,2),Color("715257"))
			draw_circle(Vector2(16,7),7,Color("bb5041"),false,2,true)
		draw_set_transform(Vector2.ZERO)

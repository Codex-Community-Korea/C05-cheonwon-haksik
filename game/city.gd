extends "res://game/lab.gd"

const CITY_SAVE = 5790.0
const CLOCK_X = 11060.0
const CLOCK_APPROACH = CLOCK_X-180
const RUSH_SPEED = 390.0
const RUSH_LIMIT = 10
const TIMEOUT_FADE = .65
var rush_start := -1.0
var timeout_left := 0.0
const FILE_PITS = [Vector2(1150,1910),Vector2(4350,5470),Vector2(6200,10260)]
# Each file tab is a one-way landing. The final set unfolds from the reader.
const BASE_TABS = [
	Vector3(1230,1360,65),Vector3(1440,1550,138),Vector3(1630,1760,66),
	Vector3(4435,4540,80),Vector3(4625,4720,160),Vector3(4805,4890,232),
	Vector3(4995,5110,142),Vector3(5175,5270,218),Vector3(5370,5450,120),
	Vector3(6285,6390,82),Vector3(6475,6570,164),Vector3(6655,6780,246),
	Vector3(7200,7650,260),Vector3(7735,7840,340),Vector3(7925,8050,420),
	Vector3(8390,8840,435),Vector3(8925,9030,515),Vector3(9115,9360,590),
	Vector3(9480,9610,465),Vector3(9740,9870,325),Vector3(10000,10130,175)]
# Floor coordinates use the same horizontal limits and height as FILE_TABS.
const OFFICE_STAIRS = [
	Vector3(3850,3980,80),Vector3(3660,3790,160),Vector3(3470,3600,240),Vector3(3280,3410,320),
	Vector3(3470,3600,400),Vector3(3660,3790,480),Vector3(3850,3980,555)]
const ROOF_STAIRS = [Vector3(7510,7735,340),Vector3(7340,7460,420),Vector3(7150,7270,500)]
const TURN_GATES = [4020,7690]
var pass_found := false
var clearance := [false,false]

const FILE_TABS = BASE_TABS + OFFICE_STAIRS + ROOF_STAIRS
# The three steps across the first pit and each necktie launch platform.
const LOOSE_TABS = [0,1,2,11,14]
const PAPER_LAYERS = 5
const LAYER_TIME = .24
var paper_wear := {}
const READERS = [4150.0,5660.0]
const DESKS = [750.0,3810.0,10600.0]
const PILE_HEIGHT = [208,260,312]
const TAP_GAIN = [.12,.112,.105]
const TAP_DRAIN = [.39,.42,.445]
const FALL_DURATION = .68
const SCANNERS = [2110,3000,4880,5970]
const FILE_INK = Color("141221")
const FILE_EDGE = Color("544e66")
const CITY_LIGHT = Color("ffe4aa")
var toppled = [false,false,false]
var pressure := 0.0
var fall_time := 0.0
var city_saved := false
var city_time := 0.0
const PAPER_LIFETIME = .72
var paper_landings: Array[Vector3] = []
var city_trail: Array[Vector2] = []
var reader_on := false
var admitted := false
var file_bridge := 0.0
var file_burst := 0.0
var burst_x := 0.0
var shared_push := false

# Each anchor stores the left grip x, height above the street and half-span.
const SKY_ROPES = [Vector3(6760,246,200),Vector3(8030,420,160)]
const OFFER = Vector2(9240,590)
var city_rope := -1
var rope_clock := 0.0
var release_pending := false
var cable_landing := 0.0
var offer_taken := false
var offer_glow := 0.0

const LOW_SHUTTERS = [2380.0,2690.0]
const SHUTTER_HALF = 53.0

func begin_city_slide():
	for x in LOW_SHUTTERS:
		if absf(absf(hero-x)-SHUTTER_HALF) < 2 and altitude == 0 and windup == 0:
			slide_direction = signf(x-hero)
			slide_left = SLIDE_DURATION
			return
	begin_slide()

func under_shutter(wx:float) -> bool:
	for x in LOW_SHUTTERS:
		if absf(wx-x) < SHUTTER_HALF:
			return true
	return false

func city_friend_crouch() -> float:
	for x in LOW_SHUTTERS:
		if absf(friend_x-x) < 94:
			return 1-smoothstep(46,94,absf(friend_x-x))
	return 0

func draw_low_shutters():
	for wx in LOW_SHUTTERS:
		var x = wx-camera
		if x < -100 or x > 2020:
			continue
		var y = GROUND-72
		for side in [-1,1]:
			draw_rect(Rect2(x+side*36-3,0,6,y-228),FILE_INK)
		draw_rect(Rect2(x-62,y-240,124,32),FILE_INK)
		draw_rect(Rect2(x-44,y-210,88,210),FILE_INK)
		for row in 13:
			draw_rect(Rect2(x-40,y-205+row*15,80,4),FILE_EDGE)
		draw_rect(Rect2(x-49,y-14,98,14),FILE_INK)
		for i in 6:
			draw_line(Vector2(x-44+i*15,y-3),Vector2(x-36+i*15,y-12),CITY_LIGHT,5)
		halo(x,GROUND-28,168,82,Color(1,.77,.48,.35))
		for j in 3:
			var point = Vector2(x-14+j*14,GROUND-30)
			for side in [-1,1]:
				draw_line(point+Vector2(-5,side*7),point+Vector2(3,0),CITY_LIGHT,2,true)

func cable_pivot(r:Vector3) -> Vector2:
	return Vector2(r.x+r.z,GROUND-r.y-98-r.z*.9)

func cable_feet(r:Vector3,phase_angle:float) -> Vector2:
	var angle = -atan(1/.9)*cos(phase_angle)
	return cable_pivot(r)+Vector2(sin(angle),cos(angle))*r.z*sqrt(1.81)+Vector2(0,98)

func ride_cable(dt:float,axis:float) -> bool:
	if city_rope < 0:
		if not held:
			return false
		for i in SKY_ROPES.size():
			var r = SKY_ROPES[i]
			if absf(hero-r.x) < 39 and absf(altitude*ACTOR_SCALE-r.y) < 48 and speed >= 0:
				city_rope = i
				rope_clock = 0
				upper_step = -1
				windup = 0
				jump_buffer = 0
				speed = 0
				lift = 0
				face = 1
				break
		return city_rope >= 0
	if jump_buffer > 0:
		release_pending = true
		jump_buffer = 0
	# Queue an early jump until the outward arc can reach the landing.
	if release_pending and absf(fposmod(rope_clock,TAU)-PI) <= .78:
		var r = SKY_ROPES[city_rope]
		cable_landing = r.x+2*r.z+85
		city_rope = -1
		release_pending = false
		lift = 740
		speed = 300
		return false
	rope_clock += dt*(2.05+axis*.42)
	var feet = cable_feet(SKY_ROPES[city_rope],rope_clock)
	hero = feet.x
	altitude = (GROUND-feet.y)/ACTOR_SCALE
	return true

func city_handhold(companion:bool) -> bool:
	if not companion:
		return city_rope >= 0
	for r in SKY_ROPES:
		if friend_x > r.x and friend_x < r.x+2*r.z and friend_height < r.y+1:
			return true
	return false

func draw_city_tie(pivot:Vector2,grip:Vector2):
	var length = pivot.distance_to(grip)
	draw_line(Vector2(pivot.x,0),pivot,FILE_INK,5)
	halo(grip.x,grip.y,102,102,Color(1,.84,.56,.55))
	draw_set_transform(pivot,(grip-pivot).angle()-PI*.5)
	var tip = Vector2(0,length+14)
	var left = Vector2(-26,length-8)
	var right = Vector2(26,length-8)
	var silk = Color("352039")
	var trim = Color("b5979f")
	draw_colored_polygon(PackedVector2Array([Vector2(-9,13),Vector2(9,13),right,tip,left]),silk)
	draw_colored_polygon(PackedVector2Array([Vector2(0,14),Vector2(9,13),right,tip]),Color("24192e"))
	for y in range(43,int(length)-24,39):
		var w = lerpf(9,26,(y-13)/(length-21))
		for offset in [0,7]:
			draw_line(Vector2(-w,y+offset+8),Vector2(w-1,y+offset-8),trim,4 if offset == 0 else 1.5,true)
	draw_polyline(PackedVector2Array([Vector2(-9,13),left,tip,right,Vector2(9,13)]),trim,2,true)
	draw_polyline(PackedVector2Array([left,tip,right]),CITY_LIGHT,3,true)
	var knot = PackedVector2Array([Vector2(-20,-11),Vector2(20,-11),Vector2(10,18),Vector2(-10,18)])
	draw_colored_polygon(knot,FILE_INK)
	draw_colored_polygon(PackedVector2Array([knot[0],knot[1],Vector2(0,12)]),Color("513451"))
	knot.append(knot[0])
	draw_polyline(knot,trim,2,true)
	draw_set_transform(Vector2.ZERO)

func offer_center() -> Vector2:
	return Vector2(OFFER.x,GROUND-OFFER.y-78+sin(clock*2)*8)

func draw_sky_course():
	if camera < 4120:
		return
	var rise = smoothstep(6100,8950,hero)*(1-smoothstep(9340,10400,hero))
	halo(960,930,2700,760,Color(.79,.72,1,.3*rise))
	for i in 12:
		var x = fposmod(i*359-camera*.72+clock*11,2600)-340
		halo(x,690+sin(i*7.3)*145,680,150,Color(.92,.82,1,.13*rise))
	for i in SKY_ROPES.size():
		var r = SKY_ROPES[i]
		var pivot = cable_pivot(r)-Vector2(camera,0)
		var grip = cable_feet(r,rope_clock if city_rope == i else 0)-Vector2(camera,98)
		if pivot.x < -300 or pivot.x > 2220:
			continue
		if city_rope != i and city_handhold(true) and r.x < friend_x and friend_x < r.x+2*r.z:
			grip = Vector2(friend_x-camera,GROUND-friend_height-98)
		draw_city_tie(pivot,grip)
	var goal = Vector2(OFFER.x-camera,GROUND-OFFER.y-78)
	if absf(goal.x-960) < 1200:
		halo(goal.x,goal.y,650,540,Color(1,.8,.47,.33+offer_glow*.4))
		for i in 24:
			var t = fposmod(clock*.21+i*.618,1.)
			var p = goal+Vector2(cos(i*4.1)*t*300,(.5-t)*340)
			draw_circle(p,1+i%3,Color(CITY_LIGHT,sin(t*PI)))
		if not offer_taken:
			draw_offer(offer_center()-Vector2(camera,0))
		else:
			draw_arc(goal,6+230*(1-offer_glow),0,TAU,64,Color(CITY_LIGHT,offer_glow),3,true)

func draw_offer(center:Vector2,zoom:=1.0):
	draw_set_transform(center,0,Vector2.ONE*zoom)
	draw_rect(Rect2(-Vector2(30,19),Vector2(60,38)),CITY_LIGHT)
	for side in [-1,1]:
		draw_line(Vector2(0,4),Vector2(29*side,-18),FILE_EDGE,3,true)
	draw_circle(Vector2(0,4),5,FILE_INK)
	draw_set_transform(Vector2.ZERO)

func push_files(dt:float,pressed:bool):
	for i in DESKS.size():
		if toppled[i]:
			continue
		var stop = DESKS[i]-76
		if fall_time > 0:
			fall_time += dt
			if fall_time >= FALL_DURATION:
				toppled[i] = true
				burst_x = DESKS[i]+PILE_HEIGHT[i]*.55
				file_burst = 1
				fall_time = 0
				pressure = 0
				return
		else:
			# The stack springs back even between consecutive taps.
			pressure = maxf(0,pressure-dt*TAP_DRAIN[i])
			if pressure == 0:
				shared_push = false
			if hero >= stop-42 and pressed and altitude == 0:
				shared_push = i == 2 and (pressure >= .45 or shared_push) and absf(friend_x-hero) < 112
				pressure = minf(1,pressure+TAP_GAIN[i]*(1.55 if shared_push else 1.0))
				if pressure >= 1:
					fall_time = dt
				effort = 1
				face = 1
		if hero >= stop:
			hero = stop
			speed = 0
		return

func draw_file_stack(i:int):
	var x = DESKS[i]-camera
	if x < -500 or x > 2120:
		return
	var height = PILE_HEIGHT[i]
	var active = toppled.find(false) == i
	var charge = pressure if active else 0.0
	var t = 1.0 if toppled[i] else (clampf(fall_time/FALL_DURATION,0,1) if active else 0.0)
	var impact = smoothstep(.78,1,t)
	var angle = lerpf(charge*.28,PI*.5,pow(minf(1,t/.78),2))
	var anchor = Vector2(x+54,GROUND)
	var thickness = lerpf(1,.09,impact)
	draw_set_transform_matrix(Transform2D(angle,anchor).scaled_local(Vector2(thickness,1)))
	for j in int(height/26):
		var y = -26*(j+1)
		var dx = sin(j*4.2+i)*5-6
		draw_rect(Rect2(-110+dx,y,110,26),Color("f7f6fd"))
		for k in 4:
			draw_rect(Rect2(-106+dx,y+4+k*5,102,1.5),Color("c4c4d2"))
		draw_rect(Rect2(-116+dx,y,119,5),Color.WHITE if j%3 else Color("e3e1ef"))
		draw_rect(Rect2(-102+dx+(j%3)*28,y-5,23,7),Color("fffefa"))
		draw_rect(Rect2(-86+dx,y+1,6,18),Color("acaec0"))
	draw_set_transform(Vector2.ZERO)
	if t < .78:
		var top = anchor+Vector2(-53,-height-12).rotated(angle)
		draw_cv(top.x,top.y,angle-.14,.96,1,Color.WHITE)
	if active and absf(hero-DESKS[i]) < 204 and t == 0:
		var bar = Vector2(x-78,GROUND-height-86)
		draw_rect(Rect2(bar-Vector2(4,4),Vector2(164,20)),FILE_INK)
		draw_rect(Rect2(bar,Vector2(156,12)),FILE_EDGE)
		draw_rect(Rect2(bar,Vector2(156*charge,12)),CITY_LIGHT)
		for j in range(1,5):
			draw_rect(Rect2(bar+Vector2(31*j,0),Vector2(2,12)),FILE_INK)
		if charge > 0:
			halo(bar.x+156*charge,bar.y+6,48,44,Color(1,.8,.46,.65))

func rush_seconds_left() -> int:
	if rush_start < 0:
		return RUSH_LIMIT
	return maxi(0,RUSH_LIMIT-floori(city_time-rush_start+.000001))

func draw_rush_timer():
	if timeout_left > 0:
		draw_rect(Rect2(0,0,1920,1080),Color(.09,.025,.08,.42+.52*(1-timeout_left/TIMEOUT_FADE)))
		caption("천원학식 마감",960,552,52,Color("ffb29b"))
	elif rush_start >= 0 and absf(CLOCK_X-camera-960) > 780:
		var seconds = rush_seconds_left()
		var tint = Color("ff9389") if seconds <= 3 else CITY_LIGHT
		draw_rect(Rect2(866,40,188,72),Color(.07,.055,.13,.84))
		caption("00:%02d" % seconds,960,92,46,tint)

func draw_deadline_clock():
	var x = CLOCK_X-camera
	if x < -200 or x > 2120:
		return
	var elapsed = maxf(0,city_time-rush_start) if rush_start >= 0 else 0.0
	var digits = "00:%02d" % rush_seconds_left()
	var y = GROUND-250
	var light = CITY_LIGHT if rush_start < 0 else Color("ffb37c")
	var pulse = sin(PI*minf(1,elapsed/1.2))
	halo(x,y,520,340,Color(light,.26+pulse*.52))
	draw_rect(Rect2(x-9,y,18,250),FILE_INK)
	draw_rect(Rect2(x-30,GROUND-10,60,10),FILE_INK)
	draw_rect(Rect2(x-163,y-79,326,158),FILE_INK)
	draw_rect(Rect2(x-157,y-73,314,146),Color(light,.65),false,2)
	caption("천원학식 마감까지",x,y-26,29,light)
	var dial = Vector2(x-96,y+22)
	draw_circle(dial,32,light,false,4,true)
	for i in 12:
		var hand = Vector2.UP.rotated(i*TAU/12)
		draw_line(dial+hand*24,dial+hand*28,light,2,true)
	draw_line(dial,dial+Vector2.UP.rotated(elapsed*TAU/RUSH_LIMIT)*23,light,4,true)
	draw_line(dial,dial+Vector2(12,-7),light,4,true)
	draw_circle(dial,4,light)
	caption(digits,x+37,y+46,69,light)

func rush_strength() -> float:
	if rush_start < 0 or hero < CLOCK_APPROACH or slide_left > 0:
		return 0.0
	return smoothstep(250,RUSH_SPEED,absf(speed))

func draw_rush_wind():
	var strength = rush_strength()
	if strength <= 0:
		return
	var direction = signf(speed)
	var feet = Vector2(hero-camera,GROUND-altitude*ACTOR_SCALE)
	var frost = Color("dbeaff")
	# Drive the streaks by distance travelled, including when the camera stops.
	for i in 46:
		var depth = (i%5)*.25
		var x = fposmod(i*937.6-hero*(2.8+depth*3.2),2640)-360
		var y = fposmod(i*413.3,1080)
		var edge = smoothstep(190,800,absf(x-960))*.6+.4
		var streak = Vector2(direction*(92+depth*256)*strength,(800-y)*.024)
		var tip = Vector2(x,y)
		var middle = tip+streak*.25
		var width = Vector2(0,1+depth*2.5)
		var tint = Color(frost,strength*edge*(.18+.37*depth))
		var clear = Color(frost,0)
		draw_polygon(PackedVector2Array([tip,middle-width,tip+streak,middle+width]),
			PackedColorArray([clear,tint,clear,tint]))
	# Short, warm trails follow the runner against the cooler passing air.
	for i in 9:
		var age = fposmod(city_time*2.2+i*.618,1.)
		var point = feet-Vector2(direction*(14+age*235*strength),16+i*9+sin(age*5+i)*7)
		var alpha = strength*sin(PI*age)
		draw_line(point,point+Vector2(direction*(22+i*4),0),Color(CITY_LIGHT,alpha*.66),1.8,true)
		halo(point.x,point.y,88,12,Color(CITY_LIGHT,alpha*.36))
	if altitude == 0:
		for i in 12:
			var t = fposmod(city_time*2.7+i*.382,1.)
			var spark = feet-Vector2(direction*(12+t*(120+i*12)),4+sin(t*PI)*(10+i*3))
			var glow_amount = strength*(1-t)
			halo(spark.x,spark.y,34,19,Color(CITY_LIGHT,glow_amount*.6))
			draw_circle(spark,1+i%3,Color(CITY_LIGHT,glow_amount))

func draw_home_stretch():
	if camera+1920 < DESKS[2]:
		return
	var start = DESKS[2]-camera
	var shine = smoothstep(DESKS[2],DESKS[2]+1150,hero)
	draw_rect(Rect2(start,GROUND,2420,238),Color("1c192d"))
	draw_rect(Rect2(start,GROUND,2420,3),Color(CITY_LIGHT,.36+shine*.48))
	for i in 22:
		var x = start+i*110
		draw_line(Vector2(x,GROUND+6),Vector2(x+(x-960)*.22,1080),Color(.44,.4,.57,.26),2)
		var twinkle = .5+.5*sin(clock*2+i)
		halo(x,GROUND+14,92,180,Color(1,.79,.5,.12*twinkle*shine))
		draw_circle(Vector2(x,GROUND-14-twinkle*40),2,Color(CITY_LIGHT,.6*shine))

func reset_city(retry:bool):
	memory_age = -1
	paper_landings.clear()
	paper_wear.clear()
	rush_start = -1
	timeout_left = 0
	release_pending = false
	cable_landing = 0
	if not retry:
		city_saved = false
		toppled = [false,false,false]
		city_time = 0
		admitted = false
		pass_found = false
		clearance = [false,false]
	city_rope = -1
	offer_taken = false
	offer_glow = 0
	reader_on = admitted
	file_bridge = 1 if admitted else 0
	city_trail.clear()
	shared_push = false
	pressure = 0
	fall_time = 0
	file_burst = 0
	dropping = 0
	upper_step = -1
	altitude = 0
	lift = 0
	jump_buffer = 0
	windup = 0
	slide_left = 0
	speed = 0
	effort = 0
	friend_height = 0
	friend_on_platform = false
	friend_landing = 0
	friend_assist = 0
	if retry:
		hero = CITY_SAVE if city_saved else START_HERO
		friend_x = hero-FOLLOW_GAP
		camera = maxf(0,hero-740)
		face = 1
		friend_face = 1
		blink = 0

func layers_left(i:int) -> int:
	return PAPER_LAYERS-floori(paper_wear.get(i,0.0)/LAYER_TIME)

func wear_paper_step(dt:float):
	var i = upper_step
	if i not in LOOSE_TABS or windup > 0:
		return
	var before = layers_left(i)
	paper_wear[i] = minf(PAPER_LAYERS*LAYER_TIME,paper_wear.get(i,0.0)+dt)
	var after = layers_left(i)
	if after < before:
		var tab = FILE_TABS[i]
		var x = tab.x+12 if after%2 == 0 else tab.y-12
		paper_landings.append(Vector3(x,GROUND-tab.z+after*5,city_time))
	if after == 0:
		upper_step = -1

func scan_phase(i:int) -> float:
	return fposmod(city_time+i*.63,2.6-i*.21)

func city_step(dt:float,previous:float,pressed:bool) -> bool:
	city_time += dt
	while not paper_landings.is_empty() and city_time-paper_landings[0].z >= PAPER_LIFETIME:
		paper_landings.pop_front()
	if rush_start < 0 and offer_taken and toppled[2] and hero >= CLOCK_APPROACH:
		rush_start = city_time
	blink += dt
	file_burst = maxf(0,file_burst-dt)
	effort = move_toward(effort,0,dt*4)
	for x in LOW_SHUTTERS:
		if absf(hero-x) < SHUTTER_HALF and slide_left <= .18:
			hero = x+signf(hero-x)*SHUTTER_HALF
			speed = 0
	push_files(dt,pressed)
	check_turns()
	if not city_saved and hero >= CITY_SAVE:
		city_saved = true
		blink = 0
	if not admitted:
		if not reader_on and hero >= READERS[0]+FOLLOW_GAP and altitude == 0:
			reader_on = true
			city_trail.clear()
		if hero < READERS[0]:
			reader_on = false
		file_bridge = move_toward(file_bridge,1 if reader_on and friend_x == READERS[0] else 0,dt*2.8)
		if file_bridge < 1 and hero >= 4305 and altitude == 0 and windup > 0:
			windup = .075
		if file_bridge < 1 and hero > 4310:
			hero = 4310
			speed = 0
		if hero >= READERS[1] and altitude == 0 and file_bridge == 1:
			admitted = true
		elif hero > READERS[1]+38:
			hero = READERS[1]+38
			speed = 0
	if city_rope >= 0:
		return false
	if upper_step >= 0:
		var tab = FILE_TABS[upper_step]
		if hero < tab.x or hero > tab.y:
			upper_step = -1
		else:
			wear_paper_step(dt)
	if upper_step < 0 and lift <= 0:
		for i in FILE_TABS.size():
			if not tab_available(i):
				continue
			var tab = FILE_TABS[i]
			if hero >= tab.x and hero <= tab.y and previous >= tab.z-.01 and altitude*ACTOR_SCALE <= tab.z:
				if lift < 0:
					paper_landings.append(Vector3(hero,GROUND-tab.z,city_time))
				upper_step = i
				altitude = tab.z/ACTOR_SCALE
				lift = 0
				landing = .32
				break
	offer_glow = maxf(0,offer_glow-dt)
	if not offer_taken and absf(hero-OFFER.x) < 48 and absf(altitude*ACTOR_SCALE-OFFER.y) <= 90:
		offer_taken = true
		offer_glow = 1
		release_memory(offer_center(),CITY_LIGHT)
	for pit in FILE_PITS:
		if hero > pit.x and hero < pit.y and altitude == 0 and windup == 0:
			dropping = .001
			return true
	for i in SCANNERS.size():
		if absf(hero-SCANNERS[i]) < 23 and scan_phase(i) < .72:
			reset_city(true)
			return true
	return false

func advance_city_friend(dt:float,distance:float,height:float):
	# The friend replays the route later and may be on a different step.
	var supported = false
	if height > 0:
		for i in FILE_TABS.size():
			var tab = FILE_TABS[i]
			if friend_x >= tab.x and friend_x <= tab.y and absf(height-tab.z) < .05 and tab_available(i):
				supported = true
				break
	advance_friend_pose(dt,distance,height,false,supported)

func follow_city(dt:float):
	var old = friend_x
	var point = Vector2(hero,altitude*ACTOR_SCALE)
	if city_rope >= 0:
		# Wait on the ledge. Replay only the last outward swing after release.
		var r = SKY_ROPES[city_rope]
		friend_x = move_toward(friend_x,r.x-28,dt*290)
		advance_city_friend(dt,absf(friend_x-old),move_toward(friend_height,r.y,dt*370))
		if rope_clock < .06 or fposmod(rope_clock,TAU) < dt*2.5:
			city_trail.clear()
			city_trail.append(Vector2(r.x,r.y))
		if city_trail.is_empty() or city_trail[-1].distance_to(point) >= 3:
			city_trail.append(point)
		return
	if reader_on and not admitted and hero <= 4310 and altitude == 0:
		city_trail.clear()
	if city_trail.is_empty() or city_trail[-1].distance_to(point) >= 3:
		city_trail.append(point)
	var h = friend_height
	if reader_on and not admitted:
		friend_x = move_toward(friend_x,READERS[0],dt*380)
		h = 0
	else:
		# Replay the actual jumps, catching up once both readers are lit.
		var budget = dt*(720 if admitted and hero-friend_x > 135 else 520)
		while city_trail.size() > 1 and budget > 0:
			var target = city_trail[0]
			var settled = h == 0 or (upper_step >= 0 and absf(h-point.y) < .1)
			if city_trail.size() < 28 and absf(hero-target.x) < FOLLOW_GAP and (settled or lift != 0):
				break
			var pos = Vector2(friend_x,h)
			var next = pos.move_toward(target,budget)
			budget -= pos.distance_to(next)
			friend_x = next.x
			h = next.y
			if next == target:
				city_trail.pop_front()
			else:
				break
	if shared_push and (pressure > 0 or file_burst > 0) and hero >= DESKS[2]-90 and h == 0:
		friend_x = move_toward(friend_x,hero-32,dt*280)
	advance_city_friend(dt,absf(friend_x-old),h)

func draw_cv(x:float,y:float,angle:float,size:float,opacity:float,paper:=Color("d1c7e3")):
	draw_set_transform(Vector2(x,y),angle,Vector2.ONE*size)
	var ink = Color(.20,.17,.29,opacity)
	draw_rect(Rect2(-24,-32,48,64),Color(paper,opacity))
	draw_rect(Rect2(-18,-25,15,18),ink)
	draw_circle(Vector2(-10,-19),3,Color(paper,opacity))
	for i in 3:
		draw_rect(Rect2(1,-24+i*6,17,2),ink)
	for i in 5:
		draw_rect(Rect2(-18,i*5,26+i%3*5,1.5),ink)
	draw_set_transform(Vector2.ZERO)

func draw_paper_step(i:int,x:float,y:float,w:float):
	var layers = layers_left(i)
	draw_rect(Rect2(x+3,y+4,w,layers*5+1),Color(.08,.06,.17,.52))
	for j in range(layers-1,-1,-1):
		var inset = [0,-3,2,-1,3][j]
		var sheet = Rect2(x+inset,y+j*5,w,7)
		draw_rect(sheet,Color("a6a4bd"))
		draw_rect(Rect2(sheet.position,Vector2(w,5)),Color.WHITE if j == 0 else Color("e6e5f3"))
	# Loose sheets have a curled gold corner instead of a metal clip.
	if i in LOOSE_TABS:
		var curl = 10+sin(city_time*5+i)*3
		var tip = Vector2(x+w-5,y-curl)
		draw_colored_polygon(PackedVector2Array([Vector2(x+w-25,y),tip,Vector2(x+w,y+4)]),CITY_LIGHT)
		if layers == 1:
			halo(x+w*.5,y,w*1.4,35,Color(1,.49,.27,.48+.25*sin(city_time*17)))
		return
	draw_colored_polygon(PackedVector2Array([Vector2(x+w-15,y),Vector2(x+w,y),Vector2(x+w-5,y+9)]),Color("c2c0d3"))
	draw_rect(Rect2(x+11,y,8,16),Color("747387"),false,2)
	draw_line(Vector2(x+15,y+3),Vector2(x+15,y+11),FILE_EDGE,1.5)

func draw_landing_papers():
	for hit in paper_landings:
		var t = (city_time-hit.z)/PAPER_LIFETIME
		for j in 5:
			var side = -1 if j%2 == 0 else 1
			var phase_offset = hit.x*.07+j*2.4
			var x = hit.x-camera+side*(8+t*(58+j*14))+sin(phase_offset+t*9)*9*t
			var y = hit.y-4-(180+52*sin(phase_offset))*t+245*t*t
			var angle = side*(.35+t*4)+sin(phase_offset+t*8)*.6
			draw_cv(x,y,angle,.22+.04*(j%3),1-smoothstep(.46,1,t),Color.WHITE)

func draw_city():
	draw_office_skyline()
	for i in 28:
		var x = fposmod(i*427.0-camera*.54+38*sin(clock+i),2080)-80
		var y = fposmod(i*149+clock*(22+i%5*8),1050)-70
		draw_cv(x,y,sin(clock*.7+i)*.75,.45+i%4*.19,.09+i%3*.045)
	var left = -camera
	for pit in FILE_PITS:
		draw_office_floor(left,pit.x-camera)
		left = pit.y-camera
		halo((pit.x+pit.y)*.5-camera,1000,870,360,Color(.53,.42,.83,.32))
	if offer_taken:
		draw_office_floor(left,1920)
		draw_home_stretch()
		draw_rush_wind()
		draw_deadline_clock()
	draw_low_shutters()
	draw_sky_course()
	for i in FILE_TABS.size():
		if not tab_available(i):
			continue
		var tab = FILE_TABS[i]
		var x = tab.x-camera
		if tab.y < camera or x > 1920:
			continue
		var reveal = smoothstep(0,.5,file_bridge-(i-3)*.09) if 3 <= i and i < 9 else 1.0
		draw_paper_step(i,x,GROUND-tab.z+(1-reveal)*590,tab.y-tab.x)
	draw_landing_papers()
	draw_turns()
	for i in SCANNERS.size():
		var x = SCANNERS[i]-camera
		if x < -120 or x > 2040:
			continue
		var t = scan_phase(i)
		var active = t < .72
		var warning = t > 2.12-i*.21
		var light = Color("ff928e") if active else (CITY_LIGHT if warning else Color("a8d4da"))
		for side in [-1,1]:
			draw_rect(Rect2(x+side*75-9,386,18,458),Color(.06,.05,.1,.63))
			draw_rect(Rect2(x+side*75-3,418,6,392),Color(light,.22))
		draw_rect(Rect2(x-94,358,188,52),FILE_INK)
		for j in 5:
			draw_rect(Rect2(x-61+j*26,379,18,7),light if active or j < (t-.72)/(1.88-i*.21)*5 else FILE_EDGE)
		halo(x,412,210,122,Color(light,.32))
		if active or warning:
			draw_rect(Rect2(x-18,410,36,434),Color(light,.28 if active else .07))
			draw_line(Vector2(x,410),Vector2(x,844),Color(light,1 if active else .35),6 if active else 1)
	checkpoint_lantern(CITY_SAVE,city_saved and (blink < .2 or blink > .4))
	for i in READERS.size():
		var x = READERS[i]-camera
		var lit = reader_on if i == 0 else admitted
		draw_rect(Rect2(x-47,GROUND-7,94,10),CITY_LIGHT if lit else FILE_EDGE)
		halo(x,GROUND-20,196,192,Color(1,.8,.46,.58 if lit else .16))
		for j in 2:
			draw_circle(Vector2(x-11+j*22,GROUND-156),8,CITY_LIGHT if (reader_on if j == 0 else admitted) else FILE_EDGE,true)
			draw_circle(Vector2(x-11+j*22,GROUND-156),9,CITY_LIGHT,false,1.5)
	if not admitted:
		draw_rect(Rect2(4308-camera,GROUND-166+file_bridge*166,16,166*(1-file_bridge)),FILE_INK)
	for i in DESKS.size():
		if offer_taken or DESKS[i] < OFFER.x:
			draw_file_stack(i)
	if file_burst > 0:
		if shared_push:
			for i in 7:
				var t = fposmod((1-file_burst)*1.7+i*.14,1.)
				var x = lerpf(friend_x,burst_x,t)-camera
				var y = GROUND-72-sin(t*PI)*(45+i*6)
				halo(x,y,48,48,Color(1,.78,.43,.45*file_burst))
				draw_circle(Vector2(x,y),2.5,Color(CITY_LIGHT,file_burst))
		for i in 8:
			var age = 1-file_burst
			draw_cv(burst_x-camera+age*(i-3)*88,GROUND-60-age*(220+i%3*144),i+age*5,.85,file_burst*.8)
		for i in 3:
			halo(lerpf(burst_x,hero,1-file_burst)-camera,GROUND-72-sin(file_burst*PI)*(70+i*34),38,38,Color(1,.83,.5,file_burst))

func draw_office_floor(a:float,b:float):
	a = maxf(a,-10)
	b = minf(b,1930)
	if a >= b:
		return
	draw_rect(Rect2(a,GROUND,b-a,240),FILE_INK)
	draw_rect(Rect2(a,GROUND,b-a,3),FILE_EDGE)
	for i in range(ceil((a+camera)/112),floor((b+camera)/112)):
		var x = i*112-camera
		for j in 2:
			draw_rect(Rect2(x+3,GROUND+10+j*98,106,92),Color("201d30"))
			draw_rect(Rect2(x+34,GROUND+29+j*98,44,11),FILE_EDGE)
			draw_rect(Rect2(x+37,GROUND+32+j*98,38,5),FILE_INK)

func tab_available(i:int) -> bool:
	if i < BASE_TABS.size():
		return (offer_taken or BASE_TABS[i].x < OFFER.x) and layers_left(i) > 0
	var n = i-BASE_TABS.size()
	if n < OFFICE_STAIRS.size():
		return toppled[1] and (n < 4 or pass_found)
	return true

func check_turns():
	if upper_step >= BASE_TABS.size():
		var n = upper_step-BASE_TABS.size()
		if n == 3:
			pass_found = true
		if n == OFFICE_STAIRS.size()-1 and pass_found:
			clearance[0] = true
		if n == OFFICE_STAIRS.size()+ROOF_STAIRS.size()-1:
			clearance[1] = true
	for i in TURN_GATES.size():
		if not clearance[i] and hero > TURN_GATES[i]-18:
			hero = TURN_GATES[i]-18
			speed = 0

func draw_turns():
	for i in TURN_GATES.size():
		var x = TURN_GATES[i]-camera
		if x < -130 or x > 2800:
			continue
		var bottom = GROUND if i == 0 else GROUND-240
		var light = CITY_LIGHT if clearance[i] else Color("ed9389")
		if not clearance[i]:
			var gate_y = bottom-120
			draw_rect(Rect2(x-34,gate_y-25,68,50),FILE_INK)
			draw_rect(Rect2(x-16,gate_y-9,32,23),light)
			draw_arc(Vector2(x,gate_y-9),10,PI,TAU,16,light,5,true)
			draw_circle(Vector2(x,gate_y+1),4,FILE_INK)
		draw_rect(Rect2(x-26,0,52,76),FILE_INK)
		if not clearance[i]:
			draw_rect(Rect2(x-12,76,24,bottom-221),FILE_INK)
			draw_rect(Rect2(x-12,bottom-95,24,95),FILE_INK)
			for y in range(88,bottom-150,48):
				draw_line(Vector2(x-10,y),Vector2(x+10,y+10),FILE_EDGE,5)
			draw_rect(Rect2(x-17,bottom-12,34,12),light)
		draw_circle(Vector2(x,54),9,light)
		halo(x,54,90,90,Color(light,.4))
		var stairs = OFFICE_STAIRS if i == 0 else ROOF_STAIRS
		if i == 0 and not toppled[1]:
			continue
		for j in stairs.size():
			var tab = stairs[j]
			var center = Vector2((tab.x+tab.y)*.5-camera,GROUND-tab.z)
			if j >= 4 and not pass_found:
				continue
			var destination = j == stairs.size()-1
			var badge = i == 0 and j == 3
			if destination or badge:
				var lit = pass_found if badge else clearance[i]
				var p = center-Vector2(0,66)
				halo(p.x,p.y,145,150,Color(1,.76,.4,.15 if lit else .65))
				if badge:
					if not lit:
						p.y += sin(city_time*3)*6
						draw_rect(Rect2(p-Vector2(23,16),Vector2(46,32)),CITY_LIGHT)
						draw_circle(p-Vector2(11,3),5,FILE_INK)
						draw_rect(Rect2(p.x-17,p.y+4,12,5),FILE_INK)
						for row in 3:
							draw_rect(Rect2(p.x,p.y-8+row*6,16,2),FILE_EDGE)
				else:
					draw_rect(Rect2(p.x-8,p.y,16,66),FILE_INK)
					draw_rect(Rect2(p.x-28,p.y-22,56,44),FILE_INK)
					draw_rect(Rect2(p.x-21,p.y-14,42,26),FILE_EDGE)
					draw_rect(Rect2(p.x-13,p.y-3,26,5),CITY_LIGHT if lit else Color("ff9789"))
			elif not clearance[i]:
				var dir = 1 if j >= 4 else -1
				for k in 2:
					var tip = center+Vector2(dir*(k*11-6),-19)
					for side in [-1,1]:
						draw_line(tip,tip+Vector2(-dir*7,side*7),CITY_LIGHT,2,true)

func draw_office_skyline():
	# A slower layer of occupied towers below the walkable file tabs.
	var offset = camera*.79
	for i in range(floori(offset/310)-1,floori((offset+1920)/310)+1):
		var x = i*310-offset
		var top = 790+sin(i*31.72)*115-150*smoothstep(4500,6450,offset)*(1-smoothstep(7300,8200,offset))
		var tint = Color(.105,.09,.18,.66)
		draw_rect(Rect2(x,top,258,1080-top),tint)
		draw_rect(Rect2(x+12,top-38,86,38),tint)
		for k in 5:
			draw_rect(Rect2(x+20,top-31+k*5,69,2),FILE_EDGE)
		draw_line(Vector2(x+193,top),Vector2(x+193,top-103),tint,4)
		draw_circle(Vector2(x+193,top-103),3,Color(1,.66,.54,.6+.33*sin(clock*2+i)))
		for row in range(0,ceili((1080-top)/53)):
			for col in 6:
				var glowing = sin(i*241+row*41+col*13.4) > .52
				var glass = Color(.99,.78,.53,.27) if glowing else Color(.57,.55,.74,.13)
				draw_rect(Rect2(x+15+col*39,top+16+row*53,31,33),glass)
				if glowing:
					draw_rect(Rect2(x+15+col*39,top+38+row*53,31,3),tint)
	for wx in [480,1080,1980,2360,3360,3600,6030,10340]:
		var x = wx-camera
		if x < -190 or x > 2050:
			continue
		var ink = Color(.09,.075,.15,.51)
		var y = GROUND-95
		for dx in [-74,66]:
			draw_rect(Rect2(x+dx,y,8,95),ink)
		draw_rect(Rect2(x-84,y,168,11),ink)
		draw_rect(Rect2(x+9,y-24,12,24),ink)
		draw_rect(Rect2(x-31,y-79,92,59),ink)
		draw_rect(Rect2(x-25,y-73,80,45),Color(.64,.63,.86,.35))
		for k in 4:
			draw_rect(Rect2(x-18,y-66+k*8,32+(k%3)*14,3),ink)
		for k in 6:
			draw_rect(Rect2(x-80+k%3*3,y-6*k-6,42,5),ink)

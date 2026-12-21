extends "res://game/library.gd"

const BELT_START = 10300.0
const BELT_END = 10800.0
const BELT_SPEED = 112.0
const DRIP_GAPS = [4,6]
const DRIP_PERIOD = 2.55
const DRIP_RELEASE = .85
const DRIP_Y = 138.0
const LAB_WIDTH = 11500.0
const FAN_START = 8200
const WIND_GAP = Vector2(8280,8540)
const SKY_HEIGHT = 330
const CATWALK = 5760
# Each gap stores its edges and the rise to the next landing.
const SKY_BREAKS = [
	Vector3(448,548,0), Vector3(7650,7750,0), Vector3(7950,8060,0),
	Vector3(8840,8940,55), Vector3(9140,9250,50), Vector3(9410,9540,-70),
	Vector3(9750,9840,45), Vector3(10050,10180,-80)
]
const LAB_BRIDGES = [Vector2(360,720),Vector2(7560,8280),Vector2(8540,10800)]
# Left edge, right edge and height above the lab floor.
const LAB_DECKS = [
	Vector3(5930,6110,78), Vector3(6150,6440,156),
	Vector3(6440,6630,234), Vector3(6680,6930,234),
	Vector3(6930,7210,156), Vector3(7280,7470,78),
	Vector3(6420,6950,78), Vector3(6550,6780,156)
]
var lab_trail: Array[Vector3] = []
var lab_friend_height := 0.0
const CARD_HAND = Vector2(-41,-65)
const PROFESSOR = Vector2(7430,360)
const PRESS_HALF = 72.0
const CARD_LOCK = .30
const CARD_RELEASE = CARD_LOCK + 1.10
const CARD_FLIGHT = 1.05
var card_warning := 0.0
var throw_time := 0.0
var card_target := Vector2.ZERO
var card_pos := Vector2.ZERO
var card_flying := false
const ROBOT_X = 1570.0
const SWEEP_START = 1.05
const SWEEP_END = 1.39
const RELEASE_TIME = .34
var grab_time := -1.0
var grab_start := Vector2.ZERO
const LAB_SAVE = 2860.0
const LEVERS = [1220.0]
const SENSOR_X = 4020.0
const LOAD_START = 4230.0
const SENSOR_GATE = 4420.0
const LOAD_HEIGHT = 68.0
const LOAD_HALF = 36.0
var load_x := LOAD_START
var sensor_open := 0.0
const PRESSES = [2200.0, 3560.0, 4990.0, 5430.0]
const PIT_HALF = 60.0
const DUCT_HALF = 42.0
const ACID_PITS = [780.0, 1810.0, 3220.0, 4610.0, 6320.0, 7030.0]
const DUCTS = [2560.0, 3900.0]
const STEEL = Color("25232a")
const BRASS = Color("996d48")
const AMBER = Color("ffcb75")
var lab_saved := false
var lab_time := 0.0
var lever_pull := 0.0
var lever_index := -1
var lab_flash := 0.0

const GAP_DEPTH = 260.0
var edge_grace := 0.0

func final_gap(x:float) -> Vector3:
	if x > WIND_GAP.y and x < 10300:
		for gap in SKY_BREAKS:
			if x > gap.x and x < gap.y:
				return gap
	return Vector3.ZERO

func lab_floor(x:float) -> float:
	if final_gap(x) != Vector3.ZERO:
		return GROUND+GAP_DEPTH
	var bench = smoothstep(350,610,x)-smoothstep(1390,1650,x)
	var rise = smoothstep(2960,3130,x)-smoothstep(3660,3830,x)
	var last = smoothstep(4440,4560,x)-smoothstep(5540,5700,x)
	var sky = smoothstep(8450,WIND_GAP.y,x)-smoothstep(BELT_START,BELT_END,x)
	var rise_steps = 0.0
	if x >= WIND_GAP.y and x < 10300:
		for gap in SKY_BREAKS:
			rise_steps += gap.z*smoothstep(gap.x,gap.y,x)
	return GROUND-SKY_HEIGHT*sky-72*bench-115*rise-86*last-rise_steps

func reset_lab(retry:bool):
	memory_age = -1
	edge_grace = 0
	grab_time = -1
	dropping = 0
	upper_step = -1
	standing_on_box = false
	push = false
	effort = 0
	if not retry or load_x != SENSOR_X:
		load_x = LOAD_START
		sensor_open = 0
	lab_trail.clear()
	lab_friend_height = 0
	position = Vector2.ZERO
	scale = Vector2.ONE
	hop_duration = 0
	friend_height = 0
	friend_landing = 0
	if not retry:
		lab_saved = false
		lab_time = 0
	card_warning = 0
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

const CONTACT_TIME = .92

func press_phase(i:int,offset:=0.0) -> float:
	return fposmod(lab_time+offset+i*.83,2.55 if i < 2 else 2.15)

func press_clearance(i:int,offset:=0.0) -> float:
	var t = press_phase(i,offset)
	return 170*(1-smoothstep(.65,CONTACT_TIME,t)+smoothstep(1.32,1.72,t))

func update_press_shake():
	var offset = Vector2.ZERO
	var zoom = 0.0
	for i in PRESSES.size():
		var age = press_phase(i)-CONTACT_TIME
		if age < 0 or age >= .21:
			continue
		var distance = absf(PRESSES[i]-camera-960)
		var force = (1-smoothstep(540,1030,distance))*pow(1-age/.21,2)
		offset += Vector2(3*sin(age*145),9*cos(age*112))*force
		zoom = maxf(zoom,.018*force)
	# A slight overscan keeps the edges covered during the impact.
	scale = Vector2.ONE*(1+zoom)
	position = offset-Vector2(960,540)*zoom

func draw_press_dust(sx:float,y:float,age:float):
	if age < 0 or age >= .42:
		return
	var t = age/.42
	for side in [-1,1]:
		for j in 9:
			var travel = (1-pow(1-t,3))*(23+(j*31)%90)
			var rise = sin(t*PI*.78)*(8+(j*17)%36)
			var pt = Vector2(sx+side*(PRESS_HALF+travel),y-3-rise)
			draw_circle(pt,3+(j%4)*2+8*t,Color("efd3ad",.33*(1-t)))

func begin_lab_slide():
	# Let a stopped player duck under the pipe without a running start.
	for x in DUCTS:
		if absf(absf(hero-x)-DUCT_HALF) < 1 and altitude == 0 and windup == 0 and slide_left == 0 and not held and not done:
			slide_direction = signf(x-hero)
			slide_left = SLIDE_DURATION
			return
	begin_slide()

func check_lab_decks(previous_height:float):
	if upper_step >= 0:
		var current = LAB_DECKS[upper_step]
		if hero < current.x or hero > current.y:
			upper_step = -1
		return
	if lift > 0 or previous_height <= 0:
		return
	for i in LAB_DECKS.size():
		var deck = LAB_DECKS[i]
		if hero >= deck.x and hero <= deck.y and previous_height >= deck.z and altitude*ACTOR_SCALE <= deck.z:
			upper_step = i
			altitude = deck.z/ACTOR_SCALE
			lift = 0
			landing = .32
			impact_x = hero
			return

func follow_lab_route():
	if hero < CATWALK or hero >= 7560:
		lab_trail.clear()
		lab_friend_height = 0
		return
	lab_trail.append(Vector3(lab_time,hero,altitude*ACTOR_SCALE))
	while lab_trail.size() > 1 and lab_trail[1].x <= lab_time-.36:
		lab_trail.pop_front()
	if lab_trail[0].x <= lab_time-.35:
		friend_x = lab_trail[0].y
		lab_friend_height = lab_trail[0].z

func move_lab_load(dt:float,before:float,action:bool,previous_height:float,axis:float):
	push = false
	var dx = hero-load_x
	if standing_on_box:
		if absf(dx) > LOAD_HALF+5:
			standing_on_box = false
	elif absf(dx) <= LOAD_HALF+5 and previous_height >= LOAD_HEIGHT and altitude*ACTOR_SCALE <= LOAD_HEIGHT and lift <= 0:
		standing_on_box = true
		altitude = LOAD_HEIGHT/ACTOR_SCALE
		lift = 0
		landing = .32
	elif absf(dx) < LOAD_HALF+14 and altitude*ACTOR_SCALE < LOAD_HEIGHT and previous_height < LOAD_HEIGHT:
		var side = signf(before-load_x)
		push = side > 0 and axis < 0 and action and altitude == 0 and windup == 0 and load_x > SENSOR_X
		if push:
			face = -1
			load_x = maxf(SENSOR_X,load_x-dt*146*smoothstep(.12,.78,effort))
			if load_x == SENSOR_X:
				chime(523)
		hero = load_x+side*(LOAD_HALF+14)
		speed = 0
	effort = move_toward(effort,1 if push else 0,dt*7)
	if load_x == SENSOR_X:
		sensor_open = minf(1,sensor_open+dt*1.6)
	if sensor_open < .95 and hero > SENSOR_GATE-36:
		hero = SENSOR_GATE-36
		speed = 0

func advance_bridge(dt:float,before:float) -> bool:
	var old_gap = final_gap(before)
	var gap = final_gap(hero)
	if old_gap == Vector3.ZERO and gap == Vector3.ZERO:
		edge_grace = 0
		follow_slope(before)
		return false
	# Keep the feet on their world-space trajectory until a real deck is reached.
	var feet = lab_floor(before)-altitude*ACTOR_SCALE
	if old_gap == Vector3.ZERO and altitude == 0:
		edge_grace = .09
	if old_gap != Vector3.ZERO and gap == Vector3.ZERO:
		var edge = old_gap.y if hero >= old_gap.y else old_gap.x
		if feet > lab_floor(edge)+12:
			hero = clampf(hero,old_gap.x+1,old_gap.y-1)
			speed = 0
			gap = old_gap
	if gap == Vector3.ZERO:
		edge_grace = 0
		follow_slope(before)
		return false
	if edge_grace > 0 and jump_buffer > 0 and windup == 0:
		lift = 850
		jump_buffer = 0
		edge_grace = 0
	edge_grace = maxf(0,edge_grace-dt)
	altitude = (lab_floor(hero)-feet)/ACTOR_SCALE
	ensure_gears()
	return gear_contact(Vector2(hero,feet-10)) or feet > 1080

func lab_step(dt:float,before:float,action:bool,previous_height:float,axis:float):
	lab_time += dt
	update_press_shake()
	blink = maxf(0,blink-dt)
	lab_flash = maxf(0,lab_flash-dt)
	if before >= BELT_START and before < BELT_END and altitude == 0 and hero >= BELT_START:
		hero = maxf(BELT_START,hero-BELT_SPEED*dt)
	var gear_hit = advance_bridge(dt,before)
	check_lab_decks(previous_height)
	if before < SENSOR_GATE+80 or load_x == SENSOR_X:
		move_lab_load(dt,before,action,previous_height,axis)
	if hero >= LAB_SAVE and not lab_saved:
		lab_saved = true
		arrive(LAB_SAVE)
	if try_robot_grab():
		return true
	var active = -1
	for i in LEVERS.size():
		var x = LEVERS[i]
		if hero >= x-155 and hero <= x+55:
			active = i
			if action and altitude == 0:
				lever_pull = minf(1,lever_pull+dt*.8)
				if lever_pull >= .94 and memory_age < 0:
					var base = Vector2(x-96,lab_floor(x-96)-42)
					release_memory(base+Vector2.from_angle(-2.57+lever_pull*1.92)*70,Color("ffd195"))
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
	var hit = gear_hit or acid_drop_hit(dt)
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
			begin_gear_fall()
	if hero >= FAN_START and hero <= WIND_GAP.x and altitude*ACTOR_SCALE < 112 and lift <= 850:
		audio.cue("wind",6.,.2,1.35)
		lift = 1910
		landing = 0
		windup = 0
		jump_buffer = 0
		slide_left = 0
	if hero > WIND_GAP.x and hero < WIND_GAP.y and altitude == 0:
		begin_gear_fall()
	card_warning = maxf(0,card_warning-dt)
	if update_cards(dt):
		if card_warning > 0:
			hit = true
		else:
			card_warning = 5.0
			card_flying = false
			throw_time = 0
			chime(294)
	if hit:
		reset_lab(true)
		lab_flash = .4
		audio.cue("fall")
	return hit

const TEETH = 12
const TOOTH = Rect2(.78,-.115,.22,.23)
var pit_gears: Array[Vector3] = []

func ensure_gears():
	if not pit_gears.is_empty():
		return
	for gap in SKY_BREAKS:
		var y = maxf(lab_floor(gap.x),lab_floor(gap.y))+148
		pit_gears.append(Vector3((gap.x+gap.y)*.5,y,72))
	for j in 3:
		pit_gears.append(Vector3(8320+j*90,GROUND+144,50))

func gear_angle(i:int) -> float:
	return lab_time*2.3 if i%2 == 0 else PI/TEETH-lab_time*2.3

func gear_contact(foot:Vector2) -> bool:
	for i in pit_gears.size():
		var gear = pit_gears[i]
		var local = foot-Vector2(gear.x,gear.y)
		if local.length() > gear.z+12:
			continue
		if local.length() <= gear.z*.82+10:
			return true
		# Test the nearest rotating tooth in the same coordinates used to draw it.
		var angle = wrapf(local.angle()-gear_angle(i),-PI/TEETH,PI/TEETH)
		var point = Vector2.from_angle(angle)*local.length()/gear.z
		if point.distance_to(point.clamp(TOOTH.position,TOOTH.end))*gear.z <= 10:
			return true
	return false

func begin_gear_fall():
	ensure_gears()
	dropping = .001
	speed = 0
	windup = 0
	slide_left = 0
	jump_buffer = 0

func advance_gear_fall(dt:float):
	lab_time += dt
	dropping += dt
	var foot = Vector2(hero,lab_floor(hero)+2300*dropping*dropping-10)
	if gear_contact(foot) or foot.y > 1080:
		reset_lab(true)
		lab_flash = .4
		chime(147)

func draw_gears():
	ensure_gears()
	for i in pit_gears.size():
		var gear = pit_gears[i]
		var center = Vector2(gear.x-camera,gear.y)
		if center.x < -80 or center.x > 2000:
			continue
		var unit = Vector2.ONE*gear.z
		var angle = gear_angle(i)
		for tooth in TEETH:
			draw_set_transform(center,angle+TAU*tooth/TEETH,unit)
			draw_rect(TOOTH,STEEL)
			draw_rect(Rect2(.955,-.115,.045,.23),BRASS)
		draw_set_transform(center,angle,unit)
		draw_circle(Vector2.ZERO,.82,STEEL)
		draw_arc(Vector2.ZERO,.69,0,TAU,40,BRASS,.034,true)
		for j in 6:
			draw_circle(Vector2.from_angle(TAU*j/6)*.47,.125,Color("111119"))
		draw_circle(Vector2.ZERO,.24,BRASS)
		draw_circle(Vector2.ZERO,.14,Color("18171d"))
		draw_set_transform(Vector2.ZERO)

func professor_scale() -> Vector2:
	return Vector2(-1,1) if throw_time > 0 and card_target.x > PROFESSOR.x else Vector2.ONE

func update_cards(dt:float) -> bool:
	if hero < 6160 or hero >= FAN_START:
		throw_time = 0
		card_flying = false
		return false
	throw_time += dt
	var origin = PROFESSOR+CARD_HAND*professor_scale()
	if throw_time < CARD_LOCK:
		card_target = Vector2(hero,lab_floor(hero)-altitude*ACTOR_SCALE-54)
	elif throw_time >= CARD_RELEASE:
		card_flying = true
		var t = (throw_time-CARD_RELEASE)/CARD_FLIGHT
		card_pos = origin.lerp(card_target,t)
		var feet = lab_floor(hero)-altitude*ACTOR_SCALE
		if absf(card_pos.x-hero)<18 and card_pos.y > feet-(40 if slide_left>.1 else 90) and card_pos.y < feet-4:
			return true
		if t >= 1.1:
			card_flying = false
			throw_time = 0
	return false

func draw_jump_bridge(start:float,finish:float):
	if finish < camera or start > camera+1920:
		return
	var rail = PackedVector2Array()
	var count = maxi(4,ceili((finish-start)/14))
	for j in count+1:
		var wx = lerpf(start,finish,float(j)/count)
		rail.append(Vector2(wx-camera,lab_floor(wx)))
	draw_polyline(rail,STEEL,23,true)
	draw_polyline(rail,BRASS,4,true)
	for side in [0,1]:
		var pt = rail[-1] if side else rail[0]
		var inward = Vector2.LEFT if side else Vector2.RIGHT
		var bolt = pt+inward*15
		draw_line(bolt,Vector2(bolt.x,0),Color("3529359a"),3)
		draw_circle(bolt,7,BRASS)
		draw_line(pt,pt+inward*30,AMBER,5,true)

func drip_phase(i:int) -> float:
	return fposmod(lab_time+i*.38,DRIP_PERIOD)

func drip_x(i:int) -> float:
	var gap = SKY_BREAKS[DRIP_GAPS[i]]
	return (gap.x+gap.y)*.5

func drip_y(t:float) -> float:
	return DRIP_Y+760*pow(maxf(0,t-DRIP_RELEASE),2)

func acid_drop_hit(dt:float) -> bool:
	for i in DRIP_GAPS.size():
		if absf(hero-drip_x(i)) > 22:
			continue
		var t = drip_phase(i)
		if t < DRIP_RELEASE:
			continue
		var feet = lab_floor(hero)-altitude*ACTOR_SCALE
		if drip_y(t)+10 >= feet-100 and drip_y(t-dt)-10 <= feet:
			return true
	return false

func draw_acid_drops():
	for i in DRIP_GAPS.size():
		var sx = drip_x(i)-camera
		if sx < -50 or sx > 1970:
			continue
		var t = drip_phase(i)
		var acid = Color("c9f887")
		draw_rect(Rect2(sx-16,0,32,DRIP_Y-12),STEEL)
		draw_rect(Rect2(sx-10,0,6,DRIP_Y-12),BRASS)
		for y in [42,109]:
			draw_rect(Rect2(sx-22,y,44,11),Color("514449"))
		draw_rect(Rect2(sx-13,DRIP_Y-17,26,5),acid)
		var y = drip_y(t)
		if y > 1100:
			continue
		var r = 11*smoothstep(.08,DRIP_RELEASE,t)
		if r < .1:
			continue
		var drop = Vector2(sx,y-10+r)
		halo(sx,drop.y,56,65,Color(acid,.55))
		draw_colored_polygon(PackedVector2Array([drop+Vector2(-r,0),drop+Vector2(0,-2*r),drop+Vector2(r,0)]),acid)
		draw_circle(drop,r,acid)
		draw_circle(drop+Vector2(-.32,-.23)*r,r*.28,Color.WHITE)

func draw_conveyor():
	if camera+1920 < BELT_START:
		return
	var path = PackedVector2Array()
	for j in 51:
		var x = BELT_START+j*10
		path.append(Vector2(x-camera,lab_floor(x)+14))
	draw_polyline(path,STEEL,38,true)
	draw_polyline(path,BRASS,26,true)
	draw_polyline(path,Color("302d37"),21,true)
	for j in 20:
		var x = BELT_START+fposmod(j*25-lab_time*BELT_SPEED,BELT_END-BELT_START)
		var p = Vector2(x-camera,lab_floor(x)+14)
		var along = Vector2(4,lab_floor(x+2)-lab_floor(x-2)).normalized()
		for side in [-1,1]:
			draw_line(p-along*5,p+along*4+along.orthogonal()*7*side,AMBER,3,true)
	for p in [path[0],path[-1]]:
		draw_circle(p,16,STEEL)
		draw_circle(p,11,BRASS)
		var spoke = Vector2.from_angle(-lab_time*BELT_SPEED/14)*9
		draw_line(p-spoke,p+spoke,STEEL,4)

func draw_catwalk():
	for bridge in LAB_BRIDGES:
		var start = bridge.x
		for gap in SKY_BREAKS:
			if gap.x >= bridge.x and gap.y <= bridge.y:
				draw_jump_bridge(start,gap.x)
				start = gap.y
		draw_jump_bridge(start,minf(bridge.y,BELT_START))
	draw_conveyor()
	draw_acid_drops()
	if camera+1920 < CATWALK:
		return
	for deck in LAB_DECKS:
		var a = Vector2(deck.x-camera,GROUND-deck.z)
		var b = Vector2(deck.y-camera,a.y)
		if b.x < 0 or a.x > 1920:
			continue
		var rim = Color("bde2d7") if deck.z > 100 else AMBER
		draw_rect(Rect2(a,Vector2(b.x-a.x,15)),STEEL)
		draw_line(a,b,rim,4)
		for side in [-1,1]:
			var end = (a if side == -1 else b)-Vector2(side*14,0)
			draw_line(end+Vector2(0,9),end+Vector2(-side*19,9),BRASS,4)
			draw_circle(end+Vector2(0,8),3,rim)
			if deck.z > 100:
				draw_line(end,Vector2(end.x,0),Color("29212aa0"),3)
	var base = PROFESSOR-Vector2(camera,0)
	draw_set_transform(base)
	draw_rect(Rect2(-172,-195,344,195),Color("202933dc"))
	for j in [-1,1]:
		draw_rect(Rect2(j*113-44,-148,88,55),Color("436668"))
		for k in 4:
			draw_line(Vector2(j*113-34,-140+k*11),Vector2(j*113+14+k*4,-140+k*11),Color("8bb3a7"),2)
	draw_rect(Rect2(-178,0,356,19),STEEL)
	draw_rect(Rect2(-177,0,354,4),BRASS)
	draw_set_transform(base,0,professor_scale())
	draw_professor()
	draw_set_transform(Vector2.ZERO)
	if throw_time >= CARD_LOCK and not card_flying:
		var hand = CARD_HAND*professor_scale()
		var direction = (card_target-PROFESSOR-hand).normalized()
		var start = base+hand+direction*28
		var tip = start+direction*104
		var ink = Color("ffb462")
		draw_line(start,tip,Color("402327"),9,true)
		draw_line(start,tip,ink,4,true)
		for side in [-1,1]:
			var wing = tip-direction.rotated(side*.52)*24
			line(wing,tip,9,Color("402327"))
			line(wing,tip,4,ink)
	if card_flying:
		draw_set_transform(card_pos-Vector2(camera,0),lab_time*9)
		draw_rect(Rect2(-18,-11,36,22),Color("fff5db"))
		draw_rect(Rect2(-15,-8,7,16),Color("9e4138"))
		draw_line(Vector2(-5,-4),Vector2(14,-4),STEEL,2)
		draw_set_transform(Vector2.ZERO)

# Two-pixel profile with the same dark face and muted fabric as the runner.
const PROF_PROFILE = [
	"....sssss.....",
	"..sghhhggss...",
	".sghgggghggs..",
	"sghhsddsggsgs.",
	".ssdddddsgggs.",
	"..dddddddsgss.",
	".hhhhhdddsdss.",
	".hdddhhhdddss.",
	"ddhhdddddddss.",
	"..ddddddddds..",
	"..ddddddddd...",
	"...ddddddd....",
	".....dddd....."
]
const PROF_INK = {"s":Color("655f63"),"g":Color("9d9793"),"h":Color("d6cec3"),"d":Color("141318")}

func draw_professor():
	var coat = Color("c7bfb2")
	var fold = Color("877f7c")
	var seam = Color("e3d9cb")
	var ink = Color("151419")
	for i in [-1,1]:
		var ankle = Vector2(9*i,-5)
		var knee = Vector2(i*6-3,-24)
		var shade = Color("272529") if i == 1 else ink
		line(Vector2(1,-48),knee,11,shade)
		line(knee,ankle,9,shade)
		line(ankle,ankle+Vector2(-8,1),6,ink)
	# Split hem, lapel, narrow tie and breast pocket.
	draw_colored_polygon(PackedVector2Array([Vector2(-10,-78),Vector2(6,-80),Vector2(14,-72),Vector2(17,-30),Vector2(1,-30),Vector2(-5,-44),Vector2(-8,-31),Vector2(-16,-32)]),fold)
	draw_colored_polygon(PackedVector2Array([Vector2(-10,-77),Vector2(4,-80),Vector2(11,-72),Vector2(12,-32),Vector2(2,-32),Vector2(-6,-48),Vector2(-10,-33),Vector2(-15,-34)]),coat)
	line(Vector2(-8,-76),Vector2(-7,-55),4,Color("66353a"))
	line(Vector2(1,-78),Vector2(-6,-60),3,seam)
	line(Vector2(-6,-60),Vector2(-5,-44),1,fold)
	draw_rect(Rect2(3,-64,7,8),fold)
	draw_rect(Rect2(3,-64,7,2),seam)
	for row in PROF_PROFILE.size():
		for col in PROF_PROFILE[row].length():
			var key = PROF_PROFILE[row][col]
			if key != ".":
				draw_rect(Rect2(col*2-18,row*2-104,2,2),PROF_INK[key])
	var hand = CARD_HAND
	if throw_time < CARD_LOCK:
		hand += Vector2(22,-16)*(1-smoothstep(0,CARD_LOCK,throw_time))
	elif card_flying:
		hand += Vector2(22,-16)*smoothstep(CARD_RELEASE,CARD_RELEASE+.52,throw_time)
	var elbow = (hand+Vector2(2,-72))*.5+Vector2(2,9)
	var cuff = hand.lerp(elbow,.26)
	line(Vector2(3,-71),elbow,13,fold)
	line(elbow,cuff,11,fold)
	line(Vector2(3,-73),elbow+Vector2.UP*2,10,coat)
	line(elbow+Vector2.UP*2,cuff,8,seam)
	line(cuff,hand,6,ink)
	if not card_flying:
		draw_rect(Rect2(hand-Vector2(9,6),Vector2(18,12)),Color("fff5db"))
		draw_rect(Rect2(hand-Vector2(7,4),Vector2(4,8)),Color("963f35"))
		draw_line(hand+Vector2(-1,-2),hand+Vector2(7,-2),STEEL,2)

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

func advance_lab_hop(dt:float,old:float) -> float:
	if not lab_trail.is_empty():
		return lab_friend_height
	try_friend_hop(old,FAN_START,8580,330,1.4)
	for gap in SKY_BREAKS:
		try_friend_hop(old,gap.x-45,gap.y+45,90,.74)
	for x in ACID_PITS:
		try_friend_hop(old,x-100,x+100,75,.74)
	var box_hop:float = 94*(1-pow((friend_x-load_x)/106.0,2))
	return maxf(box_hop,advance_friend_hop(dt))

func draw_lab_friend():
	var crouch = 0.0
	for x in DUCTS:
		crouch = maxf(crouch,1-smoothstep(32,93,absf(friend_x-x)))
	draw_friend(crouch)

var lab_banks := {}
func draw_lab_bank(start:float, stop:float):
	if start >= stop:
		return
	var key := Vector2(start,stop)
	if not lab_banks.has(key):
		lab_banks[key] = lab_bank_geometry(start,stop)
	var top = lab_banks[key][0]
	draw_set_transform(Vector2(-camera,0))
	draw_colored_polygon(lab_banks[key][1],STEEL)
	draw_polyline(top,BRASS,14,true)
	draw_polyline(top,Color("edb875"),2,true)
	draw_set_transform(Vector2.ZERO)

func lab_bank_geometry(start:float,stop:float):
	var top = PackedVector2Array()
	var count = ceili((stop-start)/12)
	for i in count+1:
		var wx = lerpf(start,stop,float(i)/count)
		top.append(Vector2(wx,lab_floor(wx)))
	var body = top.duplicate()
	body.append(Vector2(stop,1080))
	body.append(Vector2(start,1080))
	return [top,body]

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

func draw_lab_gate(sx:float, floor_y:float, opening:float):
	if sx < -300 or sx > 2220:
		return
	var lintel = floor_y-155
	var bottom = floor_y-155*opening
	draw_set_transform(Vector2(sx,lintel))
	# A recessed shutter slides behind the stone and steel lintel.
	draw_rect(Rect2(-21,-155,42,bottom-lintel+155),Color("171820"))
	for j in 8:
		draw_rect(Rect2(-17,bottom-lintel-24-j*19,34,13),Color("37343a"))
	draw_rect(Rect2(-23,bottom-lintel-11,46,11),AMBER)
	for side in [-1,1]:
		var ridge = PackedVector2Array([Vector2(0,-lintel),Vector2(side*285,-lintel),
			Vector2(side*242,-lintel*.78),Vector2(side*256,-lintel*.64),
			Vector2(side*194,-lintel*.46),Vector2(side*186,-204),
			Vector2(side*130,-103),Vector2(side*134,-74),Vector2(side*70,-17),Vector2(0,-17)])
		draw_colored_polygon(ridge,Color("211f28"))
		draw_colored_polygon(PackedVector2Array([ridge[1],ridge[2],ridge[4],ridge[6],Vector2(side*92,-290)]),Color("312d35"))
		draw_colored_polygon(PackedVector2Array([ridge[3],ridge[4],Vector2(side*142,-lintel*.59)]),Color("433b40"))
		draw_line(Vector2(side*74,-lintel),Vector2(side*74,-86),Color("4a4144"),15)
		for j in 5:
			draw_rect(Rect2(side*74-12,-134-j*105,24,9),BRASS)
		draw_line(Vector2(side*70,-12),Vector2(side*122,-72),STEEL,21)
		draw_line(Vector2(side*70,-12),Vector2(side*122,-72),BRASS,4)
	draw_rect(Rect2(-56,-lintel,112,lintel-12),Color("14151d"))
	draw_rect(Rect2(-43,-lintel,86,lintel-24),STEEL)
	for j in 7:
		draw_rect(Rect2(-28,-110-j*13,56,6),Color("13141a"))
	draw_rect(Rect2(-89,-50,178,50),Color("181921"))
	draw_rect(Rect2(-87,-46,174,7),BRASS)
	for j in [-1,1]:
		draw_circle(Vector2(j*72,-21),5,BRASS)
	draw_rect(Rect2(-40,-23,80,9),AMBER)
	draw_set_transform(Vector2.ZERO)
	halo(sx,lintel-16,136,65,Color(1,.72,.38,.34))

func draw_weight_gate():
	if camera > SENSOR_GATE+300 or camera+1920 < SENSOR_X-80:
		return
	var color = Color("91e5c4") if load_x == SENSOR_X else AMBER
	var plate = SENSOR_X-camera
	var gate = SENSOR_GATE-camera
	draw_lab_gate(gate,GROUND,sensor_open)
	draw_line(Vector2(plate,GROUND+23),Vector2(gate,GROUND+23),Color("121218"),12)
	draw_line(Vector2(plate,GROUND+23),Vector2(gate,GROUND+23),color,3)
	for x in [plate,gate]:
		draw_line(Vector2(x,GROUND+23),Vector2(x,GROUND),color,4)
		draw_circle(Vector2(x,GROUND+23),6,color)
	draw_rect(Rect2(plate-55,GROUND-6,110,14),STEEL)
	draw_rect(Rect2(plate-49,GROUND-6,98,5),color)
	draw_rect(Rect2(gate-40,GROUND-178,80,9),color)
	for j in 3:
		var pt = Vector2(plate+79+j*27,GROUND+45)
		for side in [-1,1]:
			line(pt,pt+Vector2(9,side*6),3,color)
	draw_set_transform(Vector2(load_x-camera,GROUND))
	draw_rect(Rect2(-36,-68,72,68),Color("181820"))
	draw_rect(Rect2(-31,-63,62,56),Color("39363c"))
	for j in [-1,1]:
		draw_rect(Rect2(j*26-3,-65,6,62),STEEL)
		for h in [-56,-14]:
			draw_circle(Vector2(j*26,h),2,BRASS)
	draw_rect(Rect2(-16,-51,32,24),STEEL)
	draw_arc(Vector2(0,-44),5,0,TAU,12,color,2)
	draw_colored_polygon(PackedVector2Array([Vector2(-6,-41),Vector2(6,-41),Vector2(10,-31),Vector2(-10,-31)]),color)
	draw_rect(Rect2(-20,-20,40,4),BRASS)
	draw_set_transform(Vector2.ZERO)

func draw_lab_benches():
	var frame = Color("302632")
	var metal = Color("716065")
	var glass = Color("8ba49a")
	for i in 13:
		var sx = 420+i*826-camera*.86
		if sx < -220 or sx > 2140:
			continue
		var y = 704-40*(i%3)
		draw_set_transform(Vector2(sx,y))
		for j in 3:
			draw_rect(Rect2(-188+j*12,195+j*3,376-j*24,9),Color(0,0,0,.12))
		for side in [-1,1]:
			draw_rect(Rect2(side*156-8,0,16,200),frame)
			draw_rect(Rect2(side*156-14,194,28,6),frame)
			draw_rect(Rect2(side*156-8,0,3,200),metal)
		draw_rect(Rect2(-166,12,332,36),frame)
		draw_rect(Rect2(-185,-6,370,17),frame)
		draw_rect(Rect2(-185,-7,370,3),metal)
		for j in 3:
			draw_rect(Rect2(-152+j*104,16,98,26),Color("463740"))
			draw_rect(Rect2(-115+j*104,23,24,4),metal)
		# Microscope with a curved arm, specimen stage and angled eyepiece.
		var pivot = Vector2(89,-66)
		draw_arc(pivot,46,-1.32,1.42,22,frame,17,true)
		draw_arc(pivot,46,-1.32,1.42,22,metal,3,true)
		draw_rect(Rect2(38,-20,105,14),frame)
		draw_rect(Rect2(37,-54,76,7),frame)
		draw_rect(Rect2(55,-57,30,3),glass)
		line(Vector2(56,-80),Vector2(92,-142),20,frame)
		line(Vector2(67,-99),Vector2(83,-127),13,metal)
		line(Vector2(84,-146),Vector2(100,-137),8,frame)
		line(Vector2(54,-82),Vector2(48,-70),8,metal)
		draw_circle(Vector2(130,-72),13,metal)
		draw_circle(Vector2(130,-72),8,frame)
		draw_set_transform(Vector2.ZERO)
		lab_flask(sx+camera-115,y-6,1.18,0)
		lab_flask(sx+camera-49,y-6,.78,0)

func robot_phase() -> float:
	return fposmod(lab_time,2.90)

func robot_claw() -> Vector2:
	var t = robot_phase()
	var idle = Vector2(ROBOT_X-48,lab_floor(ROBOT_X)-73)
	if grab_time >= 0:
		var raised = Vector2(ROBOT_X-80,lab_floor(ROBOT_X)-161)
		if grab_time < RELEASE_TIME:
			return grab_start.lerp(raised,smoothstep(0,RELEASE_TIME,grab_time))
		var fling = raised+Vector2(-62,15)
		return raised.lerp(fling,smoothstep(RELEASE_TIME,.44,grab_time)).lerp(idle,smoothstep(.5,.78,grab_time))
	var ready = idle+Vector2(28,-57)
	if t < SWEEP_START:
		return idle.lerp(ready,smoothstep(.48,SWEEP_START,t))
	var progress = smoothstep(SWEEP_START,SWEEP_END,t)
	var wx = lerpf(ready.x,ROBOT_X-144,progress)
	var sweep = Vector2(wx,lerpf(ready.y,lab_floor(wx)-48,smoothstep(0,.45,progress)))
	return sweep.lerp(idle,smoothstep(SWEEP_END,1.98,t))

func try_robot_grab() -> bool:
	if absf(hero-ROBOT_X)>180 or robot_phase()<SWEEP_START or robot_phase()>SWEEP_END:
		return false
	var hand = robot_claw()
	var feet = lab_floor(hero)-altitude*ACTOR_SCALE
	if absf(hero-hand.x)>26 or hand.y < feet-(39 if slide_left>.1 else 93) or hand.y > feet+6:
		return false
	grab_start = Vector2(hero,feet-52)
	grab_time = 0
	speed = 0
	lift = 0
	jump_buffer = 0
	windup = 0
	slide_left = 0
	landing = 0
	chime(196)
	return true

func advance_robot_throw(dt:float):
	lab_time += dt
	grab_time += dt
	update_press_shake()
	var feet = robot_claw()+Vector2(0,52)
	var t = clampf((grab_time-RELEASE_TIME)/.48,0,1)
	if grab_time >= RELEASE_TIME:
		var target = ROBOT_X-244
		feet = Vector2(ROBOT_X-80,lab_floor(ROBOT_X)-109).lerp(Vector2(target,lab_floor(target)),t)
		feet.y -= 246*t*(1-t)
	hero = feet.x
	altitude = maxf(0,(lab_floor(hero)-feet.y)/ACTOR_SCALE)
	lift = 320*(1-2*t)
	motion.advance(dt,0,0,false,true)
	camera = lerpf(camera,hero-740,1-exp(-dt*5))
	if t >= 1:
		grab_time = -1
		altitude = 0
		lift = 0
		landing = .32
		impact_x = hero
		jump_buffer = 0
		windup = 0

func draw_lab_robot():
	var base = Vector2(ROBOT_X-camera,lab_floor(ROBOT_X))
	if base.x < -60 or base.x > 2100:
		return
	var shell = Color("ada69b")
	var edge = Color("ddd3bf")
	var dark = Color("191821")
	var joint = Color("534b50")
	var warn = robot_phase() >= .48 and robot_phase() <= SWEEP_END
	var light = Color("ff8251") if warn else Color("9ac8bf")
	draw_set_transform(base)
	for side in [-1,1]:
		var knee = Vector2(side*12-4,-27)
		var foot = Vector2(side*15,-7)
		line(Vector2(side*7,-49),knee,13,dark)
		line(knee,foot,15,joint)
		draw_rect(Rect2(foot.x-14,-9,22,9),dark)
		draw_rect(Rect2(knee.x-7,-29,12,14),shell)
	draw_rect(Rect2(-16,-84,34,42),dark)
	draw_rect(Rect2(-19,-84,35,30),joint)
	draw_rect(Rect2(-19,-84,31,24),shell)
	draw_rect(Rect2(-19,-84,31,4),edge)
	for i in 3:
		draw_rect(Rect2(2,-74+i*4,9,2),dark)
	draw_rect(Rect2(-8,-97,15,13),dark)
	var hand = robot_claw()-Vector2(ROBOT_X,base.y)
	var shoulder = Vector2(-9,-76)
	var span = hand-shoulder
	var elbow = shoulder+span*.5+Vector2(-span.y,span.x).normalized()*sqrt(maxf(0,74*74-span.length_squared()*.25))
	for link in [[shoulder,elbow],[elbow,hand]]:
		line(link[0],link[1],15,dark)
		line(link[0].lerp(link[1],.15),link[0].lerp(link[1],.72),12,shell)
		line(link[0].lerp(link[1],.18),link[0].lerp(link[1],.5),5,edge)
	for pin in [shoulder,elbow,hand]:
		draw_circle(pin,10,dark)
		draw_circle(pin,6,joint)
		draw_circle(pin,3,light)
	var spread = 9 if grab_time >= 0 and grab_time < RELEASE_TIME else 19
	for side in [-1,1]:
		var tip = hand+Vector2(-12,spread*side)
		line(hand,tip,7,dark)
		line(tip,tip+Vector2(-12,-side*4),6,BRASS)
	draw_rect(Rect2(-25,-115,41,28),joint)
	draw_rect(Rect2(-23,-120,34,28),shell)
	draw_rect(Rect2(-20,-122,28,5),edge)
	draw_rect(Rect2(-27,-111,33,14),dark)
	draw_rect(Rect2(-23,-107,13,5),light)
	draw_rect(Rect2(8,-110,8,11),dark)
	draw_set_transform(Vector2.ZERO)

func draw_wrench(base:Vector2,amount:float):
	draw_rect(Rect2(base.x-23,base.y-14,46,56),STEEL)
	draw_arc(base,62,-2.57,-.65,28,Color("58494a"),4,true)
	draw_arc(base,62,-2.57,-2.57+1.92*amount,28,AMBER,4,true)
	draw_wrench_tool(base,-2.57+amount*1.92)

func draw_wrench_tool(base:Vector2,angle:float,zoom:=1.0):
	var steel = Color("a7a19a")
	draw_set_transform(base,angle,Vector2.ONE*zoom)
	draw_rect(Rect2(12,-7,58,14),steel)
	draw_rect(Rect2(27,-3,36,6),STEEL)
	draw_circle(Vector2(70,0),10,steel)
	draw_circle(Vector2(70,0),5,STEEL)
	for side in [-1,1]:
		line(Vector2(16,0),Vector2(8,side*17),11,steel)
		line(Vector2(8,side*17),Vector2(-16,side*17),10,steel)
	var nut = PackedVector2Array()
	for i in 6:
		nut.append(Vector2.from_angle(TAU*i/6)*15)
	draw_colored_polygon(nut,AMBER)
	draw_circle(Vector2.ZERO,7,STEEL)
	draw_line(Vector2(-4,0),Vector2(4,0),BRASS,3)
	draw_set_transform(Vector2.ZERO)

func draw_lab():
	draw_lab_benches()
	draw_rect(Rect2(0,0,1920,1080),Color(.12,.07,.10,.25))
	draw_gears()
	for x in [605,950,1950,2360,3030,3370,3710,4350,4790,5210,5610]:
		if x < camera-150 or x > camera+2020:
			continue
		var y = lab_floor(x)
		lab_flask(x,y+7,.72,-.18)
		lab_flask(x+49,lab_floor(x+49)+6,1.05,.16)
	for x in range(0,int(LAB_WIDTH)+360,360):
		if x == 360 or (x >= 7560 and x < 10800):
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
	draw_weight_gate()
	draw_lab_robot()
	for x in ACID_PITS:
		draw_acid_pit(x)
	for i in LEVERS.size():
		var x = LEVERS[i]
		var amount = lever_pull if lever_index == i else 0.0
		var clearance = maxf(amount,smoothstep(x-36,x,hero)*(1-smoothstep(x+32,x+82,friend_x)))
		draw_wrench(Vector2(x-camera-96,lab_floor(x-96)-42),amount)
		draw_lab_gate(x-camera,lab_floor(x),clearance)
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
		var warning = press_clearance(i)<120 or press_phase(i)<CONTACT_TIME
		var color = Color("ff6f4e") if warning else Color("91e5c4")
		halo(sx,bottom-43,80,80,Color(color,.5))
		draw_circle(Vector2(sx,bottom-43),8,color)
		draw_press_dust(sx,y,press_phase(i)-CONTACT_TIME)
	if card_warning > 0:
		var feet = lab_floor(hero)-altitude*ACTOR_SCALE
		var center = Vector2(hero-camera,feet-122)
		draw_arc(center,12,-PI/2,TAU*card_warning/5-PI/2,28,AMBER,3,true)
		draw_line(center+Vector2.UP*6,center+Vector2.DOWN,AMBER,3)
		draw_circle(center+Vector2.DOWN*6,2,AMBER)
	checkpoint_lantern(LAB_SAVE,lab_saved and blink<.3)
	if lab_flash > 0:
		draw_rect(Rect2(0,0,1920,1080),Color(1,.35,.17,lab_flash*.36))

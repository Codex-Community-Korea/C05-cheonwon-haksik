extends "res://game/opening.gd"

signal departed

const TEXT_AT = 7.35

const LEAVE_AT = 13.6
var time := 0.0
var bubble := StyleBoxFlat.new()

func setup_opening():
	overlay.free()

func _ready():
	set_physics_process(false)
	set_process_unhandled_key_input(false)
	super()
	actor.hide()
	phase = Phase.ROAD
	camera = 0
	font.font_weight = 400
	bubble.bg_color = Color("dce2ef")
	bubble.set_corner_radius_all(16)
	bubble.shadow_color = Color(0,0,0,.39)
	bubble.shadow_size = 8
	_process(0.)

func _process(delta):
	var previous = time
	time = minf(time+delta,LEAVE_AT)
	clock = time
	if previous < TEXT_AT and time >= TEXT_AT:
		get_parent().audio.cue("message")
	queue_redraw()
	if time >= LEAVE_AT:
		set_process(false)
		departed.emit()

func _draw():
	draw_rect(Rect2(-1000,-400,3200,1800),Color("070913"))
	draw_street(Vector2(155,765))
	draw_facade(true)
	draw_rect(SCREEN,Color(.015,.025,.07,.53))
	var night = Color("030410")
	draw_polygon(PackedVector2Array([Vector2(190,0),Vector2(1260,0),Vector2(1260,1080),Vector2(190,1080)]),
		PackedColorArray([Color(night,0),Color(night,.88),Color(night,.88),Color(night,0)]))
	draw_rect(Rect2(1260,0,660,1080),Color(night,.88))
	halo(130,769,550,440,Color(.62,.71,.96,.16))
	var reveal = smoothstep(1.15,2.25,time)
	if reveal > 0:
		draw_bedroom()
		draw_rect(Rect2(-142,695,324,149),Color(.09,.10,.15,1.-reveal))
	draw_set_transform(Vector2.ZERO)
	draw_rect(SCREEN,Color(0,0,0,1.-smoothstep(.08,1.1,time)))
	if time >= TEXT_AT and time < 10.65:
		draw_message()
	draw_rect(SCREEN,Color(0,0,0,smoothstep(12.72,LEAVE_AT,time)))

func draw_bedroom():
	var ink = Color("10121e")
	draw_rect(Rect2(-142,695,324,149),Color("22273b"))
	for y in range(704,844,14):
		draw_line(Vector2(-142,y),Vector2(182,y),Color(0,0,0,.09),.45)
	# Moonlit window and the shadow of its mullions.
	draw_rect(Rect2(12,702,76,56),ink)
	draw_rect(Rect2(15,705,70,50),Color("889dcb"))
	draw_circle(Vector2(61,717),7,Color("dce7ff"))
	for i in 8:
		var h = 6+absf(sin(i*4.4))*12
		draw_rect(Rect2(15+i*8.7,755-h,8.7,h),Color("526490"))
	for x in [37,61]:
		draw_rect(Rect2(x,705,2,50),ink)
	draw_rect(Rect2(15,727,70,2),ink)
	draw_rect(Rect2(6,756,87,3),Color("464c67"))
	halo(50,728,175,158,Color(.55,.69,1,.29))
	for i in 26:
		var mote = Vector2(12+fmod(i*47.,146.)+sin(i+time)*3,701+fposmod(i*37.-time*3.,108.))
		draw_circle(mote,.38,Color(.82,.89,1,.36))
	draw_rect(Rect2(-46,815,199,9),ink)
	for x in [-4,145]:
		draw_rect(Rect2(x,822,5,22),ink)
	draw_rect(Rect2(-9,771,6,48),ink)
	draw_rect(Rect2(-4,806,153,10),Color("8793ab"))
	line(Vector2(4,801),Vector2(46,804),10,Color("acb5cf"))
	draw_rect(Rect2(155,789,25,55),ink)
	draw_rect(Rect2(154,787,27,3),Color("65667d"))
	for i in 3:
		draw_rect(Rect2(158+i,783-4*i,19-i,3),Color("585e75"))
	# Tuck the chin first, then transfer weight to the palm on the mattress.
	var breath = sin(time*2.35)
	var tuck = smoothstep(2.32,3.06,time)
	var prop = smoothstep(2.75,3.66,time)
	var sit = smoothstep(3.42,4.62,time)
	var settle = smoothstep(4.54,5.16,time)
	var reach = smoothstep(5.28,6.12,time)
	var lower = smoothstep(10.17,10.92,time)
	var read = smoothstep(6.19,7.24,time)*(1.-lower)
	var swing = smoothstep(10.55,11.32,time)
	var rise = smoothstep(11.24,12.02,time)
	var walk = smoothstep(11.94,13.53,time)
	var stride = walk*TAU*2.5
	var step_weight = smoothstep(0.,.12,walk)
	var travel = 140.*walk
	var bend = reach-read
	var hip = Vector2(72-6*prop-3*sit,792+5*prop-2*sin(PI*sit))
	var tilt = -1.52+.55*prop+1.16*sit-.18*settle+.28*bend+.10*read+.019*breath
	hip += Vector2(10*swing+20*rise+travel,4*swing-14*rise-2*absf(sin(stride)))
	tilt += .34*sin(PI*rise)-.24*lower+.08*walk
	var body = Transform2D(tilt,Vector2.ONE*ACTOR_SCALE,0,hip)
	var neck = body*Vector2(0,-57)
	var hand = Vector2(44,800).lerp(Vector2(56,797),settle)
	hand = hand.lerp(hip+Vector2(8-10*sin(stride),3),rise)
	var back = body*Vector2(3,-46)
	var support = door_arm(back/ACTOR_SCALE,hand/ACTOR_SCALE,Vector2.ZERO,Vector2.RIGHT,1.)
	var unit = Transform2D.IDENTITY.scaled(Vector2.ONE*ACTOR_SCALE)
	sleeve(unit,back/ACTOR_SCALE,support[0],support[1],false,0.)
	garment(body,Vector2.ZERO,0.,Rect2(-21,-63,42,69),BODY_RECT)
	var nod = .41*tuck-.26*sit+.15*bend+.10*read
	draw_set_transform_matrix(Transform2D(tilt+nod,Vector2.ONE*ACTOR_SCALE,0,neck))
	draw_texture_rect(profile_texture,Rect2(Vector2(-99,-210)*.19,Vector2(HEAD_REGION.size)*.19),false)
	draw_set_transform(Vector2.ZERO)
	var fold = 782.+10*prop+breath*.7
	var hem = 48.+17*prop+4*sit+41*swing
	var cover = PackedVector2Array([Vector2(hem,fold),Vector2(78+39*swing,fold+1),Vector2(98+24*swing,789),Vector2(122,797),Vector2(150,798),Vector2(153,821),Vector2(hem+5,819)])
	draw_colored_polygon(cover,Color("46547b"))
	for i in 5:
		var x = lerpf(hem,146,i/5.)
		draw_line(Vector2(x+1,lerpf(fold,798,i/5.)+2),Vector2(x+6,818),Color(.6,.71,.96,.22),1.3,true)
	# Bring both feet down over the edge before shifting weight off the bed.
	if swing > 0:
		for side in [-1,1]:
			var beat = stride + (PI if side < 0 else 0.)
			var foot = Vector2(91+side*5+travel+13*cos(beat)*step_weight,839-8*maxf(0.,sin(beat))*step_weight)
			var ankle = Vector2(123,807).lerp(foot,swing)
			var knee = hip.lerp(ankle,.5)+Vector2(19*(1.-rise)+4+5*maxf(0.,sin(beat)),0)
			var cloth = Color("171824") if side < 0 else Color("282938")
			cloth.a = smoothstep(0.,.32,swing)
			line(hip,knee,11,cloth)
			line(knee,ankle,9,cloth)
			line(ankle,ankle+Vector2(9,2),6,cloth)
	var phone = Vector2(98,788).lerp(Vector2(96,761),read).lerp(hip+Vector2(10,-4),lower)
	var shoulder = body*Vector2(-4,-46)
	var palm = Vector2(77,781).lerp(Vector2(84,790),prop).lerp(phone+Vector2(-3,2),reach)
	palm.y -= 6*sin(PI*reach)
	palm = palm.lerp(hip+Vector2(1+12*sin(stride),4),rise)
	var arm = door_arm(shoulder/ACTOR_SCALE,palm/ACTOR_SCALE,Vector2.ZERO,Vector2.RIGHT,1.)
	# Rest the forearm along the blanket until the elbow has room to unfold.
	var free = smoothstep(3.18,4.18,time)
	var elbow = shoulder.lerp(palm,.49)+Vector2(0,4)
	var cuff = palm-(palm-elbow).normalized()*4
	sleeve(unit,shoulder/ACTOR_SCALE,(elbow/ACTOR_SCALE).lerp(arm[0],free),(cuff/ACTOR_SCALE).lerp(arm[1],free),true,0.)
	draw_set_transform(Vector2.ZERO)
	if lower >= 1.:
		return
	var lit = smoothstep(6.42,6.98,time)*(1.-lower)
	halo(phone.x,phone.y,54,55,Color(.61,.83,1,.55*lit))
	draw_set_transform(phone,lerpf(PI/2,.29,read))
	draw_rect(Rect2(-2,-8,4,16),ink)
	draw_rect(Rect2(-2,-7,1.3,14),Color(.82,.95,1,lit))
	draw_set_transform(Vector2.ZERO)

func draw_message():
	var t = smoothstep(TEXT_AT,TEXT_AT+.33,time)*(1.-smoothstep(10.17,10.65,time))
	bubble.bg_color.a = t
	bubble.shadow_color.a = .39*t
	var pos = Vector2(145,646+13*(1.-t))
	var text = "내일 천원학식 먹을 거야?"
	var width = font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,27).x+44
	draw_style_box(bubble,Rect2(pos,Vector2(width,93)))
	draw_colored_polygon(PackedVector2Array([pos+Vector2(4,67),pos+Vector2(-10,87),pos+Vector2(24,85)]),bubble.bg_color)
	draw_string(font,pos+Vector2(21,33),"친구",HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color(Color("485773"),t))
	draw_string(font,pos+Vector2(20,72),text,HORIZONTAL_ALIGNMENT_LEFT,-1,27,Color(Color("192437"),t))

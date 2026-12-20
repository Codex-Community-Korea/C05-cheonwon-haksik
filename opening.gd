extends "res://spring.gd"

enum Phase { EXIT, ROAD, LIGHT, SPRING }
const POST = 2680.0
const FLOOR = 844
const NIGHT = Color("101010")
const SCREEN = Rect2(0,0,1920,1080)
var phase := Phase.EXIT
var elapsed := 0.0
var fade := 0.0
var show_controls := true
var overlay := ColorRect.new()
var shade := ShaderMaterial.new()

func _ready():
	super()
	hero = 240
	carrying_lantern = true
	friend_x = POST-22
	overlay.size = SCREEN.size
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.z_index = 5
	shade.shader = Shader.new()
	shade.shader.code = """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec2 center;
uniform vec2 bulb;
uniform float reveal = -1.0;
uniform float dim;
void fragment(){
	vec3 c = texture(screen,SCREEN_UV).rgb;
	float r = length((UV-center)*vec2(1920.,1080.));
	float illumination = 1.-smoothstep(55.,365.,r);
	float grey = dot(c,vec3(.299,.587,.114));
	COLOR = vec4(vec3(grey*illumination*(1.-dim)),1.);
	if(reveal >= 0.){
		float d = length((UV-bulb)*vec2(1920.,1080.));
		float front = mix(-100.,2350.,reveal);
		float visible = 1.-smoothstep(front-470.,front+370.,d);
		float glow = exp(-d/175.)*(1.-reveal);
		vec3 monochrome = vec3(dot(c,vec3(.299,.587,.114)))*.43;
		COLOR = vec4(mix(monochrome,c,visible)+vec3(1.,.88,.59)*glow*.32,1.);
	}
}
"""
	overlay.material = shade
	add_child(overlay)

func _unhandled_key_input(event):
	if (phase == Phase.SPRING and fade == 0) or (event is InputEventKey and event.keycode == KEY_F11):
		super(event)
	elif phase == Phase.ROAD and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_UP,KEY_SPACE]:
			jump_buffer = .13

func _physics_process(dt):
	if phase == Phase.SPRING:
		if fade>0:
			fade = maxf(0,fade-dt/2.1)
			var before = hero
			hero = lerpf(65,340,smoothstep(0,.82,1-fade))
			var old_friend = friend_x
			friend_x = move_toward(friend_x,hero-FOLLOW_GAP,dt*220)
			friend_stride += absf(friend_x-old_friend)*.045
			friend_motion = move_toward(friend_motion,1 if absf(friend_x-old_friend)>.01 else 0,dt*8)
			motion.advance(dt,absf(hero-before),absf(hero-before)/dt,false,false)
			clock += dt
			overlay.visible = fade>0
			shade.set_shader_parameter("reveal",smoothstep(0,1,1-fade))
			queue_redraw()
			return
		super(dt)
		return
	advance_intro(dt,Input.get_axis("ui_left","ui_right"),Input.is_key_pressed(KEY_E))

func advance_intro(dt,axis,action):
	var pressed = action and not held
	held = action
	clock += dt
	elapsed += dt
	var before = hero
	match phase:
		Phase.EXIT:
			hero = 240+196*smoothstep(.45,2.1,elapsed)
			if elapsed>2.1:
				hero += sin(elapsed*48)*1.7
			if elapsed>=2.65:
				phase = Phase.ROAD
				elapsed = 0
		Phase.ROAD:
			advance_jump(dt)
			speed = move_toward(speed,axis*305,dt*1900)
			hero = clampf(hero+speed*dt,355,POST-42 if met else POST-110)
			if hero>565 or elapsed>4:
				show_controls = false
			if axis != 0:
				face = signf(axis)
			if pressed and altitude==0 and windup==0:
				if not met and hero>=POST-165:
					met = true
					chime(523)
				elif met and hero>=POST-120:
					phase = Phase.LIGHT
					elapsed = 0
					chime(784)
			camera = lerpf(camera,clampf(hero-830,0,POST-1570),1-exp(-5*dt))
		Phase.LIGHT:
			if elapsed>=.95:
				phase = Phase.SPRING
				carrying_lantern = false
				reset_checkpoint()
				hero = 65
				camera = 0
				friend_x = -26
				blink = 0
				fade = 1
				shade.set_shader_parameter("reveal",0.0)
				shade.set_shader_parameter("bulb",Vector2(212,MIRROR_Y)/SCREEN.size)
				queue_redraw()
				return
	if met:
		var old = friend_x
		if friend_x > hero or phase == Phase.LIGHT:
			friend_x = move_toward(friend_x,hero-FOLLOW_GAP,dt*260)
		elif hero-friend_x > FOLLOW_GAP:
			friend_x = hero-FOLLOW_GAP
		friend_face = 1 if friend_x<=hero else -1
		friend_stride += absf(old-friend_x)*.045
		friend_motion = move_toward(friend_motion,1 if old!=friend_x else 0,dt*9)
	motion.advance(dt,absf(hero-before),absf(hero-before)/dt,false,altitude>0)
	queue_redraw()

func _draw():
	if phase==Phase.SPRING:
		super()
		return
	actor.visible = false
	draw_rect(SCREEN,Color.BLACK)
	var light = Vector2(hero-camera+face*30,FLOOR-32-altitude*ACTOR_SCALE)
	var lit = phase==Phase.LIGHT
	shade.set_shader_parameter("center",light/SCREEN.size)
	shade.set_shader_parameter("dim",smoothstep(.4,.95,elapsed) if lit else 0.0)
	road(light,lit)

func road(light,lit):
	var x = hero-camera
	halo(light.x,light.y-60,1100,930,Color(.65,.65,.65))
	for i in 38:
		var u = i*96-camera
		draw_rect(Rect2(u,585+(i%4)*33,94,280),Color("565656"))
		draw_rect(Rect2(u+20,725,32,48),Color("373737"))
	for i in 10:
		var u = i*370-camera
		if absf(i*370-POST)<190:
			continue
		line(Vector2(u,850),Vector2(u+4,477),11,NIGHT)
		for j in 5:
			var base = Vector2(u,700-j*40)
			line(base,base+Vector2(98 if j%2 else -88,-96),5,NIGHT)
	draw_rect(Rect2(0,FLOOR,1920,240),Color("383838"))
	draw_line(Vector2(0,FLOOR),Vector2(1920,FLOOR),Color.GRAY,3)
	for i in 36:
		var u = i*95-camera
		draw_line(Vector2(u,FLOOR),Vector2(u*1.2-180,1050),NIGHT,2)
	var door = 206-camera
	draw_rect(Rect2(door-44,675,120,169),NIGHT)
	draw_rect(Rect2(door-39,680,110,164),Color("555555"))
	var gap = smoothstep(0,.55,elapsed)*(1-smoothstep(1.08,1.82,elapsed)) if phase==Phase.EXIT else 0.0
	draw_rect(Rect2(door-39,680,110*gap,164),Color("dedede"))
	draw_circle(Vector2(door+55,766),5,Color.WHITE)
	if lit:
		halo(POST-camera,FLOOR-203,615,615,Color.WHITE)
	halo(light.x,light.y,165,155,Color(1,1,1,.82))
	lamp(POST,lit)
	if met:
		draw_friend()
	else:
		draw_phone_pose(.16)
	draw_hero()
	draw_arc(light+Vector2(0,-9),9,PI,TAU,20,NIGHT,3,true)
	draw_rect(Rect2(light-Vector2(9,12),Vector2(18,24)),NIGHT)
	draw_rect(Rect2(light-Vector2(6,8),Vector2(12,16)),Color.WHITE)
	for i in 60:
		draw_circle(Vector2(fposmod(i*127-camera*.82,1920),fposmod(i*71+clock*12,560)+450),1.6,Color.WHITE)
	if phase==Phase.ROAD:
		var msg = ""
		if not met and hero>=POST-165:
			msg = "E   친구와 합류"
		elif met and hero>=POST-120:
			msg = "E   가로등 켜기"
		elif show_controls:
			msg = "←  →   이동     ↑   점프"
		if msg.is_empty():
			return
		var label_y = FLOOR-153-altitude*ACTOR_SCALE
		halo(x,label_y-9,370,72,Color(0,0,0,.85))
		caption(msg,x,label_y,27,Color.WHITE)

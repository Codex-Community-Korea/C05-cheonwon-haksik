extends Node2D

const CITY = preload("res://assets/backgrounds/04-city-wide.png")
const HERO = preload("res://assets/characters/hero-idle.png")
const TITLE = "천원의 히어로"
const PROMPT = "space를 눌러 시작"
const INK = Color("101426")
const GOLD = Color("ffdf98")
var title_font := FontVariation.new()
var hint_font := FontVariation.new()
var portrait: ImageTexture
var glow := GradientTexture2D.new()
var time := 0.
var stars := PackedVector2Array()
var snow := PackedVector2Array()

func _ready():
	var rng = RandomNumberGenerator.new()
	rng.seed = 1207
	for i in 135:
		stars.append(Vector2(rng.randf_range(0,1920),rng.randf_range(0,450)))
	for i in 60:
		snow.append(Vector2(rng.randf_range(0,1920),rng.randf_range(0,1080)))
	title_font.base_font = preload("res://assets/fonts/GowunBatang-Bold.ttf")
	title_font.spacing_glyph = 6
	hint_font.base_font = preload("res://assets/fonts/GowunDodum-Regular.ttf")
	hint_font.spacing_glyph = 2
	if FileAccess.file_exists("res://portrait.baked"):
		portrait = baked_texture("res://portrait.baked")
	else:
		var source = HERO.get_image()
		if source.is_compressed():
			source.decompress()
		var cut = source.get_region(Rect2i(441,218,323,968))
		cut.convert(Image.FORMAT_RGBA8)
		for y in cut.get_height():
			for x in cut.get_width():
				var c = cut.get_pixel(x,y)
				c.a *= 1.-smoothstep(.93,.99,minf(c.r,minf(c.g,c.b)))
				cut.set_pixel(x,y,c)
		portrait = ImageTexture.create_from_image(cut)
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(.5,.5)
	glow.fill_to = Vector2(1,.5)
	glow.width = 256
	glow.height = 256
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0,.22,.55,1])
	glow.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.64),Color(1,1,1,.19),Color.TRANSPARENT])

func _process(delta):
	time += delta
	queue_redraw()

func halo(center:Vector2,extent:Vector2,tint:Color):
	draw_texture_rect(glow,Rect2(center-extent*.5,extent),false,tint)

func band(top:float,bottom:float,a:Color,b:Color):
	draw_polygon(PackedVector2Array([Vector2(0,top),Vector2(1920,top),Vector2(1920,bottom),Vector2(0,bottom)]),PackedColorArray([a,a,b,b]))

func _draw():
	draw_rect(Rect2(0,0,1920,1080),INK)
	draw_texture_rect(CITY,Rect2(-50,206,2020,842),false,Color("b9b4d0"))
	band(0,208,Color("0a1024"),Color("191d3b"))
	band(206,660,Color("191d3b"),Color(.11,.13,.28,.24))
	halo(Vector2(182,310),Vector2.ONE*245,Color(1,.88,.72,.19))
	band(660,907,Color(.11,.13,.28,.24),Color("353959"))
	for i in stars.size():
		var star = stars[i]
		draw_circle(star,.8+i%3*.45,Color(1,.96,.86,.36+.22*sin(time+i)),true,-1,true)
	draw_hill()
	draw_lantern()
	for i in snow.size():
		var flake = (snow[i]+Vector2(sin(time*.44+i)*26+time*6,time*(10+i%15))).posmodv(Vector2(1920,1080))
		var brightness = .36+.2*sin(time*1.7+i)
		draw_circle(flake,1.2+i%3*.63,Color(1,.94,.84,brightness),true,-1,true)
		if i%6 == 0:
			halo(flake,Vector2.ONE*27,Color(GOLD,brightness*.48))
	var baseline = Vector2(0,317)
	draw_string(title_font,baseline+Vector2(0,5),TITLE,HORIZONTAL_ALIGNMENT_CENTER,1920,132,Color(INK,.68))
	draw_string(title_font,baseline,TITLE,HORIZONTAL_ALIGNMENT_CENTER,1920,132,Color("fff2d8"))
	for side in [-1,1]:
		draw_line(Vector2(960+side*17,377),Vector2(960+side*113,377),Color(GOLD,.62),1.4,true)
	draw_colored_polygon(PackedVector2Array([Vector2(960,369),Vector2(965,377),Vector2(960,385),Vector2(955,377)]),GOLD)
	halo(Vector2(960,377),Vector2.ONE*48,Color(GOLD,.33))
	var pulse = .81+.18*sin(time*2.35)
	draw_string(hint_font,Vector2(0,452),PROMPT,HORIZONTAL_ALIGNMENT_CENTER,1920,37,Color(INK,.76))
	draw_string(hint_font,Vector2(0,450),PROMPT,HORIZONTAL_ALIGNMENT_CENTER,1920,37,Color(1,.96,.87,pulse))

func ridge(x:float) -> float:
	return 902.+15*sin(x*.005)+8*sin(x*.011)

func draw_hill():
	var hill = PackedVector2Array()
	for x in range(0,1921,12):
		hill.append(Vector2(x,ridge(x)))
	draw_polyline(hill,Color("9493ad"),6,true)
	hill.append(Vector2(1920,1080))
	hill.append(Vector2(0,1080))
	draw_colored_polygon(hill,Color("20243c"))
	band(930,1080,Color(INK,0),INK)
	for start in [-25,1280]:
		for j in 10:
			var x = start+j*75
			var y = ridge(x)
			draw_line(Vector2(x,y-79),Vector2(x,y+4),INK,8)
			draw_line(Vector2(x-6,y-79),Vector2(x+6,y-79),Color("a8a8bf"),4)
			if j < 9:
				for h in [29,66]:
					draw_line(Vector2(x,y-h),Vector2(x+75,ridge(x+75)-h),INK,5,true)

func draw_lantern():
	var foot = Vector2(1040,ridge(1040))
	var bulb = foot-Vector2(0,307)
	var pulse = .98+.02*sin(time*3.2)
	halo(bulb+Vector2(-30,105),Vector2(550,655),Color(1,.72,.34,.27*pulse))
	halo(foot-Vector2(42,0),Vector2(560,75),Color(GOLD,.5))
	draw_line(foot,bulb,INK,9)
	draw_rect(Rect2(foot-Vector2(10,45),Vector2(20,45)),INK)
	draw_rect(Rect2(foot-Vector2(17,8),Vector2(34,9)),INK)
	draw_set_transform(bulb)
	draw_colored_polygon(PackedVector2Array([Vector2(-30,-21),Vector2(0,-43),Vector2(30,-21)]),INK)
	draw_circle(Vector2(0,-42),4,INK)
	for side in [-1,1]:
		draw_line(Vector2(22*side,-21),Vector2(13*side,19),INK,4,true)
	draw_line(Vector2(-17,19),Vector2(17,19),INK,6)
	halo(Vector2.ZERO,Vector2.ONE*285,Color(GOLD,.58*pulse))
	halo(Vector2.ZERO,Vector2.ONE*95,Color("ffe69d"))
	draw_circle(Vector2.ZERO,12,Color("fffbea"))
	draw_set_transform(Vector2.ZERO)
	halo(Vector2(925,ridge(925)),Vector2(136,21),Color(INK,.88))
	draw_texture_rect(portrait,Rect2(886,ridge(925)-182,62,184),false,Color("e3d8cb"))

func baked_texture(path:String) -> ImageTexture:
	var image := Image.new()
	image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
	return ImageTexture.create_from_image(image)

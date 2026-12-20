extends Node2D

const SLEEP = preload("res://epilouge/cookie-01.png")
const AWAKE = preload("res://epilouge/cookie-02.png")
const PHONE = preload("res://epilouge/cookie-03.png")
const SCREEN = Rect2(0,0,1920,1080)
const WAKE_AT = 3.05
const PHONE_AT = 5.85
const TEXT_AT = 7.35
const HOLD_AT = 10.3
var time := 0.0

func _process(delta):
	var previous = time
	time = minf(time+delta,HOLD_AT)
	if previous < TEXT_AT and time >= TEXT_AT:
		get_parent().audio.cue("message")
	queue_redraw()
	if time >= HOLD_AT:
		set_process(false)

func _draw():
	draw_rect(SCREEN,Color.BLACK)
	if time < PHONE_AT:
		var awake = time >= WAKE_AT
		var focus = Vector2(1090,545) if awake else Vector2(1580,678)
		var zoom = 1.+.08*smoothstep(.1,WAKE_AT,time)
		var light = smoothstep(.25,1.45,time)
		if awake:
			zoom = 1.08-.055*smoothstep(WAKE_AT,PHONE_AT,time)
			light = smoothstep(WAKE_AT,WAKE_AT+.22,time)
		else:
			light *= 1.-smoothstep(WAKE_AT-.16,WAKE_AT,time)
		light *= 1.-smoothstep(PHONE_AT-.38,PHONE_AT,time)
		draw_set_transform(focus*(1.-zoom),0,Vector2.ONE*zoom)
		draw_texture_rect(AWAKE if awake else SLEEP,SCREEN,false,Color(1,1,1,light))
		return
	var reveal = smoothstep(PHONE_AT,PHONE_AT+.56,time)
	var zoom = 1.+.14*smoothstep(PHONE_AT,HOLD_AT,time)
	var focus = Vector2(960,365)
	draw_set_transform(focus*(1.-zoom)+Vector2(0,85*(1.-reveal)),0,Vector2.ONE*zoom)
	draw_texture_rect(PHONE,SCREEN,false)
	# Reveal the notification baked into the new lock screen with the chime.
	if time < TEXT_AT+.22:
		var blank = Rect2(.381,.47,.238,.128)
		var alpha = 1.-smoothstep(TEXT_AT,TEXT_AT+.22,time)
		draw_texture_rect_region(PHONE,Rect2(732,306,456,144),
			Rect2(blank.position*PHONE.get_size(),blank.size*PHONE.get_size()),Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO)
	draw_rect(SCREEN,Color(0,0,0,1.-reveal))

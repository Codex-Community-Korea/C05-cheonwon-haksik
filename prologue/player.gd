extends Control

const INTRO = [
	preload("res://prologue/prolouge-01.png"),
	preload("res://prologue/prolouge-02.png"),
	preload("res://prologue/prolouge-03.png"),
	preload("res://prologue/prolouge-04.png"),
	preload("res://prologue/prolouge-05.png"),
	preload("res://prologue/prolouge-06.png"),
]
const DURATIONS = [3.5, 3.2, 3.5, 3.5, 3.5, 3.3]

const FADE_TIME = 0.58
const GAME = "res://game/spring.tscn"
@export var ending: Array[Texture2D] = []
@onready var cuts = INTRO if ending.is_empty() else ending

var title: Node2D
var starting := false
var cookie: Node2D
var index := 0
var elapsed := 0.0
var requested := 0
var hint_time := 0.0

var audio = preload("res://game/game_audio.gd").new()

const SHOT_AUDIO = ["alarm","alarm","sigh","message","clothes",""]

func _ready():
	add_child(audio)
	if not ending.is_empty() and "--preview-cookie" in OS.get_cmdline_user_args():
		index = cuts.size()-1
		$SpaceHint.hide()
		start_cookie()
		return
	if ending.is_empty():
		audio.cue("game_start")
		title = preload("res://prologue/title.gd").new()
		add_child(title)
		move_child(title,$FilmGrain.get_index())
		$SpaceHint.hide()
	else:
		audio.cue("ending",0.,1.4)
	$Current.texture = cuts[0]
	if not ending.is_empty():
		$Black.color = Color(.77,.76,.74)
		$Current.modulate.a = 0
		$SpaceHint.modulate.a = 0
		$SpaceHint.add_theme_constant_override("outline_size", 4)
		$SpaceHint.add_theme_color_override("font_outline_color", Color(0,0,0,.52))

func _process(delta):
	if title:
		if not starting:
			return
		elapsed += delta
		title.modulate.a = 1.-smoothstep(0.,.9,elapsed)
		if elapsed >= .9:
			title.queue_free()
			title = null
			elapsed = 0.
			$SpaceHint.show()
			audio.cue("wind",-3.,.8)
			audio.cue("alarm",0.,.25)
		return
	elapsed += delta
	hint_time += delta
	$SpaceHint.modulate.a = .78 + .22*cos(hint_time*TAU/2.4)
	var blend = smoothstep(0.0, FADE_TIME, elapsed)
	if index == cuts.size():
		$Current.modulate.a = 1.0 - blend
		$SpaceHint.modulate.a *= 1.0 - blend
		if elapsed >= FADE_TIME:
			get_tree().change_scene_to_file(GAME)
		return

	$Previous.modulate.a = 1.0 - blend
	if not ending.is_empty():
		if index == 0:
			var entrance = smoothstep(0.,1.25,elapsed)
			$Current.modulate.a = entrance
			$SpaceHint.modulate.a *= entrance
		if index == cuts.size()-1:
			$SpaceHint.hide()
			if elapsed-delta < 2.4 and elapsed >= 2.4:
				audio.fade("ending",1.45)
				$Black.color = Color.BLACK
			$Current.modulate.a = 1.-smoothstep(2.65,3.95,elapsed)
			if elapsed >= 4.2:
				start_cookie()
			return
	if not ending.is_empty() and index == 0 and elapsed < 1.25:
		return
	if (index > 0 or not ending.is_empty()) and elapsed < FADE_TIME:
		return
	var duration = DURATIONS[index] if ending.is_empty() else 3.5
	if requested > index or elapsed >= duration:
		next_cut()

func _unhandled_key_input(event):
	if not ending.is_empty() and index >= cuts.size()-1:
		get_viewport().set_input_as_handled()
		return
	if ending.is_empty() and event.keycode == KEY_P and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		var tree = get_tree()
		tree.scene_changed.connect(func(): tree.current_scene.start_road(), CONNECT_ONE_SHOT)
		tree.change_scene_to_file(GAME)
		return
	if event.keycode == KEY_SPACE and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		if title:
			audio.fade("game_start",.85)
			starting = true
			return
		requested = mini(cuts.size(), maxi(index, requested) + 1)

func next_cut():
	if ending.is_empty() and index < SHOT_AUDIO.size():
		var old = SHOT_AUDIO[index]
		var next = SHOT_AUDIO[index+1] if index+1 < SHOT_AUDIO.size() else ""
		if old != next:
			if old != "":
				audio.fade(old)
			if next != "":
				audio.cue(next)
		if index == cuts.size()-1:
			audio.fade("wind",FADE_TIME)
	index += 1
	elapsed = 0.0
	if index == cuts.size():
		return
	$Previous.texture = $Current.texture
	$Previous.modulate.a = 1.0
	$Current.texture = cuts[index]

func start_cookie():
	set_process(false)
	audio.cue("alarm",0.,.12,2.8)
	audio.cue("suspense",-3.,2.5)
	$Black.color = Color.BLACK
	$Current.hide()
	$Previous.hide()
	cookie = preload("res://epilouge/home_cookie.gd").new()
	cookie.departed.connect(restart_at_home)
	add_child(cookie)
	move_child(cookie,$FilmGrain.get_index())

func restart_at_home():
	var tree = get_tree()
	tree.scene_changed.connect(func(): tree.current_scene.fade_from_cookie = true, CONNECT_ONE_SHOT)
	tree.change_scene_to_file(GAME)

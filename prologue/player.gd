extends Control

const CUTS = [
	preload("res://prologue/KakaoTalk_20261220_120939726.png"),
	preload("res://prologue/KakaoTalk_20261220_120950196.png"),
	preload("res://prologue/KakaoTalk_20261220_121000703.png"),
	preload("res://prologue/KakaoTalk_20261220_121008274.png"),
	preload("res://prologue/KakaoTalk_20261220_121016552.png"),
	preload("res://prologue/KakaoTalk_20261220_121702178.png"),
]
const DURATIONS = [3.5, 3.2, 3.5, 3.5, 3.5, 3.3]

const FADE_TIME = 0.58
const GAME = preload("res://spring.tscn")

var index := 0
var elapsed := 0.0
var requested := 0
var hint_time := 0.0

func _ready():
	$Current.texture = CUTS[0]

func _process(delta):
	elapsed += delta
	hint_time += delta
	$SpaceHint.modulate.a = .78 + .22*cos(hint_time*TAU/2.4)
	var blend = smoothstep(0.0, FADE_TIME, elapsed)
	if index == CUTS.size():
		$Current.modulate.a = 1.0 - blend
		$SpaceHint.modulate.a *= 1.0 - blend
		if elapsed >= FADE_TIME:
			get_tree().change_scene_to_packed(GAME)
		return

	$Previous.modulate.a = 1.0 - blend
	if index > 0 and elapsed < FADE_TIME:
		return
	if requested > index or elapsed >= DURATIONS[index]:
		next_cut()

func _unhandled_key_input(event):
	if event.keycode == KEY_P and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		var tree = get_tree()
		tree.scene_changed.connect(func(): tree.current_scene.start_road(), CONNECT_ONE_SHOT)
		tree.change_scene_to_packed(GAME)
		return
	if event.keycode == KEY_SPACE and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		requested = mini(CUTS.size(), maxi(index, requested) + 1)

func next_cut():
	index += 1
	elapsed = 0.0
	if index == CUTS.size():
		return
	$Previous.texture = $Current.texture
	$Previous.modulate.a = 1.0
	$Current.texture = CUTS[index]

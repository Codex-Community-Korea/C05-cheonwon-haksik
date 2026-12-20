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
const GAME = "res://spring.tscn"
@export var ending: Array[Texture2D] = []
@onready var cuts = INTRO if ending.is_empty() else ending

var index := 0
var elapsed := 0.0
var requested := 0
var hint_time := 0.0

func _ready():
	$Current.texture = cuts[0]
	if not ending.is_empty():
		$Black.color = Color(.77,.76,.74)
		$Current.modulate.a = 0
		$SpaceHint.modulate.a = 0
		$SpaceHint.add_theme_constant_override("outline_size", 4)
		$SpaceHint.add_theme_color_override("font_outline_color", Color(0,0,0,.52))

func _process(delta):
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
			if elapsed >= FADE_TIME:
				set_process(false)
			return
	if not ending.is_empty() and index == 0 and elapsed < 1.25:
		return
	if (index > 0 or not ending.is_empty()) and elapsed < FADE_TIME:
		return
	var duration = DURATIONS[index] if ending.is_empty() else 3.5
	if requested > index or elapsed >= duration:
		next_cut()

func _unhandled_key_input(event):
	if ending.is_empty() and event.keycode == KEY_P and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		var tree = get_tree()
		tree.scene_changed.connect(func(): tree.current_scene.start_road(), CONNECT_ONE_SHOT)
		tree.change_scene_to_file(GAME)
		return
	if event.keycode == KEY_SPACE and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		requested = mini(cuts.size(), maxi(index, requested) + 1)

func next_cut():
	index += 1
	elapsed = 0.0
	if index == cuts.size():
		return
	$Previous.texture = $Current.texture
	$Previous.modulate.a = 1.0
	$Current.texture = cuts[index]

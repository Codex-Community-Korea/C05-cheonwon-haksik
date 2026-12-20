extends Node

# Gain in dB, leading silence to skip, optional length before fading out.
const CUES = {
	"game_start": [preload("res://assets/audio/game_start.mp3"), -9., 0., 0.],
	"door": [preload("res://assets/audio/door.mp3"), -6., .43, 2.1],
	"wind": [preload("res://assets/audio/wind.mp3"), -21., 0., 0.],
	"alarm": [preload("res://assets/audio/alarm.mp3"), 6., .31, 0.],
	"clothes": [preload("res://assets/audio/clothes.mp3"), -3., .1, 3.],
	"message": [preload("res://assets/audio/message.mp3"), -6., 0., 1.3],
	"sigh": [preload("res://assets/audio/sigh.mp3"), -10., 0., 0.],
	"male_gasp": [preload("res://assets/audio/male_gasp.wav"), -18., 0., 0.],
	"surprise": [preload("res://assets/audio/surprise.mp3"), 11., .34, 0.],
	"ending": [preload("res://assets/audio/ending.mp3"), -14., .36, 0.],
	"theme": [preload("res://assets/audio/theme.mp3"), -3., .36, 0.],
	"suspense": [preload("res://assets/audio/suspense.mp3"), -9., .48, 4.8],
	"glass": [preload("res://assets/audio/glass.mp3"), -7., .24, 1.],
	"fall": [preload("res://assets/audio/fall.mp3"), -9., 0., 0.]
}
const LOOP_END = {"wind":18.48, "theme":116.78}
var voices := {}

# Four individual impacts from XxBirdoxX, CC0, https://freesound.org/s/52290/
const KNOCK_SOUNDS = [
	preload("res://assets/audio/knock.wav"),
	preload("res://assets/audio/knock2.wav"),
	preload("res://assets/audio/knock3.wav"),
	preload("res://assets/audio/knock4.wav")
]

func knock(index:int):
	var voice = AudioStreamPlayer.new()
	voice.stream = KNOCK_SOUNDS[index % KNOCK_SOUNDS.size()]
	voice.volume_db = [-6.,-5.,-4.,-4.,-3.,-3.,-2.][index]
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()

func cue(id:String, gain:=0., fade_in:=0., length:=0.):
	if voices.has(id) and voices[id].playing:
		return
	var data = CUES[id]
	var voice = AudioStreamPlayer.new()
	voice.stream = data[0]
	var volume = data[1]+gain
	voice.volume_db = -55. if fade_in > 0 else volume
	add_child(voice)
	voices[id] = voice
	voice.finished.connect(dispose.bind(id,voice))
	voice.play(data[2])
	if fade_in > 0:
		voice.create_tween().tween_property(voice,"volume_db",volume,fade_in)
	var duration = length if length > 0 else data[3]
	if duration > 0:
		var timer = voice.create_tween()
		timer.tween_interval(duration)
		timer.tween_callback(fade.bind(id,.18))

func dispose(id,voice):
	if voices.get(id) == voice:
		voices.erase(id)
	voice.queue_free()

func fade(id:String,seconds:=.16):
	var voice = voices.get(id)
	if not voice:
		return
	voices.erase(id)
	var tween = voice.create_tween()
	tween.tween_property(voice,"volume_db",-60.,seconds)
	tween.tween_callback(voice.queue_free)

func _process(_dt):
	for id in LOOP_END:
		var voice = voices.get(id)
		if voice and voice.get_playback_position() >= LOOP_END[id]:
			voice.seek(CUES[id][2])

func _exit_tree():
	for voice in get_children():
		voice.stop()
	voices.clear()

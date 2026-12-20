extends Control

const GAME = "res://spring.tscn"

@onready var video: VideoStreamPlayer = $Video

func _ready():
	video.finished.connect(start_game)
	video.play()

func start_game():
	get_tree().change_scene_to_file(GAME)

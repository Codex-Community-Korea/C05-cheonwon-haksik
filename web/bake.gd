extends SceneTree

# Run in the prepared web project before exporting. Reuse the original color math.
func _initialize():
	# Always regenerate from source, including when rebuilding in place.
	for entry in DirAccess.get_files_at("res://"):
		if entry.ends_with(".baked") and (entry.begins_with("tone") or entry.get_basename() in ["profile_texture","pastel_jacket","black_jacket","portrait"]):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("res://"+entry))
	var stage = preload("res://game/spring.gd").new()
	stage._ready()
	var title = preload("res://prologue/title.gd").new()
	title._ready()
	for name in ["profile_texture", "pastel_jacket", "black_jacket", "portrait"]:
		var tex = title.portrait if name == "portrait" else stage.get(name)
		var image = tex.get_image()
		var bytes = image.save_png_to_buffer()
		var check = Image.new()
		if check.load_png_from_buffer(bytes) != OK or check.get_data() != image.get_data():
			quit(1)
			return
		var file = FileAccess.open("res://"+name+".baked",FileAccess.WRITE)
		file.store_buffer(bytes)
		file.close()
		print(name," identical ", bytes.size())
	var sounds = stage.prepare_chimes()
	for hz in sounds:
		var sound = sounds[hz]
		var file = FileAccess.open("res://tone"+str(hz)+".baked",FileAccess.WRITE)
		file.store_buffer(sound.data)
		file.close()
	title.free()
	stage.free()
	quit()

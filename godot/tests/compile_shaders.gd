extends SceneTree
## Headless shader compiler check (forces GPU/dummy compile on every .gdshader via get_shader_uniform_list()).


func _initialize() -> void:
	var paths: PackedStringArray = _find("res://", "gdshader")
	if paths.is_empty():
		push_error("No .gdshader files found")
		quit(1)
		return
	for path: String in paths:
		print("compiling ", path)
		var shader: Shader = load(path) as Shader
		if shader == null:
			push_error("Failed to load shader: %s" % path)
			quit(1)
			return
		shader.get_shader_uniform_list()
	print("Compiled %d shaders OK" % paths.size())
	quit(0)


func _find(dir: String, ext: String) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(dir):
		if file.get_extension() == ext:
			found.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		if not sub.begins_with(".") and sub != "build" and sub != "export":
			found.append_array(_find(dir.path_join(sub), ext))
	return found


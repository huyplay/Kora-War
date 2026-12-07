extends Node
## Automated QA screenshot driver via CLI user args (-- --qa=<scenario> --qa-out=<abs.png> --qa-frames=N).

signal qa_ready_to_capture

var active: bool = false
var scenario: String = ""
var out_path: String = ""
var wait_frames: int = 8


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for arg: String in args:
		if arg.begins_with("--qa="):
			scenario = arg.substr(5)
			active = true
		elif arg.begins_with("--qa-out="):
			out_path = arg.substr(9)
		elif arg.begins_with("--qa-frames="):
			wait_frames = maxi(1, int(arg.substr(12)))

	if active:
		call_deferred("_run_qa")


func _run_qa() -> void:
	await get_tree().process_frame
	qa_ready_to_capture.emit()
	for _i: int in range(wait_frames):
		await get_tree().process_frame
	if out_path != "":
		var dir: String = out_path.get_base_dir()
		DirAccess.make_dir_recursive_absolute(dir)
		var img: Image = get_viewport().get_texture().get_image()
		if img != null:
			img.save_png(out_path)
	if get_tree().current_scene != null:
		get_tree().current_scene.free()
	if AudioBus != null and AudioBus.has_method("shutdown_audio"):
		AudioBus.shutdown_audio()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(0)


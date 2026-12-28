extends SceneTree
## godot --headless -s tools/bake_realms.gd [-- --forest | --realm=4]
## Keep the public command deterministic. Preview skips the nine-ray AO pass.
const Diorama = preload("res://src/world/diorama.gd")
const Forest = preload("res://tools/grove/bake.gd")
const Region = preload("res://tools/realms/bake.gd")


func _init():
	var args = OS.get_cmdline_user_args()
	var selected = []
	var preview = "--preview" in args
	for arg in args:
		if arg == "--preview":
			continue
		if arg == "--forest":
			selected.append(0)
		elif (
			arg.begins_with("--realm=")
			and arg.trim_prefix("--realm=").is_valid_int()
			and int(arg.trim_prefix("--realm=")) in range(8)
		):
			selected.append(int(arg.trim_prefix("--realm=")))
		else:
			push_error("Unknown selection " + arg)
			quit(1)
			return
	if selected.is_empty():
		selected = range(8)
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/realms")) != OK:
		quit(1)
		return
	var errors = 0
	for id in selected:
		var sun = Diorama.SUN_AXES[id]
		if id == 0:
			errors += Forest.new().bake(sun)
		else:
			errors += Region.new().build(id, sun, preview)
	quit(mini(1, errors))

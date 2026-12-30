extends SubViewport
## A single light-space silhouette of visible characters, structures and terrain
## obstacles. This shares the battle's World3D. No copies of rigs, physics or
## game state. A hidden parent removes its entire hierarchy from the projection.
const AttireFX = preload("res://src/world/attire_fx.gd")
const CASTER = 1 << 18
const SPAN = 14.25
const SCULPT = preload("res://shaders/sculpt.gdshader")
var light_camera = Camera3D.new()
var game
var dirty = false
var active_last = false
var last_pose = -100.
var mobile = OS.has_feature("android")
var finishes = {}
var key = Vector3.UP
var tint = Vector3.ONE
var sky_depth


func setup(m):
	game = m
	name = "BattleSun"
	size = Vector2i.ONE * (448 if mobile else 768)
	gui_disable_input = true
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	light_camera.cull_mask = CASTER
	light_camera.set_orthogonal(SPAN, .1, 40.)
	light_camera.environment = Environment.new()
	light_camera.environment.background_mode = Environment.BG_COLOR
	light_camera.environment.background_color = Color.TRANSPARENT
	add_child(light_camera)
	m.add_child(self)
	world_3d = m.world.get_world_3d()
	RenderingServer.frame_pre_draw.connect(refresh)


func set_sun(axis, hue, floor_material):
	key = axis.normalized()
	tint = Vector3(hue.r, hue.g, hue.b)
	sky_depth = floor_material.get_shader_parameter("grove_depth")
	finishes.clear()
	light_camera.look_at_from_position(key * 18., Vector3.ZERO, Vector3.UP)
	var axes = light_camera.global_basis
	floor_material.set_shader_parameter("cast_image", get_texture())
	floor_material.set_shader_parameter("cast_x", axes.x / SPAN)
	floor_material.set_shader_parameter("cast_y", -axes.y / SPAN)
	floor_material.set_shader_parameter("cast_enabled", true)
	last_pose = -100.
	invalidate()


func invalidate():
	dirty = true


func watch(root, geometry):
	if root.is_queued_for_deletion():
		return
	root.visibility_changed.connect(invalidate)
	root.tree_exited.connect(invalidate)
	for part in geometry:
		if part is AttireFX:
			continue
		part.layers |= CASTER
		var material = part.material_override
		if not material is ShaderMaterial or material.shader != SCULPT:
			continue
		# Cloth has its own material bound to the motion solver. Keep that
		# instance. Static parts share a private copy for this battle only.
		# The first battle can register a new finish before the renderer
		# has supplied shader defaults. Only moving cloth sets a nonzero anchor.
		var anchor = material.get_shader_parameter("anchor")
		if anchor == null or anchor.w == 0.:
			if not finishes.has(material):
				finishes[material] = material.duplicate()
			part.material_override = finishes[material]
			material = part.material_override
		material.set_shader_parameter("venue_axis", key)
		material.set_shader_parameter("venue_tint", tint)
		material.set_shader_parameter("venue_depth", sky_depth)
	invalidate()


func refresh():
	if not is_instance_valid(game) or not game.world.visible:
		return
	# Camera pan never invalidates the orthographic sunlight. Do not rerender
	# the crowd each frame for idle breathing alone. Always refresh at the
	# start and end of movement and on a visibility or inventory change.
	var impact = game.impact
	var falling = (
		impact.final_at >= 0.
		and game.tick - impact.final_at < impact.FALL + impact.FREEZE + impact.RESULT_DELAY
	)
	var active = not game.films.is_empty() or game.intro.active or falling
	var elapsed = game.tick - last_pose
	if dirty or active != active_last or (active and (not mobile or elapsed >= .049)):
		render_target_update_mode = SubViewport.UPDATE_ONCE
		dirty = false
		last_pose = game.tick
	active_last = active

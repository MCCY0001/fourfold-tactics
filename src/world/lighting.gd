extends RefCounted
## Share the reflection map across the board and all independent model viewers.
static var sky: Sky


static func lamp(parent, axis, tint, energy):
	var light = DirectionalLight3D.new()
	# Keep render infrastructure out of equipment and preview child lists.
	parent.add_child(light, false, Node.INTERNAL_MODE_BACK)
	light.basis = Basis.looking_at(-axis, Vector3.UP)
	light.light_color = Color(tint)
	light.light_energy = energy
	return light


static func setup(parent, canvas = false):
	if sky == null:
		sky = Sky.new()
		sky.sky_material = ShaderMaterial.new()
		sky.sky_material.shader = preload("res://shaders/studio.gdshader")
		sky.process_mode = Sky.PROCESS_MODE_QUALITY
	var env = Environment.new()
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dce4ff")
	env.ambient_light_energy = .38
	if canvas:
		env.background_mode = Environment.BG_CANVAS
		env.background_canvas_max_layer = -1
	var world = WorldEnvironment.new()
	world.environment = env
	parent.add_child(world, false, Node.INTERNAL_MODE_BACK)
	lamp(parent, Vector3(.75,.27,.54), "bacfff", .34)
	lamp(parent, Vector3(.42,.7,-.84), "aecfff", .92)
	return lamp(parent, Vector3(-.52,.84,.8), "ffe6c9", .74)

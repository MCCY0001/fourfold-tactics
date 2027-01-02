extends RefCounted
## Share the reflection map across the board and all independent model viewers.
static var sky: Sky

# Key colour and energy, ambient, diffuse fill, backlight colour and energy.
# In Diorama.REGIONS order. Keep the key aligned with each baked depth map.
const REALMS = [
	["ffe4a3", 1.22, "c4eadf", "acdcff", "fff1bd", .66], # grove
	["e2fcff", 1.10, "c9dfff", "f9daed", "8deaff", .82], # fjord
	["ffaa78", 1.18, "e0befc", "baa6ff", "ff7543", 1.02], # altar
	["ffc39c", 1.04, "ccbeff", "9ab9ff", "ff928a", .77], # ferry
	["ffe2aa", 1.09, "dae4ff", "b0d2ff", "fff1d0", .62], # capital
	["ffb566", 1.18, "c6d1ef", "8fcefc", "ff9040", .92], # foundry
	["ffca8b", 1.16, "ffcfcc", "aeaefa", "ffe1a5", .67], # canyon
	["b8eeff", 1.16, "b6d6ff", "d3b5fa", "94ffe8", .77], # mirror
]
var env: Environment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var rim: DirectionalLight3D


static func lamp(parent, axis, tint, energy):
	var light = DirectionalLight3D.new()
	# Keep render infrastructure out of equipment and preview child lists.
	parent.add_child(light, false, Node.INTERNAL_MODE_BACK)
	light.basis = Basis.looking_at(-axis, Vector3.UP)
	light.light_color = Color(tint)
	light.light_energy = energy
	return light


static func setup(parent, canvas = false):
	if parent is SubViewport and parent.transparent_bg:
		var resolve = ColorRect.new()
		resolve.mouse_filter = Control.MOUSE_FILTER_IGNORE
		resolve.material = ShaderMaterial.new()
		resolve.material.shader = preload("res://shaders/preview_alpha.gdshader")
		parent.add_child(resolve, false, Node.INTERNAL_MODE_BACK)
		resolve.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return new(parent, canvas).sun


func _init(parent, canvas = false):
	if sky == null:
		sky = Sky.new()
		sky.sky_material = ShaderMaterial.new()
		sky.sky_material.shader = preload("res://shaders/studio.gdshader")
		sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env = Environment.new()
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e8e5ff")
	env.ambient_light_energy = .445
	if canvas:
		env.background_mode = Environment.BG_CANVAS
		env.background_canvas_max_layer = -1
	var world = WorldEnvironment.new()
	world.environment = env
	parent.add_child(world, false, Node.INTERNAL_MODE_BACK)
	# Keep the fill diffuse. Only the key and the cooler backlight catch polished edges.
	fill = lamp(parent, Vector3(.72,.18,.78), "c3daff", .38)
	fill.light_specular = .12
	rim = lamp(parent, Vector3(.48,.65,-.84), "bbd9ff", .79)
	rim.light_specular = .65
	sun = lamp(parent, Vector3(-.54,.72,.89), "ffebd4", .78)


func illuminate(realm, axis, ground):
	var palette = REALMS[realm]
	sun.basis = Basis.looking_at(-axis, Vector3.UP)
	sun.light_color = Color(palette[0])
	sun.light_energy = palette[1]
	env.ambient_light_color = Color(palette[2])
	fill.light_color = Color(palette[3])
	rim.light_color = Color(palette[4])
	rim.light_energy = palette[5]
	# Return light comes from the opposite bank, even for the two east-facing sets.
	fill.basis = Basis.looking_at(Vector3(axis.x, -.22, -.8), Vector3.UP)
	rim.basis = Basis.looking_at(Vector3(axis.x, -.55, .87), Vector3.UP)
	ground.set_shader_parameter("shadow_tint", env.ambient_light_color.lerp(Color.WHITE, .25) * .76)

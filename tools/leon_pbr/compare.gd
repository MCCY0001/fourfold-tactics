extends SceneTree
## Run with a graphics device from the repository root:
## godot --script tools/leon_pbr/compare.gd
const Models = preload("res://src/world/models.gd")
const FONT = preload("res://assets/font.ttf")
const DIR = "res://tools/leon_pbr/"
const OUT = "res://build/leon-pbr/"
const SIZE = Vector2i(1200, 1440)
var view = SubViewport.new()
var camera = Camera3D.new()
var model
var originals = {}
var failed = false
var label = Label.new()
var bg = ColorRect.new()

func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
	run.call_deferred()

func paint(file):
	var material = ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = FileAccess.get_file_as_string(DIR + file)
	return material

func lamp(axis, tint, energy, shadow = false):
	var light = DirectionalLight3D.new()
	view.add_child(light)
	light.look_at(-axis)
	light.light_color = Color(tint)
	light.light_energy = energy
	light.shadow_enabled = shadow
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	light.directional_shadow_max_distance = 7.
	light.shadow_opacity = .26

func studio():
	view.size = SIZE
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_4X
	root.add_child(view)
	var world = WorldEnvironment.new()
	var env = Environment.new()
	env.sky = Sky.new()
	env.sky.sky_material = paint("studio.gdshader")
	env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = -1
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dce4ff")
	env.ambient_light_energy = .38
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	world.environment = env
	view.add_child(world)
	lamp(Vector3(-.52,.84,.8), "ffe6c9", .74, true)
	lamp(Vector3(.75,.27,.54), "bacfff", .34)
	lamp(Vector3(.42,.7,-.84), "aecfff", .92)
	var layer = CanvasLayer.new()
	layer.layer = -1
	view.add_child(layer)
	layer.add_child(bg)
	bg.size = SIZE
	var gradient = Shader.new()
	gradient.code = """shader_type canvas_item;
	uniform bool ground;
	void fragment(){
		vec2 p = (UV-vec2(.5,.46))*vec2(1.,1.2);
		vec3 c = mix(vec3(.245,.335,.43), vec3(.043,.066,.112), smoothstep(.02,.84,length(p)));
		if(ground){
			float r=length((UV-vec2(.50,.838))*vec2(1.,6.));
			c += vec3(.055,.059,.063) * (1.-smoothstep(.22,.62,r));
			c *= .49+.51*smoothstep(.08,.43,r);
			float boots = length(vec2(abs(UV.x-.5)-.095, (UV.y-.838)*4.5));
			c *= .28+.72*smoothstep(.027,.112,boots);
		}
		COLOR=vec4(c,1.);
	}"""
	bg.material = ShaderMaterial.new()
	bg.material.shader = gradient
	view.add_child(label)
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", 38)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color("101a2ed0"))
	label.add_theme_color_override("font_color", Color("f5dfb6"))
	label.size = Vector2(SIZE.x - 88, 68)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)

func pair(id, yaw, pitch, height, center):
	model.rotation.y = -PI/2 + yaw
	camera.size = height
	camera.rotation.x = -pitch
	camera.position = center + camera.basis.z * 5.
	bg.material.set_shader_parameter("ground", id in ["full","back"])
	label.position = Vector2(44, SIZE.y - 98 if id == "armor" else 30)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if id == "armor" else HORIZONTAL_ALIGNMENT_LEFT
	var plate = Image.create(SIZE.x*2, SIZE.y, false, Image.FORMAT_RGBA8)
	var sample = paint("leon.gdshader")
	for i in 2:
		label.text = "A    原版" if i==0 else "B    风格化 PBR"
		for part in originals:
			part.material_override = originals[part] if i==0 else sample
		for frame in 6:
			await RenderingServer.frame_post_draw
		var shot = view.get_texture().get_image()
		shot.convert(Image.FORMAT_RGBA8)
		plate.blit_rect(shot, Rect2i(Vector2i.ZERO,SIZE), Vector2i(i*SIZE.x,0))
	if plate.save_png(OUT + id + ".png") != OK:
		failed = true
		return
	plate.resize(1000,600,Image.INTERPOLATE_LANCZOS)
	if plate.save_png(OUT + id + "-small.png") != OK:
		failed = true
		return
	print("LEON_PLATE ",id)

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	studio()
	model = Models.new().actor({"k":12,"s":0,"race":0,"look":0,"w":33})
	view.add_child(model)
	var hero = model.get_meta("sculpt")
	hero.idle(0.,true)
	for part in hero.find_children("*","MeshInstance3D",true,false):
		originals[part] = part.material_override
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	await pair("full", .38, .11, 1.88, Vector3(.025,.618,0))
	await pair("detail", .15, .065, 1.36, Vector3(.04,.91,0))
	await pair("armor", .29, .065, .69, Vector3(.388,.634,0))
	await pair("back", -2.68, .13, 1.89, Vector3(-.05,.63,0))
	quit(1 if failed else 0)

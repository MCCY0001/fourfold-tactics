extends SceneTree
## Graphical regression for skin under headgear and transparent MSAA edges.
const Lighting = preload("res://src/world/lighting.gd")
const Models = preload("res://src/world/models.gd")
const Viewer = preload("res://src/ui/hero_view.gd")
var errors = 0


func _initialize():
	if DisplayServer.get_name() == "headless":
		printerr("A graphics device is required")
		quit(1)
		return
	run.call_deferred()


func check(ok, detail):
	if not ok:
		printerr("FAIL ", detail)
		errors += 1


func capture(view):
	await RenderingServer.frame_post_draw
	return view.get_texture().get_image()


func run():
	var view = SubViewport.new()
	view.size = Vector2i(360, 360)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera = Camera3D.new()
	view.add_child(camera)
	Lighting.setup(view)
	var ball = MeshInstance3D.new()
	ball.position.z = -1.5
	ball.mesh = SphereMesh.new()
	ball.material_override = StandardMaterial3D.new()
	ball.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	view.add_child(ball)
	var image = await capture(view)
	var edges = 0
	var dim = 0
	for y in image.get_height():
		for x in image.get_width():
			var c = image.get_pixel(x, y)
			if c.a > .01 and c.a < .99:
				edges += 1
				if c.get_luminance() < .97:
					dim += 1
	check(edges > 100 and not dim, "white coverage " + str([edges, dim]))
	ball.free()

	var mask = ShaderMaterial.new()
	mask.shader = Shader.new()
	mask.shader.code = """shader_type spatial;
	render_mode unshaded, cull_disabled;
	varying flat float pigment;
	void vertex() { pigment = floor(UV2.y * .5); }
	void fragment() { ALBEDO = vec3(pigment == 14. ? 1. : 0.); }"""
	var artist = Models.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	# These four portraits use pigment 14. Exclude hair, glowing eyes and UI.
	for race in [0, 1, 2, 5]:
		var model = artist.actor({"k":12, "w":-1, "s":0, "race":race, "look":0})
		view.add_child(model)
		var viewer = Viewer.new()
		viewer.fit(model)
		viewer.apply(camera, model)
		var portrait = await capture(view)
		for part in model.get_meta("sculpt").find_children("*", "MeshInstance3D", true, false):
			part.material_override = mask
		var tags = await capture(view)
		var pixels = 0
		var light = 0.
		for y in tags.get_height() / 2:
			for x in tags.get_width():
				var tag = tags.get_pixel(x, y)
				if tag.r > .98 and tag.a > .98:
					pixels += 1
					light += portrait.get_pixel(x, y).get_luminance()
		var mean = light / maxi(1, pixels)
		print("PORTRAIT ", race, " samples ", pixels, " mean ", mean)
		check(pixels > 100 and mean > .67 and mean < .92, "skin " + str(race))
		model.free()
	print("PORTRAIT_LIGHT edges ", edges, " dim ", dim, " ERRORS ", errors)
	quit(int(errors > 0))

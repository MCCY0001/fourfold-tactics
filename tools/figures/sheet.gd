extends SceneTree
## Contact sheets rendered through the same actor factory as the game.
const Models = preload("res://src/world/models.gd")
const Cards = preload("res://data/cards.gd")
const Heroes = preload("res://data/heroes.gd")
const Motion = preload("res://src/world/weapon_motion.gd")
const Deployment = preload("res://src/ui/deployment.gd")
const LINEUP = [84,98,113,114,115,117,87,120,66,67,95,129,132,133,134,136,90,96,149,151,152,135,161,165]
var catalogue = Cards.ARMY + Cards.BUILDINGS + Cards.WEAPONS + Cards.SPELLS
var artist = Models.new()
var font = load("res://assets/font.ttf")


func _initialize():
	call_deferred("showroom")


func showroom():
	if DirAccess.make_dir_recursive_absolute("res://build") != OK:
		push_error("Cannot create review directory")
		quit(1)
		return
	for key in OS.get_cmdline_user_args():
		if key == "audit":
			for page in ceili(catalogue.size() / 8.):
				await sheet("audit%02d" % page, page)
		elif key == "compare":
			for page in ceili(Cards.ARMY.size() / 8.):
				await sheet("compare%d" % page, page)
		else:
			await sheet(key)
	quit()


# Use the same folio mapping and inset as the battle cards.
func source_card(bg, k, pos, unit):
	var alt = Cards.TALE_ART.find(k)
	var index = alt if alt>=0 else Cards.FOLIO.find(k)
	var hud = preload("res://src/ui/hud.gd")
	var texture = (hud.TALE_SHEETS if alt>=0 else hud.FOLIOS)[int(index/8)]
	var size = texture.get_size() / Vector2(4, 2)
	var atlas = AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(Vector2(index % 4, index % 8 / 4) * size, size).grow(-5)
	var art = TextureRect.new()
	art.texture = atlas
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.position = pos + Vector2(0, 5)
	art.size = Vector2(unit, unit - 10)
	bg.add_child(art)


func sheet(key, page = -1):
	var lineup = key == "lineup"
	var compare = page >= 0
	var troops = key == "army" or compare or lineup
	var gallery = key.begins_with("portrait")
	var close = key.begins_with("faces") or gallery
	var cols = 3 if close and not gallery else (5 if troops else 4)
	var rows = 5 if troops else 2
	var unit = 382 if troops else 540
	var cell = 1.74 if troops else 1.69
	if compare:
		cols = 4
		rows = 4
		unit = 404
		# Reserve the same headroom for both runs. Tall horns used to spill into the previous row.
		cell = 2.04
	if lineup:
		cols = 4
		rows = 6
		unit = 360
		cell = 1.68
	var view = SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.size = Vector2i(cols * unit, rows * unit)
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = cell * rows
	camera.position.z = 9
	var scene = Node3D.new()
	view.add_child(scene)
	view.add_child(camera)
	var bg = CanvasLayer.new()
	bg.layer = -1
	view.add_child(bg)
	if compare:
		var fill = ColorRect.new()
		fill.size = view.size
		fill.color = Color("101928")
		bg.add_child(fill)
	var panel = Shader.new()
	panel.code = """shader_type canvas_item;
	void fragment() {
		vec2 p=UV-vec2(.5,.46);
		float light=1.-smoothstep(.08,.68,length(p));
		float shadow=1.-smoothstep(.05,.34,length((p-vec2(0.,.35))*vec2(1.,5.)));
		vec3 hue=mix(vec3(.064,.094,.154),vec3(.175,.26,.36),light);
		COLOR = vec4(hue*(1.-shadow*.77),1.);
	}"""
	var mat = ShaderMaterial.new()
	mat.shader = panel
	var cards = catalogue if key.begins_with("audit") else Cards.ARMY
	var count = mini(8, cards.size() - page * 8) if compare else cols * rows
	for i in count:
		var index = page * 8 + i if compare else i
		var k = LINEUP[index] if lineup else cards[index] if compare else ((Cards.ARMY + [88])[index] if troops else 12)
		var r = (2 if i < 3 else 5) if close and not gallery else i % 8
		var u = {"k": 4 if k == 88 else k, "phantom": k == 88, "s": 0, "w": 33 + r, "race": r, "look": 0}
		if close:
			u.w = -1
		if key.begins_with("bare"):
			u.w = -1
		if key.is_valid_int():
			u.look = [int(key), int(key), int(key), int(key), int(key), int(key)]
		var cell_at = Vector2(i % cols, floori(float(i) / cols))
		if compare:
			cell_at = Vector2((i % 2) * 2 + 1, i / 2)
			source_card(bg, k, (cell_at - Vector2.RIGHT) * unit, unit)
		var tile = ColorRect.new()
		tile.position = cell_at * unit + Vector2.ONE
		tile.size = Vector2.ONE * (unit - 2)
		tile.material = mat
		bg.add_child(tile)
		var caption = Label.new()
		caption.position = Vector2(tile.position.x, tile.position.y + unit * .892)
		caption.size = Vector2(unit, unit * .074)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.add_theme_font_override("font", font)
		caption.add_theme_font_size_override("font_size", roundi(unit * .049))
		caption.modulate = Color("eee5d0")
		caption.add_theme_constant_override("outline_size", 1)
		caption.add_theme_color_override("font_outline_color", Color("eee5d0"))
		caption.text = ("幻魂" if k == 88 else Cards.CARDS[k].n) if troops else Heroes.ALL[r].name + "   /   " + Heroes.ALL[r].role
		if close and not gallery:
			caption.text = Heroes.ALL[r].name + "    /    " + ["正面", "斜侧", "侧面"][i % 3]
		if compare:
			caption.text = "%02d    %s" % [k, Cards.CARDS[k].n]
		bg.add_child(caption)
		var body = Node3D.new()
		var pivot = Node3D.new()
		scene.add_child(body)
		body.add_child(pivot)
		var model = Deployment.new().miniature({"model": artist}, k) if compare else artist.actor(u)
		pivot.add_child(model)
		body.position = Vector3((cell_at.x - cols * .5 + .46) * cell, (rows * .5 - cell_at.y - .816) * cell, 0)
		body.rotation.x = .12
		if not troops and key != "back" and r in [1, 3, 6]:
			body.position.x -= .078
		model.rotation.y = -.99 if key != "back" else 1.95
		if close:
			model.rotation.y = -PI * .5 - .122 + [0., .57, 1.28][i % 3]
			body.rotation.x = .038
			body.scale = Vector3.ONE * (1.98 if r == 2 else 1.84)
			body.position.x = (cell_at.x - 1.) * cell
			body.position.y -= (1.23 if r == 2 else 1.134)
			if gallery:
				var factor = [1.94, 1.85, 1.86, 1.61, 1.81, 1.84, 1.78, 1.89][r]
				var height = [238, 214, 228, 228, 222, 233, 239, 229][r]
				model.rotation.y = (-1.694 if key == "portrait-front" else -1.21)
				body.rotation.x = .067
				body.scale = Vector3.ONE * factor
				body.position.x = (cell_at.x - (1.5 if key == "portrait-front" or r == 3 else 1.53)) * cell
				body.position.y = (rows * .5 - cell_at.y - .435) * cell - height * factor * .00392
		var figure = model.get_meta("sculpt") if model.has_meta("sculpt") else null
		match key:
			"portrait-blink":
				figure.emote(1.)
			"portrait-focus":
				figure.emote(0., 1.)
			"portrait-attack":
				figure.emote(0., 0., 1.)
			"portrait-hit":
				figure.hurt(.25, 1.)
			"bare-side":
				model.rotation.y = -.07
				body.rotation.x = .05
			"bare-punch":
				figure.action(Basis.IDENTITY, Vector3.ZERO, 0., 1., 0., 0., 0., 1., false)
				model.rotation.y = -.63
			"bare-front":
				model.rotation.y = -PI * .5
		if key == "back":
			body.position.x += .17
			body.scale = Vector3.ONE * .94
		if troops and not compare and not lineup:
			model.scale = Vector3.ONE * .98
		if lineup:
			body.position.y += .04
			model.rotation.y = -.84
		if compare and k in Cards.WEAPONS:
			model.weapon_preview(k)
			body.position.y += .55
		elif compare:
			if k in [6, 31, 60]:
				body.position.y -= .05
			if k in [30, 31, 60]:
				body.position.x -= .12
			if k in Cards.ARMY or k in Cards.BUILDINGS:
				model.scale = Vector3.ONE * Cards.FIGURE_SCALE[k]
			if k in Cards.SPELLS or k in Cards.WEAPONS:
				body.position.y += .55
				model.rotation.y = -.32
				model.scale *= .78
		if key == "swing" or key == "wind":
			body.scale = Vector3.ONE * .72
			body.position.x -= .19 if key == "swing" else 0.
			body.position.y += .045
			var style = Motion.family(k, u.w)
			var timing = Motion.timing(style, u.w)
			var f = {"body": body, "dir": Vector3(.87, 0, .49), "release": timing.x, "len": timing.x + timing.y, "k": 12, "style": style, "travel": .15}
			Motion.animate(artist, f, timing.x * (.59 if key == "wind" else 1.))
	scene.hide()
	await process_frame
	await RenderingServer.frame_post_draw
	var img = view.get_texture().get_image()
	scene.show()
	bg.hide()
	for batch in (4 if close else 1):
		if close:
			for i in scene.get_child_count():
				scene.get_child(i).visible = int(i / cols) * 2 + (i % 2) == batch
		await process_frame
		await RenderingServer.frame_post_draw
		var layer = view.get_texture().get_image()
		if close:
			for i in scene.get_child_count():
				if scene.get_child(i).visible:
					var origin = Vector2i(i % cols, i / cols) * unit
					var rect = Rect2i(origin + Vector2i(2, 2), Vector2i(unit - 4, int(unit * .864)))
					img.blend_rect(layer, rect, rect.position)
		else:
			img.blend_rect(layer, Rect2i(Vector2i.ZERO, view.size), Vector2i.ZERO)
	var result = img.save_png("res://build/" + key + ".png")
	img.resize(cols * 305, rows * 305, Image.INTERPOLATE_LANCZOS)
	if result != OK or img.save_png("res://build/" + key + "-s.png") != OK:
		push_error("Cannot save review sheet " + key)
		quit(1)
	view.queue_free()


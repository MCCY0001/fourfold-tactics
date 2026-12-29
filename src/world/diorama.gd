extends Node3D
## Eight editable dioramas share the board footprint and interactive landmarks.
## The cache owns resources, never live scene nodes or animation clocks.
const Mason = preload("res://src/world/stonework.gd")
const PALETTES = [
	["3f3834","705544","867666","b49d74","658042","afc951","6bfbee","268e96"],
	["162544","344266","516989","8caccc","99c9e0","eefaff","ffb44a","2c6794"],
	["271324","4f2132","843237","bc6043","e65226","ffbf59","ff7833","ec4317"],
	["100f29","232449","384671","7166a3","8063cf","c2bdff","66fff2","204466"],
	["232e43","485676","7484a5","b6ad9a","346999","ffdf8d","fff1b1","427f9c"],
	["261b25","452d2d","713f32","bd7336","875034","ffbd4c","ff7421","64352e"],
	["2a1915","503525","73442d","aa7139","b4381b","e9c890","ffca60","766037"],
	["273039","384956","697d82","818377","b39265","e9ae8f","ade8ae","26818c"]
]
# Field IDs have a different order from card profession IDs. This is the
# local civilisation of the arena, independent of either player's hero.
const HOME_RACE = preload("res://src/core/battle.gd").THEME_ART
const HERALDRY = preload("res://assets/professions.svg")
const SUN_AXES = [
	Vector3(-.56, .84, .2), Vector3(-.45, .81, -.42), Vector3(.55, .82, .18), Vector3(-.31, .86, -.53),
	Vector3(-.4, .86, .31), Vector3(.64, .75, -.17), Vector3(-.64, .76, -.11), Vector3(-.33, .77, -.64)
]
static var landscapes = {}
const Covenant = preload("res://src/world/covenant.gd")
var covenant = Covenant.new()
var style
var palette = []
var depth
var prop
var cloud
var sprites = []
var fired = -5.
var gate
var origin = Vector3(-5.04, .43, 1.57)
var b
var finish = ShaderMaterial.new()
var motes
var squirrel
var brush
var grove
var region
const REGIONS = ["grove","fjord","altar","ferry","capital","foundry","canyon","mirror"]
const Region = preload("res://src/world/region.gd")
var props = preload("res://src/world/realm_props.gd").new()
var undergrowth:
	get: return props


func configure(biome, half_depth):
	style = biome
	depth = half_depth
	palette.clear()
	for color in PALETTES[style]:
		palette.append(Color(color))


func build(model, biome, extent, ground_fx):
	configure(biome,extent.y)
	add_child(props)
	add_child(covenant)
	finish.shader = preload("res://shaders/valley.gdshader")
	finish.set_shader_parameter("biome", style)
	finish.set_shader_parameter("depth", depth)
	finish.set_shader_parameter("sun_axis", SUN_AXES[style])
	ground_fx.set_shader_parameter("heraldry", HERALDRY)
	ground_fx.set_shader_parameter("home_race", HOME_RACE[style])
	add_landscape(ground_fx)
	build_markers()
	for j in 11:
		var start = model.cubes.size()
		if style == 0:
			for wing in [-1, 1]:
				model.box(wing * .051, 0., 0., .115, .032, .083, "fff7db", wing * .36)
		else:
			model.box(0, 0, 0, .065, .095, .065, PALETTES[style][6], .78)
		sprites.append(Vector2i(start, model.cubes.size()))
	cloud = model.make()
	cloud.hide()
	add_child(cloud)
	if style == 0:
		build_squirrel()
	else:
		dust()


# Shared with the light baker. The gate base and the dial use their exact
# authored transforms. Only the live scene owns interaction and visitors.
func build_markers():
	b = Mason.new(43 + style)
	marker()
	prop = instance(b.finish())
	b = null
	prop.position = origin
	add_child(prop)
	gate = preload("res://src/world/star_gate.gd").new()
	add_child(gate)
	gate.setup(self)


func build_region(key):
	var scene_path = "res://src/world/%s.tscn" % REGIONS[style]
	var result = {"scene": load(scene_path)}
	if style:
		var wall = load("res://assets/realms/%d-%d.res" % [style,key.y])
		result["atlas"] = Region.prepare(wall)
	return result


func add_landscape(ground_fx):
	var key = Vector2i(style, roundi(depth * 100.))
	if not landscapes.has(key):
		if landscapes.size() >= 8:
			landscapes.erase(landscapes.keys().front())
		landscapes[key] = build_region(key)
	var landscape = landscapes[key]
	if style == 0:
		grove = landscape.scene.instantiate()
		add_child(grove)
		grove.fit(depth, ground_fx, finish)
	else:
		region = landscape.scene.instantiate()
		add_child(region)
		region.fit(depth, landscape.atlas, ground_fx, finish)


func grass_tile(builder, at, size, mature):
	# Keep the centre clear so traps and occupied cells remain legible.
	var leaf = [Color("276842"),Color("58a849"),Color("c2de56")]
	for i in 4:
		var axis = Vector3.RIGHT.rotated(Vector3.UP, i*PI*.5)
		var across = axis.cross(Vector3.UP)
		for j in (9 if mature else 3):
			var p = at + (axis*.355 + across*((j-4)*.086 if mature else (j-1)*.19))*size
			if mature:
				builder.crag(p,Vector3(.125,.065,.135)*size,leaf[0],5)
				for k in 4:
					var tip = Vector3(builder.noise(.095),.14+builder.rng.randf()*.23,builder.noise(.095))
					builder.kind = Mason.LEAF
					builder.blade(p+Vector3.UP*.034,p+tip*size,.052*size,leaf[(j+k)%3])
					builder.kind = 0
			else:
				builder.kind = Mason.GEM
				builder.beam(p-across*.058*size+Vector3.UP*.023,p+across*.058*size+Vector3.UP*.023,.021,.021,Color("ffbc48"),5)
				builder.kind = 0
				if j == 1:
					for s in [-1,1]:
						builder.blade(p,p+(across*.13*s+Vector3.UP*.15)*size,.06*size,Color("ffcf4a"))


func instance(geometry):
	var node = MeshInstance3D.new()
	node.mesh = geometry
	node.material_override = finish
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func pillar(p, h, r):
	b.beam(p - Vector3.UP * .31, p + Vector3.UP * h, r*.81,r*.68,palette[2],8)
	for y in [0., h*.76, h]:
		var at = p + Vector3.UP * y
		b.beam(at - Vector3.UP * .061, at, r, r*.91, palette[3],8)
		b.beam(at, at + Vector3.UP * .023, r*.94, r*.9, Color("d59847"),8)
	b.kind = Mason.GEM
	crystal(p + Vector3.UP * h, .14 + .37*r, r*.49, palette[6])
	b.kind = 0


func crystal(p, h, r, color):
	var stem = p + Vector3.UP * h * .64
	b.beam(p, stem, r*.84, r, color.darkened(.18), 5)
	b.beam(stem, p + Vector3.UP*h, r, .002, color.lightened(.14), 5)


func marker():
	if style == 0:
		for s in [-1,1]:
			var p = Vector3(s*.24,-.46,0)
			b.beam(p, p+Vector3.UP*.74,.045,.038,palette[1])
		b.beam(Vector3(-.32,.26,0),Vector3(.32,.26,0),.052,.042,palette[2])
		b.beam(Vector3(0,-.04,0),Vector3(0,.21,0),.166,.081,Color("e69225"),12)
		b.beam(Vector3(0,-.051,0),Vector3(0,.01,0),.19,.157,Color("ffe27b"),12)
		b.crag(Vector3(0,-.13,0),Vector3(.059,.093,.059),palette[6],7)
	else:
		pillar(Vector3(0,-.44,0),.29,.228)
		b.kind = Mason.GEM
		for j in 3:
			crystal(Vector3((j-1)*.091,-.1,0),.46-abs(j-1)*.17,.083,palette[6])
		b.kind = 0


func dust():
	motes = MultiMeshInstance3D.new()
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	if style == 5:
		mm.use_colors = true
		mm.mesh = steam_sprite()
		mm.instance_count = region.vents.size() * 5
		motes.multimesh = mm
		motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(motes)
		return
	var crystal_mesh = PrismMesh.new()
	crystal_mesh.size = Vector3.ONE
	var light = StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color(["ffde78","e1faff","ff9234","87fffc","ffe3a2","ff931a","ffbf6e","ff98b9"][style])
	crystal_mesh.material = light
	mm.mesh = crystal_mesh
	mm.instance_count = [0,109,61,38,46,39,48,54][style]
	motes.multimesh = mm
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)


# Store each vent on its originating mesh. A single transparent draw call
# covers all chimneys and pipes, without an independent particle simulation.
static var steam


static func steam_sprite():
	if steam:
		return steam
	var ramp = Gradient.new()
	ramp.offsets = PackedFloat32Array([0., .27, .52, .78, 1.])
	ramp.colors = PackedColorArray([Color.WHITE,Color(1.,1.,1.,.85),Color(1.,1.,1.,.48),Color(1.,1.,1.,.13),Color(1.,1.,1.,0.)])
	var tex = GradientTexture2D.new()
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(.5, .5)
	tex.fill_to = Vector2(1., .5)
	tex.gradient = ramp
	var material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.albedo_texture = tex
	material.vertex_color_use_as_albedo = true
	steam = QuadMesh.new()
	steam.material = material
	return steam


func drift_steam(t):
	var mm=motes.multimesh
	for j in region.vents.size():
		var v=region.vents[j]
		var phase=j*2.39996
		var start=Vector3(v.x,v.y,v.z)
		for k in 5:
			var life=fposmod(phase+t*(.252+.068*sin(phase))+k*.2,1.)
			var offset=Vector3((.241*sin(phase+t)+.696*life)*life,life*(1.591+v.w*1.461),-.226*life)
			var r=(.381+v.w*1.41)*(.67+.942*life)
			var scale0=Vector3(r,r*1.23,1.)
			var alpha=.52*sin(PI*life)*(.847+.154*cos(phase+t*1.421))
			mm.set_instance_transform(j*5+k,Transform3D(Basis.from_scale(scale0),start+offset))
			mm.set_instance_color(j*5+k,Color(.846,.832,.837,alpha))


func move_ornaments(t):
	if style==5:
		drift_steam(t)
		return
	for i in motes.multimesh.instance_count:
		var id = i * 2.39996
		var phase = fposmod(i*.3167 + t * (.24 if style==1 else .32), 1.)
		var side = -1. if i%2==0 else 1.
		var p = Vector3(side*(5.14+1.5*absf(sin(id))),-.84+phase*2.2,cos(id*.673)*6.)
		var size0 = Vector3(.031,.039,.028)
		if style==1:
			p.y = 1.51-phase*2.7
			p.x += phase*.65
		elif style==2:
			p.y += phase*1.52
			p.x += sin(t+id)*phase
			size0 = Vector3(.027,.112,.025)
		elif style==3:
			p.x += cos(id+t)*.51
			p.y += .42*sin(id+t)
			size0 = Vector3(.052,.096,.052)
		elif style==4:
			p.x += cos(id+t)*.3
			p.y = 1.65-phase*2.54
			size0 = Vector3(.102,.041,.05)
		elif style==6:
			p.z += 2.04*phase
			p.x += sin(t+id)*.54
			size0 = Vector3(.23,.025,.025)
		elif style==7:
			p.y = 2.-phase*3.
			p.x += .67*sin(t*.8+id+phase*6.)
			size0 = Vector3(.073,.056,.12)
		else:
			p.x += .24*sin(t*1.38+id)
			p.y += .23*cos(t*1.72+id)
		var rot = Basis(Vector3.BACK, sin(id+t*3.)*.73)
		var shape = size0*maxf(.001,sin(PI*phase))
		motes.multimesh.set_instance_transform(i,Transform3D(rot.scaled_local(shape),p))


func activate(camera, pos, now):
	var center = camera.unproject_position(gate.global_position)
	var radius = center.distance_to(camera.unproject_position(gate.global_position + Vector3.RIGHT * .87))
	if center.distance_to(pos) < radius:
		gate.awake = now
		return true
	if camera.unproject_position(origin).distance_to(pos) > 44.:
		return false
	fired = now
	return true


func animate(now, effects):
	var t = now if effects else 0.
	if squirrel:
		scamper(t)
	var age = now - fired
	var kick = exp(-age * 3.) * sin(age * 16.)
	prop.rotation.z = kick * .52 + (.044 * sin(t * 2.4) if effects else 0.)
	finish.set_shader_parameter("wind",t)
	if grove:
		grove.animate(t,effects)
	else:
		region.animate(t,effects)
		motes.visible = effects
		if effects:
			move_ornaments(t)
	animate_response(age)
	gate.animate(t, now)


func animate_response(age):
	cloud.visible = age < 1.32
	if not cloud.visible:
		return
	for j in sprites.size():
		var p = clampf((age - j * .021) / 1.08, 0., 1.)
		var point = origin + Vector3(-(.65 + .135 * j) * p, 1.6 * p + .84 * sin(PI * p), -j * .147 * p)
		if style != 0:
			point = (
				origin
				+ Vector3(cos(j * 2.4) * .86 * p, (2.45 + .07 * j) * p - 2.75 * p * p, sin(j * 2.4) * p)
			)
		var range0 = sprites[j]
		for i in range(range0.x, range0.y):
			var xf = particle_transform(i - range0.x, p, .75 * sin(age * 21. + j))
			xf.origin += point
			cloud.multimesh.set_instance_transform(i, xf)


func particle_transform(i, progress, angle):
	var side = -1. if i == 0 else 1.
	var wing = style == 0
	var size = maxf(.001, sin(progress * PI))
	var shape = Vector3(.126, .03, .078) if wing else Vector3.ONE * .076
	var body = Basis(Vector3.BACK, angle * side).scaled_local(shape * size)
	return Transform3D(body, Vector3(side * .052, absf(angle) * .039, 0.) if wing else Vector3.ZERO)


# A little visitor peeks out of the bridge rail, bounds, sits and retreats.
# The tail pivots independently at its root while the paws hold an acorn.
func build_squirrel():
	var animal = Mason.new(188)
	var red = Color("cf5823")
	var cream = Color("ffe3a2")
	var dark = Color("381e14")
	animal.crag(Vector3(-.055,.04,0),Vector3(.176,.32,.151),red,10,.08)
	animal.crag(Vector3(.031,.086,.084),Vector3(.096,.231,.089),cream,9,.07)
	animal.crag(Vector3(.092,.28,0),Vector3(.18,.24,.157),red,10,.066)
	for s in [-1,1]:
		var ear = Vector3(.07,.473,.089*s)
		animal.beam(ear,ear+Vector3(-.046,.147,.01*s),.068,.008,red,7)
		animal.beam(ear+Vector3(.027,0,0),ear+Vector3(-.022,.103,.01*s),.042,.004,cream,6)
		animal.crag(Vector3(.169,.407,.127*s),Vector3(.028,.048,.024),dark,7,.02)
		animal.crag(Vector3(.181,.438,.144*s),Vector3(.009,.013,.012),Color.WHITE,6)
		animal.crag(Vector3(-.037,.008,.109*s),Vector3(.15,.102,.076),red.darkened(.23),7)
		animal.beam(Vector3(.06,.25,.112*s),Vector3(.214,.188,.056*s),.041,.029,red,6)
	animal.crag(Vector3(.22,.329,0),Vector3(.085,.072,.079),cream,7)
	animal.crag(Vector3(.293,.369,0),Vector3(.022,.034,.024),dark,6)
	animal.crag(Vector3(.216,.124,0),Vector3(.078,.123,.069),Color("eda53e"),7)
	animal.beam(Vector3(.216,.22,0),Vector3(.216,.246,0),.079,.072,dark,8)
	squirrel = instance(animal.finish())
	add_child(squirrel)
	var tail = Mason.new(189)
	var prev = Vector3.ZERO
	for j in 10:
		var a = (j+1)*.284
		var q = Vector3(-.3*sin(a)-.12*(1.-cos(a)),.34*(1.-cos(a)),.018)
		tail.beam(prev,q,.075+.058*sin(a),.079+.057*sin(a),red if j<8 else cream,9)
		prev = q
	brush = instance(tail.finish())
	brush.position = Vector3(-.15,.127,0)
	squirrel.add_child(brush)


func scamper(t):
	var beat = fposmod(t+1.65,9.)
	var progress = smoothstep(.37,2.62,beat)-smoothstep(5.2,7.45,beat)
	var bounce = absf(sin(progress*4.*PI))
	var turn = smoothstep(4.71,5.16,beat)
	squirrel.position = Vector3(-3.17+2.13*progress,1.22+.25*bounce-.92*(1.-smoothstep(0.,.64,beat)+smoothstep(7.,7.8,beat)),-depth-2.91)
	squirrel.scale = Vector3.ONE*1.24
	squirrel.rotation.y = -.34-turn*2.55
	squirrel.rotation.z = -.32*bounce + sin(t*4.)*.041
	squirrel.visible = beat < 7.78
	brush.rotation.z = .19*sin(t*3.82)+bounce*.61

extends Node3D
## Eight modeled miniature worlds. Batch static triangles per footprint, not
## per cell, and keep the interactive landmark and airborne debris separate.
const Mason = preload("res://src/world/stonework.gd")
const PALETTES = [
	["3f3834","705544","867666","b49d74","658042","afc951","6bfbee","268e96"],
	["162544","344266","516989","8caccc","99c9e0","eefaff","ffb44a","2c6794"],
	["271324","4f2132","843237","bc6043","e65226","ffbf59","ff7833","ec4317"],
	["100f29","232449","384671","7166a3","8063cf","c2bdff","66fff2","204466"],
	["232e43","485676","7484a5","b6ad9a","346999","ffdf8d","fff1b1","427f9c"],
	["261b25","452d2d","713f32","bd7336","875034","ffbd4c","ff7421","64352e"],
	["2a1915","503525","73442d","aa7139","b4381b","e9c890","ffca60","766037"],
	["28182f","512942","934257","b65a5b","f198a2","ffccbc","ffefb2","26818c"]
]
const SUN_AXES = [
	Vector3(-.56, .84, .2), Vector3(-.45, .81, -.42), Vector3(.55, .82, .18), Vector3(-.31, .86, -.53),
	Vector3(-.4, .86, .31), Vector3(.64, .75, -.17), Vector3(-.64, .76, -.11), Vector3(.24, .81, .54)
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
var props = preload("res://src/world/realm_props.gd").new()
var undergrowth:
	get: return props


func configure(biome, half_depth):
	style = biome
	depth = half_depth
	palette.clear()
	for color in PALETTES[style]:
		palette.append(Color(color))


func static_mesh():
	b = Mason.new(1097 + style * 860)
	terrace()
	valley()
	shoreline()
	preload("res://src/world/landmarks.gd").new().build(self)
	Covenant.witnesses(b,depth)
	b.mesh.index()
	var result = b.finish()
	b = null
	return result


func build(model, biome, extent):
	configure(biome,extent.y)
	add_child(props)
	add_child(covenant)
	finish.shader = preload("res://shaders/valley.gdshader")
	finish.set_shader_parameter("biome", style)
	finish.set_shader_parameter("depth", depth)
	finish.set_shader_parameter("sun_axis", SUN_AXES[style])
	var key = Vector2i(style, roundi(depth * 100.))
	if not landscapes.has(key):
		var geometry=load("res://assets/realms/%d-%d.res" % [style,key.y])
		var shadows=ImageTexture.create_from_image(geometry.get_meta("sky_depth"))
		if landscapes.size() >= 8:
			landscapes.erase(landscapes.keys().front())
		landscapes[key]={"geometry":geometry,"shadows":shadows}
	var landscape=landscapes[key]
	finish.set_shader_parameter("sky_depth",landscape.shadows)
	add_child(instance(landscape.geometry))
	b = Mason.new(43 + style)
	marker()
	prop = instance(b.finish())
	b = null
	prop.position = origin
	add_child(prop)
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
	dust()
	if style == 0:
		build_squirrel()
	gate = preload("res://src/world/star_gate.gd").new()
	add_child(gate)
	gate.setup(self)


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


func stone(at, width, height, length0, tone, bevel = .032):
	b.slab(at, Vector3(width, height, length0), palette[tone] * (1. + b.noise(.065)), bevel, bevel * 2.2)


func terrace():
	stone(Vector3(0, -.12, 0), 9.57, 1.78, depth * 2. + .63, 0)
	for s in [-1, 1]:
		for i in 16:
			var x = (i - 7.5) * .599
			var z = s * (depth + .19)
			if s == 1 and absf(x) < .62:
				continue
			for j in 3:
				stone(Vector3(x + b.noise(.023), -.067 - j * .414, z + b.noise(.046)), .603, .43, .52, 2 - int(j == 2), .046)
			stone(Vector3(x, .042, z), .595, .163, .38, 3)
			if i % 2 == 1:
				stone(Vector3(x, .053, z), .37, .02, .058, 5, .009)
			if s > 0:
				edge_detail(Vector3(x, .01, z + .21), i)
		for i in 16:
			var step = depth / 8.
			var p = Vector3(s * 4.69, .04, (i - 7.5) * step)
			stone(p - Vector3.UP * .12, .54, 1.48, step, 2)
			stone(p, .38, .17, step - .006, 3)
			b.slab(p + Vector3.UP * .009, Vector3(.065,.019,step * .66), palette[5], .005, .012)
			if absf(p.z - 1.1) > .48:
				edge_detail(p + Vector3.RIGHT * s * .15, i)
		for j in [-1, 1]:
			var p = Vector3(s * 4.81, .05, j * (depth + .18))
			pillar(p, .46, .36)
		for j in 12:
			var p = Vector3(s * (4.83 + j * .184), .054 - .004 * (j - 5) * (j - 5), 1.1)
			stone(p, .18, .162, .93, 2 if j % 2 else 3, .018)
			if j in [0,5,10]:
				for edge in [-1,1]:
					var a = p + Vector3.BACK * edge * .43
					b.beam(a - Vector3.UP * .45, a + Vector3.UP * .25, .066, .047, palette[1])
					b.beam(a + Vector3.UP * .22, a + Vector3.UP * .29, .071, .063, palette[5])
					if j < 10:
						b.beam(a + Vector3.UP * .18, a + Vector3(s * .92,.18,0), .029, .029, palette[3])
	for j in 12:
		var p = Vector3(0, -.01 - j * .063, depth + .093 + j * .184)
		stone(p, 1.18, .27, .22, 3, .018)
		stone(p + Vector3.UP * .012, .54, .026, .19, 1, .009)
		for s in [-1, 1]:
			stone(p + Vector3(.65 * s,.1,0), .181, .33, .204, 2, .018)
			stone(p + Vector3(.266 * s,.019,0), .026, .012, .195, 5, .005)
			if j in [0, 5, 10]:
				pillar(p + Vector3(.65 * s, .06, .115 if j==0 else 0.), .29, .187)


func edge_detail(p, index):
	match style:
		0:
			for i in 3:
				var a = p + Vector3(b.noise(.088), 0., b.noise(.08))
				var end = a - Vector3(.05, .17 + b.rng.randf() * .65, -.057)
				b.beam(a, end, .016, .006, palette[4], 4)
				for j in 5:
					var tip = a.lerp(end, j / 5.)
					b.blade(tip, tip + Vector3(.093 * (-1 if j % 2 else 1), -.12,.035), .037, palette[4 + j % 2])
			sprig(p, index % 4 == 0)
		1:
			b.crag(p - Vector3.UP * .055, Vector3(.19,.099,.142), palette[5], 6)
			for i in 3:
				var a = p + Vector3(b.noise(.138),0,.044)
				b.beam(a, a - Vector3.UP * (.19 + b.rng.randf() * .5), .055, .005, palette[4], 5)
		2:
			for s in [-1,1]:
				b.beam(p, p+Vector3(s*.1,.069,.081),.04,.016,palette[5],5)
		4:
			if index % 3 == 1:
				pillar(p, .19, .10)
		5:
			b.slab(p, Vector3(.12,.12,.12), palette[5], .012)
		6:
			b.beam(p - Vector3.UP*.08, p + Vector3.UP*(.19 if index%2 else .11), .075,.007,palette[5],5)
		7:
			sprig(p, true)
		3:
			crystal(p, .14 + .09 * (index % 3), .074, palette[4 + index % 2])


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


func sprig(p, flowers):
	b.kind = Mason.LEAF
	for j in 8:
		var angle = 2.4 * j
		var v = Vector3(cos(angle), .67 + b.noise(.45), sin(angle))
		b.blade(p, p + v * (.18 + b.noise(.073)), .048, palette[4 + j % 2])
	if flowers:
		var bud = p + Vector3.UP*.18
		b.kind = Mason.PETAL
		for j in 5:
			var angle = j * TAU / 5.
			b.blade(bud, bud + Vector3(cos(angle), .38, sin(angle)) * .089, .042, Color("fff4cb"))
		b.crag(bud, Vector3(.049,.062,.049), Color("ffae23"),5)
	b.kind = 0

func tree(p, h, snowy):
	var crown = p + Vector3(.07,h * .71,0)
	b.beam(p, crown, h * .096, h * .041, Color("503022"))
	if snowy:
		for j in 4:
			var a = p + Vector3.UP * h * (.19 + j * .18)
			var r = h * (.29 - j * .043)
			var peak = a + Vector3.UP * h * .39
			b.beam(a, peak, r, .013, Color("16405a"),9)
			b.beam(a + Vector3.UP * .105, peak + Vector3.UP*.12, r*.91, .003, palette[5],9)
		return
	var fall = b.rng.randf() < .37
	var colors = ["8f361f","cf481e","fb8316","ffd84a"] if fall else ["284124","4a761f","83a92f","c3d63a"]
	if style == 7:
		colors = ["802451","cc5980","ffa5b2","ffdad8"]
	for j in 8:
		var angle = j * 2.4
		var branch = crown + Vector3(cos(angle)*.31, b.noise(.14), sin(angle)*.31)*h
		b.beam(crown - Vector3.UP*h*.33, branch, h*.046,.022,Color("63412a"),5)
		var r = (.24+b.noise(.04))*h
		b.kind = Mason.LEAF
		b.crag(branch - Vector3.UP*r*.28, Vector3(r,r*1.26,r), Color(colors[1+j%2]),7,.27)
		for k in 6:
			var a = branch + Vector3(b.noise(r*.76), r*(.72+b.noise(.26)), b.noise(r*.76))
			b.crag(a, Vector3(.47,.46,.43)*r, Color(colors[2+k%2]),5,.33)
		b.kind = 0


func ruin(p, height):
	var r = .49 + b.noise(.085)
	for j in 4:
		var t = j / 4.
		b.beam(p + Vector3.UP*height*t, p + Vector3.UP*height*(t+.247), r, r*.99, palette[1 + j%2], 9)
	var top = p + Vector3.UP*height
	b.beam(top,top+Vector3.UP*.13,r*1.17,r*1.09,palette[3],9)
	if style == 1:
		for j in 8:
			var a = j * PI / 4.
			var q = top + Vector3(cos(a)*r,.34,sin(a)*r)
			b.slab(q,Vector3(.203,.264,.26),palette[2],.018,.039,-a)
			b.slab(q+Vector3.UP*.041,Vector3(.241,.063,.3),palette[5],.015,.051,-a)
		for j in 5:
			var a = .4+j*.6
			var q = top + Vector3(cos(a)*r,-.55,sin(a)*r)
			b.kind = Mason.GEM
			b.beam(q,q+Vector3.UP*.32,.064,.056,palette[6],6)
			b.kind = 0
	else:
		for j in 5:
			var a = .4+j*.6
			var q = top + Vector3(cos(a)*r,0,sin(a)*r)
			b.beam(q-Vector3.UP*height,q,.068,.053,palette[3],5)
		for j in 3:
			b.beam(top+Vector3.UP*(.13+j*.13),top+Vector3.UP*(.26+j*.13),r*(1.22-.19*j),r*(1.2-.19*j),palette[3+j%2],8)
		crystal(top+Vector3.UP*.49,.31,.19,palette[6])


func waterfall(p):
	for j in 9:
		var a = p + Vector3(.107*j-.44, b.noise(.065),0.)
		var end = Vector3(a.x,-1.48,a.z+.27+b.noise(.06))
		b.kind = Mason.FALL
		b.beam(end, a, .095, .068, Color("54c4dc"),5)
		b.kind = Mason.FOAM
		for k in 4:
			b.crag(end+Vector3(b.noise(.18),0,b.noise(.32)), Vector3(.16,.23,.16), Color("ddfeff"),5)
		b.kind = 0


func valley():
	b.kind = Mason.WATER
	b.slab(Vector3.DOWN*1.43, Vector3(72.,.5,72.),palette[7])
	b.kind = 0
	# Staggered banks surround a receding channel. Nothing projects into
	# the playable cells, even along the shallow five-row board.
	for side in [-1, 1]:
		for i in (0 if style in [3,7] else 11):
			var p = Vector3(side * (7.95 + b.noise(.45)), -2.35, i * 1.69 - 6.)
			var h = 1.69 + b.noise(.44)
			if absf(p.z-1.1) < 2.56:
				# Keep the rock shelf below the east and west approach roads.
				p.x = 8.56*side
				h = .63
			b.crag(p,Vector3(1.79,h,1.97),palette[1 + i % 2])
			p.y += h * .88
			b.crag(p,Vector3(1.57,.38,1.55),palette[4 if style < 2 else 3])
			p.y += .29
			for j in 6:
				var q = p + Vector3(b.noise(.78),0,b.noise(.83))
				b.crag(q,Vector3(.33,.39,.32),palette[2 + j%3],6)
				if style == 0:
					sprig(q+Vector3.UP*.31,j%2==0)
		for j in 9:
			var p = Vector3(side * (5.48+b.noise(.12)), -1.64, -depth + 1.27 * j)
			if absf(p.z-1.1) < .89:
				continue
			b.crag(p,Vector3(.69,.78,.77),palette[1 + j%2])
			if j % 3 == 0 and absf(p.z - 2.56) > 1.2:
				p.y = -.93
				feature(p + Vector3.RIGHT*side*(.22 if style==0 else 0.), j, .58)
		for j in 4:
			var p = Vector3(side*(1.57+.86*j), -1.71, depth+1.45 + b.noise(.19))
			b.crag(p, Vector3(.67,.92,.81),palette[2])
			if j%2==1:
				feature(p+Vector3.UP*.72,j,.57)
		if style == 0:
			waterfall(Vector3(side*2.59,-.14,depth+.55))
		elif style == 3:
			for j in 9:
				var p = Vector3(side*(5.45+b.noise(.41)), -.8, depth-1.12*j)
				if absf(p.z-1.1)<.84:
					p.z = 2.16
				b.kind = Mason.GEM
				crystal(p,.69+b.noise(.45),.19,palette[4+j%2])
				b.kind = 0
	for j in 15:
		if style == 3 and j not in [5,6,7]: continue
		if style == 7 and j not in [4,5,9,10]: continue
		var x = (j-7)*1.57
		var p = Vector3(x,-2.41,-depth-2.18+b.noise(.55))
		var h = 2.14 + b.noise(.54)
		b.crag(p, Vector3(1.63,h,1.4),palette[2])
		p.y += h*.9
		b.crag(p, Vector3(1.52,.48,1.28),palette[4 if style != 2 else 3])
		if absf(x) > 5.7:
			feature(p+Vector3.UP*.29,j,.64)


# Scatter smaller rubble, pools of foam and vegetation along the waterline.
# Keep this pass last so edits here do not move the landmarks or their footprints.
func shoreline():
	for s in [-1, 1]:
		for i in 19:
			var bank = Vector3(s * (5.97 + b.noise(.19)), -1.57, (i - 9) * .64 + b.noise(.16))
			if i < 7:
				bank = Vector3(s * (1.42 + i * .54), -1.57, depth + 1.86 + b.noise(.18))
			var r = .16 + b.rng.randf() * .26
			var h = r * 1.5
			b.crag(bank, Vector3(r, h, r * .89), palette[1 + i % 3], 7, .29)
			var crown = bank + Vector3.UP * (h * .86)
			if style < 2:
				b.crag(crown, Vector3(.79, .27, .69) * r, palette[4 + i % 2], 6)
				if style == 0 and i % 2 == 0:
					sprig(crown + Vector3.UP * .057, i % 4 == 0)
			elif style == 7 and i % 3 == 0:
				for j in 9:
					var ray = Vector3(cos(j * 2.4), .67 + b.noise(.39), sin(j * 2.4))
					b.blade(crown, crown + ray * (.37 + b.noise(.15)), .076, Color("428979" if j % 2 else "80b863"))
			for j in 6:
				var t = bank + Vector3(s * r * .74, .149, b.noise(.31))
				if i < 7:
					t = bank + Vector3(b.noise(.35), .149, r * .69)
				b.kind = Mason.FOAM
				b.crag(t, Vector3(.092, .016, .04) * (1. + b.noise(.47)), Color("abdfed" if style != 3 else "b5a4ff"), 5)
				b.kind = 0


func feature(p, index, factor = 1.):
	match style:
		0:
			tree(p, (2.01 + b.noise(.66))*factor, false)
		1:
			if index%3==0 and factor > .7:
				ruin(p,2.14)
			else:
				tree(p, (2.3+b.noise(.64))*factor, true)
		2:
			if factor > .7 and index%2 == 0:
				ruin(p,1.6+b.noise(.74))
			else:
				for j in 4:
					b.crag(p + Vector3.UP*j*.39*factor, Vector3(.9-j*.121,.58,.84-j*.119)*factor,palette[1+j%3],7)
		3:
			for i in 5:
				b.kind = Mason.GEM if i%3==0 else 0
				crystal(p+Vector3(b.noise(.55),0,b.noise(.48)), factor*(1.42+b.noise(.94)),(.17+i*.046)*factor,palette[3+i%3])
			b.kind = 0


		4:
			pillar(p, .64*factor, .28*factor)
		5:
			for i in 3:
				var pipe = p + Vector3(i*.21,0,0)
				b.beam(pipe,pipe+Vector3.UP*factor*(1.3-i*.26),.095,.095,palette[3],8)
		6:
			b.beam(p,p+Vector3(.16,1.42,.12)*factor,.18,.024,palette[1],5)
		7:
			tree(p, 1.8*factor, false)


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
	var crystal_mesh = PrismMesh.new()
	crystal_mesh.size = Vector3.ONE
	var light = StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color(["ffde78","e1faff","ff9234","87fffc","ffe3a2","ff931a","ffbf6e","ff98b9"][style])
	crystal_mesh.material = light
	mm.mesh = crystal_mesh
	mm.instance_count = 174
	motes.multimesh = mm
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)


func move_ornaments(t):
	for i in motes.multimesh.instance_count:
		var id = i * 2.39996
		var phase = fposmod(i*.3167 + t * (.24 if style==1 else .32), 1.)
		var side = -1. if i%2==0 else 1.
		var p = Vector3(side*(5.14+1.5*absf(sin(id))),-.84+phase*2.2,cos(id*.673)*6.)
		var size0 = Vector3(.031,.039,.028)
		if style==0 and i%3==0:
			p = Vector3(side * (2.59+.58*sin(id)), -.18-phase*1.31,depth+.61+phase*.31)
			size0 = Vector3(.041,.117,.041)
		elif style==1:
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
		elif style==5:
			p = Vector3(-3.32+(i%5)*1.55+.42*sin(id+t+phase),1.65+phase*3.67,-depth-3.34+.41*cos(id+t))
			size0 = Vector3(.086,.171,.086)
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

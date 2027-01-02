extends RefCounted
## The life globe shares the combat HUD's health timeline and hit particles.
const Metal = preload("res://src/ui/ornaments.gd")
# Screen positions are shared with touch, the skill and draw animations.
const CENTER = Vector2(800, 666)
const SCALE = .875
const LIFE_RADIUS = 54. * SCALE
const METER = Vector2(800,683)
const R = 44.
const GLASS = Rect2(CENTER - Vector2.ONE * R, Vector2.ONE * R * 2.)
const STRIP = Rect2(METER - Vector2(436,27)*SCALE,Vector2(872,54)*SCALE)
const SKILL = Vector2(STRIP.position.x - 32., METER.y - 24.)
const SKILL_RECT = Rect2(SKILL - Vector2(50, 53), Vector2(103, 102))
var liquids = [
	life_texture([Color("65f5ff"), Color("10a1ff"), Color("0664d7"), Color("083d8a"), Color("081a49")]),
	life_texture([Color("ff7540"), Color("ff2935"), Color("ce0839"), Color("880829"), Color("410e27")])
]


static func life_texture(palette):
	var blood = GradientTexture2D.new()
	var gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0., .38, .69, .9, 1.])
	gradient.colors = PackedColorArray(palette)
	blood.gradient = gradient
	blood.fill = GradientTexture2D.FILL_RADIAL
	blood.fill_from = Vector2(.47, .67)
	blood.fill_to = Vector2(1.08, .67)
	blood.width = 128
	blood.height = 128
	return blood


static func contains(p):
	return STRIP.has_point(p) or p.distance_to(CENTER) <= LIFE_RADIUS or SKILL_RECT.has_point(p)


static func facet(h, points, colors):
	h.draw_polygon(PackedVector2Array(points), PackedColorArray(colors))


static func socket(h, side):
	# The two enamel wings taper into the raised boss.
	var points = PackedVector2Array()
	for v in [Vector2(0, 0), Vector2(28, -28), Vector2(321, -28), Vector2(370, -41),
		Vector2(434, -21), Vector2(434, 19), Vector2(359, 27), Vector2(30, 27)]:
		points.append(Vector2(800 + (436 - v.x) * side, METER.y + v.y))
	h.draw_colored_polygon(points, Color("0c1427"))
	points.append(points[0])
	h.draw_polyline(points, Color("1b101e"), 7., true)
	h.draw_polyline(points, Color("bb7a3d"), 3., true)
	h.draw_polyline(points.slice(0, 5), Metal.LIGHT, 1.5, true)
	var x = 800 + side * 401
	h.draw_line(Vector2(x, METER.y-22.), Vector2(800 + side * 66, METER.y-22.), Color("3a485b"), 1.)
	for i in 3:
		var a = Vector2(800 + side * (43 - 3 * i), METER.y-30. + i * 14)
		var b = a + Vector2(side * (57 - i * 9), -15 + i * 4)
		var c = a + Vector2(side * 14, 15)
		var d = a + Vector2(0, 20)
		facet(h, [a, b, c, d], [Metal.LIGHT, h.GOLD, Metal.BRASS, Metal.OXIDE])
		facet(h, [a, b, c], [Color("824228"), Metal.LIGHT, Color("edab44")])
		h.draw_line(a, b, Color("fff2b4"), 1.5, true)


# One regular octagon for a crystal, its bevel and the spell artwork mask.
const CUT = .41421356
const GEM = [Vector2(-CUT,-1),Vector2(CUT,-1),Vector2(1,-CUT),Vector2(1,CUT),
	Vector2(CUT,1),Vector2(-CUT,1),Vector2(-1,CUT),Vector2(-1,-CUT)]


static func octagon(p,r):
	var points = PackedVector2Array()
	for v in GEM: points.append(p+v*r)
	return points


static func outline(h,p,r,ink,width):
	var loop = octagon(p,r)
	loop.append(loop[0])
	h.draw_polyline(loop,ink,width,true)


static func crystal(h,p,r,light,forecast):
	var outer = octagon(p,r)
	var inner = octagon(p,r*.71)
	var deep = Color("0d182d").lerp(Color("062576"),light)
	var blue = Color("243d59").lerp(Color("0c72e0"),light)
	var cyan = Color("415779").lerp(Color("40eaff"),light)
	var gleam = Color("698199").lerp(Color("e4ffff"),light)
	var edge = [gleam,cyan,blue,deep,blue,cyan,blue,cyan]
	h.draw_colored_polygon(octagon(p,r+1.8),Metal.INSET)
	for i in 8:
		var j = (i+1)%8
		facet(h,[outer[i],outer[j],inner[j],inner[i]],[edge[i],edge[j],blue,cyan if i in [0,7] else deep])
	facet(h,inner,[blue,blue,deep,deep,blue,blue,deep,blue])
	outline(h,p,r,cyan,1.)
	if forecast:
		h.draw_colored_polygon(outer,Color(1.,1.,1.,.24))
		outline(h,p,r,Color(Color.WHITE,.85+.15*sin(h.m.tick*7.)),2.)


const ACTION_SPAN = Vector2(30.,36.)


static func meter_radius(energy_cap,action_cap):
	return minf(12.8,96./maxi(1,maxi(energy_cap,action_cap)))


static func action_diamond(h,p,light,scale0=Vector2.ONE):
	var dx = Vector2.RIGHT*ACTION_SPAN.x*.5*scale0
	var dy = Vector2.DOWN*ACTION_SPAN.y*.5*scale0
	var gold = Color("485e73").lerp(Color("ffb629"),light)
	var pale = Color("728496").lerp(Color("fff8be"),light)
	var red = Color("1a293b").lerp(Color("c0560a"),light)
	var rim = PackedVector2Array([p-dy,p+dx,p+dy,p-dx])
	h.draw_colored_polygon(rim,red)
	dx *= .86
	dy *= .88
	var center = p-Vector2(.10*dx.x,.11*dy.y)
	facet(h,[p-dy,p+dx,center],[pale,gold,gold])
	facet(h,[p+dx,p+dy,center],[gold,red,red])
	facet(h,[p+dy,p-dx,center],[gold,red,gold])
	facet(h,[p-dx,p-dy,center],[gold,pale,pale])
	h.draw_polyline(PackedVector2Array([p-dx,p-dy,p+dx]),pale,1.7*scale0.y,true)
	if light>0.:
		preload("res://src/ui/wordmark.gd").star(h,center,dy.y*.62,Color("fffde0",light))


static func meter_point(energy,i,capacity):
	var pitch = minf(212. / capacity, 32.)
	return Vector2((523. if energy else 1077.)+(i-(capacity-1)*.5)*pitch,METER.y)


static func glint(tick,id,i):
	return smoothstep(.76,1.,cos((tick/2.8-id*.382-i*.13)*TAU))


# Draw above the cached meter so only the small glints animate.
static func meter_glints(h,actor):
	var m=h.m
	if m.profile.reduced_motion or m.profile.flash<=0:return
	var cap=m.g.action_cap(actor)
	var player=m.g.players[0]
	var radius=meter_radius(player.cap,cap)*SCALE
	row_glints(h,0,player.energy,player.cap,radius)
	row_glints(h,actor.id,actor.ap,cap,radius)


static func row_glints(h,id,value,capacity,radius):
	var m=h.m
	var energy=id==0
	var tint=Color("e5ffff") if energy else Color("fffde5")
	for i in mini(capacity,value):
		var shine=glint(m.tick,id,i)*m.feedback.brightness(id,i,value,m.tick)
		if shine<=0.:continue
		var p=METER.lerp(meter_point(energy,i,capacity),SCALE)
		preload("res://src/ui/wordmark.gd").star(h,p+Vector2(-.38,-.52)*radius,radius*.88*shine,Color(tint,shine))


static func meter(h, id, value, capacity, radius, forecast = 0):
	var energy = id == 0
	var color = h.BLUE if energy else h.GOLD
	var text = "%d / %d" % [value, capacity] if capacity else "—"
	h.mid(text,653 if energy else 866,METER.y+8.,81,22,h.CREAM)
	if capacity <= 0:
		return
	for i in capacity:
		var light = h.m.feedback.brightness(id, i, value, h.m.tick)
		var p = meter_point(energy,i,capacity)
		var glow = sin(PI * light)
		h.draw_texture_rect(h.shadow_map, Rect2(p - Vector2(25, 25), Vector2(50, 50)), false, Color(color, .28 * light + .62 * glow))
		if not h.m.profile.reduced_motion:
			p.y -= 3. * glow
		var planned=i<value and i>=value-forecast
		var scale0 = Vector2.ONE*(radius/16.)
		if (light==0. or light==1.) and not planned:
			h.badge_sprite((18 if energy else 20)+int(light),p,scale0)
		elif energy:
			crystal(h,p,radius,light,planned)
		else:
			action_diamond(h,p,light,scale0)
		# Keep a nondegenerate facet while fading out at subpixel sizes.
		if glow > .05:
			h.jewel(p, maxf(2., 5. * glow), Color(Color.WHITE, glow))


static func surface(ratio):
	return R * (1. - 2. * clampf(ratio, 0., 1.))


func liquid(h, ratio, shade, phase, team):
	if ratio < .001:
		return
	ratio = 1. if ratio > .999 else ratio
	var y = surface(ratio)
	var x = sqrt(maxf(0., R * R - y * y))
	var angle = asin(y / R)
	var outline = PackedVector2Array()
	var wave = PackedVector2Array()
	var uv = PackedVector2Array()
	for i in (64 if ratio == 1. else 65):
		var p = R * Vector2.from_angle(lerpf(angle, PI - angle, i / 64.))
		outline.append(CENTER + p)
		uv.append(Vector2(.5, .5) + p / (2. * R))
	if ratio < 1.:
		wave.append(outline[-1])
		for i in range(1, 32):
			var t = i / 32.
			var bend = (1.3 * sin(t * 9. + phase) + .85 * sin(t * 16. - phase)) * sin(PI * t)
			var p = Vector2(lerpf(-x, x, t), y + bend * x * x / (R * R))
			outline.append(CENTER + p)
			uv.append(Vector2(.5, .5) + p / (2. * R))
			wave.append(CENTER + p)
		wave.append(outline[0])
	h.draw_polygon(outline, PackedColorArray([shade]), uv, liquids[team] if shade == Color.WHITE else null)
	if wave.size():
		h.draw_polyline(wave, Color("a5f8ff" if team==0 else "ffc590") if shade == Color.WHITE else shade, 1.65, true)


func globe(h, team = 0):
	var hero = h.g.heroes[team]
	var cap = h.g.maxhp(hero)
	var current = h.visible_life(hero)
	var sample = Vector2(current, current)
	var pulse = 0.
	var fx = h.vitals.get(hero.id)
	if fx:
		var elapsed = (h.m.tick - fx.born) / fx.speed
		sample = h.life_sample(fx, h.m.tick)
		pulse = (1. - smoothstep(.03, .4, elapsed)) * h.m.profile.flash
	var phase = h.m.tick * 3. if h.m.animals else 0.
	var edge = Color("ffd171")
	if current > 0 and current * 4 <= cap:
		edge = edge.lerp(Color("ff3c21"), .5 + .35 * h.m.profile.flash * sin(phase * 1.7))
	var flash = Color("7affb4") if fx and fx.healing else Color("ff9964")
	h.draw_texture_rect(h.shadow_map, GLASS.grow(39.), false, Color(flash, .28 + .68 * pulse))
	h.draw_circle(CENTER + Vector2.DOWN * 2., 55., Metal.INSET, true, -1., true)
	h.draw_circle(CENTER, 53., edge.darkened(.41), true, -1., true)
	h.draw_arc(CENTER, 51., PI * .93, TAU, 80, Metal.LIGHT, 3.5, true)
	h.draw_circle(CENTER, 49., Color("341628"), true, -1., true)
	h.draw_arc(CENTER, 46., 0., TAU, 96, edge.lerp(flash, pulse), 2., true)
	h.draw_circle(CENTER, R, Color("170f26"))
	h.draw_texture_rect(h.shadow_map, GLASS, false, Color("164dc86a" if team==0 else "a728476a"))
	if sample.y > sample.x:
		liquid(h, sample.y / cap, Color("ffad3c"), phase, team)
	liquid(h, sample.x / cap, Color.WHITE, phase, team)
	if sample.x > sample.y:
		var y = surface(sample.x / cap)
		var x = sqrt(maxf(0., R * R - y * y))
		h.draw_line(CENTER + Vector2(-x, y), CENTER + Vector2(x, y), Color("74ffd2"), 3., true)
	h.draw_arc(CENTER, 42., 0., TAU, 96, Color("2b081970"), 4., true)
	h.draw_arc(CENTER, 39., 3.55, 4.74, 28, Color("97ecff85" if team==0 else "ffadb565"), 4.5, true)
	h.draw_arc(CENTER, 39., 3.77, 4.27, 20, Color("fffde4eb"), 2.7, true)
	h.draw_arc(CENTER, 39., .36, 1.34, 20, Color("75c5ff88" if team==0 else "ff976888"), 2., true)
	for side in [-1, 1]:
		Metal.stud(h, CENTER + Vector2(50 * side, 0), 5., edge)
	h.jewel(CENTER - Vector2(0, 51), 7., edge)
	for burst in h.bursts:
		if burst.unit.id == hero.id:
			h.draw_chips(burst, GLASS, true, cap, true)
	# The current value stays centred as the liquid and hit trail animate.
	var label = str(current)
	var size = 37 if label.length() <= 2 else 30
	var width = h.bold.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var at = (CENTER + Vector2(-width*.5,size*.35)).round()
	h.draw_string_outline(h.bold,at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,size,5,Color("101227"))
	h.draw_string(h.bold,at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color.WHITE)

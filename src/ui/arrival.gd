extends RefCounted
## The solid crest, jewel setting and orbit travel on the portrait path.
const ORBS = preload("res://assets/sculpts/orbs.res")
const GLAZE = preload("res://shaders/orb.gdshader")
static var material: ShaderMaterial
const LIGHT = ["ffd264","ff8936","95f765","ff3a48","c0e642","45fff1","7bd7ff","cb84ff"]


static func cut(h, pts, color, edge = null):
	var points = PackedVector2Array(pts)
	h.draw_colored_polygon(points,color)
	if edge != null:
		points.append(points[0])
		h.draw_polyline(points,edge,2.,true)


static func plume(h, p, vec, width, c, shine):
	var cross = vec.normalized().orthogonal()*width
	var mid = p + vec*.42
	cut(h,[p,mid+cross,p+vec,mid-cross],c)
	cut(h,[p,mid+cross,p+vec],shine)


static func ghost(h, p, size, t, glow, light):
	var outline = PackedVector2Array()
	for i in 17:
		outline.append(p+Vector2.from_angle(PI+i*PI/16.)*size)
	for j in 9:
		var f = j/8.
		var edge = 1.-2.*f
		var wave = .22*sin(t*6.+j*1.61)
		outline.append(p+Vector2(edge+.21*sin(t*6.),1.16+wave+.45*(1.-absf(edge)))*size)
	cut(h,outline,Color(glow,glow.a*.66),light)
	for s in [-1,1]:
		var eye = p+Vector2(s*.35,.02)*size
		h.draw_line(eye,eye+Vector2(s*.13,-.15)*size,light,size*.14,true)


static func create(race):
	if not material:
		material = ShaderMaterial.new()
		material.shader = GLAZE
	var orb = Node3D.new()
	for layer in 3:
		var part = MeshInstance3D.new()
		part.mesh = ORBS.get_item_mesh(3*race+layer)
		part.material_override = material
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		orb.add_child(part)
	return orb


static func place(m,intro,hero,orb):
	if m.profile.reduced_motion:
		orb.hide()
		return
	var t = intro.age
	if t < -intro.SWEEP + .08: return
	var growth = smoothstep(2.65,3.14,t)
	var flight = smoothstep(3.09,intro.ARRIVAL,t)
	var arrival = smoothstep(intro.ARRIVAL+.026,intro.ARRIVAL+.49,t)
	var radius = growth*(1.-arrival)*(1.41+.45*sin(PI*flight))
	orb.visible = radius>.01
	if not orb.visible: return
	var start = Vector2(500,666) if hero.s==0 else Vector2(1100,234)
	var screen = intro.path(start,m.board_c[hero.z]+Vector2.UP*26.,hero.s,flight)
	var depth = 14.
	var point = m.cam.project_position(screen,depth)
	var scale0 = point.distance_to(m.cam.project_position(screen+Vector2.RIGHT,depth))*radius
	var spin = (t-2.65) if m.animals else 0.
	var sign0 = 1. if hero.s==0 else -1.
	var facing = m.cam.global_basis * Basis(Vector3.UP,sin(spin*5.)*.23*sign0)
	orb.global_transform = Transform3D(facing*scale0,point)
	orb.get_child(0).rotation.z = .09*sin(4.*spin)
	orb.get_child(1).rotation.z = sign0*spin*1.18
	orb.get_child(2).rotation = Vector3(.44*cos(spin*3.),.52*sin(spin*3.2),-sign0*spin*1.67)


static func draw(h, intro, hero, at, dest, flight, shrink):
	if h.m.profile.reduced_motion:
		return
	var race = hero.race
	var age = intro.age
	var arrival = clampf((age-intro.ARRIVAL)/(intro.DURATION-intro.ARRIVAL),0.,1.)
	var power = smoothstep(0.,.85,shrink) * (1.-smoothstep(.17,.95,arrival))
	if power < .002:
		return
	var orb = intro.path(at,dest,hero.s,flight)
	var glow = Color(Color(LIGHT[race]),power)
	var shine = Color(1.,.992,.91,power)
	if h.m.animals:
		for i in range(24,0,-1):
			var q = intro.path(at,dest,hero.s,maxf(0.,flight-i*.013))
			var weight = 1.-i/25.
			if q.distance_to(orb)<57.: continue
			var curl = Vector2(sin(i*.45+age*9.),cos(i*.45+age*9.))*(1.-weight)*31.
			h.draw_circle(q,18.*weight,Color(glow,power*weight*.19))
			if race==7 and i%6==0:
				ghost(h,q+curl,5.+weight*6.,age,Color(glow,power*.6),Color(shine,power*.67))
			elif race==2 or race==5:
				plume(h,q+curl,curl.normalized()*16.,4.,glow,shine)
			else:
				h.jewel(q+curl,2.+weight*4.,shine if i%3 else glow)
	var radius = 113.+arrival*92.
	h.draw_texture_rect(h.shadow_map,Rect2(orb-Vector2.ONE*radius,Vector2.ONE*radius*2.),false,Color(glow,power*(.14+.82*arrival)))
	if arrival > 0. and h.m.animals:
		var out = 1.-pow(1.-arrival,3.)
		h.draw_set_transform(dest+Vector2.DOWN*25.,0.,Vector2(1.,.53))
		h.draw_arc(Vector2.ZERO,18.+out*88.,0.,TAU,64,glow,3.,true)
		for i in 28:
			var d = Vector2.from_angle(i*2.4)
			var p = d*out*(49.+(i*39%77))
			p.y -= sin(arrival*PI)*(72.+(i*31%89))
			h.jewel(p,5.+i%6,shine if i%2 else glow)
		h.draw_set_transform(Vector2.ZERO)
	if h.m.animals and flight>0. and arrival<.65:
		for i in 12:
			var a = i*TAU/12. + age*(1.46 if i%2 else -1.12)
			var spark = Vector2.from_angle(a)*(78.+i%4*8.)*(1.-arrival)
			var bright = (.5+.5*sin(6.*age+i))*power
			h.jewel(orb+spark,1.6+bright*2.7,Color(shine if i%2 else glow,bright))

extends RefCounted
## Projected sigils follow the exact flight path of each portrait, then break
## apart at the hero's feet. They never grant a combat shield or other buff.
const LIGHT = ["ffd264","ff8936","95f765","ff3a48","c0e642","45fff1","7bd7ff","cb84ff"]
const DARK = ["235cc7","942810","075d48","420e36","345221","1952a3","3f5ccc","301157"]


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


static func emblem(h, race, t, glow, dark, shine):
	h.draw_circle(Vector2.ZERO,32.,dark,true,-1.,true)
	h.draw_arc(Vector2.ZERO,32.,0.,TAU,64,glow,2.,true)
	for s in [-1,1]:
		var start = s*PI*.5+t*1.8
		h.draw_arc(Vector2.ZERO,39.,start,start+1.68,20,glow,2.,true)
	match race:
		0: # Crowned, winged aegis
			for s in [-1,1]:
				for i in 3:
					plume(h,Vector2(s*21.,i*9.-5.),Vector2(s*(47.-i*8.),-23.+i*5.),8.,glow,shine)
			cut(h,[Vector2(-25,-17),Vector2(0,-31),Vector2(25,-17),Vector2(21,10),Vector2(0,32),Vector2(-21,10)],dark,glow)
			plume(h,Vector2(0,-19),Vector2(0,41),4.5,glow,shine)
			plume(h,Vector2(-16,-5),Vector2(32,0),4.,glow,shine)
		1: # Forge hammer, fire and an orbit of bronze teeth
			for i in 10:
				var d = Vector2.from_angle(i*TAU/10.+t)
				h.draw_line(d*31.,d*42.,glow,8.,true)
			h.draw_line(Vector2(-17,21),Vector2(9,-12),glow,8.,true)
			cut(h,[Vector2(-12,-16),Vector2(-2,-29),Vector2(28,-6),Vector2(18,8)],glow,shine)
			h.jewel(Vector2(8,-11),8.,shine)
		2: # Seed and turning leaves
			for i in 8:
				var d = Vector2.from_angle(i*TAU/8.+t*1.77)
				plume(h,d*14.,d*29.+d.orthogonal()*19.,7.,glow,shine)
			h.jewel(Vector2.ZERO,23.,glow)
			h.jewel(Vector2.ZERO,12.,shine)
		3: # Infernal eclipse
			h.draw_arc(Vector2.ZERO,23.,-.6,PI+.6,36,glow,7.,true)
			for s in [-1,1]:
				cut(h,[Vector2(s*19.,-6),Vector2(s*43.,-22),Vector2(s*37.,-51),
					Vector2(s*29.,-29),Vector2(s*9.,-18)],glow,shine)
			plume(h,Vector2(-21,0),Vector2(42,0),9.,glow,shine)
			h.jewel(Vector2.ZERO,13.,dark)
		4: # War drum and ivory tusks
			for s in [-1,1]:
				cut(h,[Vector2(s*14.,26),Vector2(s*33.,14),Vector2(s*44.,-29),
					Vector2(s*42.,12),Vector2(s*29.,32)],shine,glow)
				h.draw_line(Vector2(0,13),Vector2(s*19.,-12),glow,6.,true)
			h.jewel(Vector2(0,-12),10.,shine)
		5: # Fox mask and curled tails
			for s in [-1,1]:
				cut(h,[Vector2(0,27),Vector2(s*23.,1),Vector2(s*25.,-31),
					Vector2(s*9.,-16),Vector2(0,-14)],shine,glow)
				h.draw_line(Vector2(s*6.,4),Vector2(s*16.,-3),dark,4.,true)
			for i in 3:
				var a = t*3.+i*TAU/3.
				for j in 17:
					var p = Vector2.from_angle(a+j*.082)*(36.+j*.93)
					h.draw_circle(p,1.+6.*sin(j*.19),glow if j<11 else shine)
		6: # Frost sigil with forked snow arms
			for i in 6:
				var d = Vector2.from_angle(i*TAU/6.+t)
				plume(h,Vector2.ZERO,d*51.,5.,glow,shine)
				for s in [-1,1]:
					h.draw_line(d*25.,d*35.+d.orthogonal()*s*9.,shine,3.,true)
			h.jewel(Vector2.ZERO,13.,shine)
		7:
			ghost(h,Vector2(0,-6),18.,t,glow,shine)
			for s in [-1,1]:
				ghost(h,Vector2(s*40.,sin(t*5.)*s*19.-6.),9.,t+s,glow,shine)


static func draw(h, intro, hero, at, dest, flight, shrink):
	var race = hero.race
	var age = intro.age
	var arrival = clampf((age-intro.ARRIVAL)/(intro.DURATION-intro.ARRIVAL),0.,1.)
	var power = smoothstep(0.,.85,shrink) * (1.-smoothstep(.17,.95,arrival))
	if power < .002:
		return
	var orb = intro.path(at,dest,hero.s,flight)
	var glow = Color(Color(LIGHT[race]),power)
	var dark = Color(Color(DARK[race]),power)
	var shine = Color(1.,.992,.91,power)
	var motion = age if h.m.animals else 0.
	if h.m.animals:
		for i in range(24,0,-1):
			var q = intro.path(at,dest,hero.s,maxf(0.,flight-i*.013))
			var weight = 1.-i/25.
			var curl = Vector2(sin(i*.45+age*9.),cos(i*.45+age*9.))*(1.-weight)*31.
			h.draw_circle(q,18.*weight,Color(glow,power*weight*.19))
			if race==7 and i%6==0:
				ghost(h,q+curl,5.+weight*6.,age,Color(glow,power*.6),Color(shine,power*.67))
			elif race==2 or race==5:
				plume(h,q+curl,curl.normalized()*16.,4.,glow,shine)
			else:
				h.jewel(q+curl,2.+weight*4.,shine if i%3 else glow)
	var radius = 113.+arrival*92.
	h.draw_texture_rect(h.shadow_map,Rect2(orb-Vector2.ONE*radius,Vector2.ONE*radius*2.),false,glow)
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
	var size = shrink * (1.-smoothstep(.03,.58,arrival))
	if size > .01:
		h.draw_set_transform(orb,0.,Vector2.ONE * size)
		emblem(h,race,motion,glow,dark,shine)
		h.draw_set_transform(Vector2.ZERO)

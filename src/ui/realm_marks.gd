extends RefCounted
## Project only the tactical accents. The objects themselves live in the world.
const Event = preload("res://src/core/realm_event.gd")
const INK = Color("0b192a")


static func draw(h):
	var m = h.m
	var g = m.g
	var props = m.rim.props
	if g.winner >= 0:
		return
	var ink = Color(Event.COLORS[g.terrain])
	var r = m.tile.x
	for z in g.realm.forecast:
		var p = m.board_c[z]
		for sign0 in [-1,1]:
			for y in [-1,1]:
				var corner = p+Vector2(.32*r*sign0,.33*m.tile.y*y)
				h.draw_polyline(PackedVector2Array([corner-Vector2(r*.12*sign0,0),corner,corner-Vector2(0,r*.1*y)]),ink,2.,true)
	for z in g.realm.cells:
		if z not in props.tiles:
			continue
		var tile = props.tiles[z]
		var p = m.cam.unproject_position(tile.base.global_position)
		var t = m.tick if m.animals else .46
		if tile.key==2:
			continue
		var glow = .56+.32*sin(t*4.)
		var occupied = props.occupant(m,z)
		match g.terrain:
			Event.DRUM:
				if occupied and occupied.k not in g.DB.BUILDINGS:
					var center = m.cam.unproject_position(tile.base.to_global(Vector3.UP*.38))
					var strike = clampf((m.tick-tile.claimed)/.55,0.,1.)
					if strike<1.:
						h.draw_arc(center,r*(.10+.32*strike),0.,TAU,32,Color("ffed91",1.-strike),3.5,true)
					h.draw_circle(center,r*.12,Color("fff19e",glow*.66))
					for s in [-1,1]:
						h.draw_arc(center,r*(.18+.05*glow),s*PI*.5-.68,s*PI*.5+.68,14,Color("ffe286",glow),2.,true)
			Event.MIRROR:
				if occupied and g.realm.destination(g,occupied)<0: continue
				var center = m.cam.unproject_position(tile.base.to_global(Vector3.UP*.35))
				var radius = r*(.16 if occupied else .24)
				h.draw_arc(center,radius,t,t+3.5,26,Color("fff2ff",.78),2.,true)
				h.draw_arc(center,radius*.72,-t,-t+2.32,22,Color("7efff7",.84),1.8,true)
			Event.SOUL:
				var center = m.cam.unproject_position(tile.part.to_global(Vector3.UP*.4))
				for i in 4:
					var pt = center+Vector2.from_angle(t*1.8+i*1.57)*r*.18
					h.draw_circle(pt,2.,Color("caffec",.83))
			Event.RAIL:
				if not g.free_cell(g.realm.exit_at(g.terrain,z)): continue
				var dx = 1 if g.realm.exit_at(g.terrain,z)>z else -1
				for j in 2:
					var a = m.board_c[z]+Vector2(dx*(.22+.12*j)*r,0)
					h.draw_polyline(PackedVector2Array([a+Vector2(-dx,-1)*r*.085,a,a+Vector2(-dx,1)*r*.085]),Color("ffe570",.86),3.,true)
			Event.FIRE:
				for i in 5:
					var age = fposmod(t*1.5+.4*i,1.)
					var q = p+Vector2(.23*sin(i*9.+age),-.4*age)*r
					h.draw_line(q,q+Vector2.UP*5.,Color("ffca47",1.-age),2.,true)
	for e in props.pulses:
		draw_pulse(h,e,ink)


static func draw_pulse(h,e,ink):
	var m = h.m
	var p = m.board_c[e.z]
	var r = m.tile.x
	var t = clampf((m.tick-e.start)/.77,0.,1.)
	var alpha = 1.-smoothstep(.35,1.,t)
	var color = Color(ink,alpha)
	var bright = Color(ink.lightened(.64),alpha)
	match e.kind:
		"drum":
			var dst = m.board_c[e.dest]
			var angle = p.angle_to_point(dst)
			for j in 3:
				var age = clampf(2.*t-j*.22,0.,1.)
				if age>0 and age<1:
					var radius = lerpf(.24*r,p.distance_to(dst),age)
					var arc = minf(.94,r*.46/radius)
					h.draw_arc(p,radius,angle-arc,angle+arc,24,Color("fe782d",1.-age),7.,true)
					h.draw_arc(p,radius,angle-arc,angle+arc,24,Color("ffefa0",1.-age),3.,true)
		"flag":
			var shield = PackedVector2Array()
			for v in [Vector2(0,-.44),Vector2(.31,-.3),Vector2(.28,.045),Vector2(0,.26),Vector2(-.28,.045),Vector2(-.31,-.3),Vector2(0,-.44)]:
				shield.append(p+Vector2.UP*r*.26+v*r*(1.+.23*t))
			h.draw_colored_polygon(shield,Color(ink,.25*alpha))
			h.draw_polyline(shield,bright,3.,true)
		"mirror":
			for j in 3:
				var k = fposmod(t+.33*j,1.)
				h.draw_arc(p+Vector2.UP*r*.2,r*(.08+.42*k),0.,TAU,36,Color(ink,alpha*(1.-k)),2.5,true)
		"rail":
			var dst = m.board_c[e.dest]
			for i in 14:
				var v = fposmod(i*.179+2.*t,1.)
				var a = p.lerp(dst,minf(1.,t*2.))+Vector2((p.x-dst.x)*v*.6,r*(.18 if i%2 else -.18)-r*.24*sin(PI*v))
				h.draw_line(a,a+Vector2.UP*6,bright,2.,true)
		"ice":
			for i in 7:
				var dir = Vector2.from_angle(TAU*i/7.)*r
				h.draw_polyline(PackedVector2Array([p,p+dir.rotated(.21)*.19,p+dir*.26,p+dir.rotated(-.19)*(.39+.1*t)]),bright,2.,true)
		"soul","fire","grass":
			for i in 10:
				var v = fposmod(t+.13*i,1.)
				var q
				if e.kind=="soul":
					q = Vector2.from_angle(i*.63+t*TAU)*.41*(1.-t)+Vector2(.29,.17)*t-Vector2.DOWN*.48*sin(t*PI)
				elif e.kind=="fire":
					q = Vector2(.32*sin(i*3.78),-.96*v)
				else:
					q = Vector2(.4*cos(i*2.39)*(1.+t*.35),-.5*sin(PI*t)+.24*sin(i*2.39))
				var a = p+q*r
				var d = Vector2.UP.rotated(.08*sin(i) if e.kind=="fire" else i+t*4.)
				h.draw_line(a,a+d*(14 if e.kind=="fire" else 6),color,3.7,true)
				h.draw_line(a,a+d*5,bright,1.5,true)


# A charge belongs to this square. Only the landing and impact cues may
# change it. Avoid the unit badges and the current weapon including its seal.
static func charge(m,z):
	var props = m.rim.props
	var tile = props.tiles.get(z)
	if not tile or tile.key != 0: return []
	var u = props.occupant(m,z)
	if not u or u.k in m.DB.BUILDINGS or (u.s==1 and m.visible_cover(u)): return []
	match m.g.terrain:
		Event.DRUM: return [7,"+1"]
		Event.FLAG: return [1,"1"]
		Event.FIRE: return [5,"−1"]
	return []


static func label_rect(h,z):
	var m = h.m
	var p = m.board_c[z]
	var size = clampf(m.tile.x*.205,15.,21.)
	var dims = Vector2(size*2.25,size)
	var sign0 = 1 if z%9 <= 4 else -1
	for v in [Vector2(.38*sign0,-.26),Vector2(-.38*sign0,-.26),Vector2(0.,-.43),Vector2(.52*sign0,-.5),Vector2(-.52*sign0,-.5),Vector2(0.,-.76),Vector2(0.,-1.12)]:
		var rect = Rect2((p+v*m.tile-dims*.5).round(),dims)
		if not h.gear.occupied.any(func(area):return area.intersects(rect.grow(1.))):
			return rect
	var compact = Vector2(29.,13.)
	var fallback = h.gear.nearby(p-Vector2(0.,size),compact,m.tile.x,p.y+m.tile.y*.5)
	return fallback if fallback.has_area() else Rect2(p-compact*.5,compact)


static func charges(h):
	var m = h.m
	if m.g.terrain not in [Event.DRUM,Event.FLAG,Event.FIRE]: return
	for z in m.g.realm.cells:
		var spec = charge(m,z)
		if spec.is_empty(): continue
		var area = label_rect(h,z)
		h.gear.occupied.append(area)
		var d = area.size.y
		var ink = Color(Event.COLORS[m.g.terrain]).lightened(.4)
		var pos = area.position+Vector2(d*.5,d*.5)
		h.draw_rect(area,INK)
		h.draw_rect(area,ink,false,1.)
		h.badge_sprite(spec[0],pos,d/35.)
		h.mid(spec[1],area.position.x+d*.92,pos.y+d*.25,d*1.25,roundi(d*.81),ink)

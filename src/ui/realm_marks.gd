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
		h.mid("预",p.x-r*.32-12,p.y-r*.17,24,15,ink,true)
	for z in g.realm.cells:
		if z not in props.tiles:
			continue
		var tile = props.tiles[z]
		var p = m.cam.unproject_position(tile.base.global_position)
		var t = m.tick if m.animals else .46
		if tile.key==2:
			if g.terrain!=Event.SOUL:
				h.mid("尽",p.x-10,p.y-5,20,14,Color("d6dce2"),true)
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
			h.mid("+1",p.x-24,p.y-r*(.58+.28*t),48,22,Color("ffdb86",alpha),true)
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
					q = Vector2.from_angle(i*.63+t*TAU)*.41*(1.-t)+Vector2.UP*.55*t
				elif e.kind=="fire":
					q = Vector2(.32*sin(i*3.78),-.96*v)
				else:
					q = Vector2(.4*cos(i*2.39)*(1.+t*.35),-.5*sin(PI*t)+.24*sin(i*2.39))
				var a = p+q*r
				var d = Vector2.UP.rotated(.08*sin(i) if e.kind=="fire" else i+t*4.)
				h.draw_line(a,a+d*(14 if e.kind=="fire" else 6),color,3.7,true)
				h.draw_line(a,a+d*5,bright,1.5,true)


static func caption(h):
	var g = h.m.g
	if g.terrain == Event.GROVE and not g.grass.is_empty() and g.winner<0:
		h.draw_rect(Rect2(585,71,430,31),Color(INK,.87))
		h.mid("草中隐身 · 相邻侦察后可锁定或部署",585,93,430,17,Color(Event.COLORS[0]))
		return
	if g.winner>=0 or (g.realm.forecast.is_empty() and g.realm.cells.is_empty()):
		return
	var title = Event.TITLES[g.terrain]
	var tint = Color(Event.COLORS[g.terrain])
	var status = "下轮" if g.realm.cells.is_empty() else "生效"
	if not g.realm.forecast.is_empty() and not g.realm.cells.is_empty():
		status = "下轮换位"
	var frame = Rect2(585,71,430,31)
	h.draw_rect(frame,Color(INK,.87))
	h.draw_line(frame.position,frame.position+Vector2(0,31),tint,4)
	h.mid("%s · %s    %s" % [title,status,Event.NOTES[g.terrain]],585,93,430,17,tint)

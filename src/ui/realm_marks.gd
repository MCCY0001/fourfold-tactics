extends RefCounted
## Project only the tactical accents. The objects themselves live in the world.
const Event = preload("res://src/core/realm_event.gd")
const INK = Color("0b192a")
const Kit = preload("res://src/ui/command_theme.gd")
const Effects = preload("res://src/ui/unit_effects.gd")
const D = preload("res://data/cards.gd")

# These are public board features. Occupancy, including an unscouted ambush,
# is deliberately absent from the identity, title, explanation and hit box.
static func tile(g,z):
	if z < 0:
		return {}
	var upcoming = z in g.sprouts or z in g.realm.forecast
	var realm_tile = upcoming or z in g.grass or z in g.realm.cells
	if not realm_tile and z not in g.ice:
		return {}
	var info = {"tile":z,"terrain":g.terrain,"upcoming":upcoming,"round":g.round_number()}
	if z in g.ice:
		info.frost = g.ice[z].duplicate()
		info.layered = realm_tile
	return info


static func description(g, tile_info):
	if tile_info.is_empty() or tile(g,tile_info.tile)!=tile_info:
		return []
	var k = tile_info.terrain
	var z = tile_info.tile
	var n = tile_info.round
	var frost = []
	if tile_info.has("frost"):
		var ice = tile_info.frost
		frost = [Effects.team(ice.s)+"霜地","至"+Effects.until(g,ice.until),D.meaning("霜地")]
		if not tile_info.layered:
			return frost
	var title = Event.FORECAST[k] if tile_info.upcoming else Event.TITLES[k]
	var timing = "第 %d 轮生效" % (n+1) if tile_info.upcoming else "持续到第 %d 轮结束" % (n+1-n%2)
	var text = [
		"英雄或士兵入草可隐身。敌方英雄或士兵走到四邻就能侦察。出击会显形，群体伤害仍能命中。",
		"地面角色踏入后停步，本次行动阶段不能再移动或瞬移。仍可攻击。",
		"每方结束行动时，留在地火上的本方英雄和士兵受到 1 点伤害。",
		"受伤的英雄或士兵进入时治疗 1。地块生效时也会治疗。每格限一次。",
		"每个英雄或士兵每轮限一次。在王旗下受伤时，先扣护甲，再少受 1 点伤害。",
		"站上矿轨，选中角色后点「矿轨滑行」，沿箭头免费移 1 格。每个角色每轮限一次，出口须为空。",
		"英雄或士兵在此发起攻击时伤害 +1。每格每轮限一次。",
		"选中镜上的英雄或士兵，点「月镜传送」到另一面空镜。不花行动点，每方每轮限一次。"
	][k]
	if not tile_info.upcoming:
		if k in [Event.SOUL,Event.DRUM] and z in g.realm.used:
			timing = "本格已消耗" if k==Event.SOUL else "本格本轮已触发"
		elif k==Event.MIRROR and 0 in g.realm.used:
			timing = "我方本轮已传送"
	return [title,timing,text] + frost


static func inspect(h, tile_info):
	var lines = description(h.g,tile_info)
	if lines.is_empty():
		h.dismiss_preview()
		return
	var p = h.m.board_c[tile_info.tile]
	var x = 1129 if p.x < 800. else 34
	var y = 397 if p.x<800. and h.m.guide.showing else clampf(p.y-108,98.,380.)
	for i in range(0,lines.size(),3):
		var frost = tile_info.has("frost") and i+3==lines.size()
		var box = Rect2(x,y,434,158 if frost else 218)
		Kit.panel(h,box,Color("8bdfff") if frost else Color(Event.COLORS[tile_info.terrain]))
		Kit.label(h,lines[i],x+23,y+49,150,24,Kit.GOLD,false,true)
		Kit.label(h,lines[i+1],x+173,y+47,238,19,Kit.SUB,true)
		h.draw_line(Vector2(x+22,y+66),Vector2(x+410,y+66),Kit.LINE,1.)
		h.rules.draw(h,lines[i+2],Rect2(x+22,y+84,391,box.size.y-101),20)
		y+=box.size.y+8
	h.target_seal(tile_info.tile,Kit.GOLD)



static func draw(h):
	var m = h.m
	var g = h.g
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
				h.indicator.stroke(m,corner-Vector2(r*.12*sign0,0),corner,ink,2.)
				h.indicator.stroke(m,corner,corner-Vector2(0,r*.1*y),ink,2.)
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
	if not m.profile.reduced_motion:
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

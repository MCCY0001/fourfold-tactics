extends RefCounted
## The live rig owns the weapon. The badge tracks the same catch, strike
## and fracture timestamps; drawing and inspection use the same rectangle.
var transitions = {}
var anchors = {}
var occupied = []
var rects = {}
var cells = {}


func reset():
	transitions.clear()
	begin_layout()


func begin_layout():
	anchors.clear()
	occupied.clear()
	rects.clear()
	cells.clear()


func change(hero, old, now, span, origin, from_hand):
	transitions[hero.id] = {"kind":"equip","old":old,"start":now,"duration":span,
		"origin":origin,"fly":from_hand,"weapon":hero.w}


func swing(hero, now, contact):
	transitions[hero.id] = {"kind":"swing","start":now,"duration":contact,"weapon":hero.w}


func fracture(id,w,now,speed):
	transitions[id] = {"kind":"break","start":now,"duration":.42*speed,"weapon":w}


func equipped(m,hero):
	if hero.get("unseen",false) or (hero.s==1 and m.visible_cover(hero)):
		return {"w":-1,"dur":0}
	var fx = transitions.get(hero.id)
	if fx and fx.kind=="equip" and m.tick < fx.start+fx.duration:
		return fx.old
	return m.held.get(hero.id,hero)


static func cover_rect(left,radius):
	var size = clampf(radius*.78,6.,10.)
	var at = left+Vector2(-radius*.56,-radius-size-1.5)
	return Rect2(at-Vector2.ONE*size,Vector2.ONE*size*2.)


func reserve(u,layout,shield,stealth):
	var radius=layout.radius
	var heart=layout.heart
	var span = Vector2.ONE*(radius+1.7)
	var crown = .63*heart if heart>radius else 0.
	var life = Vector2.ONE*(heart+1.7)
	occupied.append(Rect2(layout.right-life,life*2.).grow_side(SIDE_TOP,crown))
	occupied.append(Rect2(layout.left-span,span*2.))
	if shield: occupied.append(Rect2(layout.center-span,span*2.))
	if stealth:
		occupied.append(cover_rect(layout.left,radius))
	if layout.actions.has_area(): occupied.append(layout.actions)
	if u.k==12:
		anchors[u.id]=[layout.right,heart+crown,layout.center.y-span.y]
		cells[u.id]=layout.bounds


# In dense ranks a fixed offset can land on the next row. Search the
# neighbouring free space at obstacle edges only after the normal pass.
func nearby(origin,dims,stride,limit):
	var best = Rect2()
	var nearest = INF
	var xs = [origin.x]
	var ys = [origin.y]
	var blocks = []
	var half = dims*.5
	for block in occupied:
		var bounds = block.grow(1.).grow_individual(half.x,half.y,half.x,half.y)
		if not bounds.grow(stride*1.45).has_point(origin): continue
		blocks.append(bounds)
		xs.append(bounds.position.x-.1)
		xs.append(bounds.end.x+.1)
		ys.append(bounds.position.y-.1)
		ys.append(bounds.end.y+.1)
	for y in ys:
		if y+half.y>=limit or absf(y-origin.y)>stride*1.45: continue
		for x in xs:
			var p = Vector2(x,y)
			var dist = p.distance_squared_to(origin)
			if dist>=nearest or absf(x-origin.x)>stride: continue
			var free = true
			for b in blocks:
				if b.has_point(p):
					free = false
					break
			if free:
				best = Rect2(p-half,dims)
				nearest = dist
	return best


func placement(id,_stride):
	var heart = anchors[id][0]
	var radius = anchors[id][1]
	# Keep the weapon with its owner, including at the narrow far edge.
	var cell = cells[id]
	var clearance = heart.y-radius-2.-cell.position.y
	var ideal = clampf(minf(cell.size.x*.245,clearance),13.,32.)
	# A small inset seal could cover the whole weapon. Reserve its own
	# socket beside the artwork or below it in a narrow vertical gap.
	var choices = [Vector2(27.,13.),Vector2(24.,11.),Vector2(13.,27.),Vector2(11.,24.)]
	if ideal>=24.:
		choices.push_front(Vector2.ONE*ideal)
	elif ideal>13.:
		choices.push_front(Vector2(ideal+14.,ideal))
	var best=Rect2()
	var least=INF
	for dims in choices:
		var y=maxf(cell.position.y,heart.y-radius-2.-dims.y)
		# On the far rows the previous piece's action gems can overhang the
		# cell. Slide the compact strip down into the gap between both rows.
		if dims.y<=13.:
			y=maxf(y,anchors[id][2]-.1-dims.y)
		var right=cell.end.x-dims.x
		var xs=[right]
		for block in occupied:
			if block.end.y<=y or block.position.y>=y+dims.y: continue
			var x=block.position.x-dims.x-.2
			if x>=cell.position.x and x<right: xs.append(x)
		xs.sort()
		for i in range(xs.size()-1,-1,-1):
			var slot=Rect2(Vector2(xs[i],y),dims)
			if not cell.encloses(slot): continue
			var overlap=0.
			for block in occupied:
				overlap+=slot.intersection(block).get_area()
			if overlap<=0.: return slot
			if overlap<least:
				least=overlap
				best=slot
	# At the smallest zoom, use the space beside a badge or above its
	# neighbour. Candidate edges cover every axis-aligned free rectangle.
	for dims in [Vector2(24,11),Vector2(13,26),Vector2(24,10),Vector2(24,9),Vector2(24,8),Vector2(24,7),Vector2(24,6)]:
		var xs=[cell.position.x,cell.end.x-dims.x]
		var ys=[cell.position.y,cell.end.y-dims.y]
		for b in occupied:
			if not b.intersects(cell):continue
			xs.append(b.position.x-dims.x-.01)
			xs.append(b.end.x+.01)
			ys.append(b.position.y-dims.y-.01)
			ys.append(b.end.y+.01)
		for y in ys:
			if y>=heart.y:continue
			for x in xs:
				var candidate=Rect2(Vector2(x,y),dims)
				if not cell.encloses(candidate):continue
				if not occupied.any(func(b):return b.intersects(candidate)):return candidate
	return best


func subject(h,pos):
	for id in rects:
		if not rects[id].has_point(pos): continue
		for hero in h.g.heroes:
			if hero.id==id and equipped(h.m,hero).w>=0 and hero.z in h.g.units:
				return {"z":hero.z,"id":id,"k":12}
	return {}


static func wear(value):
	return "∞" if value<0 else str(value)


func stamp(h,w,dur,rect,opacity,crack=false):
	if w<0 or opacity<=0.:
		return
	var strip=absf(rect.size.x-rect.size.y)>1.
	var seal=rect.end-Vector2(7.,rect.size.y*.5)
	if rect.size.y>rect.size.x: seal=rect.end-Vector2(rect.size.x*.5,7.)
	if strip: rect.size=Vector2.ONE*minf(rect.size.x,rect.size.y)
	var size=rect.size.x
	var rim = Color("ff6249") if dur==1 else h.GOLD
	h.draw_rect(rect.grow(1.),Color(h.INK,opacity))
	var crop=h.source_crop(w,rect)
	h.draw_texture_rect_region(crop[0],rect.grow(-1.),crop[1],Color(Color.WHITE,opacity))
	h.draw_rect(rect,Color(rim,opacity),false,1.7)
	if crack:
		var pts=PackedVector2Array()
		for v in [Vector2(.65,0),Vector2(.42,.46),Vector2(.61,.43),Vector2(.29,1.)]:
			pts.append(rect.position+v*size)
		h.draw_polyline(pts,Color("28182b",opacity),4.,true)
		h.draw_polyline(pts,Color("fffabe",opacity),1.6,true)
	if dur==0 or opacity<.6: return
	var r=clampf(size*.29,6.4,10.5)
	if strip: r=minf(6.3,size*.55)
	var p=seal if strip else rect.end-Vector2.ONE*r
	h.draw_circle(p,r,Color("8b111c" if dur==1 else "0c192a",opacity))
	h.draw_arc(p,r,0.,TAU,22,Color(rim,opacity),1.2,true)
	h.mid(wear(dur),p.x-r-2,p.y+r*.52,r*2+4,roundi(r*1.65),Color("ff8d81" if dur==1 else "fff7cf",opacity),true)


func draw(h):
	var m=h.m
	for hero in h.g.heroes:
		if hero.id not in anchors: continue
		var current=equipped(m,hero)
		var fx=transitions.get(hero.id)
		var elapsed=m.tick-fx.start if fx else 0.
		var t=elapsed/fx.duration if fx else 0.
		if fx and t>1. and (fx.kind!="equip" or elapsed>fx.duration+.23):
			transitions.erase(hero.id)
			fx=null
		if current.w<0 and not fx: continue
		if hero.s==1 and m.visible_cover(hero): continue
		var rect=placement(hero.id,m.tile.x)
		if m.status_fx.badge_hidden(hero.id,rect.get_center(),m.status_fx.Badge.WEAPON):continue
		occupied.append(rect)
		var pulse=0.
		var opacity=1.
		if fx:
			match fx.kind:
				"equip":
					if t<1.:
						var fade=1.-smoothstep(0.,.77,t)
						stamp(h,current.w,current.dur,rect.grow(-1.),fade)
						continue
					pulse=1.-smoothstep(0.,.23,elapsed-fx.duration)
					h.draw_circle(rect.get_center(),rect.size.x*.85,Color(h.GOLD,.42*pulse))
				"swing":
					pulse=sin(PI*clampf(t,0.,1.))
				"break":
					opacity=1.-smoothstep(.14,.52,t)
					stamp(h,fx.weapon,0,rect.grow(-1.),opacity,true)
					for i in 7:
						var d=Vector2.from_angle(i*2.4)
						var p=rect.get_center()+rect.size.x*(d*(.17+.53*t)+Vector2.DOWN*t*t)
						h.draw_line(p,p+d*5.,Color(h.GOLD,1.-t),3.,true)
					continue
		if current.w>=0:
			rects[hero.id]=rect
			stamp(h,current.w,current.dur,rect.grow(-minf(rect.size.x,rect.size.y)*.075*(1.-pulse)),opacity)


# A short glint follows the actual three-dimensional grip above the hand UI.
func flight(h):
	var m=h.m
	for u in h.g.heroes:
		var fx=transitions.get(u.id)
		if not fx or fx.kind!="equip" or not fx.fly or u.id not in anchors or u.id not in m.bodies:
			continue
		if u.s==1 and m.visible_cover(u): continue
		var t=(m.tick-fx.start)/fx.duration
		if t<0. or t>=1.: continue
		var rig=m.bodies[u.id].get_child(0).get_child(0).get_meta("sculpt")
		if not rig.joints.has("grip"): continue
		var p=m.cam.unproject_position(rig.joints.grip.global_position)
		var d=p.direction_to(fx.origin)
		for i in 6:
			var a=1.-float(i)/6.
			h.draw_circle(p+d*i*8.,a*4.,Color(h.GOLD,a*.85))
		var radius=26.*(1.-smoothstep(.05,.47,t))
		if radius>2.:
			stamp(h,fx.weapon,0,Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2.),radius/26.)

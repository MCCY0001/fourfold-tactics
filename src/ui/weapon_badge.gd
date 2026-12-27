extends RefCounted
## The live rig owns the weapon. The badge tracks the same catch, strike
## and fracture timestamps; drawing and inspection use the same rectangle.
var transitions = {}
var anchors = {}
var occupied = []
var rects = {}


func reset():
	transitions.clear()
	begin_layout()


func begin_layout():
	anchors.clear()
	occupied.clear()
	rects.clear()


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


func reserve(u,center,right,left,radius,shield,stealth,heart=0.):
	heart = maxf(radius,heart)
	var span = Vector2.ONE*(radius+1.7)
	var crown = .63*heart if heart>radius else 0.
	var life = Vector2.ONE*(heart+1.7)
	occupied.append(Rect2(right-life,life*2.).grow_side(SIDE_TOP,crown))
	if shield: occupied.append(Rect2(left-span,span*2.))
	if stealth:
		var label = left+Vector2.UP*(radius+10. if shield else 0.)
		occupied.append(Rect2(label-Vector2.ONE*11.,Vector2.ONE*22.))
	occupied.append(Rect2(center-Vector2(11,4),Vector2(22,8)))
	if u.k==12: anchors[u.id]=[right,heart+crown]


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


func placement(id,stride):
	var heart = anchors[id][0]
	var radius = anchors[id][1]
	var ideal = clampf(stride*.34,19.,36.)
	# Reserve the whole enlarged icon, including its inset durability seal.
	# Try the outer shoulder before moving inward in a packed rank.
	var best = Rect2()
	var least = INF
	for factor in [1.,.86,.76,.68,.6,.54]:
		var size = maxf(13.,ideal*factor)
		for offset in [.07,.17,-.12,.27,-.23,-.34]:
			var pos = heart+Vector2(stride*offset,-radius-size*.5-2.)
			var rect=Rect2(pos-Vector2.ONE*size*.5,Vector2.ONE*size)
			var overlap=0.
			for block in occupied:
				overlap+=rect.intersection(block).get_area()
			if overlap<=0.:
				return rect
			if overlap<least:
				best=rect
				least=overlap
	var fallback = nearby(heart-Vector2(0,radius+9.),Vector2(13.,13.),stride,heart.y)
	return fallback if fallback.has_area() else best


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
	var p=rect.end-Vector2.ONE*r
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
			stamp(h,current.w,current.dur,rect.grow(-rect.size.x*.075*(1.-pulse)),opacity)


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

extends RefCounted
## 方境战纪 · Fourfold Tactics. Hand-drawn Chinese lettering and Cinzel capitals.
const LETTERS = preload("res://assets/fourfold_tactics.svg")
const AREA = Rect2(50,118,480,160)
const BRASS = Color("bc965e")
const LIGHT = Color("fff3cf")
const EDGE = Color("8e6c42")


static func star(h, p, radius, tint):
	if radius < 1.:
		return
	var points = PackedVector2Array()
	for i in 8:
		var v = Vector2.from_angle(PI*.25*i) * (radius if i%2==0 else radius*.24)
		points.append(p + v * Vector2(.72,1.))
	h.draw_colored_polygon(points,tint)


static func crest(h):
	var p = Vector2(290,76)
	# Broken compass ring, with the square of the board turned on its point.
	for i in 4:
		var a = i*PI*.5
		h.draw_arc(p,16.,a+.17,a+PI*.5-.17,16,BRASS,1.,true)
		var ray = Vector2.from_angle(a+PI*.25)
		h.draw_line(p+ray*12.,p+ray*20.,BRASS,1.,true)
	for side in [-1.,1.]:
		var axis = Vector2.RIGHT*side
		h.draw_line(p+axis*33.,p+axis*137.,EDGE,1.,true)
		h.draw_line(p+axis*33.,p+axis*62.,BRASS,1.6,true)
		star(h,p+axis*146.,4.,BRASS)
		var q = Vector2(290,259)+axis*168.
		star(h,q,4.,BRASS)
		h.draw_line(q+axis*9.,q+axis*49.,EDGE,1.,true)
	star(h,p,28.,LIGHT)
	star(h,p,13.,Color("705638"))
	star(h,p,6.,LIGHT)


static func draw(h, time, animate):
	crest(h)
	var phase = fposmod(time,9.) if animate else 0.
	var sweep = (phase-2.)/1.9
	var glint = lerpf(-.25,1.25,sweep)
	h.draw_texture_rect(LETTERS,Rect2(AREA.position+Vector2(0,3),AREA.size),false,Color("070e19cc"))
	# A narrow reflection travels through the letter mask, never over the poster.
	var stops = [0.,1.]
	if sweep>0. and sweep<1.:
		for dx in [-.18,-.035,0.,.035,.18]:
			if glint+dx > 0. and glint+dx < 1.:
				stops.insert(stops.size()-1,glint+dx)
	var ys = [0.,.22,.43,.48,.72,1.]
	var foil = [Color("cfaa72"),LIGHT,Color("eed09a"),Color("d5ae72"),Color("f9dfa6"),Color("e0bf88")]
	for j in range(ys.size()-1):
		for i in range(stops.size()-1):
			var uv = PackedVector2Array([Vector2(stops[i],ys[j]),Vector2(stops[i+1],ys[j]),
				Vector2(stops[i+1],ys[j+1]),Vector2(stops[i],ys[j+1])])
			var points = PackedVector2Array()
			var colors = PackedColorArray()
			for k in 4:
				var d = absf(uv[k].x-glint)
				var light = .5*(1.-smoothstep(0.,.18,d))+.47*(1.-smoothstep(0.,.035,d))
				points.append(AREA.position+AREA.size*uv[k])
				colors.append(foil[j+int(k>=2)].lerp(Color.WHITE,light))
			h.draw_primitive(points,colors,uv,LETTERS)
	if not animate:
		return
	for i in 7:
		var t = (phase-1.9-i*.28)/1.45
		if t>0. and t<1.:
			var p = Vector2(83.+i*68.,206.-(i*37)%97) + Vector2(6.*sin(PI*t),-24.*t)
			star(h,p,(2.+i%3)*sin(t*PI),Color(LIGHT,.82*sin(t*PI)))

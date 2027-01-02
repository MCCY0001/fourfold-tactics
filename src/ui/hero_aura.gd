extends RefCounted
## The same inset metalwork frames a hero in setup, collection and wardrobe.
const H = preload("res://data/heroes.gd")
const Metal = preload("res://src/ui/ornaments.gd")
const Stars = preload("res://src/ui/wordmark.gd")
const INK = Color("091628")
const GOLD = Color("f4c16a")
const WHITE = Color("fff6d8")
const ACCENT = ["a4eaff","ffda7e","ceff88","ff9942","ffdb63","ffb6df","e2fdff","98f7f2"]


static func clock(h):
	return h.m.tick if h.m.animals and h.m.profile.flash>0 else 0.


static func glow(h,p,size,tint,power):
	h.draw_texture_rect(h.shadow_map,Rect2(p-size,2.*size),false,Color(tint,power))


# Tangent and outward normal allow a single engraving to follow any arc.
static func engraving(h,race,p,angle,scale0,tint,light):
	var x=Vector2.from_angle(angle+PI*.5)*scale0
	var y=Vector2.from_angle(angle)*scale0
	var outline=Color("623817")
	var shape=PackedVector2Array()
	match race:
		0: # Leon's kite shield
			shape=PackedVector2Array([p-x*7+y*5,p+y*8,p+x*7+y*5,p+x*6-y*3,p-y*9,p-x*6-y*3])
		1: # Hammered square with a rivet
			shape=PackedVector2Array([p-x*8+y*4,p-x*4+y*8,p+x*4+y*8,p+x*8+y*4,p+x*8-y*4,p+x*4-y*8,p-x*4-y*8,p-x*8-y*4])
		2: # Leaf on the bow
			shape=PackedVector2Array([p-x*12-y*2,p-x*4+y*5,p+x*3+y*5,p+x*12+y*2,p+x*4-y*4,p-x*3-y*5])
		3: # Forked ember
			shape=PackedVector2Array([p-y*8,p-x*8-y*2,p-x*8+y*6,p-x*4+y*2,p+y*11,p+x*4+y*2,p+x*8+y*6,p+x*8-y*2])
		4: # A pair of ivory tusks
			for s in [-1,1]:
				var v=x*s
				h.draw_polygon(PackedVector2Array([p+v*2-y*4,p+v*9-y*6,p+v*12+y*2,p+v*12+y*10,p+v*7+y*2]),PackedColorArray([GOLD,Metal.BRASS,WHITE,WHITE,GOLD]))
			h.jewel(p,4.*scale0,tint)
			return
		5: # Crescent moon
			for j in 17:
				var a=PI*j/16.
				shape.append(p+x*10*cos(a)+y*(9*sin(a)-3))
			for j in range(15,0,-1):
				var a=PI*j/16.
				shape.append(p+x*10*cos(a)+y*(3*sin(a)-3))
			h.draw_colored_polygon(shape,WHITE)
			h.jewel(p-y*4,3.4*scale0,light)
			return
		6: # Frost crystal
			for j in 3:
				var v=x.rotated(j*PI/3.)
				h.draw_line(p-v*10,p+v*10,light,1.75,true)
				for s in [-1,1]:
					var tip=p+v*s*7
					h.draw_polyline(PackedVector2Array([tip-v.rotated(.74)*s*3.8,tip,tip-v.rotated(-.74)*s*3.8]),WHITE,1.3,true)
			h.jewel(p,4.*scale0,tint)
			return
		7: # Soul flame
			shape=PackedVector2Array([p-y*9,p-x*6-y*3,p-x*5+y*3,p+x*3+y*11,p+x*2+y*5,p+x*6-y*2])
	h.draw_colored_polygon(shape,INK)
	shape.append(shape[0])
	h.draw_polyline(shape,outline,3.6,true)
	h.draw_polyline(shape,GOLD,1.8,true)
	match race:
		0:
			h.draw_line(p-y*5,p+y*5,light,2.,true)
			h.draw_line(p-4*x+y*2,p+4*x+y*2,WHITE,1.7,true)
		1:Metal.stud(h,p,4.4*scale0,tint)
		2:h.draw_line(p-x*9-y*2,p+x*8+y*1.6,light,1.7,true)
		_:h.jewel(p-y,4.7*scale0,light)


static func halo(h,race,center,r):
	var t=clock(h)
	var tint=Color(H.ALL[race].hue)
	var light=Color(ACCENT[race])
	var size=r/184.
	# Leave the lower arc to the plinth and the centre to the hero.
	var start=PI*.66
	var end=PI*2.34
	h.draw_arc(center,r,start,end,148,Color(tint,.095),18.*size,true)
	h.draw_arc(center,r,start,end,148,Color(INK,.75),8.*size,true)
	h.draw_arc(center,r+3.*size,start,end,148,Color(tint,.72),1.55,true)
	h.draw_arc(center,r-3.*size,start,end,148,Color(light,.48),1.25,true)
	for j in 10:
		var a=PI*(.75+j/6.)
		var power=.47+.33*cos(2.*a-t*1.17)
		h.draw_arc(center,r,a-.065,a+.065,12,Color(light,power),2.2*size,true)
		for s in [-1,1]:
			var pt=center+Vector2.from_angle(a+s*.093)*r
			h.draw_circle(pt,1.5*size,Color(WHITE,.86),true,-1.,true)
	# Four inset house emblems and two gilded side settings.
	for side in [-1,1]:
		var axis=0. if side==1 else PI
		for sign0 in [-1,1]:
			var a=axis+sign0*PI/6.
			var p=center+Vector2.from_angle(a)*r
			glow(h,p,Vector2.ONE*31*size,tint,.55)
			engraving(h,race,p,a,size,tint,light)
			for i in 3:
				var d=Vector2.from_angle(axis+sign0*(.09+i*.055))
				h.draw_line(center+d*(r-7.*size),center+d*(r+size*(8-i*2)),Color(GOLD,.8-i*.13),1.55,true)
		var seat=center+Vector2.RIGHT*side*r
		glow(h,seat,Vector2.ONE*37*size,tint,.72)
		h.jewel(seat,11.*size,GOLD)
		h.jewel(seat,8.*size,INK)
		h.jewel(seat,6.*size,tint)
	for j in 2:
		var a=start+fposmod(.37*t+(j+.25)*(end-start)*.5,end-start)
		var strength=smoothstep(0.,.42,minf(a-start,end-a))
		for i in 8:
			var v=a-.05*i
			if v-.05>start:h.draw_arc(center,r,v-.05,v,6,Color(light,strength*(1.-i/8.)),2.6*size,true)
		var p=center+Vector2.from_angle(a)*r
		glow(h,p,Vector2.ONE*23*size,tint,.72*strength)
		Stars.star(h,p,6.*size,Color(WHITE,strength))
	var crown=center+Vector2.UP*r
	h.jewel(crown,8.*size,GOLD)
	h.jewel(crown,5.*size,light)


# Build ellipses in screen space. A flattened draw transform also squashes
# the stroke to a fraction of a pixel and breaks the near and far rims.
static func oval(p,r,aspect,start=0.,end=TAU):
	var points=PackedVector2Array()
	var count=maxi(8,ceili(20.*(end-start)))
	for j in count+1:
		var a=lerpf(start,end,float(j)/count)
		points.append(p+Vector2(cos(a),sin(a)*aspect)*r)
	return points


static func floor_seal(h,race,p,r,aspect):
	var t=clock(h)
	var tint=Color(H.ALL[race].hue)
	var light=Color(ACCENT[race])
	var size=r/143.
	var rim=oval(p,r,aspect)
	glow(h,p,Vector2(1.29,aspect*2.3)*r,tint,.50)
	h.draw_colored_polygon(rim,Color(INK,.91))
	h.draw_polyline(rim,Color(tint,.22),6.*size,true)
	h.draw_polyline(rim,Color(tint,.92),1.8*size,true)
	h.draw_polyline(oval(p,r*.93,aspect),Color(light,.57),1.4*size,true)
	h.draw_polyline(oval(p,r*.76,aspect),Color(tint,.35),1.25,true)
	for i in 12:
		var a=TAU*i/12.
		var pt=p+Vector2(cos(a),sin(a)*aspect)*r*.965
		h.jewel(pt,(3.7 if i%3==0 else 2.2)*size,GOLD if i%3==0 else light)
		var phase=.59+.31*sin(t*1.5-2.*a)
		h.draw_polyline(oval(p,r*.83,aspect,a+.045,a+.47),Color(tint,phase),1.9*size,true)
	for side in [0.,PI]:
		var a=t*.62+side
		var pt=p+Vector2(cos(a),sin(a)*aspect)*r
		h.draw_polyline(oval(p,r,aspect,a-.44,a),Color(light,.94),2.1*size,true)
		glow(h,pt,Vector2(21,14)*size,light,.82)
		Stars.star(h,pt,5.2*size,WHITE)

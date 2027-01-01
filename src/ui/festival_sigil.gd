extends RefCounted
const Hex=preload("res://data/festival_hex.gd")
const Art=preload("res://src/ui/festival_art.gd")

static func draw(h,id,p,size,tint=Color.WHITE):
	Art.draw(h,id,p,size,tint)

static func chain(h,a,b,tint=Color("97609e"),fade=1.):
	var count=maxi(1,int(a.distance_to(b)/12.5))
	var direction=(b-a).angle()
	for i in count:
		var p=a.lerp(b,(i+.5)/count)
		var radius=3. if i%2 else 5.
		h.draw_set_transform(p,direction,Vector2(1.,radius/9.))
		h.draw_arc(Vector2.ZERO,9,0,TAU,16,Color("171227",fade),5,true)
		h.draw_arc(Vector2.ZERO,9,0,TAU,16,Color(tint,fade),2.5,true)
		h.draw_arc(Vector2.ZERO,9,3.5,5.4,10,Color("e3c1fc",fade),1.25,true)
	h.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)

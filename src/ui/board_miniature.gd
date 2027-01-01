extends RefCounted
## Project a small rotating model directly into the setup control. Real board
## coordinates, input and camera are independent from the display angle.
const TILT=.63
const FOCAL=455.
const BRASS=Color("b86d27")
const LIGHT=Color("ffe193")
const STEEL=Color("192b43")
var camera:Transform3D
var center:Vector2

func point(x,y,z):
	var v=camera*Vector3(x,y,z)
	return center+Vector2(v.x,-v.y)*(FOCAL/(FOCAL-v.z))

func face(x,z,w,d,y):
	return PackedVector2Array([point(x-w,y,z-d),point(x+w,y,z-d),point(x+w,y,z+d),point(x-w,y,z+d)])

func layer(h,w,d,y,height,paint,edge):
	var base=face(0,0,w,d,y)
	var top=face(0,0,w,d,y+height)
	for i in 4:
		var j=(i+1)%4
		if (top[j]-top[i]).cross(base[i]-top[i])>=0:continue
		h.draw_colored_polygon(PackedVector2Array([base[i],base[j],top[j],top[i]]),edge if i==2 else edge.darkened(.32))
	h.draw_colored_polygon(top,paint)

func crystal(h,x,r,blue):
	var c=Color("36caff") if blue else Color("ff5755")
	layer_at(h,x,r)
	var a=point(x-r,1.55*r,0)
	var b=point(x+r,1.55*r,0)
	var p=point(x,1.55*r,r)
	var peak=point(x,3.5*r,0)
	var foot=point(x,1.,0)
	h.draw_colored_polygon(PackedVector2Array([peak,a,p]),c.lightened(.63))
	h.draw_colored_polygon(PackedVector2Array([peak,b,p]),c)
	h.draw_colored_polygon(PackedVector2Array([foot,a,p]),c.darkened(.18))
	h.draw_colored_polygon(PackedVector2Array([foot,b,p]),c.darkened(.57))

func layer_at(h,x,r):
	h.draw_colored_polygon(face(x,0,r,r,.65),LIGHT)
	h.draw_colored_polygon(face(x,0,r*.78,r*.78,.7),STEEL)

func draw(h,size,flags,origin):
	var angle=0. if h.m.profile.reduced_motion else deg_to_rad(18.)*sin(h.m.tick*TAU/8.)
	camera=Transform3D(Basis(Vector3.RIGHT,-TILT)*Basis(Vector3.UP,angle),Vector3.ZERO)
	center=origin-Vector2(0,6)
	var pitch=15.2 if size.y==5 else (13. if size.y==7 else 10.3)
	var extent=Vector2(size)*pitch*.5
	layer(h,extent.x+3,extent.y+3,-7,1.7,BRASS,LIGHT)
	layer(h,extent.x+3,extent.y+3,-5.3,4,STEEL,Color("56332a"))
	layer(h,extent.x+4,extent.y+4,-1.3,1.3,LIGHT,BRASS)
	h.draw_colored_polygon(face(0,0,extent.x+2.5,extent.y+2.5,0),BRASS)
	h.draw_colored_polygon(face(0,0,extent.x+1.5,extent.y+1.5,0),STEEL)
	for row in size.y:
		for col in size.x:
			var pos=Vector2(col-size.x/2,row-size.y/2)*pitch
			var tone=Color("355576") if (row+col)%2 else Color("789bb2")
			var r=pitch*.458
			h.draw_colored_polygon(face(pos.x,pos.y,r,r,0),tone.lightened(.48))
			h.draw_colored_polygon(face(pos.x,pos.y+.52,r-.46,r-.65,.1),tone)
	for side in [-1,1]:
		crystal(h,side*(extent.x-pitch*.5),pitch*.37,side<0)
	if flags:
		for z in h.g.Objective.POST:
			var y=(z/9-4)*pitch
			var p=point(-3,15,y)
			h.draw_line(point(-3,0,y),p,Color("673823"),2.6,true)
			h.draw_colored_polygon(PackedVector2Array([p,point(7,13,y),point(6,7,y),point(-3,8,y)]),LIGHT)
			h.jewel(point(1,11,y),2.4,BRASS)

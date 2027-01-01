extends RefCounted
## Visual coordinates are derived from the edition, never the battle RNG.
const INK=Color("493423")
const FAINT=Color("765842ad")
const ACTIVE=Color("993715")
const PASSED=Color("18655a")
const PAPER=Color("e7c998")
const AXIS=554.

static func drift(seed,row,salt):
	return float(hash([seed,row,salt])%2001)/1000.-1.

static func spots(seed,row,n,y):
	var points=[]
	var spread=318.+drift(seed,row,1)*28. if n==3 else 435.+drift(seed,row,1)*93.
	var bias=drift(seed,row,2)*[0.,147.,102.,43.][n]
	for j in n:
		var x=AXIS+bias+(j-(n-1)*.5)*spread
		if n==3:x+=drift(seed,row,10+j)*21.
		points.append(Vector2(roundf(x),y+roundf(drift(seed,row,4+j)*9.)))
	return points

static func trail(h,a,b,ink):
	# Stagger both handles of a cubic path, keeping its height monotone.
	var delta=b-a
	var bend=drift(int(a.x),int(b.x),3)*55.
	var c=a+delta*Vector2(.07,.42)+Vector2(bend,0)
	var d=b-delta*Vector2(.08,.39)+Vector2(bend*.68,0)
	var count=maxi(8,roundi(delta.length()/16.))
	var weight=4.5 if ink==ACTIVE else 3.
	for i in range(1,count):
		var t=float(i)/count
		var u=a.bezier_interpolate(c,d,b,t)
		var v=a.bezier_interpolate(c,d,b,t+.43/count)
		if u.distance_to(a)<31 or v.distance_to(b)<31:continue
		h.draw_line(u,v,ink,weight,true)
		h.draw_circle(u,weight*.49,ink,true,-1.,true)
		h.draw_circle(v,weight*.49,ink,true,-1.,true)
	if ink==ACTIVE:
		var p=a.bezier_interpolate(c,d,b,.39)
		var dir=p.direction_to(a.bezier_interpolate(c,d,b,.42))
		var wing=dir.orthogonal()*7.
		h.draw_colored_polygon(PackedVector2Array([p+dir*10,p-dir*6+wing,p-dir*6-wing]),ink)

static func caption(h,p,text):
	var width=h.bold.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+18
	var at=p+Vector2(0,43)
	var rect=Rect2(at-Vector2(width*.5,14),Vector2(width,28))
	h.ThemeKit.Metal.cut(h,rect,7.,PAPER)
	h.ThemeKit.label(h,text,rect.position.x,at.y+6,width,18,INK,true,true)

static func paper(h,area):
	var left=PackedVector2Array()
	var right=PackedVector2Array()
	for i in 49:
		var y=area.position.y+area.size.y*i/48.
		left.append(Vector2(30+sin(i*.21)*8+drift(5,i,0)*5,y))
		right.append(Vector2(1075+sin(i*.26)*8+drift(3,i,0)*4,y))
	right.reverse()
	var outline=left+right
	var colors=PackedColorArray()
	for p in outline:
		colors.append(Color("ca9f69f2").lerp(Color("f2d8a9ee"),.47+.38*sin(p.y*.007+p.x*.002)))
	h.draw_colored_polygon(outline,Color("38241a"))
	h.draw_polygon(outline,colors)
	for side in [-1,1]:
		var edge=left if side<0 else right
		h.draw_polyline(edge,Color("69422d"),4.,true)
		for i in edge.size():edge[i].x-=side*14
		h.draw_polyline(edge,Color("80523377"),1.5,true)
	# Fine contour lines fade into the margin.
	for side in [-1,1]:
		for i in 6:
			var ridge=PackedVector2Array()
			for j in 49:
				var x=461.-i*10.+27.*sin(j*.26+i*.13)+13.*cos(j*.51)*side
				ridge.append(Vector2(AXIS+side*x,area.position.y+j*area.size.y/48.))
			h.draw_polyline(ridge,Color("86572e19"),1.4,true)

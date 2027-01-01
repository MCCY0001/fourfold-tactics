extends RefCounted
## Visual coordinates are derived from the edition, never the battle RNG.
const FAINT=Color("765842ad")
const ACTIVE=Color("993715")
const PASSED=Color("18655a")
const AXIS=554.

static func drift(seed,row,salt):
	return float(hash([seed,row,salt])%2001)/1000.-1.

static func spots(seed,row,n,y):
	var points=[]
	var spread=318.+drift(seed,row,1)*28. if n==3 else 435.+drift(seed,row,1)*93.
	if n==4:spread=264.+drift(seed,row,1)*6.
	var bias=drift(seed,row,2)*[0.,147.,102.,43.,14.][n]
	for j in n:
		var x=AXIS+bias+(j-(n-1)*.5)*spread
		if n==3:x+=drift(seed,row,10+j)*21.
		if n==4:x+=drift(seed,row,10+j)*6.
		points.append(Vector2(roundf(x),y+roundf(drift(seed,row,4+j)*9.)))
	return points

static func arrival(h,p,radius,age):
	if age<=0. or age>=.32 or h.m.profile.reduced_motion:return
	var arc=smoothstep(0.,.254,age)
	var fade=1.-smoothstep(.24,.32,age)
	var size=radius+6.-5.*smoothstep(.15,.32,age)
	var start=-PI*.73
	var end=start+TAU*arc
	h.draw_arc(p,size,start,end,72,Color("fe9428",.34*fade),9.,true)
	h.draw_arc(p,size,start,end,72,Color("ffc256",fade),4.,true)
	h.draw_arc(p,size,maxf(start,end-1.6),end,32,Color("fffbdc",fade),2.5,true)
	var head=p+Vector2.from_angle(end)*size
	h.draw_texture_rect(h.shadow_map,Rect2(head-Vector2.ONE*24,Vector2.ONE*48),false,Color("fff096",fade))
	for axis in [Vector2.UP,Vector2.RIGHT]:
		h.draw_line(head-axis*8.,head+axis*8.,Color("ffffed",fade),1.6,true)
	h.draw_circle(head,3.2,Color("ffffff",fade),true,-1.,true)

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

# Ink wash motifs belong to the parchment, never to the interactive route.
static func rose(h,p):
	var ink=Color("66391355")
	for radius in [29,42,47]:
		h.draw_arc(p,radius,0.,TAU,56,ink,1.2,true)
	for j in 32:
		var axis=Vector2.from_angle(j*TAU/32.)
		h.draw_line(p+axis*42.,p+axis*47.,ink,1.,true)
		if j%4:continue
		var tip=p+axis*(50 if j%8==0 else 38)
		var wing=axis.orthogonal()*7.
		var base=p+axis*6.
		h.draw_colored_polygon(PackedVector2Array([p,tip,base+wing]),ink)
		h.draw_polyline(PackedVector2Array([base+wing,tip,base-wing,p]),ink,1.,true)
	h.draw_circle(p,5.,Color("efcf92"))

static func ridge(h,p,side):
	for j in 3:
		var x=side*(j*23.-23.)
		var peak=p+Vector2(x,-[23.,56.,12.][j])
		var left=peak+Vector2(-side*25.,p.y-peak.y)
		var right=peak+Vector2(side*28.,p.y-peak.y)
		var rim=PackedVector2Array([left,left.lerp(peak,.52)+Vector2(side*6,0),peak,peak.lerp(right,.41)+Vector2(-side*4,0),right])
		h.draw_colored_polygon(rim,Color("76472820"))
		h.draw_polyline(rim,Color("62371949"),1.6,true)
		h.draw_colored_polygon(PackedVector2Array([peak,rim[3],right,peak.lerp(right,.78)+Vector2(-side*17,2),peak+Vector2(2,12)]),Color("7042212c"))
	for j in 5:
		var foot=p+Vector2(side*(j*15-36),6.+sin(j*8.)*4.)
		var height=20.+11.*cos(j*3.)
		for k in 3:
			var base=foot-Vector2(0,k*height*.26)
			var w=Vector2((.31-.05*k)*height,0)
			h.draw_colored_polygon(PackedVector2Array([base-w,base-Vector2(0,height*.54),base+w]),Color("51301854"))

static func margins(h,area,origin):
	for side in [-1,1]:
		var x=area.position.x+AXIS+side*451.
		for i in 4:
			var y=origin+side*143.+i*305.
			var p=Vector2(x,y-ceilf((y-area.end.y-80.)/1220.)*1220.)
			if p.y<area.position.y-70.:continue
			if i==0:rose(h,p)
			else:ridge(h,p,side)
		for j in 68:
			var v=drift(side,4,j)
			var p=Vector2(x+v*33.,area.position.y+fposmod(origin+drift(side,j,2)*449.,area.size.y))
			h.draw_circle(p,1.+absf(v)*2.,Color("63351829"))
			h.draw_circle(p+Vector2(6.*v,-5.),1.,Color("7c461530"))

static func paper(h,area,challenge,age,origin):
	var left=PackedVector2Array()
	var right=PackedVector2Array()
	for i in 49:
		var y=area.position.y+area.size.y*i/48.
		left.append(Vector2(area.position.x+30+sin(i*.21)*8+drift(5,i,0)*5,y))
		right.append(Vector2(area.position.x+1075+sin(i*.26)*8+drift(3,i,0)*4,y))
	right.reverse()
	var outline=left+right
	var colors=PackedColorArray()
	for p in outline:
		colors.append(Color("ca9f69f2").lerp(Color("f2d8a9ee"),.47+.38*sin(p.y*.007+p.x*.002)))
	h.draw_colored_polygon(outline,Color("38241a"))
	h.draw_polygon(outline,colors)
	margins(h,area,origin)
	for side in [-1,1]:
		var edge=left if side<0 else right
		h.draw_polyline(edge,Color("69422d"),4.,true)
		if challenge:embers(h,area,edge,side,age)
		for i in edge.size():edge[i].x-=side*14
		h.draw_polyline(edge,Color("80523377"),1.5,true)
	# Fine contour lines fade into the margin.
	for side in [-1,1]:
		for i in 6:
			var ridge=PackedVector2Array()
			for j in 49:
				var x=461.-i*10.+27.*sin(j*.26+i*.13)+13.*cos(j*.51)*side
				ridge.append(Vector2(area.position.x+AXIS+side*x,area.position.y+j*area.size.y/48.))
			h.draw_polyline(ridge,Color("86572e19"),1.4,true)

# A ribbon on each side follows the paper contour, even when scrolling.
static func embers(h,area,edge,side,age):
	var still=h.m.profile.reduced_motion
	var time=0. if still else h.m.tick
	var wave=age*920.-60. if not still else -1000.
	var colors=[Color("721126c9"),Color("a0191bf0"),Color("f35027ee"),Color("ad1a12aa"),Color("9a0e1000")]
	var widths=[0.,-5.,0.,10.,65.]
	var previous=[]
	var margin=area.position.x if side<0 else area.end.x
	for p in edge:
		var y=p.y-area.position.y
		var pulse=0. if still else sin(y*.034-time*1.9)*.08+sin(y*.072+time*2.1)*.05
		var hot=exp(-pow((y-wave)/116.,2.))
		widths[0]=(p.x-margin)*side
		var row=[]
		for j in widths.size():
			var tone=colors[j].lerp(Color(1.,.66,.21,colors[j].a),hot*.72)
			tone.a*=clampf(.76+pulse+hot*.35,0.,1.)
			row.append(tone)
			if j>0 and previous:
				var x=Vector2.LEFT*side*widths[j-1]
				var z=Vector2.LEFT*side*widths[j]
				var q=previous.back()
				var outer=Vector2(margin,q.y) if j==1 else q+x
				h.draw_polygon(PackedVector2Array([p+x,p+z,q+z,outer]),PackedColorArray([row[j-1],tone,previous[j],previous[j-1]]))
		row.append(p)
		previous=row
	if still:return
	for i in 34:
		var salt=drift(side,i,7)
		var phase=fposmod(time*(.49+.23*salt)+i*.618,1.)
		var y=fposmod(.5+.5*drift(side,i,2)-phase*(.14+salt*.06),1.)
		var burst=exp(-pow((y*area.size.y-wave)/118.,2.))
		if i>=18 and burst<.06:continue
		var idx=(1.-y if side>0 else y)*(edge.size()-1)
		var j=mini(int(idx),edge.size()-2)
		var p=edge[j].lerp(edge[j+1],idx-j)
		p.x-=side*(salt*13.+phase*(21.+drift(i,side,4)*16.)+sin(time*2.+i)*5.)
		var alpha=pow(maxf(0.,sin(phase*PI)),1.5)*(burst if i>=18 else .93)
		var size=1.5+.8*drift(i,side,5)+burst
		var ext=Vector2.ONE*size*5.
		h.draw_texture_rect(h.shadow_map,Rect2(p-ext,ext*2.),false,Color(1.,.28,.04,alpha*.66))
		h.draw_line(p,p+Vector2(side*salt*2.,size*2.6),Color(1.,.32,.06,alpha*.8),size,true)
		h.draw_circle(p,size*.64,Color(1.,.92,.54,alpha),true,-1.,true)

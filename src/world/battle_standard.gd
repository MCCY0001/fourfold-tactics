extends RefCounted
## The plinth stays on the tile. The standard folds to one side for a unit.
const Mason=preload("res://src/world/stonework.gd")
const GOLD=Color("ffa62d")
const LIGHT=Color("ffed92")
const IRON=Color("23233c")
const COLORS=[Color("1276ec"),Color("e5233e"),Color("e6820c")]
const CLOTH=8
var bases=[]
var flags=[]
var posts={}
var slots=[]
var locations=[]
var flashes={}

static func spoke(a,r,height):
	return Vector3(cos(a)*r,height,sin(a)*r)

static func plinth(color):
	var b=Mason.new()
	b.beam(Vector3.ZERO,Vector3.UP*.021,.35,.37,IRON,16)
	b.beam(Vector3.UP*.021,Vector3.UP*.039,.37,.36,GOLD,16)
	b.beam(Vector3.UP*.04,Vector3.UP*.043,.34,.333,IRON,16)
	b.beam(Vector3.UP*.044,Vector3.UP*.05,.247,.235,GOLD,16)
	b.beam(Vector3.UP*.05,Vector3.UP*.054,.218,.204,IRON,16)
	b.beam(Vector3.UP*.054,Vector3.UP*.069,.092,.076,GOLD,12)
	b.beam(Vector3.UP*.069,Vector3.UP*.085,.076,.056,IRON,12)
	b.beam(Vector3.UP*.085,Vector3.UP*.102,.056,.046,LIGHT,12)
	for i in 8:
		var angle=i*TAU/8.
		for j in 6:
			var a=angle+.11+j*.094
			var d=a+.094
			b.face(spoke(a,.268,.047),spoke(d,.268,.047),spoke(a,.32,.047),color)
			b.face(spoke(a,.32,.047),spoke(d,.268,.047),spoke(d,.32,.047),color)
		var peak=spoke(angle,.328,.09)
		var rim=[spoke(angle,.397,.05),spoke(angle+.16,.33,.05),spoke(angle,.237,.05),spoke(angle-.16,.33,.05)]
		for j in 4:
			b.face(rim[(j+1)%4],rim[j],peak,LIGHT if j==1 else GOLD)
		b.kind=Mason.GEM
		b.beam(peak-Vector3.UP*.016,peak+Vector3.UP*.01,.029,.013,color,5)
		b.kind=0
	return b.finish()

static func fabric(u,v):
	return Vector3(.53*u,.75-.31*v+.026*sin(7.*u),.04*sin(7.*u))

static func pennant(color):
	var b=Mason.new()
	b.beam(Vector3.ZERO,Vector3.UP*.8,.022,.016,Color("9b4e1e"),8)
	for y in [.04,.09,.425,.74,.787]:
		b.beam(Vector3.UP*y,Vector3.UP*(y+.032),.038,.033,GOLD,8)
	b.beam(Vector3.UP*.812,Vector3.UP*.882,.021,.061,GOLD,6)
	b.beam(Vector3.UP*.882,Vector3.UP*.971,.061,.0,LIGHT,6)
	b.kind=Mason.GEM
	b.crag(Vector3(0,.882,.045),Vector3(.03,.043,.025),color,6,.03)
	# Split the cloth into strips. The trim and woven lozenge share the
	# same vertices as the cloth, so the shader keeps the emblem attached.
	b.kind=CLOTH
	for x in 20:
		for row in 12:
			var u=x/20.
			var v=row/12.
			var dist=absf(x-9.5)+absf(row-5.5)
			var paint=color
			if x in [0,19] or row in [0,11] or dist in [4.,5.]:paint=LIGHT
			elif dist==1.:paint=Color("fffbd5")
			paint=paint.darkened(.21*(.5+.5*sin(u*7.-1.)))
			var a=fabric(u,v)
			var d=fabric(u+.05,v+1./12.)
			b.face(a,fabric(u,v+1./12.),d,paint)
			b.face(a,d,fabric(u+.05,v),paint)
	return b.finish()

func build(m,root):
	for color in COLORS:
		bases.append(plinth(color))
		flags.append(pennant(color))
	for i in m.g.objective.POST.size():
		var base=m.rim.instance(bases[2])
		root.add_child(base)
		var flag=m.rim.instance(flags[2])
		base.add_child(flag)
		slots.append([base,flag])
	relocate(m,root.objectives)
	# Replay, AI and inspection copies never connect to the live board.
	m.g.objective.scored.connect(score.bind(m))

func relocate(m,objectives):
	if locations==m.g.objective.marks:return
	locations=m.g.objective.marks.duplicate()
	objectives.clear()
	posts.clear()
	for i in slots.size():
		var base=slots[i][0]
		base.visible=i<locations.size()
		if not base.visible:continue
		var z=locations[i]
		base.position=Vector3((z%9-4)*m.spacing.x,.037,(z/9-4)*m.spacing.y)
		objectives[z]=base
		posts[z]=slots[i][1]

func score(z,seat,m):
	if not m.g.hidden_at(z,0):
		flashes[z]=[m.tick,seat]

func update(m,z,occupied):
	var post=posts[z]
	var side=2
	if occupied:
		var seat=m.g.units[z].s
		if m.g.objective.holds(m.g,z,seat):side=seat
	if post.mesh!=flags[side]:
		post.mesh=flags[side]
		post.get_parent().mesh=bases[side]
	# Tilt from the socket, so the pole never slides off the plinth.
	post.position=Vector3(0.,.086,0.)
	post.rotation=Vector3(-.45,0.,-.37) if occupied else Vector3.ZERO
	post.scale=Vector3(.49,.93,.7) if occupied else Vector3.ONE

func draw(h):
	for z in h.g.objective.guards:
		if h.g.hidden_at(z,0) or z not in h.g.units:continue
		var p=h.m.board_c[z]+Vector2(0,absf(h.m.tile.y)*.36)
		var ink=COLORS[h.g.units[z].s].lightened(.42)
		h.Metal.cut(h,Rect2(p-Vector2(26,13),Vector2(52,26)),7,ink)
		h.Metal.cut(h,Rect2(p-Vector2(24,11),Vector2(48,22)),6,Color("091928"))
		h.mid("1 / 2",p.x-24,p.y+6,48,16,LIGHT,true)
	for z in flashes.keys():
		var age=h.m.tick-flashes[z][0]
		if age>=.58:
			flashes.erase(z)
			continue
		var p=h.m.board_c[z]
		var span=absf(h.m.tile.x)*.37
		var still=h.m.profile.reduced_motion or h.m.profile.flash==0
		var f=age/.58
		var alpha=.72 if still else (1.-smoothstep(.05,1.,f))
		# A subpixel diamond can collapse after canvas coordinates are rounded.
		if alpha<.02:continue
		var color=COLORS[flashes[z][1]].lightened(.42)
		for i in 8:
			var d=Vector2.from_angle(i*TAU/8.)
			var q=p+d*span*Vector2(1,.64)
			if still:
				h.jewel(q,3.,color)
				continue
			var size=Vector2.ONE*(12.+11.*alpha)
			h.draw_texture_rect(h.shadow_map,Rect2(q-size,size*2),false,Color(GOLD,alpha*.8))
			q+=d*f*13.-Vector2(0,f*(22+i%3*10))
			h.jewel(q,maxf(1.,(3+i%3)*alpha),Color(LIGHT,alpha))
		if not still:
			var top=p+Vector2(span*.87,-span*1.8)
			var radius=Vector2.ONE*span*.86
			h.draw_texture_rect(h.shadow_map,Rect2(top-radius,radius*2.),false,Color(LIGHT,alpha*.89))
			h.jewel(top,maxf(1.,10.*alpha),Color(Color.WHITE,alpha))

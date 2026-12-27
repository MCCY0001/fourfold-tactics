extends Node3D
## The eight witnesses share the stonework batch. Chapter pieces live on
## this particular board and the lights follow its own objective counters.
const Mason = preload("res://src/world/stonework.gd")
const H = preload("res://data/heroes.gd")
const GOLD = Color("e7a338")
const LIGHT = Color("fff094")
const WOOD = Color("704020")
const IRON = Color("36344a")
const WHITE = Color("fbefd3")
const EMBER = Color("ff6925")
const JADE = Color("70ffed")
const RIM = [-3.82,-3.22,-2.62,-2.02,2.02,2.62,3.22,3.82]
var objectives = {}
var fires = []
var kind = ""


static func witnesses(b, depth):
	# Keep the centre free for the enemy portrait. The metalwork sits
	# just outside the far rank, below the lowest camera sweep.
	for i in RIM.size():
		var at = Vector3(RIM[i],.063,-depth-.184)
		b.slab(at,Vector3(.488,.066,.35),IRON,.024,.075)
		b.beam(at,at+Vector3.UP*.046,.161,.139,GOLD,8)
		b.beam(at+Vector3.UP*.046,at+Vector3.UP*.07,.127,.127,IRON,8)
		b.kind = Mason.GEM
		b.beam(at+Vector3.UP*.062,at+Vector3.UP*.13,.112,.066,Color(H.ALL[i].hue),8)
		b.kind = 0


func build(m):
	var o = m.g.objective
	if o == null: return
	kind = o.rule
	var b = Mason.new(917)
	var rim = m.rim
	match kind:
		"guard", "escort":
			# Timber repairs on the actual approach. No decorative
			# structure is ever registered as an obstacle.
			for s in [-1,1]:
				var at = Vector3(s*5.81,.083,1.1)
				for i in 7:
					var q = at+Vector3((i-3)*.185,0,0)
					b.slab(q,Vector3(.18,.054,.824),WOOD.lightened(.08*(i%3)),.01,.016)
					for e in [-1,1]:
						var pin = q+Vector3(0,0,e*.32)
						b.beam(pin,pin+Vector3.UP*.025,.027,.027,GOLD,6)
				b.slab(at+Vector3(0,.04,-.295),Vector3(1.31,.041,.102),Color("c28843"),.005,.012,s*.16)
				sheaf(b,at+Vector3(-.33*s,.0,.23),.8)
			add_child(rim.instance(b.finish()))
		"beacon":
			for j in 3:
				var q = Vector3(-4.731,.056,(j-1)*1.24-1.61)
				b.beam(q,q+Vector3.UP*.19,.214,.158,IRON,8)
				b.beam(q+Vector3.UP*.16,q+Vector3.UP*.23,.168,.19,GOLD,8)
				b.beam(q+Vector3.UP*.23,q+Vector3.UP*.26,.15,.13,WOOD,8)
				var flame = Mason.new(438+j)
				flame.kind = Mason.GEM
				flame.beam(Vector3.ZERO,Vector3(0,.18,0),.09,.163,EMBER,7)
				flame.beam(Vector3(0,.18,0),Vector3(.057,.5,0),.171,.005,LIGHT,7)
				var node = rim.instance(flame.finish())
				node.position = q+Vector3.UP*.26
				fires.append(node)
				add_child(node)
			add_child(rim.instance(b.finish()))
			for z in o.LIGHTS:
				var lens = Mason.new(81+z)
				lens.beam(Vector3.ZERO,Vector3.UP*.105,.193,.216,IRON,8)
				lens.beam(Vector3.UP*.106,Vector3.UP*.148,.214,.218,GOLD,8)
				lens.kind = Mason.GEM
				lens.crag(Vector3.UP*.148,Vector3(.109,.196,.117),LIGHT)
				var target = rim.instance(lens.finish())
				target.position = Vector3(z%9-4,0,int(z/9)-4)*m.spacing.x+Vector3.UP*.035
				objectives[z] = target
				add_child(target)
		"muster", "flags", "mirror", "return":
			for z in o.marks + ([37] if kind=="return" else []):
				var tile = Mason.new(z)
				tile.beam(Vector3.ZERO,Vector3.UP*.035,.228,.216,GOLD,12)
				tile.beam(Vector3.UP*.036,Vector3.UP*.049,.186,.196,IRON,12)
				prop(tile,z)
				var node = rim.instance(tile.finish())
				node.position = Vector3(z%9-4,0,int(z/9)-4)*m.spacing.x+Vector3.UP*.037
				objectives[z] = node
				add_child(node)
	update(m)


func sheaf(b, at, gain):
	b.crag(at,Vector3(.177,.28,.163)*gain,Color("bd8341"),8,.085)
	b.beam(at+Vector3.UP*.21*gain,at+Vector3.UP*.264*gain,.14*gain,.12*gain,WOOD,8)
	for i in 7:
		var stalk = at+Vector3((i-3)*.045,.403+.05*sin(i),.08*cos(i))*gain
		b.beam(at+Vector3.UP*.226*gain,stalk,.009,.012,Color("ecc55c"),4)
		b.beam(stalk,stalk+Vector3((i-3)*.02,.12,0)*gain,.025*gain,.004,LIGHT,5)


func prop(b, z):
	match kind:
		"return":
			if z==41:
				sheaf(b,Vector3.UP*.04,1.)
			else:
				b.beam(Vector3.ZERO,Vector3.UP*.21,.055,.059,GOLD)
				b.kind = Mason.GEM
				b.crag(Vector3.UP*.2,Vector3(.133,.242,.127),JADE)
		"flags":
			var pole = Vector3(-.09,.68,0)
			b.beam(Vector3(-.09,0,0),pole,.023,.022,GOLD)
			b.beam(pole,pole+Vector3.UP*.081,.049,.002,LIGHT,5)
			b.kind = 7
			for j in 5:
				var a = pole + Vector3(.067*j, -.06+.014*sin(j),.031*cos(j))
				var x = pole + Vector3(.067*(j+1),-.06+.014*sin(j+1),.031*cos(j+1))
				var low = a-Vector3.UP*(.218-.015*j)
				b.face(a,low,x,GOLD)
				b.face(low,x-Vector3.UP*(.203-.015*j),x,Color("ffd450"))
		"muster":
			for i in 3:
				var p = Vector3.UP*(.059+.118*i)
				b.beam(p,p+Vector3.UP*.116,.192,.196,Color("aa3725"),10)
				b.beam(p,p+Vector3.UP*.028,.21,.214,GOLD,10)
			b.beam(Vector3.UP*.413,Vector3.UP*.44,.198,.198,WHITE,10)
			b.beam(Vector3(-.196,.469,-.14),Vector3(.169,.469,.123),.015,.044,WOOD)
		"mirror":
			b.kind = Mason.GEM
			for j in 16:
				var a = Vector3(cos(j*PI/8.),sin(j*PI/8.),0.)
				var d = Vector3(cos((j+1)*PI/8.),sin((j+1)*PI/8.),0.)
				var p = Vector3.UP*.305
				b.beam(p+a*.251,p+d*.251,.035,.035,GOLD if j%4 else JADE,6)
				b.face(p,p+a*.238,p+d*.238,Color("54aeb8") if j%3 else JADE)


func update(m):
	if kind.is_empty() or m.g.objective==null:
		return
	var o = m.g.objective
	for i in fires.size():
		fires[i].visible = i < o.points[0]
		fires[i].scale.y = 1.+.14*sin(m.tick*6.+i) if m.animals else 1.
	for z in objectives:
		# No prop may reveal an occupant of an unscouted grass tile.
		var occupied = m.g.units.has(z) and not m.g.hidden_at(z,0)
		objectives[z].visible = z in o.marks and not occupied and z not in m.g.traps and z not in m.g.realm.cells

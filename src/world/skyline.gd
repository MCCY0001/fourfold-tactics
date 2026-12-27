extends RefCounted
## The backdrop is batched with the terrace. Small moving details use the
## valley material's per-vertex channels, so they don't add draw calls.
const M = preload("res://src/world/stonework.gd")
const GOLD = Color("efb558")
const EBONY = Color("30243b")
const NIGHT = Color("213059")
const SILK = Color("fff0d1")
const WOOD = Color("793737")
var b
var site
var paint
var z


func build(landmarks, north):
	site = landmarks
	b = site.b
	paint = site.palette
	z = north
	b.kind = 8
	# A low horizon at the back of the sea. The face reaches below water.
	var distance = 13.8 if site.style==3 else 19.
	b.slab(Vector3(0,20,z-distance),Vector3(90,26,.5),NIGHT)
	b.kind = 0
	match site.style:
		0: woods()
		1: glacier()
		2: rift()
		3: sea()
		4: town()
		5: mills()
		6: steppe()
		7: court()
	site = null
	b = null


func woods():
	for layer in 2:
		for j in range(-8,9):
			var p = Vector3(j*1.83+b.noise(.38),-1.32,z-2.1-layer*4.2+b.noise(.86))
			if absf(p.x)<3. and layer==0: continue
			var h = 3.6+b.noise(1.1)+layer*1.52
			b.beam(p,p+Vector3.UP*h,.42,.21,Color("49322b"),7)
			for branch in [-1,1]:
				var crown = p + Vector3(branch*.65,h+b.noise(.64),b.noise(.66))
				b.beam(p+Vector3.UP*h*.49,crown,.17,.08,Color("634123"),5)
				b.kind = M.LEAF
				b.crag(crown,Vector3(1.65,1.51,1.6),Color(["286647","538436","347d62","9eaf42"][posmod(j+branch+layer,4)]),7)
				b.kind = 0
			if j%2==0:
				for k in 3:
					var vine = p+Vector3(.37*k,h+.42,1.)
					b.beam(vine,vine-Vector3.UP*(2.+b.noise(.92)),.034,.008,paint[4],4)
	for s in [-1,1]:
		for j in 7:
			var p = Vector3(s*(10.4+b.noise(.55)),-1.4,-6.+j*2.15)
			site.world.tree(p,4.4+b.noise(.83),false)


func glacier():
	for j in range(-9,10):
		var p = Vector3(1.67*j,-1.5,z-5.-b.noise(1.3))
		var h = 2.2+abs(j)*.28+b.noise(1.17)
		var tip = p+Vector3(b.noise(.68),h,.1)
		b.beam(p,tip,1.26,.55,paint[2],6)
		b.beam(tip,tip+Vector3(.35,1.1,0),.63,.01,Color("e6fbff"),6)
		b.kind = M.GEM
		site.world.crystal(p+Vector3(.5,.05,1.),h*.84,.52,Color("62dcff"))
		b.kind = 0
	for s in [-1,1]:
		for j in 5:
			site.peak(Vector3(s*(8.8+b.noise(1.)),-1.1,3.4-3.0*j),3.3+b.noise(.84),1.94,paint[2])
	for i in 10:
		var at = Vector3(b.noise(7.),-1.3,z-1.-b.noise(1.6))
		b.crag(at,Vector3(.83,.45,.57),Color("bcfaff"),6)


func rift():
	for s in [-1,1]:
		for j in 13:
			var p = Vector3(s*(4.3+j*.61),-1.5,z-2.2+b.noise(1.36))
			if j>=8: p.z += (j-8)*2.83
			var h = 2.6+b.noise(1.7)
			for level in 3:
				site.drum(p,h*level/3.,.71,h*.32,EBONY,6,.97)
				b.kind = M.GEM
				site.drum(p,h*(level+.97)/3.,.68,.055,Color("ff6220"),6)
				b.kind = 0
		site.chain(Vector3(s*8.,4.,z-2.4),Vector3(s*3.7,2.1,z-4.2),13)
	for r in [2.05,2.32]:
		site.hoop(Vector3(0,1.54,z-3.3),r,Vector3.BACK,EBONY,.156)
	b.kind = M.GEM
	site.hoop(Vector3(0,1.54,z-3.3),2.19,Vector3.BACK,Color("ff9026"),.09)
	b.kind = 11
	for i in 31:
		var p = Vector3(b.noise(9.),.8+b.noise(2.),z-2.+b.noise(1.5))
		b.crag(p,Vector3(.22,.48,.26),paint[1],5)
	b.kind = 0


func sea():
	# Moonlit shipping lane, two banks of low islands and a line of lanterns.
	for s in [-1,1]:
		for j in 4:
			var p = Vector3(s*(8.9+j*1.44),-1.38,z-7.+b.noise(1.8))
			b.crag(p,Vector3(1.74,.91+b.noise(.39),.82),NIGHT,7)
			if j==0:
				site.drum(p,.43,.54,2.04,paint[3],9,.58)
				site.drum(p,2.42,.54,.14,GOLD)
				b.kind = M.GEM
				site.drum(p,2.56,.31,.42,Color("affffb"))
				b.kind = 0
				site.drum(p,2.98,.55,.44,NIGHT,7,.04)
	for i in 6:
		var p = Vector3([-7.4,-4.1,-.3,3.6,6.8,9.6][i],-1.09,z-[2.4,7.,10.,4.,9.5,1.9][i])
		var k = .72 if i%2==0 else 1.02
		b.kind = 12
		var mast = p+Vector3.UP*2.28*k
		b.beam(p,mast,.047,.026,GOLD,5)
		b.beam(p-Vector3.RIGHT*k,p+Vector3.RIGHT*k,.24,.15,NIGHT,7)
		for s in [-1,1]:
			var corner = p+Vector3(s*.91,.42,0)*k
			b.face(mast-Vector3.UP*(.08 if s>0 else .52),corner,p+Vector3(.03*s,.33,0),SILK if s>0 else Color("72dedf"))
			b.beam(mast,p+Vector3(s,0,0)*k,.015,.012,paint[4],3)
		b.beam(mast,mast+Vector3.RIGHT*.46,.081,.01,GOLD,4)
	b.kind = 0
	for i in range(-7,8):
		var p = Vector3(i*1.18,-1.09,z+1.94)
		if abs(i)<3: continue
		site.lamp(p,Color("6dffff"))


func town():
	for layer in 2:
		for j in range(-8,9):
			var p = Vector3(1.69*j,-1.39,z-1.79-3.45*layer+b.noise(.59))
			if abs(j)<3: continue
			var h = 2.7+layer*1.64+b.noise(.82)
			b.slab(p+Vector3.UP*h,Vector3(1.53,h,1.84),Color("dfbd92"))
			for k in 4:
				b.slab(p+Vector3.UP*(h+.27*k+.2),Vector3(1.82-.41*k,.28,2.13),Color("983634") if j%3 else NIGHT)
			for s in [-1,1]:
				for row in 2:
					var at = p+Vector3(s*.36,h-.26-.62*row,.92)
					b.slab(at,Vector3(.33,.41,.086),NIGHT)
					b.slab(at+Vector3.BACK*.06,Vector3(.16,.31,.042),GOLD)
			b.slab(p+Vector3(.38,h+1.14,-.52),Vector3(.27,.95,.32),paint[2])
	for s in [-1,1]:
		for j in 6:
			var p = Vector3(s*9.21,-1.42,-6.8+2.14*j)
			site.drum(p,0,.39,2.55,paint[2],7)
			b.slab(p+Vector3.UP*2.64,Vector3(.99,.36,2.22),paint[3])
			for side in [-1,1]:
				var wall = p+Vector3(.43*side,2.64,0)
				for k in range(-2,3):
					b.slab(wall+Vector3(0,.35,.43*k),Vector3(.19,.36,.23),paint[3])
				b.beam(wall,wall+Vector3.BACK*2.14,.091,.091,paint[1],6)
			if j%3==0: site.keep(p,.59,3.94,-s)


func mills():
	for j in range(-6,7):
		var p = Vector3(j*2.,-1.5,z-4.+b.noise(1.))
		var h = 3.7+b.noise(1.57)
		b.slab(p+Vector3.UP*h,Vector3(1.96,h,2.42),paint[1])
		for i in 3:
			var q = p+Vector3(-.77+i*.57,h+.07,1.18)
			b.beam(q,q+Vector3(0,.48,0),.042,.042,GOLD,5)
			b.beam(q+Vector3.UP*.4,q+Vector3(.57,.4,0),.025,.025,GOLD,4)
		site.drum(p,h,.43,1.65,EBONY,9,.78)
		for k in 4:
			site.drum(p,h+.35*k,.45,.092,paint[3],9)
			b.slab(p+Vector3(0,h-.48*k-.1,1.23),Vector3(1.21,.14,.14),Color("ff9b34"))
		for side in [-1,1]:
			var a = p+Vector3(side*.7,.41,1.27)
			b.beam(a,a+Vector3.UP*h,.12,.12,paint[3],7)
		if j%2==0:
			for i in 3:
				b.kind = 13
				b.crag(p+Vector3(i*.23,h+1.77+i*.68,0),Vector3(.52,.52,.51)*(1.+.24*i),Color("caa796"),6)
				b.kind = 0
	for s in [-1,1]:
		for j in 7:
			var p = Vector3(s*9.36,-.71,j*1.78-5.5)
			for k in 2:
				var q = p+Vector3.UP*k*.88
				b.beam(q,q+Vector3.BACK*1.8,.36,.36,paint[3],10)
				b.beam(q,q+Vector3.BACK*.14,.44,.44,EBONY,10)


func steppe():
	for i in range(-7,8):
		var p = Vector3(i*2.8,-1.48,z-7.+b.noise(.45))
		var h = 3.2+b.noise(1.32)
		b.beam(p,p+Vector3.UP*h,2.38,1.45,paint[1],7)
		b.beam(p+Vector3.UP*h,p+Vector3.UP*(h+.39),1.62,1.71,Color("cc6e37"),7)
	for s in [-1,1]:
		for j in 8:
			var p = Vector3(s*(7.95+j%2*2.44),-1.21,z-2.87+j*1.68)
			# The gate and the drum gantry need a clear through route.
			if absf(p.z-1.1)<1.94: p.x=s*(10.71+j%2*2.4)
			var h = 2.67+b.noise(.41)
			site.drum(p,0,1.13,.87,paint[1],8)
			site.drum(p,.86,1.24,h-1.,Color("bd4427") if j%2 else Color("d99d54"),8,.05)
			for i in 6:
				var q = p+Vector3(cos(i*TAU/6.),.87,sin(i*TAU/6.))*1.13
				b.beam(q,p+Vector3.UP*(h+.15),.037,.061,SILK,4)
			if j%3==0: site.banner(p+Vector3.UP*h,s,Color("bc2322"),1.2)


func court():
	# Continuous covered galleries. Their silhouettes frame the two portals.
	for i in range(-7,8):
		var p = Vector3(i*1.87,.13,z-3.89)
		b.slab(p,Vector3(1.96,1.53,1.72),paint[2])
		for s in [-1,1]:
			var col = p+Vector3(.81*s,0,.54)
			site.drum(col,0,.084,2.06,WOOD,7)
			site.drum(col,1.82,.13,.14,GOLD,7)
			b.beam(col+Vector3.UP*1.45,col+Vector3(-s*.46,1.98,0),.055,.055,WOOD,5)
		for j in range(-2,3):
			b.slab(p+Vector3(j*.36,1.41,-.57),Vector3(.28,1.28,.1),Color("fcba86"))
			b.slab(p+Vector3(j*.36,1.58,-.47),Vector3(.071,1.46,.09),WOOD)
		for tier in 3:
			b.slab(p+Vector3.UP*(2.+.21*tier),Vector3(1.92,.24,2.48-.68*tier),EBONY)
		if i%4==0:
			for tier in 3:
				var q = p+Vector3.UP*(2.5+tier*1.09)
				b.slab(q+Vector3.UP*.92,Vector3(1.5,.97,1.65),WOOD)
				for pane in range(-2,3):
					b.slab(q+Vector3(.24*pane,.73,.88),Vector3(.15,.46,.08),Color("ffcb77"))
				for k in range(-5,6):
					var r = q+Vector3(k*.32,.96+.39*pow(abs(k)*.2,3),0)
					b.slab(r,Vector3(.34,.19,2.82),EBONY)
					b.beam(r+Vector3.FORWARD*1.42,r+Vector3.BACK*1.42,.14,.14,Color("472439"),6)
					b.slab(r+Vector3(0,-.12,1.43),Vector3(.36,.047,.06),GOLD)
			site.world.crystal(p+Vector3.UP*5.88,.85,.18,GOLD)
		else:
			site.world.tree(p+Vector3(0,0,1.07),2.65+b.noise(.73),false)
	for s in [-1,1]:
		for i in 7:
			var p = Vector3(s*8.96,.09,-7.21+i*1.82)
			if absf(p.z-1.1)<1.9: p.x=s*11.08
			b.slab(p,Vector3(1.32,1.54,1.81),WOOD)
			site.drum(p,0,.081,1.89,WOOD)
			b.slab(p+Vector3.UP*1.92,Vector3(1.87,.22,1.83),EBONY)
			for j in range(-3,4):
				var pt = p+Vector3(j*.263,2.23-.065*abs(j),0.)
				b.beam(pt+Vector3.FORWARD*.89,pt+Vector3.BACK*.89,.135,.135,Color("693652"),8)
			for side in [-1,1]:
				b.beam(p+Vector3(.92*side,1.92,-.9),p+Vector3(.92*side,1.92,.9),.078,.078,GOLD,6)
			b.kind = 14
			b.beam(p+Vector3(-s*.68,1.81,0),p+Vector3(-s*.68,1.32,0),.02,.02,GOLD,4)
			b.crag(p+Vector3(-s*.68,.93,0),Vector3(.25,.42,.26),Color("ff814f"),8)
			b.kind = 0

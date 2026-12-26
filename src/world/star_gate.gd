extends Node3D
## Eight waystones keep the same compass. Their visitors never enter the board.
const Mason = preload("res://src/world/stonework.gd")
const GOLD = Color("ffbd51")
const IVORY = Color("fff0c5")
const INK = Color("17223d")
const RIM = Color("9d522b")
const GEMS = [Color("72ff99"),Color("69edff"),Color("ff7243"),Color("e384ff"), Color("ffe07a"), Color("ffc04b"), Color("ff5741"), Color("ff9aca")]
const DURATION = 5.3
var style
var dial
var heart
var halo
var seals = []
var visitor
var fins = []
var sparks = []
var awake = -20.
var b
var material


func part(parent, at = Vector3.ZERO):
	var node = MeshInstance3D.new()
	node.mesh = b.finish()
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position = at
	b = Mason.new()
	return node


func ray(i, total):
	return Vector3(sin(TAU*i/total),cos(TAU*i/total),0.)


func wheel(radius, width, color):
	for i in 32:
		b.beam(ray(i,32)*radius,ray(i+1,32)*radius,width,width,color,6)


func jewel(p, size, color):
	b.kind = Mason.GEM
	b.beam(p-Vector3.UP*size*1.4,p,.001,size,color.darkened(.21),5)
	b.beam(p,p+Vector3.UP*size*1.4,size,.001,color,5)
	b.kind = 0


func setup(world):
	style = world.style
	material = world.finish
	position = Vector3(6.91,1.15,3.31)
	b = Mason.new()
	for i in 5:
		var p = Vector3.DOWN*(2.67-i*.39)
		b.beam(p,p+Vector3.UP*.4,.96-i*.06,.87-i*.06,world.palette[1+i%3],8)
		b.beam(p,p+Vector3.UP*.072,.98-i*.06,.95-i*.06,GOLD if i==4 else INK,8)
	for s in [-1,1]:
		var p = Vector3(.56*s,-.78,0.)
		b.beam(p,p+Vector3.UP*.59,.18,.085,RIM)
		jewel(p+Vector3.UP*.57,.095,GOLD)
	part(self)
	wheel(.593,.074,RIM)
	wheel(.65,.024,GOLD)
	wheel(.534,.019,IVORY)
	for i in 16:
		var d = ray(i,16)
		b.beam(d*.56,d*(.84 if i%4==0 else .69),.091 if i%4==0 else .048,.004,GOLD,5)
		if i%4==0:
			b.beam(d*.59,d*.59+Vector3.BACK*.12,.147,.11,INK,8)
	dial = part(self)
	dial.rotation.x = -.52
	for i in GEMS.size():
		jewel(Vector3.ZERO,.079,GEMS[i])
		seals.append(part(dial,ray(i,GEMS.size())*.59+Vector3.BACK*.146))
	jewel(Vector3.ZERO,.205,GEMS[style])
	heart = part(dial)
	b.kind = Mason.FOAM
	for i in 8:
		var d = ray(i,8)
		b.beam(d*.28,d*.5,.066,.002,IVORY,4)
	wheel(.31,.018,GOLD)
	halo = part(dial)
	match style:
		0: stag()
		1: ice_drake()
		2: phoenix()
		3: whale()
		4: crown()
		5: airship()
		6: war_mask()
		7: fox_lantern()
	visitor.hide()
	jewel(Vector3.ZERO,.037,IVORY)
	var spark = part(self)
	for i in 21:
		var star = spark if i==0 else spark.duplicate()
		if i: add_child(star)
		star.hide()
		sparks.append(star)
	b = null


func attune(bits):
	var lit = 0
	for i in seals.size():
		seals[i].visible = (bits & (1 << i)) != 0
		lit += int(seals[i].visible)
	halo.visible = lit >= 4


func ice_drake():
	b.crag(Vector3.ZERO, Vector3(.26,.34,.3),Color("3787bb"))
	for s in [-1,1]:
		var horn = Vector3(.16*s,.17,0)
		b.beam(horn, horn+Vector3(.26*s,.38,-.13),.095,.008,IVORY)
		for i in 4:
			var end = Vector3(s*(.97-i*.12),.47-i*.17,-.22)
			b.blade(horn,end,.126,Color("95ebff"))
		jewel(horn+Vector3(0,-.045,.21),.047,GEMS[1])
	visitor = part(self)


func crown():
	for y in [0.,.08]:
		b.beam(Vector3(0,y,0),Vector3(0,y+.064,0),.41,.43,GOLD,12)
	for i in 8:
		var p = Vector3(cos(i*PI/4.),0,sin(i*PI/4.))*.39
		var q = p*1.24+Vector3.UP*(.37 if i%2 else .52)
		b.beam(p,q,.16,.022,GOLD,6)
		jewel(q,.062,Color("66dfff"))
	visitor = part(self)


func war_mask():
	b.crag(Vector3.ZERO,Vector3(.37,.52,.23),Color("af3322"))
	for s in [-1,1]:
		var p = Vector3(s*.23,.1,.16)
		b.beam(p,p+Vector3(s*.28,.32,0),.12,.01,IVORY,6)
		b.beam(p,p+Vector3(-s*.17,-.048,.06),.045,.015,GOLD)
		b.beam(p+Vector3.DOWN*.26,p+Vector3(-s*.07,-.61,0),.092,.006,IVORY)
	visitor = part(self)


func fox_lantern():
	b.crag(Vector3.ZERO, Vector3(.34,.39,.29),IVORY)
	for s in [-1,1]:
		b.beam(Vector3(s*.18,.16,0),Vector3(s*.34,.58,-.04),.15,.004,Color("ff85a7"))
		b.beam(Vector3(s*.19,.14,.25),Vector3(s*.06,.06,.29),.038,.014,INK)
	for i in range(-2,3):
		b.beam(Vector3(0,-.15,-.09),Vector3(i*.34,.71-abs(i)*.13,-.31),.14,.022,Color("ffadbd"))
	jewel(Vector3(0,0,.28),.048,INK)
	visitor = part(self)


func stag():
	b.crag(Vector3(-.01,-.08,0),Vector3(.46,.38,.21),IVORY,10,.06)
	b.beam(Vector3(-.26,.08,0),Vector3(-.49,.53,0),.185,.121,IVORY)
	b.beam(Vector3(-.29,.16,0),Vector3(-.34,.26,0),.192,.178,GOLD)
	b.crag(Vector3(-.57,.39,0),Vector3(.219,.28,.14),IVORY,9,.05)
	b.beam(Vector3(.32,.15,0),Vector3(.58,.3,0),.094,.01,IVORY)
	for s in [-1,1]:
		var p = Vector3(-.52,.6,s*.07)
		for i in 3:
			var q = p+Vector3(.09,.149,s*.067)
			b.beam(p,q,.036,.029,GOLD,5)
			b.beam(q,q+Vector3(-.077,.134,s*.034),.028,.001,GOLD,4)
			p = q
		b.beam(p,p+Vector3(.12,.11,0),.027,.001,GOLD,5)
		b.crag(Vector3(-.65,.539,s*.119),Vector3(.029,.045,.024),INK,6,.04)
		b.beam(Vector3(-.49,.57,s*.03),Vector3(-.28,.71,s*.15),.069,.003,IVORY)
	visitor = part(self)
	for i in 4:
		var knee = Vector3(.056,-.25,0.)
		var foot = Vector3(-.076,-.48,0.)
		b.beam(Vector3.ZERO,knee,.084,.042,IVORY)
		b.beam(knee,foot,.044,.037,IVORY)
		b.beam(foot,foot+Vector3(-.03,-.083,0),.044,.052,GOLD)
		fins.append(part(visitor,Vector3(.272 if i<2 else -.272,0.,.108 if i%2 else -.108)))


func airship():
	var red = Color("df3825")
	for i in 12:
		var a = TAU*i/12.
		var normal = Vector3(0,cos(a),sin(a))
		var p = Vector3(0,.35,0)+normal*.175
		var dye = Color("308dc5") if i%2 else Color("e4faff")
		for s in [-1,1]:
			b.beam(p,p+Vector3(s*.37,0,0)-normal*.034,.187,.154,dye)
			b.beam(p+Vector3(s*.37,0,0)-normal*.034,Vector3(s*.66,.35,0),.154,.046,dye)
			b.beam(p+Vector3(s*.32,0,0)+normal*.176,p+Vector3(s*.37,0,0)+normal*.158,.033,.033,GOLD)
	for x in [-1,1]:
		for s in [-1,1]:
			b.beam(Vector3(x*.24,-.18,s*.118),Vector3(x*.42,.27,s*.195),.017,.018,GOLD,4)
	b.slab(Vector3(0,-.16,0),Vector3(.86,.21,.36),RIM,.04,.15)
	b.slab(Vector3(0,-.13,0),Vector3(.89,.065,.38),GOLD)
	for i in 4:
		jewel(Vector3((i-1.5)*.146,-.248,.176),.047,IVORY)
	b.beam(Vector3(.46,.41,0),Vector3(.72,.78,0),.146,.034,red)
	b.beam(Vector3(.35,-.21,0),Vector3(.55,-.21,0),.086,.041,GOLD)
	visitor = part(self)
	for s in [-1,1]:
		b.beam(Vector3.ZERO,Vector3(0,s*.24,0),.024,.069,red)
	fins.append(part(visitor,Vector3(.55,-.21,0)))


func phoenix():
	var flame = Color("fa4824")
	b.crag(Vector3(0,-.16,0),Vector3(.183,.49,.21),flame)
	b.crag(Vector3(-.11,.203,.077),Vector3(.149,.26,.142),GOLD)
	b.beam(Vector3(-.17,.33,.16),Vector3(-.362,.265,.31),.089,.001,IVORY)
	b.beam(Vector3(-.125,.41,.027),Vector3(.074,.6,-.083),.076,.001,flame)
	for j in 7:
		var d = (j-3)*.107
		b.kind = Mason.GEM
		b.beam(Vector3(0,0,0),Vector3(d,-.97+absf(d)*1.23,-.42),.093,.001,GOLD if j%2 else flame)
	visitor = part(self)
	for s in [-1,1]:
		b.beam(Vector3.ZERO,Vector3(.51*s,.28,0),.139,.066,flame)
		b.kind = Mason.GEM
		for i in 8:
			var base = Vector3((.17+.047*i)*s,.056+i*.031,0)
			var tip = Vector3((.53+.096*i)*s,-.33+i*.147,-.07)
			b.beam(base,tip,.117,.002,[GOLD,flame,IVORY,flame][i%4],5)
		fins.append(part(visitor,Vector3(.05*s,.16,0)))


func whale():
	var blue = Color("46bced")
	b.crag(Vector3(-.2,-.248,0),Vector3(.576,.57,.344),blue,12,.066)
	b.crag(Vector3(-.286,-.292,.024),Vector3(.473,.28,.316),IVORY,10,.043)
	b.beam(Vector3(.01,.06,0),Vector3(.67,.089,0),.286,.073,blue)
	b.beam(Vector3(-.62,.175,.08),Vector3(-1.11,.394,.12),.079,.001,GOLD,6)
	for s in [-1,1]:
		b.crag(Vector3(-.493,.037,s*.276),Vector3(.048,.074,.052),INK)
		b.beam(Vector3(-.11,.004,s*.232),Vector3(.14,-.35,s*.6),.112,.006,blue)
	for i in 5:
		jewel(Vector3(i*.136-.28,.275-i*.013,.211-i*.013),.027,IVORY)
	visitor = part(self)
	for s in [-1,1]:
		b.beam(Vector3.ZERO,Vector3(.25,.21,s*.351),.14,.012,blue)
	fins.append(part(visitor,Vector3(.61,.08,0)))


func animate(t, now):
	var age = now - awake
	heart.rotation.y = t*1.8
	heart.position.y = .055*sin(t*2.4)
	halo.rotation.z = -.76*t
	dial.rotation.z = TAU*smoothstep(0.,1.2,age)
	if age >= DURATION and not visitor.visible:
		return
	var rise = smoothstep(.13,1.14,age)*(1.-smoothstep(4.12,DURATION,age))
	visitor.visible = age < DURATION
	visitor.scale = Vector3.ONE * maxf(.001,rise)
	visitor.position = Vector3(-.42+.36*cos(age*1.45),1.69+.133*sin(age*3.),.55)*rise
	visitor.rotation = Vector3(-.28,.32*sin(age*1.92),.078*sin(age*3.))
	match style:
		0:
			for i in 4:
				fins[i].rotation.z = .46*sin(age*7.+i*1.54)
		5:
			fins[0].rotation.x = 16.*age
		2:
			for i in 2:
				fins[i].rotation.z = (.21+.53*sin(age*6.))*(1. if i else -1.)
		3:
			fins[0].rotation.z = .57*sin(age*4.)
	for i in sparks.size():
		var phase = fposmod(age*.63+i*.433,1.)
		var a = i*2.4 + 4.*phase
		var mote = sparks[i]
		mote.visible = visitor.visible
		mote.position = Vector3(cos(a)*(.55+phase)-.24,phase*2.8-.21,.61+sin(a)*.64)
		mote.scale = Vector3.ONE*maxf(.001,sin(PI*phase)*rise)

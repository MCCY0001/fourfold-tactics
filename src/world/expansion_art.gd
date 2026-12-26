extends RefCounted
## A shared skeleton keeps feet, weapons and hit anchors on the same tracks.
## The first number selects the gait. The second builds that unit's equipment.
const TROOPS = {
	89:[31,"plume"],90:[73,"winter"],91:[32,"repair"],92:[47,"lamp"],93:[55,"spear"],
	94:[60,"ember"],95:[66,"tusk"],96:[73,"satchel"],97:[82,"ember"],98:[84,"lamp"],
	107:[47,"powder"],109:[32,"medic"],111:[32,"ram"],112:[50,"anvil"],113:[84,"tusk"],
	114:[58,"moon"],115:[87,"scroll"],117:[84,"moon"],120:[87,"lamp"],
	121:[60,"scroll"],123:[61,"blood"],124:[61,"ember"],125:[60,"plume"],127:[60,"tusk"],
	128:[60,"crown"],129:[66,"anvil"],130:[32,"tusk"],132:[67,"blood"],133:[66,"plume"],
	134:[66,"horn"],135:[6,"tusk"],136:[67,"standard"],
	137:[42,"plume"],138:[31,"standard"],139:[46,"medic"],140:[46,"crown"],141:[4,"horn"],
	143:[6,"standard"],145:[55,"falcon"],146:[58,"scope"],148:[6,"quiver"],149:[73,"thorn"],
	150:[55,"snare"],151:[73,"tusk"],152:[73,"crown"],
	153:[73,"reflection"],155:[76,"hook"],157:[73,"claw"],158:[73,"beacon"],160:[76,"rescue"],
	161:[78,"winter"],163:[78,"standard"],165:[78,"crown"],167:[82,"thunder"],168:[82,"crown"]
}
const WEAPONS = {99:34,104:17,116:18,122:20,147:35,159:38,162:1,164:19}
const BUILDINGS = {102:49,105:11,106:49,108:49,110:51,118:83,126:62,142:45,166:81}
const DYES = {
	"plume":"cc3640","winter":"b5f3ff","repair":"f49b35","lamp":"ffde65",
	"thorn":"60b759","ember":"ff5328","tusk":"f9e5bd","satchel":"a65834",
	"powder":"d77436","medic":"59f8c5","ram":"e3b55c","anvil":"d49a36",
	"moon":"7ef8f9","scroll":"ecce8f","blood":"c92348","crown":"ffbb25",
	"horn":"e4b465","standard":"f55e4e","quiver":"68ba63","thunder":"99baff"
}
static var finishes = {}


static func body(k):
	return TROOPS[k][0] if k in TROOPS else BUILDINGS.get(k,k)


static func gear(w):
	return WEAPONS.get(w,w)


static func block(parent, center, size, dye, tilt = 0.):
	var piece = MeshInstance3D.new()
	var shape = BoxMesh.new()
	shape.size = size
	piece.mesh = shape
	if not finishes.has(dye):
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(dye)
		mat.metallic = .29
		mat.roughness = .51
		finishes[dye] = mat
	piece.material_override = finishes[dye]
	piece.position = center
	piece.rotation.z = tilt
	parent.add_child(piece)


static func dress(f,k):
	var key = TROOPS[k][1]
	if key not in DYES:
		job_tools(f,key)
		return
	var color = DYES[key]
	var mount = f.joints.get("skull", f)
	var head = mount != f
	var y = 68 if head else 190
	if key in ["medic","satchel","scroll","lamp","powder","repair","quiver"]:
		mount = f
		var p = Vector3(71,135,-40)
		block(mount,p,Vector3(44,57,38),"663e2d")
		block(mount,p+Vector3.UP*25,Vector3(49,13,42),color)
		block(mount,p+Vector3.RIGHT*23,Vector3(6,37,11),color)
		if key == "medic":
			block(mount,p+Vector3.RIGHT*23,Vector3(6,12,31),color)
		if key in ["lamp","repair"]:
			block(mount,p+Vector3.UP*53,Vector3(32,29,27),color)
		if key in ["quiver","scroll","powder"]:
			for i in 3:
				block(mount,p+Vector3(i*12-12,48+i*6,0),Vector3(8,72,8),color,-.1*i)
	elif key in ["standard","horn","plume"]:
		var size = 170 if key == "standard" else 81
		block(f,Vector3(-55,200,-43),Vector3(8,size,8),"a07648")
		for i in 4:
			block(f,Vector3(-65-i*14,190+size*.5-i*3,-43),Vector3(15,40-i*4,9),color)
	elif key == "ram":
		block(f,Vector3(0,78,107),Vector3(49,48,136),color)
		block(f,Vector3(0,78,171),Vector3(77,68,23),"474b54")
	else:
		for side in [-1,1]:
			for i in (3 if key in ["crown","thorn","thunder"] else 1):
				block(mount,Vector3(side*(45-i*14),y+i*4,5),Vector3(13,51-i*6,17),color,-side*(.55-i*.2))
		if key in ["crown","moon","winter"]:
			block(mount,Vector3(0,y-14,27),Vector3(98,15,26),color)
			block(mount,Vector3(0,y+3,35),Vector3(19,38,18),"f0fcff",.72)


static func embellish_weapon(f,w):
	if w not in WEAPONS or not f.joints.has("grip"):
		return
	var tint = {99:"b37945",104:"dceeff",116:"4ee3c9",122:"ed353b",147:"64b45f",159:"65ffff",162:"92ceff",164:"e48c44"}[w]
	for label in (["grip","second"] if w == 159 else ["grip"]):
		var handle = f.joints[label]
		var bounds = handle.get_child(0).get_aabb()
		var gem = Vector3(0,bounds.end.y*.64,0)
		block(handle,gem,Vector3(28,19,28),tint,.3)
		block(handle,gem-Vector3.UP*19,Vector3(19,10,19),"deb670")


# Tools follow the wrist, independently of the chassis used by the animation.
static func job_tools(f,job):
	var hand = f.joints.get("grip",f)
	var face = f.joints.get("skull",f)
	var brass = "dbac5e"
	var silver = "c6e2ec"
	var wood = "754225"
	for label in ["grip","second","string1","string-1","arrow","bolt"]:
		if label in f.joints:
			for part in f.joints[label].get_children():
				part.hide()
	match job:
		"spear":
			block(hand,Vector3(0,20,0),Vector3(10,240,10),wood)
			block(hand,Vector3(0,157,0),Vector3(17,46,13),silver)
			for s in [-1,1]:
				block(hand,Vector3(s*10,134,0),Vector3(8,33,8),brass,s*.45)
		"falcon":
			block(hand,Vector3(0,27,0),Vector3(30,46,46),"97501e")
			block(hand,Vector3(0,49,12),Vector3(25,23,27),"eddba8")
			block(hand,Vector3(0,44,29),Vector3(12,11,19),brass)
			for s in [-1,1]:
				block(hand,Vector3(31*s,43,0),Vector3(56,12,29),"ad7029",s*.66)
				block(hand,Vector3(67*s,68,0),Vector3(39,9,22),"56351a",s*.31)
		"scope":
			block(hand,Vector3(0,7,27),Vector3(25,25,94),wood)
			block(hand,Vector3(0,7,73),Vector3(34,34,17),brass)
			block(hand,Vector3(0,7,83),Vector3(24,24,5),"69d6d0")
		"snare","rescue":
			for i in 10:
				var a = i * TAU / 10
				block(hand,Vector3(32*cos(a),32*sin(a)-26,0),Vector3(10,24,13),silver if job=="snare" else brass,a)
			block(f,Vector3(-61,136,-43),Vector3(52,50,44),"71383c" if job=="rescue" else wood)
			if job=="rescue":
				block(f,Vector3(-61,136,-67),Vector3(37,10,6),silver)
				block(f,Vector3(-61,136,-67),Vector3(10,37,6),silver)
		"reflection":
			for i in 3:
				block(face,Vector3(0,54+i*7,0),Vector3(145-i*35,9,139-i*33),"bd9569")
			block(hand,Vector3(0,5,0),Vector3(9,221,9),"518575")
		"hook":
			for label in ["grip","second"]:
				var joint = f.joints.get(label,hand)
				block(joint,Vector3(0,38,0),Vector3(12,119,9),silver)
				block(joint,Vector3(-11,92,0),Vector3(15,34,10),silver,.83)
			block(face,Vector3(0,52,2),Vector3(139,14,127),"937545")
		"claw":
			for side in ["palm1","palm-1"]:
				if side in f.joints:
					for i in range(-1,2):
						block(f.joints[side],Vector3(11*i,-8,34),Vector3(6,7,62),silver)
			block(f,Vector3(0,138,-49),Vector3(103,83,16),"4a6440")
		"beacon":
			block(hand,Vector3(0,36,0),Vector3(9,170,9),wood)
			block(hand,Vector3(0,79,22),Vector3(44,57,47),"ff8236")
			for y in [48,109]:
				block(hand,Vector3(0,y,22),Vector3(51,9,53),"983c24")

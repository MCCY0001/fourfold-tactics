extends SceneTree
## Regenerate the three solid, independently moving layers of the eight
## entrance orbs: godot --headless -s tools/bake_orbs.gd
const Mason=preload("res://src/world/stonework.gd")
const GOLD=Color("e7a445")
const BRIGHT=Color("ffdf86")
const BRONZE=Color("713722")
const BONE=Color("fff0c7")
const BASE=["114dbe","972e14","086145","600d28","893722","13638d","233487","39216f"]
const GEMS=["48baff","ff730c","8cf650","ff342a","c5ed3a","37fbea","85eaff","6affea"]
var b
var gem
var base
var lib=MeshLibrary.new()


func at(a,r,z=0.):
	return Vector3(cos(a)*r,sin(a)*r,z)


func bead(p,extent,c,n=10,rows=6):
	var last=[]
	for j in rows+1:
		var a=PI*(float(j)/rows-.5)
		var ring=[]
		for i in n:
			ring.append(p+at(i*TAU/n,cos(a),sin(a))*extent)
		if j: b.join(last,ring,c)
		last=ring


func band(r,z,w,c,n=80):
	var prev=[]
	for i in n+1:
		var a=TAU*i/n
		var ring=[]
		for j in 8:
			var t=j*PI/4.
			ring.append(at(a,r+w*cos(t),z+w*sin(t)))
		if i: b.join(prev,ring,c)
		prev=ring


func rod(a,z,w,c,taper=1.):
	b.beam(a,z,w,w*taper,c,8)


# A bevelled, tapered arc for horns, feather shafts and filigree.
func arc(a,mid,to,w,end,c,count=9):
	var last=a
	for i in range(1,count+1):
		var t=float(i)/count
		var p=a.lerp(mid,t).lerp(mid.lerp(to,t),t)
		b.beam(last,p,lerpf(w,end,t-1./count)*1.03,lerpf(w,end,t),c,9)
		last=p


func leaf(a,q,w,c):
	var v=(q-a).cross(Vector3.BACK).normalized()*w
	var r=a.lerp(q,.43)
	var ridge=r+Vector3.BACK*w*.6
	for s in [-1,1]:
		b.face(a,ridge,r+v*s,c)
		b.face(q,r+v*s,ridge,c.lightened(.24))
		b.face(a,r+v*s,r,c.darkened(.24))
		b.face(q,r,r+v*s,c.darkened(.24))


func set_stone(p,r,c):
	bead(p,Vector3(r,r,r*.74),BRONZE)
	b.kind=3
	bead(p+Vector3.BACK*r*.31,Vector3(r*.81,r*.81,r*.82),c,8,5)
	b.kind=0


func layer(id,label):
	var mesh=b.finish()
	lib.create_item(id)
	lib.set_item_name(id,label+str(id/3))
	lib.set_item_mesh(id,mesh)
	b=Mason.new()


func build(race):
	b=Mason.new()
	base=Color(BASE[race])
	gem=Color(GEMS[race])
	b.kind=1
	bead(Vector3.ZERO,Vector3(29,29,23),base,80,48)
	b.kind=0
	band(25,11,1.7,BRIGHT)
	band(24.4,12.2,.64,BRONZE)
	band(28.8,5,1.1,GOLD)
	# Two strands of gilt wire twist around the stone's shoulder.
	for s in [-1,1]:
		var last=at(0.,26.85,10.1+s*.68)
		for i in range(1,161):
			var angle=TAU*i/160.
			var p=at(angle,26.85+s*.66*sin(16.*angle),10.1+s*.68*cos(16.*angle))
			rod(last,p,.39,BRIGHT if s>0 else GOLD)
			last=p
	for i in 16:
		var a=TAU*i/16.
		leaf(at(a,21,16),at(a,25,13),1.5,BRIGHT)
		bead(at(a,25,13),Vector3.ONE*1.22,BONE,8,4)
	var c=Vector3(0,0,24)
	for s in [-1,1]:
		match race:
			0: # The king's winged shield and central blade.
				for j in 5:
					var start=Vector3(s*(21.+j*.6),-9+j*4,11)
					var end=Vector3(s*(38+j*5),-16+j*11,6)
					leaf(start,end,5.4,GOLD)
					rod(start+Vector3.BACK*2,end,1.2,BONE,.08)
					for k in 6:
						var t=.2+k*.1
						var vane=start.lerp(end,t)+Vector3.BACK*(3.1-t*2.)
						for sign0 in [1,-1]:
							rod(vane,vane+Vector3(s*2.3,sign0*3.2,-1.32),.46,BRIGHT,.11)
				arc(c+Vector3(0,-17,-4),c+Vector3(16*s,-9,0),c+Vector3(s*14,9,-2),1.8,1.8,GOLD)
				rod(c+Vector3(s*14,9,-2),c+Vector3(0,14,0),2.,BRIGHT)
				leaf(c,c+Vector3(12*s,4,2),2.,BONE)
				leaf(Vector3(0,27,8),Vector3(s*18,43,7),5.,GOLD)
			1: # Paired flues, bronze drive wheel, forged hammer.
				var stem=Vector3(s*28,14,4)
				rod(stem,stem+Vector3(s*9,19,0),4.,BRONZE)
				for j in 4:
					var p=stem+Vector3(s*2.3,4.8,0)*j
					rod(p,p+Vector3(s,2,0),5.,GOLD)
				rod(stem+Vector3(s*9,19,0),stem+Vector3(s*10,21,0),3.2,gem)
				rod(c+Vector3(1,7,0),c+Vector3(1+s*11,7-s*6,0),5.,BRIGHT,1.2)
			2: # Broad overlapping leaves and the seed's gilt veins.
				for j in 5:
					var a=PI*(j-2)/6.
					var root=Vector3(s*20*cos(a),20*sin(a),9)
					var tip=Vector3(s*42*cos(a+.29),48*sin(a+.29),3)
					leaf(root,tip,6.,Color("27c879"))
					rod(root+Vector3.BACK*2,tip,.99,BRIGHT,.14)
				arc(c+Vector3(0,-15,0),c+Vector3(23*s,4,0),c+Vector3(0,17,0),2.1,.8,BRIGHT)
			3: # Segmented swept horns, ruby eye and prongs.
				var p=Vector3(22*s,10,5)
				arc(p,Vector3(54*s,16,1),Vector3(29*s,49,4),8.,.3,BRONZE)
				arc(p+Vector3.BACK*7,Vector3(54*s,16,6),Vector3(29*s,49,4),2.2,.1,GOLD)
				for j in 3: leaf(Vector3(22*s,-j*6,9),Vector3(s*(54-j*6),-14-j*10,1),5.,Color("ad2650"))
				arc(c+Vector3(-17,0,-3),c+Vector3(0,s*18,3),c+Vector3(17,0,-3),1.8,1.8,BONE)
			4: # Ivory tusks, lashed drum rim and crossed axes.
				arc(Vector3(14*s,-24,10),Vector3(51*s,-23,5),Vector3(39*s,23,8),6.2,.2,BONE)
				for i in 5:
					var p=Vector3((15+3*i)*s,-23+i*.78,11)
					rod(p,p+Vector3(1.35*s,.4,0),6.-i*.21,BRONZE if i%2 else GOLD)
				rod(c+Vector3(-s*11,-13,-2),c+Vector3(s*11,13,1),1.65,BONE)
				leaf(c+Vector3(s*2,16,2),c+Vector3(18*s,2,0),5.,BRIGHT)
			5: # Fox ears, cheek markings and three tails on either side.
				leaf(Vector3(13*s,19,10),Vector3(29*s,46,0),10.,BONE)
				leaf(Vector3(14*s,19,14),Vector3(28*s,39,3),5.,Color("fd7797"))
				for j in 3:
					arc(Vector3(12*s,-22,8),Vector3((47+j*8)*s,-37+j*11,1),Vector3((38+j*7)*s,-13+j*15,2),4.,.2,gem if j==1 else BONE)
				leaf(c+Vector3(0,-14,0),c+Vector3(15*s,12,0),8.,BONE)
				rod(c+Vector3(s*4,-3,5),c+Vector3(s*12,2,5),1.32,Color("bb2547"),.5)
			6: # Frost antlers with smaller crystals along the spine.
				for j in 3:
					var a=PI*j/3.
					var d=Vector3(cos(a)*s,sin(a)*s,0)
					leaf(Vector3.BACK*9+d*23,d*51,5.,gem)
					leaf(c,d*19+Vector3.BACK*21,2.7,BONE)
					for t in [-1,1]: leaf(d*32+Vector3.BACK*6,d*40+d.cross(Vector3.BACK)*t*9,2.42,BONE)
			7: # Suspended soul lantern, floating will-o'-wisps.
				arc(Vector3(s*20,18,9),Vector3(54*s,25,4),Vector3(41*s,-13,9),2.3,.88,BRIGHT)
				set_stone(Vector3(41*s,-14,9),5.,gem)
				leaf(Vector3(41*s,-15,11),Vector3(37*s,0,10),3.,gem)
				rod(c+Vector3(s*10,8,-1),c+Vector3(0,16,-1),2.,GOLD)
				rod(c+Vector3(s*10,8,-1),c+Vector3(s*8,-10,0),1.5,GOLD)
				rod(c+Vector3(s*8,-10,0),c+Vector3(0,-14,0),1.7,GOLD)
	match race:
		0:
			leaf(c+Vector3(0,16,1),c+Vector3(0,-14,2),3.4,BRIGHT)
			leaf(Vector3(0,24,11),Vector3(0,47,4),7.,BRIGHT)
			for i in [-1,0,1]:
				set_stone(Vector3(i*10,35-abs(i)*2,11),2.5,gem)
		1: rod(c+Vector3(3,11,0),c+Vector3(-11,-15,-2),2.5,GOLD)
		3: leaf(c+Vector3(0,-12,2),c+Vector3(0,12,2),3.1,Color("1e0926"))
		5: set_stone(c+Vector3(0,6,4),3.,Color("ff757e"))
		_: set_stone(c,5.4,gem)
	leaf(Vector3(0,-27,8),Vector3(0,-46,0),6.,GOLD)
	set_stone(Vector3(0,-34,9),3.,gem)
	layer(race*3,"crest")
	band(31.,1.,2.2,BRONZE)
	band(32.,2.1,1.1,GOLD)
	band(30.,2.4,.62,BONE)
	for i in 24:
		var a=TAU*i/24.
		if race==1:
			rod(at(a,31),at(a,39),3.1,GOLD)
		elif race==4:
			rod(at(a-.09,30.,4.),at(a,34.,4.),1.,BONE)
		if i%3==0: set_stone(at(a,32,3.4),2.7,gem)
		else: bead(at(a,31,3),Vector3.ONE*1.27,BRIGHT,8,5)
	layer(race*3+1,"bezel")
	band(38,0,.59,GOLD,96)
	for i in 6:
		var a=TAU*i/6.
		set_stone(at(a,38),2.3,BONE if i%2 else gem)
		for s in [-1,1]: leaf(at(a,38),at(a+s*.31,38),1.4,BRIGHT)
	layer(race*3+2,"orbit")


func _init():
	for race in 8: build(race)
	var err=ResourceSaver.save(lib,"res://assets/sculpts/orbs.res",ResourceSaver.FLAG_COMPRESS)
	print("ORBS ",lib.get_item_list().size()," ",error_string(err))
	quit(err)

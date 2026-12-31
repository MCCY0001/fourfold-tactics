extends RefCounted
const Hex=preload("res://data/festival_hex.gd")
const Seals=preload("res://assets/festival/hex.png")
const Relics=preload("res://assets/festival/taboo.png")
const ORDER=["weight","scar","night","burden","ban","dusk","rust","snare","silence","debt","sorrow","chill","levy","seal","toll"]
static var keys=ORDER+Hex.EXTRA.keys()
static func region(i):
	var cols=[1,228,459,685,914,1142,1374]
	var rows=[1,228,459,683,915,1145]
	return slice(cols,rows,i,6)

static func gift(i):
	var cols=[17,296,564,836,1103,1375] if i<15 else [20,297,560,845,1080,1370]
	return slice(cols,[4,266,535,800,1090],i,5)

static func slice(cols,rows,i,n):
	var x=i%n
	var y=i/n
	return Rect2(cols[x]+1,rows[y]+1,cols[x+1]-cols[x]-2,rows[y+1]-rows[y]-2)

static func index(id):
	if id in Hex.BAN:return [18,11,1,28,26,14,15,24][Hex.BAN.keys().find(id)]
	return maxi(0,keys.find(id))

static func draw(h,id,p,size,tint=Color.WHITE):
	h.draw_texture_rect_region(Seals,Rect2(p-Vector2.ONE*size*.5,Vector2.ONE*size),region(index(id)),Color("ff948b")*tint if id in Hex.BAN else tint)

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

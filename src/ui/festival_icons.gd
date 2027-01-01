extends RefCounted
## One source for map emblems, actions, balance indicators and price tags.
const K=preload("res://src/ui/command_theme.gd")
const MAP=preload("res://assets/festival/realm_art.png")
const ACTIONS=preload("res://assets/festival/actions_art.png")
const Sigil=preload("res://src/ui/festival_sigil.gd")
const PACK=preload("res://data/festival_items.gd")
const ACTIVE=preload("res://assets/festival/artifacts.png")
static var treasures
const ITEMS=preload("res://assets/festival/loot_art.png")
const IDS={"heal":0,"fire":1,"armor":2,"clean":3,"train":4,"study":5,"merit":6,"forge":7}
const INKS=[Color("64ffad"),Color("ffad4a"),Color("7ec8ff"),Color("45f7ff"),Color("ff9452"),Color("d68cff"),K.GOLD,Color("ffc356")]
const MONEY="{medal}"
const REST="{fire}"
static var symbols
static var relics
var sparks=[]

# Suppress low-alpha edge haze in the atlas when it is drawn on dark panels.
static func cutouts(tex):
	var src=tex.get_image()
	if src.is_compressed(): src.decompress()
	src.convert(Image.FORMAT_RGBA8)
	var bytes:PackedByteArray=src.get_data()
	for a in range(3,bytes.size(),4):
		if bytes[a]<136: bytes[a]=0
	var clean=Image.create_from_data(src.get_width(),src.get_height(),src.has_mipmaps(),Image.FORMAT_RGBA8,bytes)
	clean.generate_mipmaps()
	return ImageTexture.create_from_image(clean)

static func glyph(h,id,p,w):
	if symbols==null:symbols=cutouts(ACTIONS)
	var cell=symbols.get_size()/Vector2(4,2)
	h.draw_texture_rect_region(symbols,Rect2(p-Vector2.ONE*w*.5,Vector2.ONE*w),Rect2(Vector2(id%4,id/4)*cell+Vector2.ONE*3,cell-Vector2.ONE*6))

static func loot(h,id,p,w,tint=Color.WHITE):
	if id==15:
		glyph(h,6,p,w)
		return
	if relics==null:relics=cutouts(ITEMS)
	var cell=relics.get_size()/4.
	var box=treasure_region(id) if id<8 else Rect2(Vector2(id%4,id/4)*cell+Vector2.ONE*2,cell-Vector2.ONE*4)
	h.draw_texture_rect_region(relics,Rect2(p-Vector2.ONE*w*.5,Vector2.ONE*w),box,tint)

static func emblem(h,id,p,size,active=false,passed=false,future=false):
	var radius=size*.46
	var center=Vector2((id%4+.5)/4.,(id/4+.488)/2.)
	var points=PackedVector2Array()
	var uv=PackedVector2Array()
	for i in 64:
		var d=Vector2.from_angle(i*TAU/64.)
		points.append(p+d*radius)
		uv.append(center+d*Vector2(.109,.218))
	h.draw_circle(p,radius+6,K.NAVY,true,-1,true)
	var tint=Color("847f90") if future else Color.WHITE
	h.draw_polygon(points,PackedColorArray([tint]),uv,MAP)
	h.draw_circle(p,radius,tint.lerp(K.GOLD,.4),false,1.5,true)
	if active:
		var spin=h.m.tick*.56 if h.m.animals else 0.
		for i in 4:
			var angle=spin+i*PI/2.
			h.draw_arc(p,radius+6,angle+.08,angle+1.48,30,K.GOLD,3.5,true)
			h.jewel(p+Vector2.from_angle(angle)*(radius+6),6,K.CREAM)
	if passed:
		var mark=p+Vector2(.72,.58)*radius
		h.draw_circle(mark,19,K.NAVY)
		h.draw_circle(mark,18,K.TEAL,false,2,true)
		K.tick(h,mark,13)

const MARKET=-1
const STALL=[
	"....################....",
	"...#YGGGGGGGGGGGGGGY#...",
	"...#YRRWWWRRRRWWWRRY#...",
	"..#YRRRWWWRRRRWWWRRRY#..",
	"..#RRRWWWWRRRRWWWWRRR#..",
	".#RRRRWWWWRRRRWWWWRRRR#.",
	".#RRRRWWWWRRRRWWWWRRRR#.",
	"#LLLLLWWWWLLLLWWWWLLLLL#",
	"#RRRRRGGGGRRRRGGGGRRRRR#",
	"#DDDDDBBBBDDDDBBBBDDDDD#",
	".#DDD#BBBB#DD#BBBB#DDD#.",
	"..###.####.##.####.###..",
	"..#GY#...Y..#..GG.#GY#..",
	"..#GY#..CC..#..WW.#GY#..",
	"..#GY#..WC..#.GYYG#GY#..",
	"..#GY#.WCCF.#.GYGY#GY#..",
	"..#GY#.CFFF.#.YBBY#GY#..",
	".#WWGGGGGGGGGGGGGGGGGG#.",
	".#YBBBBBBBBBBBBBBBBBBY#.",
	"..#GBYYBBBGGGGBBBYYBG#..",
	"..#YBYYBBGYWWYGBBYYBY#..",
	"..#YBYYBBBGGGGBBBYYBY#..",
	"..#YBBBBBBBBBBBBBBBBY#..",
	"...##################...",
]
static var stalls={}

static func stall(h,p,size,market,tint=Color.WHITE):
	if not stalls.has(market):
		var ink={"#":"190f20","W":"fff9dc","G":"ffd769","Y":"d98531","B":"82402b",
			"C":"52ebf2","F":"1677ab","L":"ff9372","R":"e03a37","D":"932136"}
		if market:ink.merge({"L":"ecadff","R":"a34bef","D":"57248f"},true)
		var bitmap=Image.create(96,96,false,Image.FORMAT_RGBA8)
		for y in STALL.size():
			for x in STALL[y].length():
				var pixel=STALL[y][x]
				if pixel!=".":bitmap.fill_rect(Rect2i(x*4,y*4,4,4),Color(ink[pixel]))
		stalls[market]=ImageTexture.create_from_image(bitmap)
	h.draw_texture_rect(stalls[market],Rect2(p-Vector2.ONE*size*.5,Vector2.ONE*size),false,tint)

static func stop(h,id,p,lit,focus,future=false):
	var r=39. if lit else 28.
	h.draw_circle(p,r+5,Color("785538") if future else K.NAVY,true,-1,true)
	h.draw_circle(p,r+1,K.CREAM if focus else K.GOLD,true,-1,true)
	h.draw_circle(p,r-2,Color("734022"),true,-1,true)
	var fill=Color("143b46") if focus else Color("102338")
	h.draw_circle(p,r-4,Color("705235") if future else fill,true,-1,true)
	h.draw_arc(p,r-3,PI,TAU,36,Color("ffefae"),2.,true)
	var tint=Color("d5bd9a") if future else Color.WHITE
	if id==MARKET:stall(h,p,r*1.39,true,tint)
	else:loot(h,id,p,r*1.58,tint)

static func tagged(label):
	return MONEY in label or REST in label

static func label(h,s,x,y,w,size,color,centered=false):
	var key=MONEY if MONEY in s else REST
	if key not in s:
		K.label(h,s,x,y,w,size,color,centered,size>23)
		return
	var prefix=s.get_slice(key,0)
	var tail=s.get_slice(key,1).strip_edges()
	var badge=size*1.55
	var pad=badge+7.
	var end_width=h.reading.get_string_size(tail,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x+4
	var space=minf(w-end_width-pad,h.reading.get_string_size(prefix,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x+3)
	var left=x+(w-space-end_width-pad)*.5 if centered else x
	K.label(h,prefix,left,y,space,size,color)
	glyph(h,6 if key==MONEY else 1,Vector2(left+space+badge*.5,y-size*.36),badge)
	K.label(h,tail,left+space+pad,y,end_width,size,color)

const Metal=preload("res://src/ui/ornaments.gd")

static func price_tag(h,p,title,amount,hot,afford,down):
	var rect=Rect2(p-Vector2(137,25),Vector2(274,50))
	K.plaque(h,rect,hot,down)
	if down:p.y+=3
	var color=K.TEAL if hot else K.CREAM
	K.label(h,title,p.x-120,p.y+7,149,21,color,true,true)
	var x=p.x+41
	Metal.cut(h,Rect2(x-6,p.y-18,83,36),9,Color("081322"))
	h.draw_line(Vector2(x-12,p.y-14),Vector2(x-12,p.y+14),Color(Metal.BRASS,.67),1.)
	h.jewel(Vector2(x-12,p.y),4,K.GOLD)
	glyph(h,6,Vector2(x+15,p.y),36)
	K.label(h,str(amount),x+34,p.y+8,39,23,K.GOLD if afford else K.DANGER,true,true)

static func sold(h,p):
	var r=Rect2(p-Vector2(74,22),Vector2(148,44))
	K.plaque(h,r,false,false,K.TEAL,true)
	var q=p-Vector2(42,0)
	h.draw_circle(q,16,Color("541827"))
	h.draw_circle(q,14,Color("973536"))
	h.draw_circle(q,12,Color("de875e"),false,1.5)
	K.tick(h,q,9,K.CREAM)
	K.label(h,"售罄",p.x-17,p.y+7,71,20,Color("e8cc9c"),true,true)

static func top_button(h,key,title,rect,accent=K.TEAL):
	h.buttons[key]=rect
	var hot=rect.has_point(h.mouse) or h.keyboard_id==key
	if hot:Metal.cut(h,rect.grow(-6),8,Color(accent,.12))
	K.label(h,title,rect.position.x+int(key=="prev")*7,rect.get_center().y+7+int(h.pressing(key))*2,rect.size.x,20,accent if hot else K.SUB,true)

# Crossed blades on the same stepped enamel setting as the buttons.
static func challenge_seal(h,p):
	var box=Rect2(p-Vector2.ONE*24,Vector2.ONE*48)
	Metal.cut(h,box,12,K.GOLD)
	Metal.cut(h,box.grow(-2),11,Color("49172a"))
	Metal.cut(h,box.grow(-4),10,Color("a32c34"))
	Metal.cut(h,box.grow(-7),9,Color("681f32"))
	for side in [-1,1]:
		h.draw_set_transform(p,side*.785)
		h.draw_line(Vector2(0,8),Vector2(0,21),Color("481a20"),7)
		h.draw_line(Vector2(0,8),Vector2(0,21),K.BRASS,4)
		h.draw_colored_polygon(PackedVector2Array([Vector2(-4,10),Vector2(-4,-14),Vector2(0,-22),Vector2(4,-14),Vector2(4,10)]),K.CREAM)
		h.draw_colored_polygon(PackedVector2Array([Vector2(0,10),Vector2(0,-22),Vector2(4,-14),Vector2(4,10)]),Color("7fb4d9"))
		h.draw_line(Vector2(-8,10),Vector2(8,10),Color("512221"),7)
		h.draw_line(Vector2(-8,10),Vector2(8,10),K.GOLD,4)
		h.jewel(Vector2(0,20),4,K.GOLD)
	h.transform_card()

static func stats(h,r,x,y):
	# The combat heart and shield share a single, proportional life gauge.
	var start=x+1
	var w=125.
	var top=y-8
	h.badge_sprite(10,Vector2(start+5,top),1.)
	K.label(h,"%d / %d"%[r.hp,r.cap],start+30,top+7,95,20,K.CREAM,false,true)
	var gauge=Rect2(start-7,y+13,w,6)
	Metal.cut(h,gauge.grow(1),3,Color("385169"))
	Metal.cut(h,gauge,2,Color("102031"))
	var length=w*float(r.hp)/maxi(1,r.cap)
	if length>0:
		var c=Color("53bcea") if r.hp*4>r.cap else K.DANGER
		Metal.cut(h,Rect2(gauge.position,Vector2(length,6)),2,c.darkened(.24))
		if length>4:h.draw_line(gauge.position+Vector2(2,1),gauge.position+Vector2(length-2,1),c.lightened(.34),2.)
	h.medallion("shield",r.armor,Vector2(start+150,y),20.,{},h.BLUE)
	for pair in [[6,272,r.coins]]:
		var center=Vector2(x+pair[1],y)
		glyph(h,pair[0],center,42)
		K.label(h,str(pair[2]),center.x+27,y+8,59,22,K.CREAM,false,true)

static func camp_button(h,op,title,cost,p,id,enabled=true):
	var r=Rect2(p-Vector2(153,46),Vector2(306,92))
	var key="cup:"+op
	var hot=r.has_point(h.mouse) or h.keyboard_id==key
	h.buttons[key]=r
	var tint=INKS[id] if enabled else K.QUIET
	var pressed=h.pressing(key)
	K.plaque(h,r,hot and enabled,pressed,tint,not enabled)
	if pressed:p.y+=3
	var gem=p-Vector2(102,0)
	h.draw_circle(gem,40,Metal.OXIDE)
	h.draw_circle(gem,38,Metal.BRASS if enabled else K.LINE)
	h.draw_circle(gem,36,Color("0b1524"))
	h.draw_arc(gem,37,PI*.99,PI*1.76,29,Metal.LIGHT,2.,true)
	h.draw_texture_rect(h.shadow_map,Rect2(gem-Vector2.ONE*51,Vector2.ONE*102),false,Color(tint,.52 if hot else .29))
	glyph(h,id,gem,69 if hot and enabled else 62)
	h.draw_line(p+Vector2(-50,5),p+Vector2(125,5),Color(tint,.33),1.)
	h.jewel(p+Vector2(125,5),3.5,tint)
	K.label(h,title,p.x-47,p.y-6,177,24,tint,false,true)
	label(h,cost,p.x-47,p.y+31,177,19,K.CREAM)

func tap(h,key,rect):
	if rect.size.x<=0:return
	var op=key.get_slice(":",1)
	var id=IDS.get(op,{"rest":1,"branch":1,"buy":6,"store":6,"path":5,"effects":3,"spring":3,"deck":4,"workbench":4,"take":6}.get(op,-1))
	sparks.append({"at":h.m.tick,"pos":rect.get_center(),"id":id,"box":rect})
	if sparks.size()>5:sparks.pop_front()

func draw(h):
	while not sparks.is_empty() and h.m.tick-sparks.front().at>.44:sparks.pop_front()
	for s in sparks:
		var t=clampf((h.m.tick-s.at)/.44,0.,1.)
		var c=INKS[s.id] if s.id>=0 else K.TEAL
		if h.m.profile.reduced_motion:
			if t<.38:K.edge(h,s.box,c,9,2)
			continue
		var p=s.pos
		if s.id>=0:
			glyph(h,s.id,p-Vector2(0,24+t*42),42*sin(t*PI))
		for j in 10:
			var u=Vector2.from_angle(j*.628+t*.33)
			var q=p+u*(19.+54*t)*Vector2(1.36,.7)
			h.jewel(q,4.*(1.-t)+1.2,Color(c,1.-t))
		h.draw_arc(p,16+35*t,0,TAU,36,Color(c,.75*(1.-t)),2.,true)


static func portrait(h,race,p,radius):
	var points=PackedVector2Array()
	var uv=PackedVector2Array()
	var center=Vector2(race%4+.5,race/4+.5)*.25
	for i in 40:
		var dir=Vector2.from_angle(i*TAU/40.)
		points.append(p+dir*radius)
		uv.append(center+dir*.12)
	h.draw_circle(p,radius+4,K.NAVY)
	h.draw_polygon(points,PackedColorArray([Color.WHITE]),uv,h.PORTRAITS)
	h.draw_circle(p,radius,K.GOLD,false,2,true)

static func treasure(h,id,pos,size,tint=Color.WHITE):
	if id in Sigil.Hex.RELICS:
		h.draw_texture_rect_region(Sigil.Relics,Rect2(pos-Vector2.ONE*size*.5,Vector2.ONE*size),Sigil.gift(16+Sigil.Hex.RELICS.keys().find(id)),tint)
		return
	var i=PACK.RELICS.keys().find(id)
	if i<8:
		loot(h,i,pos,size,tint)
		return
	if not treasures:treasures=cutouts(ACTIVE)
	var region=treasure_region(i)
	h.draw_texture_rect_region(treasures,Rect2(pos-Vector2.ONE*size*.5,Vector2.ONE*size),region,tint)

static func treasure_region(i):
	if i<8:
		# There is no uniform grid between the crown, flute, lamp and bell.
		var edges=[1,314,637,941,1253] if i<4 else [1,314,627,921,1253]
		var left=edges[i%4]
		return Rect2(left+1,1 if i<4 else 316,edges[i%4+1]-left-2,314 if i<4 else 311)
	i-=8
	var y=[0,224,435,636,836,1022,1254]
	var row=i/6
	var col=i%6
	var x=[0,209,418,624,836,1045,1254]
	if row==2:
		x[1]=202
		x[3]=610
	if row==3:x[3]=615
	if col==3:y[3]=647
	return Rect2(x[col]+2,y[row]+2,x[col+1]-x[col]-4,y[row+1]-y[row]-4)

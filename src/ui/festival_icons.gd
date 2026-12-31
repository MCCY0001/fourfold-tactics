extends RefCounted
## One source for map emblems, actions, balance indicators and price tags.
const K=preload("res://src/ui/command_theme.gd")
const MAP=preload("res://assets/festival/realm_art.png")
const ACTIONS=preload("res://assets/festival/actions_art.png")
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

static func loot(h,id,p,w):
	if id==15:
		glyph(h,6,p,w)
		return
	if relics==null:relics=cutouts(ITEMS)
	var cell=relics.get_size()/4.
	h.draw_texture_rect_region(relics,Rect2(p-Vector2.ONE*w*.5,Vector2.ONE*w),Rect2(Vector2(id%4,id/4)*cell+Vector2.ONE*2,cell-Vector2.ONE*4))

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

static func stats(h,r,x,y):
	for pair in [[0,r.hp,0],[2,r.armor,103],[6,r.coins,188],[1,r.rest,274]]:
		var pos=Vector2(x+pair[2],y)
		glyph(h,pair[0],pos,41)
		K.label(h,str(pair[1]),pos.x+27,pos.y+9,58,23,K.CREAM,false,true)

static func camp_button(h,op,title,cost,p,id,enabled=true):
	var r=Rect2(p-Vector2(153,46),Vector2(306,92))
	var key="cup:"+op
	var hot=r.has_point(h.mouse) or h.keyboard_id==key
	h.buttons[key]=r
	var tint=INKS[id] if enabled else K.QUIET
	K.field(h,r,false,hot,h.pressing(key))
	K.edge(h,r,tint if hot else K.BRASS,14,2.)
	h.draw_circle(p-Vector2(104,0),38,K.NAVY)
	glyph(h,id,p-Vector2(104,0),70 if hot else 63)
	K.label(h,title,p.x-52,p.y-5,190,23,tint,false,true)
	label(h,cost,p.x-52,p.y+28,188,19,K.CREAM)

func tap(h,key,rect):
	if rect.size.x<=0:return
	var op=key.get_slice(":",1)
	var id=IDS.get(op,{"rest":1,"branch":1,"buy":6,"store":6,"path":5,"effects":3,"deck":4,"take":6}.get(op,-1))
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

extends RefCounted
## A second, removable impression below the printed cost. The upper right
## belongs to the profession crest, and the centre to the rarity gem.
const M=preload("res://src/ui/ornaments.gd")

const Icons=preload("res://src/ui/festival_icons.gd")
const Light=preload("res://src/ui/festival_chest.gd")
const SEAL_AT=Vector2(.11,.365)
const IMPACT=.64
const RETURN=1.46
const END=1.86
const F=preload("res://data/festival.gd")
const Enchants=F.Enchant
const STAMPS=["plume","glass","salve","vow","lion","clan","coal","torchpot","dust","sand","stone","rivet","anchor"]

# Temporary preparation can coexist with a ritual or a permanent imprint.
static func describe(base,tag):
	var text=base
	var mod_id=tag.get("mod",0)
	if tag.has("rite"):text=F.extra(tag)
	elif mod_id or tag.get("echo",false):
		var prefix="**附魔-"+F.BRANCH[mod_id]+"：**" if mod_id else ""
		text+=("\n" if text else "")+prefix+F.extra(tag)
	if tag.get("prepared",false):
		text+=("\n" if text else "")+"**附魔-备战：**进入本战起手，可换掉。"
	return text

# Temporary preparation and special card carriers have no enchantment grade.
static func tint(id):
	if id in Enchants.GRADES:return Color(F.DB.TINT[Enchants.GRADES[id]])
	return {0:M.TEAL,3:Color("bf85ff"),4:Color("76ead3")}.get(id,Color.WHITE)

static func label_tint(label,fallback):
	if not label.begins_with("附魔-"):return fallback
	var name=label.trim_prefix("附魔-").trim_suffix("：")
	if name=="备战":return tint(0)
	var id=Enchants.NAMES.find(name)
	return tint(id) if id in Enchants.GRADES else fallback

# A single cached, mipmapped coin per tint. The two opposed bevels reflect a
# cool key light and a warm lower rim, even when the seal is only 24 px wide.
const DIAMETER=160
static var coins={}
static func coin(ink):
	if coins.has(ink):return coins[ink]
	var image=Image.create(DIAMETER,DIAMETER,false,Image.FORMAT_RGBA8)
	var radius=DIAMETER*.5
	var enamel=Color("102137").lerp(ink,.24)
	var metal=Color("ffd276").lerp(ink,.26)
	for y in DIAMETER:
		for x in DIAMETER:
			var v=(Vector2(x+.5,y+.5)-Vector2.ONE*radius)/radius
			var d=v.length()
			if d>1.:continue
			var c=enamel
			if d<.76:
				var reflection=maxf(0.,1.-v.distance_to(Vector2(.16,.76)))
				c=c.lerp(ink,.15*(1.-d)+.32*reflection)
			else:
				var n=v/d
				var light=n.dot(Vector2(-.45,-.893))
				var glint=pow(absf(light),22.)
				var shine=clampf(.34+.23*light+.78*glint+.18*n.y+.26*pow(absf(n.x),12.),0.,1.)
				var bevel=metal.darkened(.63).lerp(metal.lightened(.82),shine)
				if d<.79:c=ink.lightened(.4)
				elif d<.82:c=enamel.darkened(.22)
				elif d<.86:c=metal.lerp(Color("985428"),shine)
				elif d<.94:c=bevel
				elif d<.98:c=metal.lightened(.22+.64*glint)
				else:c=ink.darkened(.33)
			c.a=clampf((1.-d)*radius,0.,1.)
			image.set_pixel(x,y,c)
	image.generate_mipmaps()
	coins[ink]=ImageTexture.create_from_image(image)
	return coins[ink]

static func bezel(h,id,p,r,focus):
	var ink=tint(id)
	var rank=Enchants.GRADES.get(id,-1)
	if rank>=0:
		var moving=focus and not h.m.profile.reduced_motion and h.m.profile.flash>0
		var time=h.rules.elapsed+id*.59 if moving else 0.
		var pulse=sin(time*2.2)*.07 if moving and rank>0 else 0.
		var span=Vector2.ONE*r*(1.95 if focus else 1.60)
		var strength=(.53 if focus else .34)+rank*.055+pulse
		h.draw_texture_rect(h.shadow_map,Rect2(p-span,span*2.),false,Color(ink,strength))
		if rank==4:h.draw_arc(p,r*1.12,0.,TAU,64,Color(ink,.47+pulse),maxf(1.,r*.024),true)
		if moving and rank>=2:
			var half=Vector2.ONE*r*1.18
			M.rarity_light(h,Rect2(p-half,half*2.),rank,ink,time,true,true,true)
	var extent=Vector2.ONE*r
	h.draw_texture_rect(coin(ink),Rect2(p-extent,extent*2.),false)
	h.draw_arc(p,r*.99,0.,TAU,48,Color(ink,.86),maxf(1.,r*.026),true)

static func preparation_seal(h,p,r):
	bezel(h,0,p,r,false)
	Icons.glyph(h,Icons.IDS.armor,p,r*1.54)

static func rune(h,mod_id,p,r,focus=false):
	if mod_id<1 or mod_id>=Enchants.NAMES.size() or r<3.:return
	var color=tint(mod_id)
	bezel(h,mod_id,p,r,focus)
	match mod_id:
		1:h.badge_sprite(12,p,r*.68/16.)
		2:
			var pts=PackedVector2Array()
			for v in [Vector2(.12,-.71),Vector2(-.52,.08),Vector2(-.08,.08),Vector2(-.22,.71),Vector2(.52,-.15),Vector2(.07,-.15)]:
				pts.append(p+v*r)
			h.draw_colored_polygon(pts,Color("fff5ac"))
			h.draw_line(pts[0],pts[1],Color.WHITE,1.4)
		3,4:
			h.jewel(p,r*.69,color)
			h.jewel(p,r*.38,M.LIGHT)
		18,19,20,21,22,23:Icons.Sigil.draw(h,["thirst","dusk","fetters","lament","wither","abyss"][mod_id-18],p,r*1.65)
		_:Icons.treasure(h,STAMPS[mod_id-5],p,r*1.49)

static func stamp(h,face,mod_id,scale=1.,focus=false):
	if mod_id<1 or mod_id>=Enchants.NAMES.size() or scale<.05:return
	var r=clampf(face.size.x*.121,14.,28.)*scale
	var p=face.position+face.size*SEAL_AT
	var color=tint(mod_id)
	var path=PackedVector2Array([p+Vector2(-.75,0)*r,p+Vector2(.75,0)*r,p+Vector2(.75,1.56)*r,p+Vector2(0,1.22)*r,p+Vector2(-.75,1.56)*r])
	h.draw_colored_polygon(path,color.darkened(.31))
	h.draw_polyline(path,color.lightened(.36),1.4,true)
	rune(h,mod_id,p,r,focus)

# Wind up over the actual stamp socket, strike once, then carry the card to the deck.
static func imprint(h,a,t,deck,reduced):
	if t<0.:return false
	reduced=reduced or h.m.profile.flash<=0
	if t>=(1.12 if reduced else END):return true
	var face=Rect2(-144,-192,288,384)
	var center=Vector2(800,430)
	var ink=tint(a.mod)
	var elapsed=t-IMPACT
	var hit=reduced or elapsed>=0.
	if not reduced and not a.has("charging"):
		a.charging=true
		h.m.sound.fx("magic",-7.,1.15)
	if hit and not a.has("struck"):
		a.struck=true
		h.m.sound.fx("clasp",-1.,.84)
	var rise=1. if reduced else smoothstep(0.,.32,t)
	var leave=0. if reduced else smoothstep(RETURN,END,t)
	var alpha=rise*(1.-leave)
	var recoil=0. if reduced or not hit else sin(elapsed*33.)*exp(-12.*elapsed)
	var flash=0. if reduced or not hit else exp(-8.*elapsed)
	var size=(rise+.12*sin(PI*rise)-.16*recoil)*(1.-leave)
	var pos=center.lerp(deck,leave)+Vector2(0,100.*(1.-rise)+17.*recoil-58.*sin(PI*leave))
	h.draw_rect(Rect2(0,0,1600,900),Color(Color("060b20"),.79*alpha))
	Light.haze(h,center,Vector2(482,455),ink,.58*alpha)
	if not reduced:
		for j in 16:
			var dir=Vector2.from_angle(j*TAU/16.+t*.14)
			Light.ray(h,center,center+dir*(320.+78.*sin(j*7.)+145.*flash),26.,ink,.32*alpha+flash*.55)
	if size>.008:
		h.transform_card(pos,.12*(rise-1.)+.19*leave,Vector2.ONE*size)
		h.full_card(a.card,face,true,1.,true)
		if hit:stamp(h,face,a.mod,1.,not reduced)
		h.transform_card()
	if reduced:return false
	var socket=center+face.size*(SEAL_AT-Vector2(.5,.5))
	if not hit:
		charge(h,a.mod,socket,t,ink)
	elif elapsed<.8:
		burst(h,socket,elapsed,ink,flash)
		var sweep=smoothstep(.05,.63,elapsed)
		var band=Rect2(center+face.position+Vector2(0,290*sweep),Vector2(288,94))
		h.draw_texture_rect(h.gleam,band,false,Color(ink.lightened(.7),.82*sin(PI*sweep)))
	elif leave>0.:
		Light.star(h,deck,24.*sin(PI*leave),M.LIGHT,sin(PI*leave))
	return false

static func charge(h,id,socket,t,ink):
	var u=smoothstep(.16,.41,t)
	if u<.01:return
	var drop=pow(smoothstep(.38,IMPACT,t),3.)
	var p=socket+Vector2(-100,-95)*(1.-drop)
	var r=lerpf(78.*u,28.,drop)
	Light.haze(h,p,Vector2.ONE*r*2.5,ink,.94)
	for j in 8:
		var angle=TAU*j/8.+t*2.2
		h.draw_arc(p,r*1.29,angle,angle+.58,12,Color(M.LIGHT,u),2.,true)
		Light.star(h,p+Vector2.from_angle(angle-.1)*r*1.29,r*.13,ink.lightened(.6),u)
	rune(h,id,p,r,true)

static func burst(h,p,t,ink,flash):
	var u=t/.8
	var wave=1.-pow(1.-u,4.)
	Light.haze(h,p,Vector2(450,112),M.LIGHT,flash)
	Light.haze(h,p,Vector2.ONE*190,ink.lightened(.6),flash)
	Light.star(h,p,112.*flash,M.LIGHT,flash)
	for j in 12:
		var angle=j*TAU/12.+u*.46
		h.draw_arc(p,36.+228.*wave,angle,angle+.46,16,Color(ink.lightened(.55),1.-wave),5.-4.*wave,true)
	var travel=1.-pow(1.-u,2.6)
	for j in 48:
		var d=Vector2.from_angle(j*2.4)
		var end=p+d*(31.+travel*(95.+(j*97)%279))+Vector2.DOWN*u*u*123.
		var c=ink.lightened(.44) if j%3 else M.LIGHT
		h.draw_line(end-d*(3.+35.*(1.-wave)),end,Color(c,1.-u),1.+j%3,true)
		if j%3==0:Light.star(h,end,(6.+j%7)*(1.-u),M.LIGHT,1.-u)

static func face_tag(h,face,tag,actual=-1,focus=false):
	stamp(h,face,tag.get("mod",0),1.,focus)
	if tag.get("prepared",false):
		var x=.89 if tag.get("mod",0) else .11
		preparation_seal(h,face.position+face.size*Vector2(x,.365),clampf(face.size.x*.121,14.,28.))
	if tag.has("rite"):
		var name=Icons.Sigil.Hex.CARDS[tag.rite][1]
		var area=Rect2(face.position+face.size*Vector2(.02,.675),face.size*Vector2(.96,.147))
		var trim=Rect2(area.position,Vector2(area.size.x,face.size.y*.30))
		h.draw_rect(trim,Color("180e29"))
		h.draw_line(trim.position,trim.position+Vector2(trim.size.x,0),Color("d993f5"),1.6)
		h.jewel(trim.position+Vector2(trim.size.x*.5,0),4.,Color("d993f5"))
		h.mid(name,area.position.x,area.position.y+area.size.y*.72,area.size.x,clampi(int(face.size.x*.13),12,25),Color("ffdab0"),true)
		var rad=clampf(minf(face.size.x*.119,face.size.y*.079),11.5,22.)
		var offset=face.end.y-rad-6.
		h.draw_rect(Rect2(face.position.x+3,offset-rad-2,face.size.x-6,2*rad+5),Color("180e29"))
		var hp=[0,5,3,0,0,5,5,0][tag.rite]
		var atk=[0,2,2,0,0,0,3,0][tag.rite]
		if hp:h.medallion("heart",str(hp),Vector2(face.position.x+rad+7,offset),rad)
		if atk:h.medallion("atk",str(atk),Vector2(face.end.x-rad-7,offset),rad)
		if tag.rite in [0,1,2,6]:h.medallion("range",str(2 if tag.rite==0 else 1),Vector2(face.get_center().x,offset),rad*.94)
		elif not hp:h.mid("禁忌法术",area.position.x,offset+rad*.35,area.size.x,int(rad),Color("f1c1ff"))
	if actual>=0 or tag.has("rite") or tag.get("mod",0) in [5,18,22] or tag.get("echo",false):
		var radius=clampf(minf(face.size.x*.119,face.size.y*.079),11.5,22.)
		h.cost_badge(actual if actual>=0 else Enchants.printed(tag,h.m.profile.saga.run.get("purged",0)),face.position+Vector2.ONE*(radius+5),radius,true)

static func in_hand(h,rect,i,focus=false):
	var p=h.g.players[0]
	if p.has("tags") and i in range(p.tags.size()) and p.tags[i].has("k"):
		var cost=h.g.hand_cost(0,i)
		face_tag(h,rect,p.tags[i],cost if cost!=h.C[p.hand[i]].c else -1,focus)

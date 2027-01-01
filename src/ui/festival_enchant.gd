extends RefCounted
## A second, removable impression below the printed cost. The upper right
## belongs to the profession crest, and the centre to the rarity gem.
const M=preload("res://src/ui/ornaments.gd")
const INKS=[Color.WHITE,Color("53caff"),Color("fcb43d"),Color("bf85ff"),Color("76ead3"),Color("44ecb6"),Color("bd91ff"),Color("73e38b"),Color("f58551"),Color("ffe785"),Color("71ebed"),Color("ff5979"),Color("ff7834"),Color("dd9cff"),Color("78a7ff"),Color("85b1e0"),Color("ffd97a"),Color("ecd589"),Color("ff4177"),Color("b963e9"),Color("a480f7"),Color("d15791"),Color("fdc97e"),Color("d688ff")]

const Icons=preload("res://src/ui/festival_icons.gd")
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

static func preparation_seal(h,p,r):
	h.draw_circle(p,r+2,M.INSET)
	h.draw_circle(p,r+1,M.BRASS)
	h.draw_circle(p,r-1,Color("143c5e"))
	h.draw_arc(p,r*.85,0,TAU,28,Color("76ddff"),1.4,true)
	Icons.glyph(h,Icons.IDS.armor,p,r*1.54)

static func rune(h,mod_id,p,r):
	if mod_id not in range(1,INKS.size()) or r<3.:return
	var color=INKS[mod_id]
	if mod_id in Enchants.RARE:
		h.draw_texture_rect(h.shadow_map,Rect2(p-Vector2.ONE*r*2,Vector2.ONE*r*4),false,Color(color,.63))
	h.draw_circle(p+Vector2(0,2),r+2,M.INSET)
	h.draw_circle(p,r+1,M.BRASS)
	h.draw_circle(p,r-1,color.darkened(.62))
	h.draw_arc(p,r*.97,PI,TAU,18,M.LIGHT,1.6,true)
	h.draw_arc(p,r*.78,0.,TAU,22,color,1.,true)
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

static func stamp(h,face,mod_id,scale=1.):
	if mod_id not in range(1,INKS.size()) or scale<.05:return
	var r=clampf(face.size.x*.121,14.,28.)*scale
	var p=face.position+Vector2(.110*face.size.x,.365*face.size.y)
	var color=INKS[mod_id]
	var path=PackedVector2Array([p+Vector2(-.75,0)*r,p+Vector2(.75,0)*r,p+Vector2(.75,1.56)*r,p+Vector2(0,1.22)*r,p+Vector2(-.75,1.56)*r])
	h.draw_colored_polygon(path,color.darkened(.53))
	h.draw_polyline(path,M.BRASS,1.4,true)
	rune(h,mod_id,p,r)

static func face_tag(h,face,tag,actual=-1):
	stamp(h,face,tag.get("mod",0))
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

static func in_hand(h,rect,i):
	var p=h.g.players[0]
	if p.has("tags") and i in range(p.tags.size()) and p.tags[i].has("k"):
		var cost=h.g.hand_cost(0,i)
		face_tag(h,rect,p.tags[i],cost if cost!=h.C[p.hand[i]].c else -1)

extends RefCounted
## A second, removable impression below the printed cost. The upper right
## belongs to the profession crest, and the centre to the rarity gem.
const M=preload("res://src/ui/ornaments.gd")
const INKS=[Color.WHITE,Color("53caff"),Color("fcb43d"),Color("bf85ff"),Color("76ead3"),Color("44ecb6"),Color("bd91ff"),Color("73e38b"),Color("f58551"),Color("ffe785"),Color("71ebed"),Color("ff5979"),Color("ff7834"),Color("dd9cff"),Color("78a7ff"),Color("85b1e0"),Color("ffd97a"),Color("ecd589")]

const Icons=preload("res://src/ui/festival_icons.gd")
const Enchants=preload("res://data/festival_enchants.gd")
const STAMPS=["plume","glass","salve","vow","lion","clan","coal","torchpot","dust","sand","stone","rivet","anchor"]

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

static func face_tag(h,face,tag):
	stamp(h,face,tag.get("mod",0))
	if tag.get("mod",0)==5 or tag.get("echo",false):
		var radius=clampf(minf(face.size.x*.119,face.size.y*.079),11.5,22.)
		h.cost_badge(Enchants.cost(tag.k,tag),face.position+Vector2.ONE*(radius+5),radius,true)

static func in_hand(h,rect,i):
	var p=h.g.players[0]
	if p.has("tags") and i in range(p.tags.size()):face_tag(h,rect,p.tags[i])

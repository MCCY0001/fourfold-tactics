extends RefCounted
## Reward categories only. Never roll an offer to fill the map preview.
const R=preload("res://src/app/festival_run.gd")
const K=preload("res://src/ui/command_theme.gd")
const Icons=preload("res://src/ui/festival_icons.gd")
const H=preload("res://data/heroes.gd")
const WORLD=preload("res://assets/festival/world_art.png")
const EXTRA={
	"pair":["pair","train"], "basic":["blessing"], "treasure":["treasure"],
	"advanced":["choice"], "legend":["choice"], "fusion":["treasure"],
	"trial":["legacy"], "foreign":[], "train":["train"]
}
const TIPS={
	"cards":"从三组卡牌中选一组", "foreign":"可选其他英雄的卡牌",
	"pair":"牌包附带宝物", "blessing":"选择一件宝物",
	"treasure":"选择一件宝物", "choice":"选择一件宝物",
	"legacy":"从传承牌或宝物中选一项", "train":"额外附魔一次",
	"crown":"赢得本届大典冠军"
}
var picked=""
var until=0.

static func prizes(kind):
	if kind=="final":return ["crown"]
	return ["merit","foreign" if kind=="foreign" else "cards"]+EXTRA[kind]

static func heading(h,label,p):
	h.wings(p,69,109,K.BRASS)
	K.label(h,label,p.x-64,p.y+8,128,24,K.GOLD,true,true)

static func hazard(h,r,enabled):
	var rect=Rect2(912,78,171,78)
	var id="cup:hazard:"+str(r.choice)
	if enabled:h.buttons[id]=rect
	var hot=enabled and (rect.has_point(h.mouse) or h.keyboard_id==id)
	var down=enabled and h.pressing(id)
	var p=rect.get_center()+Vector2(0,3 if down else 0)
	var badge=Rect2(p-Vector2(34,22),Vector2(119,44))
	K.Metal.cut(h,badge,12,K.GOLD if hot or r.challenge else K.BRASS)
	K.Metal.cut(h,badge.grow(-2),10,Color("912829") if r.challenge else Color("341d2a"))
	Icons.emblem(h,Icons.HAZARD,p-Vector2(46,0),71,r.challenge or hot)
	if r.challenge:K.check_seal(h,p-Vector2(70,-22),12.)
	Icons.glyph(h,6,p+Vector2(13,0),41)
	K.label(h,"+"+str(R.CHALLENGE_MERIT),p.x+32,p.y+10,44,29,K.GOLD,true,true)
	return rect

static func hazard_detail(h,r):
	var text=R.F.Hex.BAN.values()[r.route[r.choice].realm]
	var tone=K.TEAL if r.challenge else K.GOLD
	K.panel(h,Rect2(480,172,604,91),tone)
	K.label(h,"禁制挑战  ·  "+text.get_slice(" · ",0),500,207,564,21,tone,false,true)
	K.label(h,text.get_slice(" · ",1),500,241,564,21,K.CREAM)

static func stats(h,r,p,space):
	var rank=R.tier(r)
	h.medallion("heart",R.Rules.enemy_hp(rank),p-Vector2(space,0),27.,{},h.RED)
	h.medallion("shield",R.Rules.enemy_armor(rank),p+Vector2(space,0),27.,{},h.RED)

static func extra(h,p):
	var rect=Rect2(p-Vector2(91,24),Vector2(182,48))
	K.Metal.cut(h,rect,12,K.GOLD)
	K.Metal.cut(h,rect.grow(-2),10,Color("822328"))
	Icons.glyph(h,6,p-Vector2(15,0),42)
	Icons.emblem(h,Icons.HAZARD,p-Vector2(59,0),36)
	K.label(h,"+"+str(R.CHALLENGE_MERIT),p.x+12,p.y+10,58,29,K.GOLD,true,true)

static func icon(h,id,p,merit):
	match id:
		"merit":
			Icons.glyph(h,6,p,75)
			K.badge(h,Rect2(p+Vector2(3,13),Vector2(45,29)),"+"+str(merit),K.GOLD,21)
		"cards","foreign":
			for i in [-1,1,0]:
				h.draw_set_transform(p+Vector2(i*14,abs(i)*4),i*.25,Vector2.ONE*.42)
				h.m.feedback.card_back(h,h.BLUE if id=="cards" else Color("d688ff"))
			h.transform_card()
		"blessing","choice":Icons.loot(h,12,p,73)
		"train":Icons.glyph(h,4,p,77)
		"pair":
			Icons.glyph(h,5,p-Vector2(12,10),62)
			Icons.loot(h,12,p+Vector2(13,12),52)
		"legacy":Icons.loot(h,10,p,75)
		"treasure":Icons.loot(h,12,p,73)
		"crown":Icons.loot(h,14,p,96)

func rewards(h,r,kind,origin,interactive=true):
	var items=prizes(kind)
	var merit=R.base_merit(r,kind)
	var step=mini(116,380/items.size())
	var detail=picked if h.m.tick<until and picked in items else ""
	for i in items.size():
		var id=items[i]
		var p=origin+Vector2((i-(items.size()-1)*.5)*step,0)
		var rect=Rect2(p-Vector2(45,45),Vector2(90,90))
		var key="cup:prize:"+id
		if interactive:
			h.buttons[key]=rect
			if (not h.m.handheld and rect.has_point(h.mouse)) or h.keyboard_id==key:detail=id
		if detail==id:K.Metal.cut(h,rect,13,K.HOVER)
		icon(h,id,p,merit)
	if interactive and detail!="":
		var text="获得 %d 战勋"%merit if detail=="merit" else TIPS[detail]
		K.badge(h,Rect2(origin-Vector2(183,104),Vector2(366,44)),text,K.CREAM,21)

static func scenery(realm,target):
	var cell=WORLD.get_size()/Vector2(4,2)
	var size=target*minf(cell.x/target.x,cell.y/target.y)
	# Most landmarks sit in the upper half. Frame the horns of the drum
	# and the top of the moon gate above the lower gradient.
	var anchor=[.09,.03,.015,.012,.007,.012,.145,.21][realm]
	var start=Vector2(realm%4,realm/4)*cell+(cell-size)*Vector2(.5,anchor)
	return Rect2(start,size)

func show(h,r,node,challenged):
	var banner=Rect2(1132,140,417,212)
	var source=scenery(node.realm,banner.size)
	h.draw_texture_rect_region(WORLD,banner,source,Color(.76,.81,.88))
	h.wash(banner,Color("0b1c2c05"),Color("0b1c2c"),true)
	Icons.portrait(h,node.rival,Vector2(1340,239),73.)
	var name=H.ALL[node.rival].name
	K.label(h,name,1254,358,172,32,K.CREAM,true,true)
	stats(h,r,Vector2(1340,341),126)
	heading(h,"战斗目标",Vector2(1340,422))
	var goal="在 6 次行动内击败敌方英雄。" if r.trial else "保全生命，击败敌方英雄。"
	K.label(h,goal,1148,480,384,25,K.CREAM,true)
	heading(h,"胜利奖励",Vector2(1340,554))
	rewards(h,r,R.S.upcoming(r),Vector2(1340,629 if challenged else 642))
	if challenged:extra(h,Vector2(1340,711))

func victory(h,r,offset=0):
	var f=r.fights.back()
	var title="试炼成功" if r.trial else "正赛第 %d 胜"%r.stage
	K.label(h,title,1150,214+offset,380,35,K.GOLD,true,true)
	var change=int(f.hp)-int(f.start)
	var ink=Color("ff7676") if change<0 else (Color("6ee998") if change>0 else K.SUB)
	h.badge_sprite(10,Vector2(1308,272+offset),1.15)
	K.label(h,"%+d"%change if change else "0",1335,283+offset,74,31,ink,true,true)
	heading(h,"胜利奖励",Vector2(1340,346+offset))
	rewards(h,r,R.S.bonus(r),Vector2(1340,424+offset),offset==0)
	if not r.trial and R.F.Hex.BAN.keys()[f.realm] in f.get("conditions",[]):
		extra(h,Vector2(1340,511+offset))

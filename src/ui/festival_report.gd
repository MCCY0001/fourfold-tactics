extends RefCounted
## One read-only build for both the final result and an archived edition.
const R=preload("res://src/app/festival_run.gd")
const F=R.F
const K=preload("res://src/ui/command_theme.gd")
const Icons=preload("res://src/ui/festival_icons.gd")
const LABELS=["宝物","祝福","诅咒","卡组"]
const CAPACITY=[10,10,10,15]
var pages=[0,0,0,0]
var pinned=""
var popup=Rect2()

func reset():
	pages.fill(0)
	pinned=""

func close():
	if pinned=="":return false
	pinned=""
	return true

static func groups(r):
	var cards={}
	for c in R.active(r):
		var key=[c.k,c.mod,c.get("rite",-1),c.get("echo",false)]
		if not cards.has(key):cards[key]={"card":c,"count":0}
		cards[key].count+=1
	# Before equipment slots existed, relics were saved with blessings.
	var relics=r.get("relics",r.get("slots",[])).duplicate()
	var signs=[]
	for id in r.signs:
		if id in F.RELICS:
			if id not in relics:relics.append(id)
		else:signs.append(id)
	return [relics,signs,r.curses,cards.values()]

func show(h,stage,r):
	var lists=groups(r)
	popup=Rect2()
	var hovered=""
	for group in lists.size():
		var items=lists[group]
		var n=items.size() if group!=3 else R.active(r).size()
		var y=293+73*group
		K.label(h,LABELS[group]+"  "+str(n),469,y+8,146,23,K.GOLD,false,true)
		h.draw_line(Vector2(463,y-36),Vector2(1504,y-36),Color(K.LINE,.56))
		if n==0:K.label(h,"—",630,y+6,50,22,K.QUIET)
		var capacity=CAPACITY[group]
		var total=ceili(float(items.size())/capacity)
		var start=pages[group]*capacity
		K.pager(h,Rect2(1305,y-24,196,48),pages[group],total,"cup:report_prev:"+str(group),"cup:report_next:"+str(group))
		for i in range(start,mini(items.size(),start+capacity)):
			var slot=i-start
			var id="cup:summary:%d:%d"%[group,i]
			var box=Rect2(613+slot*68,y-32,64,64)
			if group==3:box=Rect2(463+210*(slot%5),545+57*(slot/5),204,53)
			h.buttons[id]=box
			var hot=box.has_point(h.mouse) and not h.m.handheld
			if hot or h.keyboard_id==id:hovered=id
			if hovered==id or pinned==id:
				K.Metal.cut(h,box,8,K.CHOSEN)
				K.edge(h,box,K.TEAL,9)
			var item=items[i]
			if group==3:
				card_tile(h,item,box)
			else: symbol(h,stage,r,group,item,box)
	var ready=h.rules.ready([] if hovered=="" else ["report",r.year,hovered],h.m.tick)
	var key=pinned if pinned!="" else (hovered if ready else "")
	if key!="" and h.buttons.has(key):
		var group=int(key.get_slice(":",2))
		var item=lists[group][int(key.get_slice(":",3))]
		popup=detail(h,stage,r,group,item,h.buttons[key])

static func symbol(h,stage,r,group,item,box):
	var size=box.size.x-4
	if group==2:
		Icons.Sigil.draw(h,item,box.get_center(),size)
	elif group==1 and item in R.Prayers.CAMP:
		Icons.glyph(h,[1,2,0,4][R.Prayers.CAMP.find(item)],box.get_center(),size)
	else:
		stage.emblem(h,item,box.get_center(),size)
		if group==0 and item in r.get("slots",[]):K.check_seal(h,box.end-Vector2(9,10),9)

static func card_tile(h,item,box):
	var c=item.card
	var face=Rect2(box.position+Vector2(4,3),Vector2(49,47))
	h.source_art(c.k,face,1.)
	K.edge(h,face,K.BRASS,8.,1.)
	if c.mod:h.Enchant.rune(h,c.mod,face.position+Vector2(5,6),12)
	var name=F.title(c) if c.has("rite") or c.mod in [3,4] else F.DB.CARDS[c.k].n
	K.label(h,name,box.position.x+65,box.position.y+34,128,20,K.CREAM)
	if item.count>1:
		K.badge(h,Rect2(face.end-Vector2(30,17),Vector2(36,23)),"×"+str(item.count),K.GOLD,17)

static func detail(h,stage,r,group,item,box):
	var title=""
	var body=""
	if group==3:
		var c=item.card
		title=F.title(c)+"   ·   %d 费"%F.Enchant.printed(c,r.get("purged",0))
		body=F.extra(c) if c.has("rite") or c.mod==4 else F.DB.mechanic(c.k)
		if c.mod and c.mod!=4 and not c.has("rite"):body+="  "+F.extra(c)
	elif group==2:
		var text=F.Hex.text(item,r.get("terms",{}),F.CURSES)
		title=text.get_slice(" · ",0)
		body=text.trim_prefix(title+" · ")
	else:
		title=F.SIGNS[item][0]
		if group==0:title+="   ·   "+("已装备" if item in r.get("slots",[]) else "背包")
		body=stage.description(item,r)
	var height=82+mini(5,h.rules.lines(body,406,20).size())*25
	var x=clampf(box.get_center().x-225,435,1080)
	var y=box.end.y+9 if box.get_center().y<460 else box.position.y-height-9
	K.panel(h,Rect2(x,y,450,height),K.TEAL)
	K.label(h,title,x+22,y+38,406,23,K.GOLD,false,true)
	h.rules.draw(h,body,Rect2(x+22,y+55,406,height-77),20)
	return Rect2(x,y,450,height)

extends RefCounted
## One read-only build for both the final result and an archived edition.
const R=preload("res://src/app/festival_run.gd")
const F=R.F
const K=preload("res://src/ui/command_theme.gd")
const Icons=preload("res://src/ui/festival_icons.gd")
const LABELS=["宝物","卡牌"]
const CAPACITY=20
var pages=[0,0]
var pinned=""
var popup=Rect2()
var shown=""

func reset():
	pages.fill(0)
	close()

func close():
	var was_pinned=pinned!=""
	pinned=""
	shown=""
	popup=Rect2()
	return was_pinned

static func groups(r):
	var cards={}
	for c in R.active(r):
		c=F.Enchant.with_preparation(c,r.get("prepared",-1))
		var key=[c.k,c.mod,c.get("rite",-1),c.get("echo",false),c.get("prepared",false)]
		if not cards.has(key):cards[key]={"card":c,"count":0}
		cards[key].count+=1
	return [F.inventory(r).values(),cards.values()]

func show(h,r):
	var lists=groups(r)
	var hovered=""
	for group in lists.size():
		var items=lists[group]
		var n=items.size() if group!=1 else R.active(r).size()
		var y=293+146*group
		K.label(h,LABELS[group]+"  "+str(n),469,y+8,146,23,K.GOLD,false,true)
		h.draw_line(Vector2(463,y-36),Vector2(1504,y-36),Color(K.LINE,.56))
		if n==0:K.label(h,"—",630,y+6,50,22,K.QUIET)
		var capacity=CAPACITY
		var total=ceili(float(items.size())/capacity)
		var start=pages[group]*capacity
		K.pager(h,Rect2(1305,y-24,196,48),pages[group],total,"cup:report_prev:"+str(group),"cup:report_next:"+str(group))
		for i in range(start,mini(items.size(),start+capacity)):
			var slot=i-start
			var id="cup:summary:%d:%d"%[group,i]
			var box=Rect2(613+(slot%10)*68,y-32+70*(slot/10),64,64)
			if group==1:box=Rect2(463+210*(slot%5),471+57*(slot/5),204,53)
			h.buttons[id]=box
			var hot=box.has_point(h.mouse) and not h.m.handheld
			if hot or h.keyboard_id==id:hovered=id
			if hovered==id or pinned==id:
				K.Metal.cut(h,box,8,K.CHOSEN)
				K.edge(h,box,K.TEAL,9)
			var item=items[i]
			if group==1:
				card_tile(h,item,box)
			else:Icons.holding(h,item,box.get_center(),60)
	inspect_item(h,r,lists,hovered,"report",r.year)

func inspect_item(h,r,lists,hovered,source,record):
	# Cover the nine-pixel gap so the pointer can reach a highlighted word.
	if shown in h.buttons and not h.m.handheld and popup.grow(10).has_point(h.mouse):
		hovered=shown
	var ready=h.rules.ready([] if hovered=="" else [source,record,hovered],h.m.tick)
	shown=pinned if pinned!="" else (hovered if ready else "")
	popup=Rect2()
	if shown in h.buttons:
		var group=int(shown.get_slice(":",2))
		var item=lists[group][int(shown.get_slice(":",3))]
		popup=detail(h,r,group,item,h.buttons[shown])

static func card_tile(h,item,box):
	var c=item.card
	var face=Rect2(box.position+Vector2(4,3),Vector2(49,47))
	h.source_art(c.k,face,1.)
	K.edge(h,face,K.BRASS,8.,1.)
	if c.mod:h.Enchant.rune(h,c.mod,face.position+Vector2(5,6),12)
	if c.get("prepared",false):h.Enchant.preparation_seal(h,face.position+Vector2(43,6),12)
	var name=F.title(c) if c.has("rite") or c.mod in [3,4] else F.DB.CARDS[c.k].n
	K.label(h,name,box.position.x+65,box.position.y+34,128,20,K.CREAM)
	if item.count>1:
		K.badge(h,Rect2(face.end-Vector2(30,17),Vector2(36,23)),"×"+str(item.count),K.GOLD,17)

static func detail(h,r,group,item,box,min_x=435):
	var title=""
	var body=""
	var price=""
	if group==1:
		var c=item.card
		var name=F.DB.CARDS[c.k].n if c.mod in F.Enchant.GRADES else F.title(c)
		title=name+"   ·   %d 费"%F.Enchant.printed(c,r.get("purged",0))
		body=h.Enchant.describe(F.DB.full_rule(c.k),c)
	else:
		title=item.name
		body=h.rules.effect_text(item.gain)
		price=h.rules.effect_text(item.loss)
	var main_height=h.rules.lines(body,406,20).size()*25 if body else 0
	var loss_height=h.rules.lines(price,406,20).size()*25 if price else 0
	var height=82+main_height+loss_height+8*int(main_height>0 and loss_height>0)
	var x=clampf(box.get_center().x-225,min_x,1080)
	var y=box.end.y+9 if box.get_center().y<460 else box.position.y-height-9
	K.panel(h,Rect2(x,y,450,height),K.DANGER if price else K.TEAL)
	K.label(h,title,x+22,y+38,406,23,K.GOLD,false,true)
	var tip={}
	if body:h.rules.draw(h,body,Rect2(x+22,y+55,406,main_height),20,true,false,K.SUCCESS if group==0 else null,tip)
	if price:h.rules.draw(h,price,Rect2(x+22,y+height-loss_height-27,406,loss_height),20,true,false,K.DANGER,tip)
	h.rules.effect_note(h,tip)
	return Rect2(x,y,450,height)

extends RefCounted
const Path=preload("res://src/app/hero_path.gd")
const K=preload("res://src/ui/command_theme.gd")
const Forge=Path.Forge

# A player who pinned a method is usually trying to reproduce it. Explain
# the first missing piece before surfacing a different experiment.
static func focus(m,forge):
	if m.tryout==null:return []
	var s=m.tryout.style(m)
	var name=s.get("signature","")
	if not name or name not in s.plays:return []
	if name in forge.links:return ["招牌战术",name]
	var pair=s.plays[name]
	if pair.only:return []
	var missing=[]
	for k in pair.cards:
		if not m.tryout.counts[k]:return []
		if k not in forge.drawn:missing.append(k)
	if missing:return [name,"未抽到"+Path.D.CARDS[missing[0]].n]
	for k in pair.cards:
		if k not in m.tryout.played:return [name,Path.D.CARDS[k].n+"未出场"]
	if name=="临时甲增伤":
		match forge.plated.get(111,0):
			0:return [name,"破城机未获得临时甲"]
			1:return [name,"临时甲未用于进攻"]
			2:return [name,"耗甲未增加伤害"]
	if pair.cards.size()>=2:return [name,"牌已打出，未连上"]
	return []

static func lead(m,items):
	if m.journey.save_failed or not m.g.research:return items[0] if items else ["",""]
	var forge=m.g.research.forge
	var aim=focus(m,forge)
	for category in ["荣誉达成","变招","复现","掌握","发现"]:
		for row in m.journey.summary:
			if row.begins_with(category+" · "):
				var name=row.get_slice(" · ",1).get_slice("   ",0)
				if category in ["掌握","发现"] and forge.hint()>=0 and not aim:break
				return [category,name]
	if aim:return aim
	var hint=forge.hint()
	if hint>=0: return ["战术灵感",Forge.HINTS[hint][0]]
	if items and items[0][0]!="运用":return items[0]
	return ["本局战术","%d 项"%m.g.research.totals.size()] if forge.links else ["本局战术","暂无新发现"]

static func review(h,items,lead):
	var forge=h.m.g.research.forge
	var hint=forge.hint() if lead[0]=="战术灵感" else -1
	var y=286
	var name=lead[1]
	var aim=focus(h.m,forge)
	if aim and aim==lead and name not in forge.links:
		var play=h.m.tryout.style(h.m).plays[lead[0]]
		K.field(h,Rect2(344,228,911,120),false,false)
		for j in mini(2,play.cards.size()):
			h.art(play.cards[j],Rect2(366+j*87,248,77,77))
		K.label(h,lead[0]+" · "+name,556,279,672,24,K.GOLD)
		var tip=Path.T.BOOK[1][play.id][3]
		if lead[0]=="临时甲增伤":tip="给破城机身旁的建筑上护板，当回合耗甲进攻。"
		K.label(h,tip,556,318,680,21,K.CREAM)
		y=407
	elif name in forge.links:
		var entry=forge.links[name]
		K.field(h,Rect2(344,228,911,120),false,false)
		for j in mini(2,entry.cards.size()):
			h.art(entry.cards[j],Rect2(366+j*87,248,77,77))
		K.label(h,lead[0]+" · "+name,556,279,672,24,K.GOLD)
		var detail=Path.T.BOOK[1][entry.id][3]
		if entry.id==8:detail="主动耗甲，本局额外造成 %d 点伤害"%forge.damage_gain.get(name,0)
		if entry.only:detail+="  ·  仅巡礼"
		K.label(h,detail,556,318,676,21,K.CREAM)
		items=items.filter(func(row):return row[0]!=lead[0] and row[0]!="运用")
		y=407
	elif hint>=0:
		var clue=Forge.HINTS[hint]
		K.field(h,Rect2(344,228,911,120),false,false)
		for k in clue[2].size():
			h.art(clue[2][k],Rect2(366+k*87,248,77,77))
		K.label(h,clue[0],556,279,672,24,K.GOLD)
		K.label(h,clue[1],556,318,672,21,K.CREAM)
		y=407
	for row in items.slice(0,2 if y==407 else 3):
		K.label(h,row[0].left(4),356,y,116,21,K.TEAL)
		K.label(h,row[1],489,y,747,24,K.CREAM)
		y+=69
	if not items and y==286: K.label(h,lead[1] if lead[1] else "本局暂无新战术",350,315,889,24,K.SUB,true)

static func signature(h,road,s):
	var options=Forge.signatures(s)
	var name=s.get("signature","")
	if not name and not options and not s.has("core"):return false
	if road.sign_page>=0 and options:
		var n=road.sign_page
		road.line(h,"选择招牌",768,341,260,23,K.GOLD)
		road.button(h,"sign_back","收起",1102,300,146)
		for i in mini(3,options.size()-n):
			road.button(h,"signature:"+str(i+n),options[i+n],768+244*i,383,227,name==options[i+n],true,false,72)
		if options.size()>3:road.button(h,"sign_next","下一组",1278,474,215)
		return true
	road.line(h,"招牌战术" if name else "核心卡牌",768,341,237,23,K.GOLD)
	if options:road.button(h,"sign_list","换招牌" if name else "选招牌",1102,300,146)
	var cards=[]
	if s.has("core"):cards.append(s.core)
	if name:
		for k in s.plays[name].cards:
			if k not in cards:cards.append(k)
	for j in mini(3,cards.size()):
		var r=Rect2(768+105*j,391,91,91)
		h.art(cards[j],r)
		K.edge(h,r,K.GOLD if s.get("core",-1)==cards[j] else K.LINE,8.)
		if s.get("core",-1)==cards[j]:h.jewel(r.position+Vector2(11,11),9,K.GOLD)
	if name:
		road.line(h,name,1113,429,380,26,K.GOLD)
		var play=s.plays[name]
		road.line(h,Path.T.BOOK[1][play.id][0]+"   ·   %d 局"%play.games,1113,469,372,21,K.TEAL)
	elif s.has("core"): road.line(h,Path.D.CARDS[s.core].n,901,448,454,25,K.GOLD)
	else: road.line(h,"已有可选招牌",768,442,399,22,K.SUB)
	return true

static func past(h,road,a):
	road.line(h,"往届打法   ·   掌握 %d / 12"%a.past.mastered.size(),903,252,439,25,K.GOLD)
	road.button(h,"past","收起",1328,213,171)
	var rows=a.past.found.keys()
	for j in mini(6,rows.size()-road.past_start):
		var id=rows[road.past_start+j]
		var y=311+56*j
		road.line(h,Path.T.OLD_FORGE[id],907,y,160,21,K.CREAM)
		var uses=a.past.found[id].ways
		var label=uses[0] if uses else ""
		if uses.size()>1:label+="  等 %d 种"%uses.size()
		road.line(h,label,1061,y,315,19,K.SUB)
		road.line(h,"掌握" if id in a.past.mastered else "发现",1415,y,94,20,K.TEAL)
	if rows.size()>6:road.button(h,"past_next","翻页",1276,656,222)

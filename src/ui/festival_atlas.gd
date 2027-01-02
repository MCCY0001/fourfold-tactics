extends RefCounted
## Live festival glossary. No run, discovery or reward RNG is read or modified.
const F=preload("res://data/festival.gd")
const Stage=preload("res://src/ui/festival_stage.gd")
const D=F.DB
const E=F.Enchant
const Kit=preload("res://src/ui/command_theme.gd")
const Metal=preload("res://src/ui/ornaments.gd")
const Icon=preload("res://src/ui/festival_icons.gd")
enum { LOOT, RUNES, COSTS, SPECIAL }
const TABS=["宝物","附魔与备战","代价与禁令","大典专属牌"]
const FILTERS=[[],["全部","普通","禁忌","备战"],["全部","长期代价","下一战","禁令"],["全部","传承牌","禁忌牌"]]
const STRIDE=102
const LEFT=Rect2(53,244,856,612)
var chapter=LOOT
var group=0
var grade=-1
var grade_counts=[]
var loot_grades={}
var selected=0
var sections=[[],[],[],[]]
var rows=[]
var related=false
var saved_y=0.


func setup(b):
	for id in b.treasure_groups[0]:
		loot_grades[id]=Stage.rank(id)
	choose_section(b,LOOT)
	var allowed={}
	for k in D.LIST:
		for id in E.pool(k)+E.forbidden(k):
			if id not in allowed:allowed[id]=[]
			allowed[id].append(k)
	var mods=allowed.keys()
	mods.sort()
	for id in mods:
		var target="通用"
		var hint="每张牌只能保留一个附魔，备战印记可同时保留。"
		if id>=18:
			target="禁忌"
			hint="通过大典契约获得。传承牌和禁忌牌不能附魔。"
			if id==21:hint="仅适用于士兵牌。击败召唤物不会触发。"
			if id==23:hint="仅适用于法术牌。英雄生命须高于 2 点。"
		elif id in [7,8,9,10,11,12]:
			target="士兵"
			hint="只对选中的那张士兵牌生效，同名的另一张牌不受影响。"
		elif id in [6,13,14]:
			target="法术"
			hint={6:"仅部分法术可回响。手牌已满时无法获得副本。",13:"仅适用于爆裂弹、寒霜弹和碎岩术。",14:"仅适用于能延长标记、迟缓或怨咒的法术。"}[id]
		elif id==15:
			target="建筑"
			hint="只对附魔的那张建筑牌生效。"
		elif id==16:
			target="武器"
			hint="只对附魔的那张武器牌生效。"
		elif id==5:hint="只能选择原始费用至少为 2 的未附魔牌。"
		elif id==17:hint="备战指定的牌先进入起手，剩余位置再安排先机牌。"
		var eligible=allowed[id]
		var kind=E.grade_name(id)+(" · 禁忌" if id>=18 else " · 普通")
		sections[RUNES].append({"key":id,"name":E.NAMES[id],"group":target,"kind":kind,"text":E.TEXT[id],"hint":hint,"cards":eligible})
	sections[RUNES].append({"key":0,"name":"备战","group":"备战","kind":"临时印记","text":"指定一张牌进入下一战起手，换牌时可以换掉。","hint":"在营地指定，只影响下一战。保留这张牌已有的附魔。","cards":[]})
	for id in F.CURSES:
		var rule=F.CURSES[id]
		var kind="长期代价" if F.Hex.permanent(id) else "下一战" if id in F.Hex.TEMP else "禁令"
		var hint={"长期代价":"可以在营地净化。最多同时持有 5 项长期代价。","下一战":"只影响下一战，最多同时持有 2 项。","禁令":"仅在对应的试炼或挑战中生效，不计入长期代价。"}[kind]
		if id in F.Hex.SPECIAL:hint="签订特殊契约后，"+F.Hex.SPECIAL[id].get_slice(" · ",1)
		sections[COSTS].append({"key":id,"name":rule.get_slice(" · ",0),"group":kind,"kind":kind,"text":rule.get_slice(" · ",1),"hint":hint})
	for race in F.ROSTER:
		var k=F.HERO[race][3]
		sections[SPECIAL].append({"key":k,"name":F.edition(k),"group":"传承牌","kind":D.H.ALL[race].race+"  ·  传承牌","text":F.extra({"k":k,"mod":3}),"hint":"沿用「"+D.CARDS[k].n+"」的基础能力。"+D.info(k),"cost":D.CARDS[k].c})
	for card in F.Hex.CARDS:
		sections[SPECIAL].append({"key":card[0],"name":card[1],"group":"禁忌牌","kind":"禁忌牌","text":card[3],"hint":"在大典中通过契约获得。不能附魔，也不能加入普通牌组。","cost":card[2]})


func choose_section(b,section,filter_index=0,rarity=-1):
	chapter=section
	group=filter_index
	grade=rarity if chapter==LOOT or (chapter==RUNES and group!=3) else -1
	selected=0
	related=false
	b.atlas.dismiss()
	b.atlas.scrolls[b.TREASURES]=0.
	if chapter not in [LOOT,RUNES]:
		rows=sections[chapter].filter(func(item):return not group or item.group==FILTERS[chapter][group])
		return
	# Count within the chosen profession or seal family, before narrowing by grade.
	grade_counts=[0,0,0,0,0,0]
	rows=[]
	for item in (b.treasure_groups[group] if chapter==LOOT else sections[RUNES]):
		var rank
		if chapter==RUNES:
			var family=3 if not item.key else 2 if item.group=="禁忌" else 1
			if group and group!=family:continue
			rank=E.GRADES.get(item.key,-1)
		else:
			rank=loot_grades[item]
		grade_counts[0]+=1
		if rank>=0:grade_counts[rank+1]+=1
		if grade<0 or rank==grade:rows.append(item)
	if chapter==LOOT:
		b.treasure_filter=group
		b.treasure_index=-1 if rows.is_empty() else b.treasure_groups[group].find(rows[0])


func return_to_list(b):
	related=false
	b.atlas.scrolls[b.TREASURES]=saved_y
	b.atlas.dismiss()


func pick(b,id):
	if related and id.begins_with("item"):
		var k=int(id.trim_prefix("item"))
		if k in rows[selected].cards:b.detail=k
	elif id.begins_with("festival_book_"):
		choose_section(b,int(id.trim_prefix("festival_book_")))
	elif id.begins_with("treasure_group_"):
		choose_section(b,LOOT,int(id.trim_prefix("treasure_group_")),grade)
	elif id.begins_with("festival_group_"):
		choose_section(b,chapter,int(id.trim_prefix("festival_group_")),grade)
	elif id.begins_with("festival_rank_"):
		choose_section(b,chapter,group,int(id.trim_prefix("festival_rank_")))
	elif id=="festival_clear":
		choose_section(b,chapter)
	elif id.begins_with("festival_entry_"):
		selected=int(id.trim_prefix("festival_entry_"))
	elif id=="festival_cards":
		saved_y=b.atlas.scrolls.get(b.TREASURES,0.)
		b.atlas.scrolls[b.TREASURES]=0.
		related=true
	else:return false
	return true


func tabs(h,b):
	for i in TABS.size():
		var count=b.treasure_groups[0].size() if i==LOOT else sections[i].size()
		var r=Rect2(54+i*375,108,366,55)
		b.index_button(h,"festival_book_"+str(i),r,TABS[i]+"   "+str(count),chapter==i)
		if chapter==i: h.draw_rect(Rect2(r.position.x+36,160,r.size.x-72,3),Kit.TEAL)
	if chapter==LOOT:
		grade_tabs(h,b,54,236,1500,46)
		return
	if chapter==RUNES:
		h.draw_line(Vector2(623,181),Vector2(623,223),Kit.LINE,2.)
		if group==3:
			Kit.label(h,"备战是临时印记，不分稀有度。",640,210,900,21,Kit.SUB,true)
		else:grade_tabs(h,b,640,176,914,52)
	var filters=FILTERS[chapter]
	var pitch=140. if chapter==RUNES else 1500./filters.size()
	for i in filters.size():
		b.index_button(h,"festival_group_"+str(i),Rect2(54+i*pitch,176,pitch-8,52),filters[i],i==group)


func grade_tabs(h,b,x,y,width,height):
	var pitch=width/grade_counts.size()
	for i in grade_counts.size():
		var r=Rect2(x+i*pitch,y,pitch-8,height)
		var name="不限稀有度" if i==0 else D.RANKS[i-1]
		b.index_button(h,"festival_rank_"+str(i-1),r,name+"  "+str(grade_counts[i]),grade==i-1,22 if i else 0)
		if i:Metal.stud(h,r.get_center()-Vector2(46,0),7,Color(D.TINT[i-1]))


func empty_state(h):
	Kit.label(h,"没有符合条件的"+("宝物" if chapter==LOOT else "附魔"),100,514,1400,30,h.CREAM,true)
	Kit.button(h,"festival_clear",Rect2(655,558,290,62),"清空筛选",Kit.Role.NORMAL,false,true,23)


func icon(h,row,p,size):
	if chapter==RUNES:
		if row.key:h.Enchant.rune(h,row.key,p,size*.46,size>100.)
		else:h.Enchant.preparation_seal(h,p,size*.46)
	elif chapter==COSTS:Icon.Sigil.draw(h,row.key,p,size)
	else:
		var r=Rect2(p-Vector2(size*.39,size*.5),Vector2(size*.78,size))
		h.source_art(row.key,r,1.)
		h.draw_rect(r,h.GOLD,false,2.)
		if row.group=="传承牌":h.Enchant.rune(h,3,r.position+Vector2(4,8),size*.12)


func tint(h,row):
	if chapter==RUNES:return h.Enchant.tint(row.key)
	if chapter==COSTS:return {"长期代价":Color("ff947b"),"下一战":h.GOLD,"禁令":Color("d7afff")}[row.group]
	return h.GOLD if row.group=="传承牌" else Color("d7afff")


func draw(h,b):
	var atlas=b.atlas
	atlas.limit=maxf(0,ceili(rows.size()/4.)*STRIDE-LEFT.size.y)
	var y=clampf(atlas.scrolls.get(b.TREASURES,0.),0.,atlas.limit)
	var first=floori(y/STRIDE)*4
	for i in range(first,mini(rows.size(),first+28)):
		var item=rows[i]
		var r=Rect2(LEFT.position+Vector2(i%4*214,i/4*STRIDE-y),Vector2(204,92))
		var id="festival_entry_"+str(i)
		var hit=r.intersection(LEFT)
		if hit.size.y<2:continue
		if hit.size.y>=35:h.buttons[id]=hit
		var hot=(hit.has_point(h.mouse) and not atlas.dragging) or h.keyboard_id==id
		var active=i==selected
		Metal.cut(h,r,11,Kit.CHOSEN if active else Kit.HOVER if hot else Color("102539"))
		Kit.edge(h,r,Kit.TEAL if active else Kit.BRASS if hot else Kit.LINE,11.,2. if active else 1.)
		icon(h,item,r.position+Vector2(39,46),62.)
		var label=17 if item.name.length()>5 else 21 if item.name.length()==5 else 24
		var name_color=tint(h,item) if chapter==RUNES else (Kit.TEAL if active else h.CREAM)
		Kit.label(h,item.name,r.position.x+78,r.position.y+39,123,label,name_color,false,true)
		Kit.label(h,item.kind if chapter!=SPECIAL else item.group,r.position.x+78,r.position.y+70,123,17,tint(h,item))
	# Clip scrolling tiles before the category bar and outer frame are drawn.
	h.draw_rect(Rect2(38,132,880,112),b.atlas.INK)
	h.draw_rect(Rect2(38,856,880,29),b.atlas.INK)
	if atlas.limit>0:
		var span=LEFT.size.y
		var thumb=span*span/(span+atlas.limit)
		h.draw_rect(Rect2(905,244,4,span),Kit.LINE)
		h.draw_rect(Rect2(903,244+y/atlas.limit*(span-thumb),8,thumb),Kit.BRASS)
	tabs(h,b)
	if rows.is_empty():
		empty_state(h)
		return
	var item=rows[selected]
	Kit.panel(h,Rect2(934,244,610,604))
	var ink=tint(h,item)
	var p=Vector2(1050,364)
	if chapter!=RUNES:h.festival_view.stage.glow(h,p,104,ink,.51)
	icon(h,item,p,154.)
	Kit.label(h,item.name,1160,357,347,38,ink if chapter==RUNES else h.GOLD,false,true)
	var tag=item.kind
	if chapter==SPECIAL:tag+="   ·   %d 能量"%item.cost
	elif chapter==RUNES and item.key and item.group!="禁忌":tag+="   ·   "+item.group
	Kit.label(h,tag,1160,406,350,23,ink)
	Metal.trim_line(h,476,974,528,h.EDGE)
	var tip={}
	var rect=Rect2(974,508,526,134)
	h.rules.draw(h,h.rules.effect_text(item.text),rect,27,true,false,null,tip)
	h.rules.draw(h,item.hint,Rect2(974,658,526,85),21,false,false,Kit.SUB)
	if chapter==RUNES and item.cards:
		Kit.button(h,"festival_cards",Rect2(977,755,522,66),"查看适用卡牌  ·  %d 张"%item.cards.size(),Kit.Role.NORMAL,false,true,23)
	if tip:h.rules.effect_note(h,tip)

extends RefCounted
## The menu only proposes a command. The battle validates it again when committed.
const Rules=preload("res://src/core/festival_relics.gd")
const Icons=preload("res://src/ui/festival_icons.gd")
const K=preload("res://src/ui/command_theme.gd")
const Gilt=preload("res://src/ui/festival_gilt.gd")
const F=preload("res://data/festival.gd")
const FLASK=["小治疗药剂","英雄恢复 4 生命，使用后消耗一瓶。",1,0,0]
const CENTER=Vector2(800,86)
const DURATION=.72
var strip=Rect2()
var cells={}
var actives=[]
var flashes={}
var pinned=""
var hover_id=""
var pointer=Vector2.INF
const INFO=Rect2(1255,150,324,244)
const CANCEL=Rect2(1271,319,123,60)
const APPLY=Rect2(1405,319,156,60)
var slot=-1
var pairs=[]
var first=-1
var pick=[]
var reason=""
var preview=""
var captured=false

func clear():
	reset()
	pointer=Vector2.INF
	captured=false
	flashes.clear()
	cells.clear()
	actives.clear()
	strip=Rect2()

func flash(id):
	# Start on the first visible frame, even when the opening hand is still up.
	flashes[id]=-1.

func reset():
	pinned=""
	hover_id=""
	slot=-1
	pairs=[]
	pick=[]
	first=-1
	preview=""
	reason=""

func box(i):
	return cells.get(actives[i],Rect2()) if i in range(actives.size()) else Rect2()

func layout(f):
	cells.clear()
	actives=f.slots.duplicate()
	if f.potions or "flask" in flashes:actives.append("flask")
	var list=f.signs+actives
	var gap=13 if not f.signs.is_empty() and not actives.is_empty() else 0
	var w=minf(54.,(735.-gap)/maxi(1,list.size()))
	strip=Rect2(CENTER-Vector2((list.size()*w+gap)*.5,21),Vector2(list.size()*w+gap,42))
	for i in list.size():
		var x=strip.position.x+i*w+(gap if i>=f.signs.size() else 0)
		cells[list[i]]=Rect2(x,strip.position.y,w,42)

func visible_in(h):
	var m=h.m
	return m.screen=="battle" and not m.g.festival.is_empty() and (not m.g.festival.signs.is_empty() or not m.g.festival.slots.is_empty() or m.g.festival.potions>0 or not flashes.is_empty()) and m.g.winner<0 and not (
		m.scenic or m.confirm or m.battle_settings or m.book or h.controls_open or h.mix_open or m.intro.active or
		m.opening_hand.active or m.story_view.panel!="" or m.choice_target>=0)

func select(h,i):
	reset()
	h.m.clear_focus()
	var g=h.m.g
	slot=i
	var id=g.festival.slots[i]
	pairs=Rules.options(g,id)
	reason=Rules.reason(g,id)
	if pairs.is_empty() and reason=="":reason="当前没有符合条件的目标"
	if pairs.size()==1:show_result(g,pairs[0])

func show_result(g,pair):
	pick=pair
	var copy=g.preview_copy()
	if not copy.act("relic",slot,pick[0],false,pick[1]):
		pick=[]
		return
	var deltas=[]
	var player=g.players[0]
	var f=copy.festival
	var id=f.slots[slot]
	# Compare by identity. A push, charge or portal can move the target again.
	var after={}
	for unit in copy.units.values():after[unit.id]=unit
	for key in ["energy","hand"]:
		var delta=copy.players[0][key]-player[key] if key=="energy" else copy.players[0].hand.size()-player.hand.size()
		if delta:deltas.append(("能量" if key=="energy" else "手牌")+"%+d"%delta)
	var healed=0
	var armor=0
	var shields=0
	var ap=0
	var damage=0
	for cell in g.units:
		var u=g.units[cell]
		var v=after.get(u.id)
		if u.s==1:
			if not g.hidden_at(cell,0):damage+=u.hp-(v.hp if v else 0)
			continue
		if not v:continue
		healed+=v.hp-u.hp
		armor+=v.armor-u.armor
		shields+=int(v.shield)-int(u.shield)
		ap+=v.ap-u.ap
	for entry in [["生命",healed],["护甲",armor],["圣盾",shields],["行动",ap],["敌血",-damage]]:
		if entry[1]:deltas.append(entry[0]+"%+d"%entry[1])
	if deltas.is_empty():deltas.append("耐久 %d → %d"%[g.festival.uses[id],f.uses[id]])
	preview="  ".join(deltas)

func choose_cell(g,z):
	var matches=[]
	if first>=0 and [first,z] in pairs:
		show_result(g,[first,z])
		return
	for pair in pairs:
		if pair[0]==z:matches.append(pair)
	if matches.size()==1:
		first=-1
		show_result(g,matches[0])
	elif matches.size()>1:
		pick=[]
		first=z

func handle(h,e):
	# Use the same logical viewport coordinates for hover and activation.
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		pointer=e.position
		if e is InputEventMouseMotion:pinned=""
	elif e is InputEventScreenTouch:pointer=Vector2.INF
	if not visible_in(h):return false
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and h.m.history.panel.has_point(e.position):
		if e.pressed:reset()
		captured=false
		return false
	if e is InputEventKey:
		if slot<0 and (pinned=="" or e.keycode!=KEY_ESCAPE):return false
		if e.pressed and e.keycode==KEY_ESCAPE:reset()
		return true
	if not (e is InputEventMouseButton or e is InputEventScreenTouch):return slot>=0
	if e is InputEventScreenTouch and e.index!=0:return slot>=0
	if not e.pressed:
		var block=captured
		captured=false
		return block or slot>=0
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:
		if slot<0:return false
		if e.button_index==MOUSE_BUTTON_RIGHT:reset()
		return true
	var m=h.m
	var g=m.g
	if m.dragging:return false
	for id in g.festival.signs:
		if cells.get(id,Rect2()).has_point(e.position):
			captured=true
			var toggle=id!=pinned
			reset()
			if toggle and e is InputEventScreenTouch:pinned=id
			return true
	pinned=""
	if cells.get("flask",Rect2()).has_point(e.position):
		if g.festival.potions<=0:return true
		captured=true
		reset()
		if g.side==0 and m.wait<=0 and not m.dragging:
			slot=3
			var probe=g.preview_copy()
			var before=g.heroes[0].hp
			if probe.act("potion"):
				pick=[g.heroes[0].z,-1]
				preview="生命  %d → %d"%[before,probe.heroes[0].hp]
			else:reason="生命已满或有待完成动作"
		return true
	for i in g.festival.slots.size():
		if box(i).has_point(e.position):
			captured=true
			if slot==i:reset()
			elif g.side==0 and m.wait<=0 and not m.dragging:select(h,i)
			else:h.tip("等待己方行动")
			return true
	if slot<0:return false
	captured=true
	if CANCEL.has_point(e.position):reset()
	elif APPLY.has_point(e.position):
		if not pick.is_empty():
			if slot==3:
				m.command("potion")
				reset()
				return true
			var id=g.festival.slots[slot]
			var left=g.festival.uses[id]
			m.command("relic",slot,pick[0],false,pick[1])
			if g.festival.uses[id]<left:
				m.sound.fx("clasp")
				reset()
	else:choose_cell(g,m.cell(e.position))
	return true

func tooltip(h,g,id):
	var f=g.festival
	var active=id in actives
	var data=FLASK if id=="flask" else (Rules.DATA[id] if active else F.LEGACY_SIGNS.get(id,F.BLESSINGS.get(id)))
	if not data:return
	var lines=h.card_lines(data[1],312,20)
	var extra=""
	var hint=""
	if active:
		if id=="flask":extra="持有 %d 瓶"%f.potions
		else:
			extra="耐久 %d   ·   %d 能量"%[f.uses[id],data[4]]
			if data[3]:extra+="   ·   冷却 %d 轮"%data[3]
			if id in f.charges:extra+="   ·   蓄能 %d/%d"%[f.charges[id],Rules.Items.CHARGED[id]]
			hint=Rules.reason(g,id)
			if hint=="" and Rules.options(g,id).is_empty():hint="没有符合条件的目标"
	var rect=Rect2(1225,72,352,83+28*lines.size()+30*int(extra!="")+28*int(hint!=""))
	K.panel(h,rect,K.GOLD if active else K.TEAL)
	K.label(h,data[0],1245,111,212,24,K.GOLD,false,true)
	K.label(h,"药剂" if id=="flask" else ("宝物" if active else "祝福"),1486,109,70,18,K.TEAL,true)
	h.draw_line(Vector2(1246,124),Vector2(1556,124),K.LINE,1.)
	var y=151
	for line in lines:
		K.label(h,line,1245,y,312,20,K.CREAM)
		y+=28
	if extra!="":K.label(h,extra,1245,y+3,312,19,K.ARMOR)
	if hint!="":K.label(h,hint,1245,y+32,312,19,K.DANGER)

func draw_icon(h,id,r,active):
	var m=h.m
	var g=m.g
	var f=g.festival
	var p=r.get_center()
	var hot=hover_id==id or (slot>=0 and (id=="flask" if slot==3 else f.slots[slot]==id))
	var size=minf(37.,r.size.x-5)
	var lit=id in flashes
	var t=1.-(m.tick-flashes[id])/DURATION if lit else 0.
	var tint=K.GOLD if active else K.TEAL
	var lift=sin(t*PI) if lit and not m.profile.reduced_motion else 0.
	if lit or hot:
		h.draw_texture_rect(h.shadow_map,Rect2(p-Vector2.ONE*39.,Vector2.ONE*78.),false,Color(tint,.9))
		h.draw_circle(p,19,Color(tint,.3))
		h.draw_arc(p,20.+lift*4,0,TAU,40,Color(K.CREAM,maxf(.35,t)),2.1,true)
		if lift>0:
			for j in 6:h.jewel(p+Vector2.from_angle(j*TAU/6+t*.42)*(23+10*(1.-t)),3.7*lift,K.CREAM)
	size*=1.+.19*lift+(.09 if hot and not m.profile.reduced_motion else 0.)
	var light=Color(1.+lift*.85,1.+lift*.85,1.+lift*.7)
	if not active:
		if id in Gilt.IDS:Gilt.still(h,id,p,size,light)
		else:Icons.treasure(h,id,p,size,light)
		return
	var flask=id=="flask"
	var uses=f.potions if flask else f.uses[id]
	var cd=0 if flask else Rules.delay(g,id)
	var blocked=not uses or (not flask and (Rules.reason(g,id)!="" or m.wait>0 or Rules.options(g,id).is_empty()))
	Icons.treasure(h,"salve" if flask else id,p-Vector2(2,1),size,light)
	if blocked and not lit:h.draw_circle(p,18,Color(K.NAVY,.48))
	var seal=p+Vector2(14,10)
	h.draw_circle(seal,10,K.NAVY)
	h.draw_circle(seal,10,K.BRASS if uses else K.DANGER,false,1.3,true)
	K.label(h,str(uses),seal.x-10,seal.y+5,20,15,K.GOLD if uses else K.DANGER,true,true)
	if not flask and not Rules.equipped(f,id):
		h.draw_line(p+Vector2(-14,14),p+Vector2(14,-14),K.DANGER,3.,true)
	elif cd and uses:
		h.draw_circle(p-Vector2(14,8),10,K.NAVY)
		K.label(h,str(cd),p.x-24,p.y-3,20,15,K.ARMOR,true,true)
	elif id in f.charges and uses:
		var n=Rules.Items.CHARGED[id]
		for j in n:
			h.draw_rect(Rect2(p.x-18+j*22./n,p.y+15,22./n-1,4),K.TEAL if j<f.charges[id] else K.LINE)

func draw(h):
	if not visible_in(h):
		reset()
		return
	var m=h.m
	var g=m.g
	var f=g.festival
	for id in flashes.keys():
		if flashes[id]<0:flashes[id]=m.tick
		elif m.tick-flashes[id]>=DURATION:flashes.erase(id)
	layout(f)
	if cells.is_empty():return
	# One slim rail between the health globe and the first rank of units.
	var edge=strip.grow_individual(6,-2,6,-2)
	K.Metal.cut(h,edge,11,Color("061625dc"))
	h.draw_line(edge.position+Vector2(11,1),Vector2(edge.end.x-11,edge.position.y+1),Color("8bddff94"),1.3,true)
	for x in [edge.position.x,edge.end.x]:h.jewel(Vector2(x,CENTER.y),3.5,K.BRASS)
	if actives and f.signs:h.jewel(Vector2(cells[actives[0]].position.x-6.5,CENTER.y),3.5,K.GOLD)
	hover_id=pinned
	if not m.dragging and pointer.is_finite():
		for id in cells:
			if cells[id].has_point(pointer):hover_id=id
	for id in cells:draw_icon(h,id,cells[id],id in actives)
	if slot<0:
		if hover_id in cells:tooltip(h,g,hover_id)
		return
	var id="flask" if slot==3 else f.slots[slot]
	var data=FLASK if slot==3 else Rules.DATA[id]
	K.panel(h,INFO)
	K.label(h,data[0],1272,185,171,24,K.GOLD,false,true)
	K.label(h,"%d 能量 · %d 次"%[data[4],f.potions if slot==3 else f.uses[id]],1443,183,119,18,K.ARMOR,true)
	for j in 3:K.label(h,data[1].substr(j*15,15),1272,213+j*24,290,19,K.CREAM)
	var status=reason
	if id in f.charges:status="蓄能 %d/%d   "%[f.charges[id],Rules.Items.CHARGED[id]]+status if reason!="" else ""
	if status=="":status=preview if not pick.is_empty() else ("点选落点" if first>=0 else "点选亮起的目标")
	K.label(h,status,1267,303,298,19,K.TEAL if reason=="" else K.DANGER,true,true)
	K.field(h,CANCEL,false,false)
	K.label(h,"取消",1271,357,123,21,K.SUB,true)
	if pick.is_empty():K.field(h,APPLY,false,false)
	else:K.primary(h,APPLY,"发动",false,false,23)
	if pick.is_empty():K.label(h,"发动",1405,357,156,22,K.QUIET,true)
	var cells={}
	for pair in pairs:
		if first<0:cells[pair[0]]=K.TEAL
		elif pair[0]==first:cells[pair[1]]=K.TEAL
	if first>=0:cells[first]=K.GOLD
	for z in pick:
		if z>=0:cells[z]=K.GOLD
	for z in cells:
		var p=m.cam.unproject_position(m.point(z))
		h.draw_circle(p,28,Color(cells[z],.15))
		h.draw_arc(p,27,0,TAU,36,cells[z],3.,true)
		h.jewel(p+Vector2(0,26),5,cells[z])

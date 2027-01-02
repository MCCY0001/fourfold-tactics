extends RefCounted
const K=preload("res://src/ui/command_theme.gd")
const F=preload("res://data/festival.gd")
var next=Rect2(1497,168,76,52)
var prev=Rect2(1250,168,76,52)
var skip=Rect2(1250,354,149,56)
var choose=Rect2(1414,354,159,56)
var index=0
var current=[]
var finishing=false
var choices=[]
var queue=[]
var selected=-1
var consumed=false

func reset():
	index=0
	selected=-1
	current=[]
	queue=[]
	choices=[]
	finishing=false

func end_source():
	return queue.front().get("source",-1) if finishing and queue else -1

func ask_end(m):
	var g=m.g
	if g.festival.has("v") and g.festival.v.has("drawing"):return false
	reset()
	var extra=g.Frontier.end_options(g)
	for id in extra:
		var k=205 if id.begins_with("nest") else 179
		var source=int(id.trim_prefix("nest" if k==205 else "repair"))
		var desc="选择获得护甲的龙裔" if k==205 else "选择要恢复生命值的建筑"
		queue.append({"id":id,"kind":"end","source":source,"title":g.C[k].n,"text":desc,"targets":extra[id]})
	var options=g.V.Answers.end_options(g) if g.festival.has("v") else {}
	for id in options:
		queue.append({"id":id,"text":{"watch":"选择警戒者","truce":"选择受护士兵","reserve":"预付 3 能量冬藏","sundown":"沉入牌底"}[id],"kind":"end","targets":options[id]})
	finishing=not queue.is_empty()
	return finishing

func list(m):
	var g=m.g
	if finishing:return queue
	if not g.festival.has("v") or m.wait>0 or g.side or not g.steps.is_empty() or m.dragging:return []
	var v=g.festival.v
	var out=[]
	for i in v.responses.size():
		var q=v.responses[i]
		if v.has("drawing") and q.kind!="draw":continue
		out.append(q.merged({"index":i}))
	if not out and m.focused in g.units:
		var u=g.units[m.focused]
		var z=g.V.portal(g,u)
		if z>=0 and not u.s:out.append({"id":"ripples","kind":"cross","unit":u.z,"targets":[z],"text":"通过镜门"})
	return out

func active(m):
	var rows=list(m)
	if rows!=current:
		current=rows.duplicate(true)
		index=0
		selected=-1
	if not current:return null
	var q=current[index]
	if selected not in q.targets:selected=q.targets.front()
	return q

func card(q):
	return q.kind in ["suppress","order","swapcard","draw"] or (q.kind=="end" and q.id in ["reserve","sundown"])

func label(g,q,z):
	var p=g.players[0]
	match q.kind:
		"suppress":return F.CURSES[q.data[z]].get_slice(" · ",0)
		"order":return " · ".join(q.data[z].map(func(i):return g.C[p.pile[-1-i]].n))
		"swapcard":return "换入 "+F.title(p.stock.back() if g.festival.v.swap_top else g.festival.v.reserve[z])
		"draw":return "替代正常抽牌"
	if card(q):return F.title(p.tags[z])+"  #"+str(z+1)
	return g.C[g.units[z].k].n if z in g.units else "落点  %d 行 %d 列"%[z/9+1,z%9+1]

func commit(m,q,take):
	var z=selected
	if finishing:
		if take:choices.append([q.id,z])
		queue.pop_front()
		if take and q.id=="watch" and m.g.players[0].energy<5:queue=queue.filter(func(r):return r.id!="reserve")
		if take and q.id=="reserve":
			for r in queue:
				if r.id=="sundown":r.targets.erase(z)
			queue=queue.filter(func(r):return r.targets.size()>0)
		if queue:return
		var picks=choices
		reset()
		m.command("end",-1,-1,false,picks)
	elif q.kind=="cross":
		if take:m.command("cross",q.unit,z)
		else:m.clear_focus()
	else:
		m.command("answer",q.index if take else -1,z)
		reset()

func input(m,e):
	if not (e is InputEventMouseButton or e is InputEventScreenTouch or e is InputEventKey):return false
	if not e.pressed and consumed:
		consumed=false
		return true
	var q=active(m)
	if not q:return false
	if not e.pressed:return true
	if e is InputEventKey:
		if e.keycode==KEY_ESCAPE:
			if finishing:reset()
			else:commit(m,q,false)
		return true
	consumed=true
	var pos=e.position
	if skip.has_point(pos):commit(m,q,false)
	elif choose.has_point(pos):commit(m,q,true)
	elif prev.has_point(pos) or next.has_point(pos):
		if not finishing:
			index=posmod(index+(1 if next.has_point(pos) else -1),current.size())
			selected=-1
	elif pos.y>=276 and pos.y<=348 and pos.x>1240:selected=q.targets[posmod(q.targets.find(selected)+(1 if pos.x>1410 else -1),q.targets.size())]
	elif not card(q) and m.cell(pos) in q.targets:selected=m.cell(pos)
	elif finishing and not Rect2(1240,155,350,265).has_point(pos):reset()
	return true

func draw(h):
	var m=h.m
	var q=active(m)
	if not q:return
	K.panel(h,Rect2(1239,155,347,269),K.TEAL)
	K.label(h,q.title if q.has("title") else "逆转命运" if q.id=="rite" else F.SIGNS[q.id][0],1305,205,215,25,K.GOLD,true,true)
	if current.size()>1 and not finishing:
		for r in [prev,next]:K.label(h,"‹" if r==prev else "›",r.position.x,204,76,32,K.GOLD,true)
	K.label(h,q.text,1252,253,315,21,K.CREAM,true)
	var text=label(m.g,q,selected)
	if q.targets.size()>1:text="‹  "+text+"  ›"
	K.label(h,text,1246,314,330,18,K.TEAL,true)
	K.field(h,skip,false,false)
	K.label(h,"跳过" if finishing or current.size()==1 else "全部跳过",1250,391,149,20,K.SUB,true)
	K.primary(h,choose,"确认",false,false,23)
	if not card(q):
		if q.has("source"):h.target_seal(q.source,K.CREAM,.42)
		for z in q.targets:
			h.target_seal(z,K.GOLD if selected==z else K.TEAL,.39 if selected==z else .31)

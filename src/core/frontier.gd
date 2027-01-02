extends RefCounted
## Optional actions in the second set use the same cell IDs as commands,
## previews and replays. No mutation during candidate enumeration.
const D = preload("res://data/cards.gd")
const MULTI = [9,185,188,193,194]
const EXACT = [170,176,186,191,202,204]
const HINTS = {
	9:"调位兵营旁的士兵", 41:"调位到空格，或跳过以强化攻击",92:"为四邻受损的建筑恢复生命值",
	110:"为四邻受损的机械恢复生命值",170:"选择相邻的另一名己方士兵",173:"选择未攻击的己方士兵",
	176:"选择离英雄更近的格子",185:"选择未结阵的己方士兵",186:"选择承接圣盾的友军",
	188:"选择受损的机械或建筑",191:"标记移给哪个敌人？",193:"选择要搬动的己方陷阱",
	194:"选择要调位的己方恶魔",202:"选择英雄撤退的位置",204:"选择施力的己方龙裔"
}

static func hint(k,picks):
	if picks:
		if k==188:return "点目标选治疗：1，点量规师选治疗：2"
		if k==193:return "选择陷阱的新位置"
		return "选择调位后的落点"
	return HINTS[k]

static func allies(g,s,z,army=false):
	return g.adj(z).filter(func(n):return n in g.units and g.units[n].s==s and (g.units[n].k in D.ARMY if army else g.units[n].k not in D.BUILDINGS))

static func reach(g,k,s,z):
	return g.dist(g.heroes[s].z,z)<=g.C[k].r or g.V.reach(g,k,s,z)

static func can_push(g,z,n):
	if g.push_pos(n,z)>=0:return true
	if g.side or not g.V.ready(g,"blizzard"):return false
	var a=g.units.get(2*z-n)
	return a and a.s==1 and a.k in D.ARMY and not g.concealed(a) and g.dist(z,a.z)==1 and g.push_pos(z,a.z)>=0

static func options(g,k,z,picks):
	var s=g.side
	var h=g.heroes[s]
	if picks:
		var a=picks[0]
		if k==188:return [a,z]
		if k==193:return g.adj(z).filter(func(n):return n not in g.traps and g.landing_cell(n,s))
		var cells=g.adj(a).filter(func(n):return n!=z and g.landing_cell(n,s))
		if k==185:
			return cells.filter(func(n):return g.dist(n,z)==1 or allies(g,s,n).any(func(m):return m!=a))
		return cells
	var u=g.units.get(z)
	match k:
		9,185,194:
			if k==185 and allies(g,s,z).is_empty():return []
			var out=[]
			for v in g.units.values():
				if v.k not in D.ARMY or v.s!=s or v.z==z or v.id in g.realm.halted:continue
				if g.dist(v.z,z)>(2 if k==185 else 1):continue
				if k==185 and g.formed(v):continue
				if k==194 and D.unit_type(v.k)!="恶魔":continue
				if options(g,k,z,[v.z]):out.append(v.z)
			return out
		41,176:
			if not u or u.k not in D.ARMY or u.id in g.realm.halted:return []
			return g.adj(z).filter(func(n):return g.landing_cell(n,s) and (k==41 or g.dist(n,h.z)<g.dist(z,h.z)))
		92,110,188:
			var out=[]
			for n in g.adj(z):
				var a=g.units.get(n)
				if not a or a.s!=s or a.hp>=g.maxhp(a):continue
				if (k!=110 and a.k in D.BUILDINGS) or (k!=92 and a.k in D.MACHINES):out.append(n)
			return out
		170:
			return allies(g,s,z,true).filter(func(n):return reach(g,k,s,n) and n not in g.traps and g.units[n].id not in g.realm.halted)
		173:
			return allies(g,s,z,true).filter(func(n):return g.units[n].used==0)
		186:
			return allies(g,s,z).filter(func(n):return not g.units[n].shield)
		191:
			var out=[]
			for a in g.units.values():
				if a.s!=s and a.z!=z and a.mark<g.turn and not g.concealed(a) and g.dist(z,a.z)<=2:out.append(a.z)
			return out
		193:
			return g.adj(z).filter(func(n):return n in g.traps and g.traps[n].s==s and options(g,k,z,[n]))
		202:
			if h.id in g.realm.halted:return []
			return g.adj(z).filter(func(n):return g.dist(n,h.z)<=3 and g.landing_cell(n,s) and n not in g.traps)
		204:
			return allies(g,s,z,true).filter(func(n):return D.unit_type(g.units[n].k)=="龙裔" and can_push(g,z,n))
	return []

static func targets(g,k,s):
	var h=g.heroes[s]
	var out=[]
	if k==208 and not g.units.values().any(func(a):return a.s==s and a.phantom and reach(g,k,s,a.z)):
		return g.adj(h.z).filter(func(n):return g.landing_cell(n,s) and n not in g.traps)
	for v in g.units.values():
		var z=v.z
		if not reach(g,k,s,z):continue
		var soldier=v.k in D.ARMY
		if v.s!=s:
			if g.concealed(v):continue
			if soldier and k in [182,207]:out.append(z)
			if ((k==191 and v.mark>=g.turn) or (k==204 and soldier)) and options(g,k,z,[]):out.append(z)
			continue
		match k:
			170:
				if soldier and z not in g.traps and v.id not in g.realm.halted and options(g,k,z,[]):out.append(z)
			172,198:
				if soldier and v.hp<g.maxhp(v):out.append(z)
			176:
				if soldier and options(g,k,z,[]):out.append(z)
			186:
				if v.k not in D.BUILDINGS and v.shield and options(g,k,z,[]):out.append(z)
			189:
				if (v.k in D.MACHINES or v.k in D.BUILDINGS) and v.exhaust:out.append(z)
			196:
				if D.unit_type(v.k)=="恶魔":out.append(z)
			202:
				if D.unit_type(v.k)=="灵狐" and h.used>=2 and options(g,k,z,[]):out.append(z)
			208:
				if v.phantom and not v.shield:out.append(z)
	return out

static func shift(g,u,n):
	var old=u.z
	g.move_to(u,n,[n])
	if u.hp>0:
		g.V.terrain(g,u,old,[n])
		walked(g,u,old,[n],false)

static func entry(g,u,p):
	if not p:return
	var a=p[0]
	match u.k:
		9,185,194:shift(g,g.units[a],p[1])
		92,110:g.heal(g.units[a],1,u.id)
		173:g.units[a].plate+=1
		188:g.heal(g.units[a],2 if p[1]==u.z else 1,u.id)
		193:
			g.traps[p[1]]=g.traps[a]
			g.traps.erase(a)
			g.events.append({"t":"relocate_trap","a":a,"z":p[1],"k":g.traps[p[1]].k})

static func spell(g,k,z,p):
	var v=g.units.get(z)
	var n=p[0] if p else -1
	match k:
		170:
			var w=g.units[n]
			# Check both shadows against the original positions before exchanging.
			for a in [v,w]:
				var mirror=g.neighbors(a,72)
				if mirror or a.k in [76,153]:
					a.shadow=a.z
					a.shade_end=g.turn+(2 if mirror or a.k==76 else 0)
					a.returning=(g.RETURN_NEXT if mirror else 0)|(g.RETURN_NOW if a.k==153 else 0)
			g.V.Answers.swap(g,v,w)
		172:
			g.heal(v,2)
			v.bandaged=g.turn
		175:g.traps[z]={"k":175,"s":g.side}
		176:shift(g,v,n)
		182:
			if v.shield:g.damage_after_defence(v,1,true)
			else:
				g.pay_armor(v,mini(2,v.armor+v.plate))
				g.hit(z,2,false,"碎盾",k)
		186:
			v.shield=false
			g.V.broken(g,v)
			g.units[n].shield=true
		189:v.plate+=3
		191:
			var duration = maxi(2, v.mark - g.turn)
			g.give_mark(g.units[n], g.take_mark(v), duration)
			g.hit(z,2,false,"迁徙哨箭",k)
		196:
			g.hit(z,v.hp,true,"献祭")
			if g.winner<0:
				for cell in allies(g,g.side,z,true):g.units[cell].plate+=2
		198:g.heal(v,3 if v.rage else 2)
		202:
			var index=g.events.size()
			g.move_to(g.heroes[g.side],n,[n])
			g.events[index].blink=true
		204:g.push(v,n)
		207:
			if v.curse>=g.turn:v.slow=maxi(1,v.slow)
			else:g.apply_curse(v,1)
		208:
			if v:v.shield=true
			else:g.summon_phantom(z)

static func walked(g,u,old,path,voluntary):
	if u.hp<=0 or u.k not in D.ARMY or not path:return
	var h=g.heroes[u.s]
	var before=old
	for cell in path:
		if h.get("beacon",-1)!=g.turn and g.dist(before,h.z)<3 and g.dist(cell,h.z)>=3:
			for a in g.units.values():
				if a.s==u.s and a.k==180:
					u.plate+=2
					h.beacon=g.turn
					g.active_structures[a.id]=true
					break
		if u.k==203 and not u.proc and before in g.ice and g.ice[before].s==u.s and cell not in g.ice:
			g.freeze_ground(cell,u.s)
			u.proc=true
		before=cell
	if voluntary and u.k==187 and not u.proc:
		u.proc=true
		for n in allies(g,u.s,old,true):
			if n!=u.z and D.unit_type(g.units[n].k,g.units[n].phantom)=="人类":g.offer_walk(g.units[n],"跟进",old)

static func returned(g,u):
	var h=g.heroes[u.s]
	if h.get("home_lamp",-1)==g.turn or not g.neighbors(u,200):return
	h.home_lamp=g.turn
	g.signal_neighbor(u,200)
	g.heal(u,2)

static func after_attack(g,u,v,z,partner):
	match u.k:
		184:
			if u.hp<=2 and not u.proc:
				u.proc=true
				g.offer_walk(u,"调位")
		197:
			if v.hp<=0 and v.k in D.BUILDINGS:
				for n in allies(g,u.s,z,true):
					var a=g.units[n]
					if a.id!=u.id and a.birth<g.turn and g.dist(u.z,n)<=2:g.offer_walk(a,"补位",z)
		199:
			if v.k not in D.ARMY or not g.far(u) or u.proc:return
			u.proc=true
			for n in allies(g,u.s,u.z,true):
				var a=g.units[n]
				if D.unit_type(a.k)!="兽人" or g.far(a):continue
				for to in g.adj(n):
					if g.dist(to,g.heroes[u.s].z)>=3:g.offer_walk(a,"远袭",to)
		201:
			if g.flank(u,v) and not u.proc:
				u.proc=true
				if not partner or partner.hp<=0:return
				if g.festival.has("v") and g.festival.v.responses.any(func(q):return q.id=="pinch"):
					partner.fan_step=g.turn
				else:g.offer_walk(partner,"调位")

static func dawn(g):
	for u in g.units.values():
		if u.s!=g.side:continue
		if u.k==206 and u.soul:
			for n in allies(g,u.s,u.z,true):
				if not g.units[n].shield:offer(g,u.z,n,"封灯")
		if u.k==190 and not u.proc:
			for n in allies(g,u.s,u.z,true):
				var a=g.units[n]
				if a.k not in D.MACHINES or a.plate+a.armor<1 or a.id in g.realm.halted:continue
				a.rail=u.z
				for cell in g.adj(n):
					if g.landing_cell(cell,u.s):offer(g,n,cell,"分轨")

static func offer(g,a,z,kind):
	if z in g.steps:
		var step=g.steps[z]
		if step[0]!=a:
			if step.size()==2:step.append({})
			if step[2] is Dictionary:step[2][a]=kind
	else:g.steps[z]=[a,kind]

static func end_options(g):
	var options={}
	for u in g.units.values():
		if u.s!=g.side or u.hp<=0:continue
		if u.k==179 and not u.used and u.get("moved",-1)!=g.turn:
			var targets=g.repairs(u.z)
			if targets:options["repair"+str(u.z)]=targets
		if u.k==205 and not u.used and g.players[g.side].energy>=3:
			for a in g.units.values():
				if a.s==u.s and a.id!=u.id and D.unit_type(a.k)=="龙裔" and g.dist(a.z,u.z)<=2:
					if not options.has("nest"):options.nest=[]
					if a.z not in options.nest:options.nest.append(a.z)
	return options

static func finish(g,choices):
	var allowed=end_options(g)
	var selected={}
	var vows=[]
	if choices is Array:
		for pair in choices:
			if not pair is Array or pair.size()!=2 or not pair[0] is String:return false
			if pair[0] in allowed:
				if pair[0] in selected or pair[1] not in allowed[pair[0]]:return false
				selected[pair[0]]=pair[1]
			else:vows.append(pair)
		if not g.side and g.festival.has("v"):
			if not g.V.Answers.pay_end(g,vows):return false
		elif vows:return false
	else:
		for key in allowed:
			var cells=allowed[key]
			cells.sort_custom(func(a,b):return g.units[a].hp<g.units[b].hp)
			selected[key]=cells[0]
	for key in selected:
		var a=g.units[selected[key]]
		if key=="nest":
			if g.players[g.side].energy>=3:a.plate+=2
		else:g.heal(a,2,g.units[int(key.substr(6))].id)
	return true

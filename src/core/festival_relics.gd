extends RefCounted
## All targeting, payment and consumption live inside the battle, never the HUD.
const Items=preload("res://data/festival_items.gd")
const T=preload("res://src/core/festival_treasures.gd")
const DATA=Items.RELICS
const DB=preload("res://data/cards.gd")

static func install(f,slots):
	f.slots=slots.duplicate()
	f.uses={}
	f.next_use={}
	f.charges={"gear":0,"coal":0,"wake":0}
	f.fallen=-1
	for id in slots:
		f.uses[id]=(T.ALL if f.has("v") else DATA)[id][2]
		f.next_use[id]=0

static func equipped(f,id):
	return id in f.get("slots",[]) and (f.slots.find(id)!=2 or "seal" not in f.curses)

static func charge(f,id,amount):
	if equipped(f,id):f.charges[id]=mini(6 if id=="chalice" else Items.CHARGED[id],f.charges[id]+amount)

static func delay(g,id):
	return maxi(0,g.festival.next_use[id]-g.players[0].round)

static func reason(g,id):
	var f=g.festival
	if f.is_empty() or id not in f.slots:return "未装备"
	if not equipped(f,id):return "封匣 · 第三槽封印"
	if g.side!=0 or g.winner>=0 or g.drafting:return "等待己方行动"
	if g.pending_fatigue or not g.pending_magic.is_empty():return "正在结算"
	if not g.steps.is_empty():return "请先处理额外移动"
	if f.uses[id]<=0:return "本战次数用尽"
	if g.players[0].round==1 and "silence" in f.curses:return "哑钟 · 首次行动禁用"
	if delay(g,id)>0:return "冷却还剩 %d 轮"%delay(g,id)
	var cost=g.V.relic_price(g,id) if f.has("v") else DATA[id][4]
	if g.players[0].energy<cost:return "需要 %d 能量"%cost
	if id in f.charges and f.charges[id]<(3 if id=="gear" else 1):return "蓄能不足"
	if id=="ghost" and f.fallen<0:return "尚无阵亡士兵"
	if g.heroes[0].hp<=life_cost(f,id):return "支付后无法存活"
	return ""

static func life_cost(f,id):
	return int("toll" in f.curses and not f.has("toll"))+int(id in ["cinder","ember"])*2

static func empty(g,z):
	return g.free_cell(z) and not g.unscouted(z,0) and z not in g.traps

static func options(g,id):
	if reason(g,id)!="":return []
	if g.festival.has("v"):return T.new(g,id).plans()
	var h=g.heroes[0]
	var p=g.players[0]
	var allies=[]
	var foes=[]
	var out=[]
	var free=[]
	for z in g.units:
		if g.units[z].s==0:allies.append(z)
		elif not g.hidden_at(z,0):foes.append(z)
	for z in 81:
		if g.dist(h.z,z)<=3 and empty(g,z):free.append(z)
	var self_only=[[h.z,-1]]
	match id:
		"lion":return self_only if allies.any(func(z):return g.dist(h.z,z)==1 and not g.units[z].shield) else []
		"coal":return self_only if h.hp<g.maxhp(h) else []
		"wake":return self_only if p.energy<10 else []
		"ember":return self_only if foes.any(func(z):return g.dist(z,h.z)==1) else []
		"cinder":return self_only
		"castle":return self_only if h.shield else []
		"oil":return self_only if h.w>=0 and h.dur<(g.C[h.w].dur+int(h.get("tempered",false))) else []
		"plume":return self_only if p.hand.size()<g.HAND_LIMIT and not p.pile.is_empty() else []
		"marshal":return self_only if allies.any(func(z):return g.units[z].k in DB.ARMY and g.formed(g.units[z]) and g.units[z].hp<g.maxhp(g.units[z])) else []
		"howl":return self_only if allies.any(func(z):return g.units[z].k not in DB.BUILDINGS and g.units[z].hp<g.maxhp(g.units[z])) else []
		"charge":return self_only if allies.any(func(z):return g.units[z].k in DB.ARMY and g.far(g.units[z])) else []
		"fang","ghost","lure","stone","moon","veil","sleet","grove":
			if id in ["moon","veil"] and h.id in g.realm.halted:return []
			var reach=3 if id in ["lure","sleet","grove"] else (2 if id in ["fang","moon"] else 1)
			for z in free:
				if g.dist(z,h.z)<=reach:out.append([z,-1])
		"scale":
			if p.energy<10:
				for z in g.ice:
					if g.ice[z].s==0:out.append([z,-1])
		"wing","arrow","lens","dust","torchpot","beat":
			for z in foes:
				var u=g.units[z]
				if id=="wing" and (z%9==h.z%9 or z/9==h.z/9) and u.k not in DB.BUILDINGS and g.push_pos(h.z,z)>=0:out.append([z,-1])
				if id=="arrow" and u.k not in DB.BUILDINGS and u.mark<g.turn:out.append([z,-1])
				if id=="lens" and u.mark>=g.turn:out.append([z,-1])
				if id=="dust" and u.shield:out.append([z,-1])
				if id=="torchpot" and u.k in DB.BUILDINGS:out.append([z,-1])
				if id=="beat" and u.hp<g.maxhp(u):out.append([z,-1])
		_:
			for z in allies:
				var u=g.units[z]
				var army=u.k in DB.ARMY
				var structure=u.k in DB.BUILDINGS
				var shadow=u.shade_end>=g.turn and u.shadow>=0
				match id:
					"gear":
						if u.k in g.MACHINES and (u.ap<g.action_cap(u) or u.used or u.exhaust or u.rest):out.append([z,-1])
					"glass":
						if shadow and empty(g,u.shadow) and u.id not in g.realm.halted:out.append([z,u.shadow])
					"crescent":
						if shadow and foes.any(func(a):return g.dist(a,u.shadow)==1):out.append([z,-1])
					"banner":
						if army and u.used==0:out.append([z,-1])
					"anchor":
						if z!=h.z and h.armor>=2:out.append([z,-1])
					"scroll":
						if not structure and g.dist(h.z,z)<=2 and (not u.shield or u.ap<g.action_cap(u)):out.append([z,-1])
					"vow":
						if not structure and u.shield:out.append([z,-1])
					"kiln":
						if structure and p.energy<10:out.append([z,-1])
					"rivet":
						if (structure or u.k in g.MACHINES) and u.hp<g.maxhp(u):out.append([z,-1])
					"pact":
						if army and not u.phantom and not u.get("spirit",false):out.append([z,-1])
					"ferry","bell":
						if u.phantom and (id=="ferry" or h.hp<g.maxhp(h)):out.append([z,-1])
					"chime":
						if u.soul and foes.any(func(a):return g.units[a].k in DB.ARMY):out.append([z,-1])
					"salve":
						if u.hp<g.maxhp(u):out.append([z,-1])
					"sand":
						if army and (u.exhaust or u.rest):out.append([z,-1])
					"rope","rail","clan":
						if u.id in g.realm.halted:continue
						if id=="rope" and army and g.dist(h.z,z) in [2,3]:
							for n in g.adj(h.z):
								if empty(g,n):out.append([z,n])
						if id=="rail" and structure:
							for n in g.adj(z):
								if empty(g,n):out.append([z,n])
						if id=="clan" and army:
							for step in [-9,9,-1,1]:
								for distance in range(1,4):
									var n=z+step*distance
									if not g.free_cell(n) or g.dist(z,n)!=distance or g.unscouted(n,0):break
									out.append([z,n])
									if n in g.traps or n in g.ice or n in g.realm.cells:break
	return out

static func pulse(g,z,n):
	for a in g.adj(z):
		if a in g.units and g.units[a].s==1:g.hit(a,n)

static func activate(g,slot,z,dest):
	var f=g.festival
	if slot not in range(f.get("slots",[]).size()):return false
	var id=f.slots[slot]
	if [z,dest] not in options(g,id):return false
	if f.has("v"):return T.new(g,id).use(z,dest)
	var p=g.players[0]
	var h=g.heroes[0]
	var u=g.units.get(z)
	p.energy-=DATA[id][4]
	if "toll" in f.curses and not f.has("toll"):
		f.toll=true
		g.hit(h.z,1,true,"荆冠")
	if id in ["ember","cinder"]:g.hit(h.z,2,true,"血契")
	match id:
		"lion","marshal","howl","charge","chime":
			if id=="chime":u.soul=false
			for v in g.units.values():
				if id=="chime" and v.s==1 and v.k in DB.ARMY and not g.hidden_at(v.z,0):v.slow=maxi(1,v.slow)
				if v.s!=0:continue
				if id=="lion" and g.dist(v.z,h.z)==1:v.shield=true
				if id=="marshal" and v.k in DB.ARMY and g.formed(v):g.heal(v,1)
				if id=="howl" and v.k not in DB.BUILDINGS and v.hp<g.maxhp(v):v.boost+=2
				if id=="charge" and v.k in DB.ARMY and g.far(v):v.ap+=1
		"gear":
			f.charges.gear-=3
			u.used=0
			u.ap=g.action_cap(u)
			u.rest=false
			u.exhaust=false
		"fang","ghost","stone":
			var k={"fang":149,"ghost":f.fallen,"stone":11}[id]
			var w=g.spawn(k,0,z)
			if id!="stone":
				w.hp=2
				if id=="ghost":
					w.phantom=true
					g.Festival.phantom(g,w)
				else:
					w.spirit=true
					w.ap=2
			g.events.append({"t":"card","id":w.id,"z":z,"k":k})
		"coal":
			g.heal(h,f.charges.coal)
			f.charges.coal=0
		"wake":
			var gain=mini(10-p.energy,f.charges.wake)
			p.energy+=gain
			f.charges.wake-=gain
		"glass":
			var valid=u.returning
			g.move_to(u,dest,[dest],false,true)
			u.shadow=z
			u.returning=valid
		"clan":
			var step=signi(dest-z)*(9 if absi(dest-z)>=9 else 1)
			for cell in range(z+step,dest+step,step):
				g.move_to(u,cell,[cell])
				if u.hp<=0 or g.winner>=0 or u.z!=cell or u.id in g.realm.halted:break
		"banner":
			u.ap+=2
			u.shield=true
		"anchor":
			g.Festival.spend_armor(h,2)
			u.armor+=3
		"scroll":
			u.ap=maxi(u.ap,mini(g.action_cap(u),u.ap+2))
			u.shield=true
		"vow":
			u.shield=false
			u.boost+=3
		"kiln":
			g.hit(z,u.hp,true,"微型熔炉")
			p.energy=mini(10,p.energy+2)
		"rivet":
			g.heal(u,3)
			if u.hp==g.maxhp(u):u.armor+=1
		"lure":g.traps[z]={"s":0,"k":13}
		"arrow":
			u.mark=g.turn+2
			for a in g.adj(z):
				if a in g.units and g.units[a].s==1 and g.units[a].mark>=g.turn:g.hit(a,2)
		"pact":
			h.boost+=mini(4,u.hp)
			g.hit(z,u.hp,true,"献祭")
		"ember":pulse(g,h.z,2)
		"veil","moon":
			var origin=h.z
			g.move_to(h,z,[z],false,true)
			if id=="veil":
				h.shadow=origin
				h.shade_end=g.turn+2
				h.returning=g.RETURN_NOW|g.RETURN_NEXT
		"crescent":
			pulse(g,u.shadow,3)
			u.shade_end=-1
			u.returning=0
		"wing":
			g.push(u,h.z)
			g.freeze_ground(z,0)
		"scale":
			g.ice.erase(z)
			h.armor+=2
			p.energy+=1
		"ferry":
			u.expires=u.get("expires",u.birth+2)+4
			g.heal(u,2)
		"bell":
			g.hit(z,u.hp,true,"消散")
			g.heal(h,3)
		"salve":g.heal(u,2 if u.k==12 else 4)
		"lens":
			u.mark=-1
			g.hit(z,3)
		"oil":h.dur=mini((g.C[h.w].dur+int(h.get("tempered",false))),h.dur+2)
		"sand":
			u.exhaust=false
			u.rest=false
			u.ap+=1
		"dust":
			u.shield=false
			p.energy=mini(10,p.energy+1)
		"rope","rail":g.move_to(u,dest,[dest],false,true)
		"plume":g.draw_card(0)
		"torchpot":
			g.hit(z,4)
			pulse(g,z,1)
		"grove":
			for a in g.adj(z):
				if a in g.units and g.units[a].s==1:g.units[a].mark=g.turn+2
		"sleet":
			for a in g.adj(z)+[z]:g.freeze_ground(a,0)
		"cinder":g.hit(g.heroes[1].z,2,true,"祭坛烙铁")
		"castle":
			h.shield=false
			h.armor+=4
		"beat":g.hit(z,mini(3,g.maxhp(u)-u.hp))
	f.uses[id]-=1
	f.next_use[id]=p.round+DATA[id][3]
	p.cap=maxi(p.cap,p.energy)
	g.last="发动 · "+DATA[id][0]
	g.Festival.note(g,0,g.last,id)
	return true

# For automated blue-side play. No hidden draws or opponents' hands are scored.
static func plan(g):
	var f=g.festival
	if f.get("potions",0)>0 and g.heroes[0].hp<=g.maxhp(g.heroes[0])-4 and g.steps.is_empty():return ["potion",-1,-1]
	for i in f.slots.size():
		var id=f.slots[i]
		if id not in ["lion","gear","fang","wake","ghost","banner","marshal","rivet","salve","charge","howl","dust","plume","arrow","lens","ember","beat","torchpot","sand","coal","scroll","scale","oil","wing","cinder","anchor","glass"]:continue
		var choices=options(g,id)
		if choices.is_empty():continue
		if id=="glass" and g.heroes[0].hp>6:continue
		if id=="coal" and f.charges.coal<3 and g.heroes[0].hp>5:continue
		if id=="cinder" and g.heroes[1].hp>2:continue
		if id=="scroll" and g.players[0].energy<4:continue
		var pick=choices.front()
		if id in ["fang","ghost"]:
			for pair in choices:
				if g.dist(pair[0],g.heroes[1].z)<g.dist(pick[0],g.heroes[1].z):pick=pair
		return ["relic",i,pick[0],false,pick[1]]
	return []

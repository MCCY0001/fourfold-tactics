extends RefCounted
## Copperhammer. Work only with resolved actions and stable unit IDs. A key
## describes a mechanism, the card IDs are evidence, never the discovery key.
const D=preload("res://data/cards.gd")
const T=preload("res://data/hero_tactics.gd")
const HINTS={
	4:["修好的单位能赶上反攻吗？","在下次己方行动结束前，让它先出手。",[47,110]],
	6:["主炮休整时，谁能接上？","让另一名单位留到下一次行动再超载。",[49,107]],
	8:["临时护甲还能拿来做什么？","让履带破城机在护甲消失前耗甲进攻。",[111,48]],
	10:["超载后，能挡住反击吗？","在蒸汽工坊旁超载，让射手接下攻击。",[51,49]],
	12:["这层护甲能换来一次重击吗？","攻击前选择耗甲。面对残血敌人时，留甲可能更好。",[111]],
	11:["能把多余的护甲分给伤员吗？","让滚轮护工在受损机械旁攻击，随后耗甲抢修。",[109,48]]
}
var links={}
var drawn={}
var joined={}
var hints=[]
var repairs={}
var posts={}
var heat={}
var grants={}
var withdrawal={}
var spent={}
var stops=[]
var extra=0
var step_kind=""
var attacks={}
var shots={}
var damage_gain={}
var plated={} # unit kind -> point reached while trying a temporary-plate combo
var previous_hint=-1
var mastered={}
var borrowed=false
var campaign=false

func begin(g,p):
	spent={}
	stops=[]
	extra=0
	step_kind=""
	campaign=not g.festival.is_empty()
	borrowed=campaign and not p.side and p.t=="hit" and p.plus and p.u and p.u.get("borrow",-1)==g.turn and g.AttackEffects.resolve(g,p.u).is_empty()
	for k in g.players[0].hand: drawn[k]=true
	if p.side==0 and p.t=="step" and p.z in g.steps and p.u:
		var step=g.steps[p.z]
		step_kind=step[1] if step[0]==p.u.z else ""
		if step.size()>2 and step[2] is Dictionary:
			step_kind=step[2].get(p.u.z,step_kind)
		if step_kind=="撤离": attacks=threats(g,p.u)

func threats(g,u):
	var result={}
	for enemy in g.units.values():
		if not enemy.s or g.hidden_at(enemy.z,0): continue
		var attacker=enemy.duplicate()
		attacker.ap=1
		attacker.used=0
		attacker.exhaust=attacker.rest
		if u.z in g.strikes(attacker): result[enemy.id]=true
	return result

# Capture mitigation before hit() can discard a zero-damage attack. Armour
# points are consumed temporary first, then oldest permanent points first.
func blocked(g,v,incoming,pre_temp,pre_armor,remaining,needed,source):
	var permanent=pre_armor-v.armor
	var temporary=pre_temp-v.plate
	if permanent+temporary<=0: return
	var from_heat=use_heat(v.id,permanent,g.turn)
	consume_transfer(v.id,permanent)
	if g.side!=1 or source!="" or incoming<=0: return
	if from_heat:
		stops.append([10,"超载护甲挡伤",[51,v.k]])
	elif remaining==0 and needed and v.k not in D.BUILDINGS and g.beside(v,true):
		var origin=grants.get(v.id,{})
		var cards=[v.k]
		if origin.get("turn",-1)==g.turn-1 and temporary>0: cards.append(origin.k)
		stops.append([7,"临时甲挡伤" if temporary>0 else "常驻甲挡伤",cards])

func use_heat(id,amount,turn):
	var pool=heat.get(id,{})
	if not pool or turn>pool.turn+1 or amount<=0: return false
	var paid=mini(pool.older,amount)
	pool.older-=paid
	var used=mini(pool.left,amount-paid)
	pool.left-=used
	return used>0

func consume_transfer(id,amount):
	var origin=grants.get(id,{})
	if amount<=0 or not origin.get("transfer",false):return false
	var used=mini(origin.before,amount)
	origin.before-=used
	origin.left-=amount-used
	if origin.left<=0: grants.erase(id)
	return amount>used

func paid(g,u,amount,temporary):
	var from_heat=use_heat(u.id,amount-temporary,g.turn)
	var origin=grants.get(u.id,{})
	var transfer=consume_transfer(u.id,amount-temporary)
	var cards=[u.k]
	var source="常驻甲"
	if temporary>0:
		plated[u.k]=2
		source="临时甲"
		if origin.get("turn",-1)==g.turn: cards.append(origin.k)
	elif from_heat:
		source="超载甲"
		cards.append(51)
	elif transfer:
		source="转移甲"
		cards.append(origin.k)
	spent={"cards":cards,"source":source}

func fired(g,u,armor):
	if armor>0: heat[u.id]={"turn":g.turn,"older":u.armor,"left":armor}

func record(tr,i,label,ids,only=false):
	var cards=[]
	for k in ids:
		if k in D.LIST and k not in cards: cards.append(k)
	var entry={"id":i,"cards":cards,"only":only or (borrowed and i in [5,6,9])}
	if label not in links or (links[label].only and not entry.only):
		links[label]=entry
	if cards.size()>1 or i in [2,4,5,6,7,8,9,10,11]:
		for k in cards: joined[k]=true
	tr.record({T.BOOK[1][i][4]:true},label)

func hint():
	for i in hints:
		if i==previous_hint or (8 if i==12 else i) in mastered:continue
		if not links.values().any(func(e):return e.id==(8 if i==12 else i)):
			return i
	return -1

func resolved(tr,g,p):
	var own=p.side==0
	var turn=tr.clock_turn
	var u=p.u
	var card=p.k
	var hit=own and p.t=="hit" and u and p.v
	var dealt=false
	var killed=false
	var healed_self=false
	var fixed=[]
	var deployed=false
	for e in g.events:
		if e.t=="hit" and hit and e.id==p.v.id and e.source=="" and e.dmg>0:
			dealt=true
			killed=e.dead
		if e.t=="heal" and e.unit.s==0 and e.dmg>0 and (e.unit.k in D.BUILDINGS or e.unit.k in g.MACHINES):
			var provider=p.units.get(e.get("provider_id",-1),{})
			var tool=provider.get("k",card)
			if hit: tool=u.w if u.k==12 else u.k
			if hit and e.id==u.id: healed_self=true
			var style="工事维修" if tool in D.BUILDINGS else ("出击维修" if hit else ("部署维修" if tool in D.ARMY else "主动维修"))
			var item={"turn":g.turn,"style":style,"cards":[tool,e.unit.k],"only":campaign and tool<0}
			fixed.append(item)
			if D.CARDS[e.unit.k].get("atk",0)>0:
				repairs[e.id]=item
				hints.append(4)
		if e.t=="walk" and own and p.t=="walk" and u and e.id==u.id:
			posts.erase(u.id)
			if not p.by_wall and u.k in D.ARMY and g.beside(u,true):
				posts[u.id]=[turn,u.z]
	for a in g.units.values():
		if a.s: continue
		var old=p.units.get(a.id,{})
		if not old and own:
			if a.k in D.ARMY and not a.phantom and g.beside(a,true): deployed=true
			if a.k in D.BUILDINGS and p.t=="skill":
				record(tr,0,"技能筑墙",[])
				return
		if not old: continue
		if a.plate>old.plate and own:
			plated[a.k]=maxi(1,plated.get(a.k,0))
			if card==48 or step_kind=="转甲":
				grants[a.id]={"turn":turn,"k":48 if card==48 else u.k}
			if a.k==111 and a.plate+a.armor>=2: hints.push_front(8)
			if a.k==109: hints.push_front(11)
		if step_kind=="转甲" and own and a.armor>old.armor:
			grants[a.id]={"turn":turn,"transfer":true,"k":u.k,"before":old.armor,"left":a.armor-old.armor}
	if stops:
		var best=stops[0]
		for stop in stops:
			if stop[0]==10: best=stop
		record(tr,best[0],best[1],best[2])
		return
	if own and step_kind=="维修" and spent and fixed:
		record(tr,11,spent.source+"抢修",spent.cards+fixed[0].cards)
		return
	if own and step_kind=="撤离" and u and u.hp>0 and withdrawal.get(u.id,-1)==turn and attacks:
		if threats(g,u).is_empty():
			# Refine the preceding kill rather than granting a second kill.
			var item=tr.totals[5]
			if item.count==1:
				links.erase(item.ways[0])
				item.ways.clear()
			item.count-=1
			record(tr,5,"击杀后脱险",[u.k])
			return
	if hit and dealt:
		if u.k==111 and p.choice==-1 and p.units[u.id].armor+p.units[u.id].plate>=2 and not killed:
			hints.append(12)
		var over=p.plus and u.overloaded==turn
		if over:
			shots[u.id]=turn
			hints.append(6)
			if u.id in heat and heat[u.id].turn==turn: hints.push_front(10)
		if over and killed and p.v.k in D.BUILDINGS and healed_self and u.k==50:
			record(tr,9,"超载拆塔自修",[u.k])
			return
		if spent and extra>0:
			var name=spent.source+"增伤"
			damage_gain[name]=damage_gain.get(name,0)+extra
			record(tr,8,name,spent.cards)
			return
		if over:
			for prev in p.units.values():
				if prev.s==0 and prev.id!=u.id and prev.exhaust and prev.overloaded==turn-2 and shots.get(prev.id,-1)==turn-2:
					record(tr,6,"交替超载",[prev.k,u.k])
					return
		var repair=repairs.get(u.id,{})
		if repair and turn<=repair.turn+2 and not healed_self:
			repairs.erase(u.id)
			record(tr,4,repair.style+"后反攻",repair.cards+[u.k],repair.only)
			return
		if over and killed:
			var splash=g.events.any(func(e):return e.t=="hit" and e.unit.s==1 and e.id!=p.v.id and e.source=="" and e.dmg>0)
			var cards=[u.k]
			if p.units[u.id].salvo: cards.append(52)
			elif g.neighbors(u,51) and not D.CARDS[u.k].has("over"): cards.append(51)
			if u.k==107: withdrawal[u.id]=turn
			record(tr,5,"溅射收割" if splash else "超载收割",cards)
			return
		if posts.get(u.id,[])==[turn,u.z] and p.by_wall:
			record(tr,2,"进驻后出击",[u.k])
			return
	if fixed:
		var fix=fixed[0]
		record(tr,3,fix.style,fix.cards,fix.only)
	elif deployed:
		record(tr,1,"依墙部署",[card])

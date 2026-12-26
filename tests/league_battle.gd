extends "res://src/core/battle.gd"
## Pair on unchanged slots. Initial protection, mulligan, crystal, fatigue and
## the sequence of commands all use ordinary play. No deck IDs reach Policy.
# Reproduce the original four fields without activating the later forest
# update. --live-fields exercises the actual map rules and all eight fields.
var live_fields = false
var explain = false
var orders = [[],[]]
var audit = []
var tags = []
var setup_cards = []
var entries = []
var opening_protection = [false,false]


func choose(depth=0):
	if not explain or depth<0: return super.choose(depth)
	var policy=Policy.new()
	var cmd=policy.decide(self,depth)
	ai_stats.families=policy.by_kind
	ai_stats.reserve=policy.keep_energy
	ai_stats.waiting=policy.prepared.keys()
	ai_stats.scored=policy.best
	ai_stats.chosen=cmd
	ai_stats.reason="direct" if policy.best_score>=10000 else ("lookahead" if ai_stats.nodes>0 else "ranking")
	ai_stats.active=side
	ai_stats.energy=players[side].energy
	ai_stats.round=players[side].round
	if cmd[0]=="card": ai_stats.card=players[side].hand[cmd[1]]
	return cmd


func frame():
	var troops=[]
	for u in units.values():
		troops.append([u.z,u.s,u.k,u.hp,u.armor+u.plate,int(u.shield),int(u.phantom),u.ap,u.w,int(u.soul),u.rage,int(u.mark>=turn),int(u.curse>=turn)])
	return [troops,traps.keys(),ice.keys(),audit[0][5],audit[1][5],players[0].hand.duplicate(),players[1].hand.duplicate(),players[0].energy,players[1].energy]


func advance_realm(s):
	if live_fields: super.advance_realm(s)


func deck_pile(s, counts):
	return super.deck_pile(s,counts) if orders[s].is_empty() else orders[s].duplicate()


func draw_card(s, staged = false):
	super.draw_card(s,staged)
	if drafting and players[s].hand.size()==3+int(s!=first_side):
		opening_protection[s]=players[s].hand.all(func(k):return not opening_play(k))


static func paired(old, cards):
	var order = old.duplicate()
	var missing = []
	var spare = cards.duplicate()
	for n in order.size():
		if order[n] in spare: spare.erase(order[n])
		else: missing.append(n)
	for n in missing.size():
		order[missing[n]]=spare[n]
	return order


func observe(labels,openings):
	audit=[]
	tags=labels
	setup_cards=[]
	entries=[]
	for s in 2:
		var p=players[s]
		# Rounds observed, setup seen/legal/played, payoff, payoff events, skills,
		# initial protection, mulligan mask, hand after protection and next cards.
		var mask=0
		for slot in opening_discards(s): mask |= 1<<slot
		audit.append([0,0,0,0,0,0,0,int(opening_protection[s]),mask,p.hand.duplicate(),[]])
		setup_cards.append(openings.get(tags[s],[]))
		tags[s]=tags[s].trim_prefix("~")
		entries.append(tags[s].length()==2 and not setup_cards[s].is_empty())


func benefit(s):
	if not audit or not entries[s]: return
	var row=audit[s]
	if not row[4]: row[4]=maxi(1,players[s].round)
	row[5]+=1


func act(t,a=-1,z=-1,plus=false,choice=-1,staged=false):
	if not audit: return super.act(t,a,z,plus,choice,staged)
	var s=side
	var p=players[s]
	var r=audit[s]
	var id=tags[s]
	var k=p.hand[a] if t=="card" else -1
	var v=units.get(z)
	var u=units.get(a) if t in ["walk","hit","step","return"] else null
	var hp=v.hp if v else 0
	var yes=false
	if not r[0]: r[10]=[p.hand.duplicate(),p.pile.slice(-6)]
	r[0]=p.round
	if t=="skill": r[6]+=1
	if entries[s]:
		if not r[2]:
			for c in p.hand:
				if c not in setup_cards[s]: continue
				if not r[1]: r[1]=p.round
				if C[c].c<=p.energy and not targets(c,s).is_empty():
					r[2]=p.round
					break
		if k in setup_cards[s] and not r[3]: r[3]=p.round
		if t=="hit":
			match id:
				"HA": yes=(u.k in [31,137,138] or u.w==33) and formed(u)
				"HB": yes=u.k==140 and u.shield
				"DA": yes=u.k==47 and beside(u,true)
				"DB": yes=plus and not overload_effects(u).is_empty()
				"DC","EC": yes=choice!=-1
				"EA": yes=v.mark>=turn
				"OA": yes=v.k in DB.BUILDINGS and u.k in [66,89,130]
				"OB": yes=u.rage>0
				"OC": yes=far(u) and (u.k==135 or (u.k==133 and v.k in DB.ARMY))
				"FB": yes=flank(u,v) and (u.k in [73,76,155] or u.flank or neighbors(u,74))
				"FC": yes=(u.k==12 and u.used==1) or (u.k==157 and heroes[s].used>=2)
				"LA": yes=u.w==162 and z in ice and ice[z].s==s
				"LB": yes=u.w==164 and hard_backstop(a,z)
				"SA": yes=u.soul and u.k in [84,87,114]
				"SB": yes=u.w==116 and v.curse>=turn
				"SC": yes=u.phantom
		if t=="step":
			match id:
				"EB": yes=steps[z][1]=="游射"
				"DC": yes=steps[z][1] in ["维修","转甲"]
				"OA": yes=steps[z][1] in ["撞城","突破","鼓舞"]
		if id=="EA" and (k==57 or t=="skill"): yes=v.mark>=turn
		if id=="MA" and ((t=="card" and plus) or t=="skill"): yes=true
		if id=="MC" and k in [127,128]: yes=not selected_cells(choice).is_empty()
		if id=="FA": yes=t=="return" or (k==154 and not selected_cells(choice).is_empty())
		if id=="FB" and k==156: yes=hunt_damage(z)>3
		if id=="EC" and k==152: yes=not selected_cells(choice).is_empty() and traps.keys().any(func(n):return traps[n].s==s and dist(n,z)<=2)
		if id=="DC" and k==109: yes=choice!=[z]
	var drained_before=drained
	if not super.act(t,a,z,plus,choice,staged): return false
	if t=="hit" and v.hp==hp and id not in ["DB","SA","EC","DC"]: yes=false
	if id=="MB" and t=="hit" and drained and not drained_before: yes=true
	if id=="HB" and (k in [43,139,140] or t=="skill") and ((v and v.shield) or (z in units and units[z].shield)): yes=true
	if id=="DA" and k==106 and z in units and beside(units[z],true): yes=true
	if id=="HC" and u and (u.plate>0 or (u.k==143 and u.shield)) and t in ["walk","hit"]: yes=true
	if id=="OA" and k==129 and not selected_cells(choice).is_empty(): yes=true
	for e in events:
		if e.t=="heal" and id in ["DA","DC","HB"] and e.unit.s==s:
			if (id=="DA" and e.unit.k in DB.BUILDINGS) or (id=="DC" and e.unit.k in MACHINES) or (id=="HB" and e.unit.shield): yes=true
		if e.t=="walk" and e.has("triggered"):
			var owner = s if t=="hit" or k==79 else 1-s
			if tags[owner]=="EC": benefit(owner)
		if e.t=="hit" and e.get("source_card",-1) in [125,126] and tags[1-e.unit.s]=="MC": benefit(1-e.unit.s)
	if yes: benefit(s)
	return true


func push(u, origin):
	var previous=u.z
	super.push(u,origin)
	if audit and tags[side]=="LB" and u.z!=previous: benefit(side)


func move_to(u,z,route,forced=false,returning=false):
	if audit and tags[1-u.s]=="LA" and u.k not in FLY and z in ice and ice[z].s!=u.s: benefit(1-u.s)
	super.move_to(u,z,route,forced,returning)


func apply_curse(u, amount):
	if audit and tags[side]=="SB" and u.curse<turn: benefit(side)
	super.apply_curse(u,amount)


func extend_phantom(a):
	if audit and tags[a.s]=="SC": benefit(a.s)
	super.extend_phantom(a)


func end_effects():
	if not audit:
		super.end_effects()
		return
	var id=tags[side]
	var before=0
	if id in ["OC","LC","SA"]: before=status_value(id)
	super.end_effects()
	if id in ["OC","LC","SA"] and status_value(id)>before: benefit(side)


func status_value(id):
	if id=="SA": return heroes[side].hp
	var total=0
	for u in units.values():
		if id=="OC":
			if u.s==side: total+=u.plate
		elif u.s==side: total+=u.armor+int(u.shield)
		else: total-=u.hp
	return total

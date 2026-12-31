extends "res://src/core/ai_actions.gd"
## Selective search. Score families first, then resolve contested lines on
## private copies. Fixed limits keep decisions independent of frame rate.
var remaining = 0
var depth = 0
var budget = 0
var rank = 0


var queue = []
var high = -INF
var result = []


func decide(board, mode):
	start(board,mode)
	return advance()


func start(board, mode):
	rank = board.festival.get("difficulty",0) if board.side==1 else 0
	setup(board, mode>0 or rank>=4)
	budget = 40+rank*16 if rank else (256 if deep else 64)
	remaining = budget
	depth = 3+mini(7,rank/2) if rank else (7 if deep else 4)
	result = g.rank_actions(self)
	g.ai_stats = {"candidates":by_kind.size(),"nodes":0,"primary":result[0]}
	board.ai_stats = g.ai_stats
	if result!=best or best_score>=10000 or best[0]=="end":
		return
	if rank>=3 or should_search or (foe.hp<=5 and best_score>=55 and by_kind.size()>1):
		queue = by_kind.values()


# Live play may yield between lines. Timing never changes the selected move.
func advance(deadline = -1):
	while not queue.is_empty() and remaining>0:
		if deadline>=0 and Time.get_ticks_usec()>=deadline:
			return []
		var candidate = queue.pop_front()
		var value = line(candidate[1],candidate[0])
		if value>high:
			high = value
			result = candidate[1]
		if value>=100000:
			break
	g.ai_stats.nodes = budget - remaining
	return result


func line(cmd, prior):
	var t = g.preview_copy(true)
	var pos = foe.z
	var enemy_hp = foe.hp
	var own_hp = hero.hp
	var score = prior
	for step in depth:
		if remaining==0:
			break
		remaining-=1
		if cmd[0]=="end":
			t.finish_turn()
			break
		if not t.act.callv(cmd):
			return -INF
		if t.winner>=0:
			return (100100-step) if t.winner==side else -100000
		if step>0:
			score -= 3
		pos = t.heroes[1-side].z
		var hit = next_strike(t,pos)
		if hit.is_empty() and t.heroes[1-side].hp<=5+rank and step+1<depth and t.players[side].energy>=1:
			# Continue a forced line through a spell, equipment or a charge.
			hit = t.rank_actions()
			if hit[0] not in ["skill","card","hit","walk"]:
				break
		if hit.is_empty():
			break
		cmd = hit
	if t.winner>=0:
		return 100000 if t.winner==side else -100000
	var me = t.heroes[side]
	var them = t.heroes[1-side]
	score += 14*(enemy_hp-them.hp)+6*(me.hp-own_hp)
	var risk = 0
	for v in t.units.values():
		if v.s==side or v.rest: continue
		var w = t.weapon(v)
		var reach = w.r if v.k in t.DB.BUILDINGS else w.r + maxi(0,t.C[v.k].ap-1-v.slow)
		if t.dist(v.z,me.z)<=reach:
			risk += w.atk
	if rank>=2:
		# Increasing value for visible counterplay, protection and objective control.
		var caution=minf(4.,rank*.24)
		score-=maxi(0,risk-me.armor-me.plate)*caution if not me.shield else 0.
		score+=caution*(int(me.shield)*2+mini(me.armor,4))
		if rank>=4:
			for u in t.units.values():
				if u.s!=side:continue
				if u.z in t.realm.cells and t.terrain in [t.Realm.FLAG,t.Realm.DRUM]:
					score+=caution*2
				if rank>=6 and u.k in t.DB.ARMY and t.dist(u.z,them.z)<=2:score+=caution
	if risk>=me.hp+me.armor+me.plate and not me.shield:
		score -= 160
	return score


func next_strike(t,z):
	var chosen = []
	var max_loss = -1
	for u in t.units.values():
		if u.s!=side or u.ap<1 or z not in t.strikes(u):
			continue
		var target = t.units[z]
		var effects = t.overload_effects(u)
		var loss = t.power(u,target)+effects.get("damage",0)
		var pay = t.attack_options(u)
		if not pay.is_empty() and loss<target.hp:
			loss+=2
		loss = t.damage_after_defence(target,loss)
		if loss>max_loss:
			max_loss=loss
			chosen = ["hit",u.z,z,not effects.is_empty(),-1 if pay.is_empty() else pay[0]]
	return chosen

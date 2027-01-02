extends RefCounted
## Only public, legal actions. Cache the hand with the board highlights,
## so the mobile card layer and the turn button answer the same question.
var actors = []
var movable = []
var revision = 0
var playable = []
var after_crystal = []
var waiting_recruit = false
var skill_ready = false
var drained = false
var dirty = true
var last_state = []


static func affordable(g, k,slot=-1):
	var energy = g.players[0].energy
	return energy < 10 if k == g.DB.CRYSTAL else energy >= (g.hand_cost(0,slot) if slot>=0 else g.C[k].c)


func has_card(g):
	for i in g.players[0].hand.size():
		var k=g.players[0].hand[i]
		if affordable(g,k,i) and not g.card_targets(0,i).is_empty():
			return true
	return false


static func card_issue(g, k,slot=-1):
	if k != g.DB.CRYSTAL and g.festival.is_empty() and not g.DB.allowed(k,g.heroes[0].race):
		return "仅限%s使用" % g.H.ALL[g.C[k].race].race
	if not affordable(g,k,slot):
		return "能量已满，水晶留到稍后再用" if k == g.DB.CRYSTAL else "能量还差 %d 点" % ((g.hand_cost(0,slot) if slot>=0 else g.C[k].c) - g.players[0].energy)
	if not (g.card_targets(0,slot) if slot>=0 else g.targets(k,0)).is_empty():
		return ""
	if k in g.DB.ARMY:
		return "没有可部署的空格"
	if k in g.DB.BUILDINGS:
		return "没有可建造的空格"
	if k in [21,43]:
		return "范围内没有受伤的友军"
	if k == 23:
		return "2 格内没有需要补回行动点的友军"
	if k == 24:
		return "附近没有敌方建筑或受损的己方建筑"
	if k == 48:
		return "范围内没有己方建筑"
	if k==170:return "需要两名四邻士兵，双方脚下都不能有陷阱"
	if k in [172,198]:return "范围内没有受伤的己方士兵"
	if k==176:return "没有能向英雄靠近的士兵"
	if k==186:return "需要带盾角色和四邻无盾友军"
	if k==189:return "范围内没有超载休整的机械或建筑"
	if k==191:return "已标记目标的 2 格内还须有未标记的敌人"
	if k==196:return "范围内没有可献祭的恶魔"
	if k==202:
		if g.heroes[0].used<2:return "接应后才能使用，己方英雄本次行动还需攻击 %d 次" % (2-g.heroes[0].used)
		if g.heroes[0].id in g.realm.halted:return "英雄踏冰，本次不能瞬移"
		return "3 格内需要己方灵狐士兵和可供瞬移的落点"
	if k==204:return "需要龙裔贴近敌方士兵，并留出击退落点"
	if k==208:return "没有可授盾的幻魂或可召唤的空格"
	if k in [13,14,119,175]:
		return "2 格内没有可布设陷阱的空格" if k!=119 else "2 格内没有可召唤幻魂的空格"
	if k == 22:
		return "英雄踏冰，本次不能瞬移" if g.heroes[0].id in g.realm.halted else "2 格内没有可瞬移的空格"
	if k in [71,75]:
		return "3 格内没有能瞬移的友军"
	if k == 144:
		return "3 格内没有还能攻击的己方人类"
	if k in [41,64,65]:
		return "3 格内没有还能攻击的友军"
	if k == 52:
		return "没有能攻击的机械或建筑"
	if k == 70:
		return "需要生命至少为 2 且有行动点的己方士兵"
	if k == 131:
		return "需要生命至少为 2 的己方士兵"
	if k == 79:
		return "同一行或列没有可选的敌方角色"
	if k == 100:
		return "范围内没有敌方士兵"
	if k == 101:
		return "范围内没有敌方士兵或建筑"
	return "范围内没有可选目标"


static func skill_issue(g):
	if not g.talents or not g.skill_access[0]:
		return "本局无法使用英雄技能"
	var hero = g.heroes[0]
	var p = g.players[0]
	var free=g.V.extra_skill(g)
	if not free and hero.ready > p.round:
		return "技能冷却中，%d 轮后可用" % (hero.ready - p.round)
	if not free and p.energy < g.H.COST:
		return "能量还差 %d 点" % (g.H.COST - p.energy)
	if hero.race == 3 and not free:
		var life=g.V.price(g,2)
		if hero.hp<=life:return "血契 %d 需要至少 %d 点生命"%[life,life+1]
	if not g.skill_targets(0).is_empty():
		return ""
	match hero.race:
		0: return "3 格内没有受伤的友军"
		1: return "2 格内没有可建造的空格"
		4: return "2 格内没有能攻击的友军"
		5: return "英雄踏冰，本次不能瞬移" if hero.id in g.realm.halted else "3 格内没有可瞬移的空格"
	return "范围内没有可选敌人"


# Travel has no base cost. A visible landing effect can still hurt the
# traveller or consume action points. Do not infer anything from occupancy.
static func landing_risk(g, u, z):
	if z in g.traps and g.traps[z].s != u.s:
		return "陷阱"
	if u.k not in g.FLY:
		if z in g.ice and g.ice[z].s != u.s:
			return "霜地"
		if g.terrain == g.Realm.ICE and z in g.realm.cells:
			return "冰面"
	if g.terrain == g.Realm.FIRE and z in g.realm.cells:
		return "地火"
	return ""


static func is_waiting_recruit(g, u):
	return u.k in g.DB.ARMY and u.birth == g.turn and u.ap == 0 and u.spent == 0 and u.used == 0


func update(g):
	var p = g.players[0]
	var state = [g.turn,g.side,g.serial,p.energy,hash(p.hand),hash(g.steps),g.winner,g.drafting,g.skill_access[0]]
	if not dirty and state == last_state:
		return
	dirty = false
	last_state = state
	revision += 1
	actors.clear()
	movable.clear()
	playable.clear()
	after_crystal.clear()
	waiting_recruit = false
	skill_ready = false
	drained = false
	if g.side != 0 or g.winner >= 0 or g.drafting or not g.steps.is_empty():
		return
	for u in g.units.values():
		if u.s != 0:
			continue
		if is_waiting_recruit(g, u):
			waiting_recruit = true
		var moves = not g.routes(u).is_empty()
		if moves:
			movable.append(u.z)
		if moves or g.can_return(u) or g.realm.destination(g,u) >= 0 or not g.strikes(u).is_empty():
			actors.append(u.z)
	for i in p.hand.size():
		var k = p.hand[i]
		if affordable(g,k,i) and not g.card_targets(0,i).is_empty():
			playable.append(i)
	# Only a suggestion. A player may still spend the crystal on a skill,
	# save it, or play it with no follow-up. Never grant energy for a preview.
	if playable.size() == 1 and p.hand[playable[0]] == g.DB.CRYSTAL:
		var board = g.observed(0)
		for i in p.hand.size():
			var k = p.hand[i]
			if k != g.DB.CRYSTAL and g.hand_cost(0,i) == p.energy + 1 and not board.targets(k, 0).is_empty():
				after_crystal.append(i)
	skill_ready = not g.skill_targets(0).is_empty()
	drained = not (g.festival.get("potions",0)>0 and g.heroes[0].hp<g.maxhp(g.heroes[0])) and actors.is_empty() and not skill_ready and playable.is_empty()

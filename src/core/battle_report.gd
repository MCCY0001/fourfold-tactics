extends RefCounted
## Installed on a real classic battle only. Never copied to AI/search boards.
const DB = preload("res://data/cards.gd")
const Mastery = preload("res://data/classic_mastery.gd")
# Original report keys are read only when displaying an older archive.
const LEGACY_ATTACK = "普攻"
const METRICS = ["伤害","英雄受伤","有效治疗","抵挡","击败士兵","打牌","能量消耗","保留能量","技能","攻击","移动格数","血契","疲劳","抽牌","建筑","额外能量"]
var stats = [{},{}]
var cards = {}
var feats = {}
var timeline = []
var advance_ids = []
var shadows = {}
var strikes = {}
var sequence = 0
var command = 0
var origin = -1
var finishing_blow = ""
var mulligan = []

func inc(side, metric, amount=1):
	stats[side][metric] = stats[side].get(metric,0) + amount

func note(g, label, actor=-1, target=-1, amount=0, card=-1):
	sequence += 1
	timeline.append({"seq":sequence,"cmd":command,"turn":g.turn,"round":g.round_number(),
		"text":label,"actor":actor,"target":target,"amount":amount,"k":card})

func award(g, id, s, actor=-1, target=-1):
	if s!=0 or g.heroes[0].race!=id/3: return
	note(g,"战术达成  ·  "+Mastery.title(id),actor,target)
	if id not in feats: feats[id] = []
	feats[id].append(sequence)

func opening(g, slots=[]):
	mulligan = slots.duplicate()
	for k in g.players[0].hand: card_stat(k,"到手",1)

func use_card(g, k, cost):
	inc(g.side,"打牌")
	inc(g.side,"能量消耗",cost)
	if k==DB.CRYSTAL: inc(g.side,"额外能量")
	if k in DB.BUILDINGS: inc(g.side,"建筑")
	if g.side==0:
		card_stat(k,"打出",1)
		card_stat(k,"费用",cost)
		note(g,"打出  ·  "+DB.IN_PLAY[k].n,-1,-1,cost,k)

func card_stat(k, key, amount):
	if k not in DB.LIST: return
	if k not in cards: cards[k] = {}
	cards[k][key] = cards[k].get(key,0)+amount

func damage(g,v,amount,source,card):
	var s = v.s
	if v.k==12:
		if v.hp<=0:
			finishing_blow = ("我方" if s==0 else "对方")+"英雄"+("因"+source if source!="" else "")+"生命耗尽"
		inc(s,"英雄受伤",amount)
		note(g,("我方" if s==0 else "对方")+"英雄失去 %d 生命"%amount+("  ·  "+source if source!="" else ""),-1,v.id,amount,card)
	if source in ["血契","疲劳"]: inc(s,source,amount)
	if source=="怨咒" and s==1: award(g,22,0,-1,v.id)
	if source in ["血契","疲劳","消散","献祭","灰烬","地火","自伤"]:
		if source=="地火": inc(s,"环境伤害",amount)
		return
	if origin in [70,129,131] and s==g.side and card<0: return
	inc(1-s,"伤害",amount)
	if s==1 and (card>=0 or (g.side==0 and source!="怨咒")):
		card_stat(card if card>=0 else origin,"伤害",amount)
	if v.hp<=0 and v.k!=12:
		var category = "幻魂" if v.phantom else "建筑" if v.k in DB.BUILDINGS else "士兵"
		inc(1-s,"击败"+category)
		if s==0:
			card_stat(v.k,"阵亡",1)
			note(g,DB.CARDS[v.k].n+"  ·  被击败",-1,v.id,amount,v.k)

func healing(g,u,amount,provider_id):
	inc(u.s,"有效治疗",amount)
	if u.s!=0: return
	var k = origin
	if provider_id>=0:
		k = -1
		for a in g.units.values():
			if a.id==provider_id:
				k = a.k
				break
	card_stat(k,"治疗",amount)
	if u.k==12 or u.k in DB.BUILDINGS:
		note(g,("我方英雄" if u.k==12 else DB.CARDS[u.k].n)+"恢复 %d 生命"%amount,provider_id,u.id,amount,k)

func block(g, v, amount, k, cause="防护"):
	if amount<=0: return
	inc(v.s,"抵挡",amount)
	inc(v.s,cause,amount)
	if v.s==0:
		card_stat(k,"抵挡",amount)
		if k==42: award(g,0,0,v.id)
		if k==78: award(g,18,0,v.id)
		if k==83: award(g,21,0,v.id)
		if k in [42,78,83]:
			note(g,"%s 抵挡 %d 点伤害"%[DB.CARDS[k].n,amount],v.id,-1,amount,k)

func attack(g,u,v,armed,choice):
	inc(u.s,"攻击")
	origin = u.w if u.k==12 else u.k
	if u.s!=0: return
	if u.k==12: note(g,"我方英雄攻击"+("  ·  "+DB.CARDS[u.w].n if u.w>=0 else ""),u.id,v.id)
	if u.k==140 and u.shield: award(g,1,0,u.id)
	if u.k==49 and armed: award(g,4,0,u.id)
	if u.k==111 and choice!=-1: award(g,5,0,u.id)
	if u.k==151 and choice!=-1: award(g,8,0,u.id)
	if u.k==67 and u.rage>0 and u.get("rage_from_damage",false): award(g,13,0,u.id)
	if u.k==133 and v.k in DB.ARMY and g.far(u): award(g,14,0,u.id)
	if u.id in shadows and shadows[u.id].turn==g.turn and shadows[u.id].z==u.shadow:
		shadows[u.id].hit = true
		note(g,"留影后已攻击  ·  可尝试回影")
	if u.k==12 and u.w==38:
		strikes[g.turn] = strikes.get(g.turn,0)+1
		if strikes[g.turn]==2: award(g,17,0,u.id)

func blink(g,u,from,k):
	if u.s!=0: return
	shadows.erase(u.id)
	if k==71:
		shadows[u.id] = {"z":from,"hit":false,"turn":g.turn}
		note(g,"回影步  ·  已留下残影",u.id)

func returned(g,u):
	var shadow = shadows.get(u.id)
	if shadow and shadow.turn==g.turn and shadow.hit and u.z==shadow.z:
		award(g,15,u.s,u.id)
	shadows.erase(u.id)

func result(g):
	return {"stats":stats.duplicate(true),"cards":cards.duplicate(true),"feats":feats.duplicate(true),
		"timeline":timeline.duplicate(true),"win":g.winner==0,"rounds":g.round_number(),
		"hp":[maxi(0,g.heroes[0].hp),maxi(0,g.heroes[1].hp)],"reason":finishing_blow,"mulligan":mulligan.duplicate()}

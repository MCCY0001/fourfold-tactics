extends RefCounted
## Serialized IDs 1–4 are stable across previous pilgrimage saves.
const DB=preload("res://data/cards.gd")
const NAMES=["原版","守印","借势","传承","宝物","轻盈","回响","坚韧","锋锐","神圣","迅捷","血饮","余烬","增幅","延续","坚固","精工","先机","血铸","咒能","逆咒","噬魂","洁净","禁忌回响"]
const TEXT=["","打出后英雄获得 2 护甲","打出后返还 1 能量，最多 10","部署后若结阵则获圣盾，否则获得 2 护甲","恢复行动点，并为目标赋予圣盾",
	"此牌的能量费用减少 1","打出后生成一张费用加 1 的临时副本，不能再回响","登场时生命和上限增加 2","攻击力增加 1",
	"登场获得圣盾","登场获得 1 额外行动点","每次己方行动首次攻击造成实际伤害后，自身恢复 1 生命","阵亡时对四邻敌人各造成 1 点伤害",
	"主目标及溅射伤害增加 1","标记、迟缓或怨咒延长一轮","建筑生命和上限增加 3","装备时武器耐久和上限增加 1","优先进入起手，备战指定牌优先","费用减少 1，打出额外支付 1 生命","持有长期代价时，打出获得 2 护甲","本段已触发代价时费用减少 1","每段首次击杀真实敌兵后英雄恢复 1","主动净化过长期代价后费用减少 1","每战首次使用时付 2 生命获得费用 +1 的临时副本"]
const RARE=[6,9,11,12,13,14,17]
const ECHO=[15,16,21,22,23,24,41,43,48,53,57,59,64,65,71,75,77,79,85,88]
const EXTEND=[16,53,85,88]

static func pool(k):
	var items=[1,2,17]
	if DB.CARDS[k].c>=2:items.append(5)
	if k in ECHO:items.append(6)
	if k in DB.ARMY:items.append_array([7,8,9,10,11,12])
	if k in [15,16,24]:items.append(13)
	if k in EXTEND:items.append(14)
	if k in DB.BUILDINGS:items.append(15)
	if k in DB.WEAPONS:items.append(16)
	return items

static func forbidden(k):
	var mods=[18,19,20,22]
	if k in DB.ARMY:mods.append(21)
	if k in DB.SPELLS:mods.append(23)
	return mods

static func offers(r,card,rare=false):
	if card.mod!=0 or card.has("rite"):return []
	var rng=RandomNumberGenerator.new()
	rng.seed=hash([r.seed,"enchant",r.stage,card.id,rare])
	var list=pool(card.k)
	if rare:list=list.filter(func(id):return id in RARE)
	var result=[]
	while result.size()<3 and list:
		result.append(list.pop_at(rng.randi_range(0,list.size()-1)))
	return result

static func printed(tag,purged=0):
	if tag.has("rite"):return preload("res://data/festival_hex.gd").CARDS[tag.rite][2]
	return maxi(0,cost(tag.k,tag)-int(tag.mod==18 or (tag.mod==22 and purged>0)))

static func cost(k,tag):
	return DB.CARDS[k].c+int(tag.get("echo",false))-int(tag.get("mod",0)==5)

# A camp imprint applies to one physical card for one fight only. Never replace
# its permanent mod or persist the temporary mark on the deck.
static func with_preparation(card,prepared):
	if prepared>=0 and card.id==prepared:return card.merged({"prepared":true})
	return card

static func arrange(pile,prepared):
	# Pile is drawn from the back. A selected card goes first even with 4+ priority cards.
	var first=[]
	var priority=[]
	var other=[]
	for card in pile:
		if card.id==prepared:first.append(with_preparation(card,prepared))
		elif card.mod==17:priority.append(card)
		else:other.append(card)
	return other+priority+first

static func deploy(g,u,card):
	if not u or u.hp<=0:return
	var mod_id=card.mod
	u.enchant=mod_id
	match mod_id:
		7,15:
			u.extra_hp=2 if mod_id==7 else 3
			u.hp+=u.extra_hp
		9:u.shield=true
		10:u.ap+=1
	g.Festival.note(g,0,NAMES[mod_id]+" · "+DB.CARDS[card.k].n)

static func echo(g,p,card):
	if p.hand.size()>=g.HAND_LIMIT:return
	p.tags.append({"k":card.k,"id":-card.id,"mod":0,"echo":true})
	p.hand.append(card.k)
	g.Festival.note(g,0,"回响 · "+DB.CARDS[card.k].n)

static func on_death(g,u):
	if u.get("enchant",0)!=12 or g.winner>=0:return
	for z in g.adj(u.z):
		if z in g.units and g.units[z].s!=u.s and g.winner<0:g.hit(z,1,false,"余烬")
	g.Festival.note(g,u.s,"余烬")

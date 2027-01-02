extends RefCounted
## Serialized IDs 1–4 are stable across previous pilgrimage saves.
const DB=preload("res://data/cards.gd")
const NAMES=["原版","守印","借势","传承","宝物","轻盈","回响","坚韧","锋锐","神圣","迅捷","血饮","余烬","增幅","延续","坚固","精工","先机","血铸","咒能","逆咒","噬魂","洁净","禁忌回响"]
const TEXT=[
	"",
	"打出后：己方英雄获得护甲 2。",
	"打出后：返还 1 点能量，最多持有 10 点。",
	"入场：若已结阵，获得圣盾，否则获得护甲 2。",
	"恢复行动点，并使目标获得圣盾。",
	"此牌费用 −1。",
	"打出后：生成一张费用 +1 的临时副本，不能再次回响。",
	"入场：生命和生命上限各 +2。",
	"攻击力 +1。",
	"入场：获得圣盾。",
	"入场：额外获得 1 点行动点。",
	"攻击后：若主目标失去生命，自身恢复 1 点生命。每次己方行动限一次。",
	"阵亡时：对四邻敌人各造成 1 点伤害。",
	"主目标伤害和溅射伤害各 +1。",
	"标记、迟缓或怨咒延长一轮。",
	"建筑生命和生命上限各 +3。",
	"装备时：耐久和耐久上限各 +1。",
	"优先进入起手，备战指定牌优先。",
	"费用 −1。打出时额外支付 1 点生命。",
	"打出时：若持有长期代价，获得护甲 2。",
	"若本段已触发代价，费用 −1。",
	"每段首次击杀非召唤的敌方士兵后：己方英雄恢复 1 点生命。",
	"主动净化过长期代价后，费用 −1。",
	"每战首次使用时：支付 2 点生命，获得一张费用 +1 的临时副本。",
]
# RARE controls reward selection. Display grades must never change those draws.
const RARE=[6,9,11,12,13,14,17]
const GRADES={
	1:0, 7:0, 15:0, 16:0,
	2:1, 5:1, 8:1, 10:1,
	9:2, 11:2, 12:2, 14:2, 18:2, 19:2,
	13:3, 17:3, 20:3, 21:3, 22:3,
	6:4, 23:4,
}
const ECHO=[15,16,21,22,23,24,41,43,48,53,57,59,64,65,71,75,77,79,85,88]
const EXTEND=[16,53,85,88]

static func grade_name(id):
	return DB.RANKS[GRADES[id]] if id in GRADES else ""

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

extends RefCounted
## A festival edition is a separate identity with a regular art/rules carrier.
## This keeps all 208 ordinary cards, gallery indices and saves stable.
const DB = preload("res://data/cards.gd")
const Roads = preload("res://data/route_decks.gd")
const ROSTER = [0,1,2,3,4,5,6,7]
const Hex=preload("res://data/festival_hex.gd")
const Items=preload("res://data/festival_items.gd")
const Prayers=preload("res://src/core/festival_prayers.gd")
static var RELICS=Items.RELICS.merged(preload("res://data/festival_treasures.gd").DATA,true).merged(Hex.RELICS)
const LEGACY_SIGNS = {
	"heat":["余热工艺","每次己方行动首次有效维修建筑或机械，目标获得 2 护甲"],
	"gear":["铆钉王冠","每次己方行动首次超载攻击后，若射手存活则获得圣盾"],
	"hunt":["回风之路","每次己方行动首次攻击命中标记目标，攻击者可免费移一步"],
	"fang":["银枝兽笛","部署野兽时，若场上有己方陷阱，野兽获得圣盾"],
	"drum":["不落战鼓","每次己方行动首次攻击消灭敌人后，存活的攻击者可免费移一步"],
	"clan":["游骑长缨","每次己方行动首次在距英雄至少 3 格处部署士兵，该兵获 2 行动点"],
	"frost":["冰脊之风","每次己方行动首次将敌人击退至己方霜地，使其迟缓至少 2"],
	"wake":["鳞火灯","结束己方行动时若剩 2 能量，下次行动获得 1 能量，上限 10"],
	"soul":["引渡者之灯","余魂被归魂灯消耗后，下一只幻魂获圣盾，不叠加"],
	"ghost":["百渡铃","每次己方行动首次召唤幻魂，幻魂立即获得 2 行动点"],
	"wall":["白石誓约","己方每次行动首次部署结阵士兵，该兵获得圣盾"],
	"mirror":["镜海余光","己方每次行动首次主动回影，回影者获护甲 2，英雄恢复 1 行动点"],
	"blood":["赤血回响","每次主动支付血契后，英雄获得 2 护甲"],
	"torch":["烽火相传","己方每次行动首次部署士兵，若与英雄相邻，获得 1 行动点并可立刻行动"],
	"watch":["守望余晖","己方行动结束留 2 能量，英雄获得 2 护甲"],
	"trail":["星桥渡令","己方每次行动首次步行到地图事件格，返还 1 行动点"],
	"oath":["断桥契印","每次己方行动开始获得 1 能量，最多 10"],
	"banner":["行军仪仗","每战首个部署的士兵获得圣盾且能立即行动"],
	"anchor":["重铸军旗","每次己方行动首次普通击杀后，英雄获 2 护甲"],
	"lion":["银狮号角","每次己方行动首次实际治疗后，受疗友军获圣盾"],
	"glass":["两面星盘","每次己方行动首次夹击后，英雄获得 1 能量"],
	"coal":["余烬之杯","每次己方行动首次普通击杀后，英雄恢复 3 生命"],
}
static var OLD=blessings()
static var BLESSINGS=OLD.merged(preload("res://data/festival_vows.gd").DATA,true).merged(Hex.SIGNS)
const ENEMY={"counterguard":["反攻卫队","首次击败敌人后，英雄获得 2 点护甲。"],"vanguard":["先遣营","首名入场的士兵获得圣盾，并可立即行动。"]}
const Auto=preload("res://src/core/festival_passives.gd")
# Stable historical IDs remain readable. Only these pools issue new treasures.
const EXCLUSIVE=[
	["wall","join","white","light","lion","vow"],
	["heat","cast","boiler","gear","kiln","rivet"],
	["hunt","pathfinder","quiver","beast","fang","lure"],
	["blood","drain","pyre","still","coal","ember"],
	["drum","surge","rage","march","clan","howl"],
	["mirror","shimmer","double","pinch","glass","veil"],
	["frost","rime","hatch","blizzard","wake","scale"],
	["soul","wick","harbor","whisper","ghost","chime"]
]
const UNIVERSAL=["torch","watch","trail","valor","attune","craft","settle","warm","afterglow","banner","anchor","scroll","salve","stone","lens","dust"]
# These universal items only appear alongside their contract or curse.
const CONTRACT=["oath","redsong","convert","favor","wisdom","water","reborn","hexmark","transfer","chalice","casket","censer"]
# One grade per live treasure, in pool order. Shared by rewards and the atlas.
const GRADES={
	"torch":2,"watch":2,"trail":1,"valor":1,"attune":3,"craft":0,"settle":1,"warm":0,
	"afterglow":2,"banner":3,"anchor":2,"scroll":4,"salve":0,"stone":0,"lens":1,"dust":2,
	"oath":3,"redsong":2,"convert":2,"favor":0,"wisdom":1,"water":0,
	"reborn":2,"hexmark":1,"transfer":1,"chalice":0,"casket":2,"censer":1,
	"wall":4,"join":1,"white":2,"light":0,"lion":3,"vow":1,
	"heat":2,"cast":1,"boiler":3,"gear":3,"kiln":2,"rivet":0,
	"hunt":3,"pathfinder":2,"quiver":2,"beast":1,"fang":2,"lure":0,
	"blood":3,"drain":1,"pyre":4,"still":3,"coal":2,"ember":0,
	"drum":2,"surge":4,"rage":2,"march":2,"clan":3,"howl":1,
	"mirror":3,"shimmer":2,"double":2,"pinch":2,"glass":3,"veil":1,
	"frost":2,"rime":1,"hatch":3,"blizzard":1,"wake":4,"scale":2,
	"soul":1,"wick":0,"harbor":1,"whisper":1,"ghost":4,"chime":2,
}
static var SIGNS=descriptions()

static func descriptions():
	var result=BLESSINGS.merged(ENEMY)
	for id in RELICS:result[id]=[RELICS[id][0],Auto.description(id)]
	return result

static func treasures(r):
	var ids=r.get("signs",[]).duplicate()
	for id in r.get("relics",r.get("treasures",r.get("slots",[]))):
		if id not in ids:ids.append(id)
	return ids

# The newest deal owns a price. Old saves recorded the display name or a
# numbered event. Never infer a random reward from today's market or route.
static func bindings(r):
	var pairs={}
	var history=r.get("contracts",[])
	for i in range(history.size()-1,-1,-1):
		var row=history[i]
		var cost=row[3]
		if cost not in r.curses or cost in pairs:continue
		var label=str(row[2])
		var item=""
		if row.size()>5:item=row[5]
		elif row[1]=="契约" and label.is_valid_int():
			label={"0":"断桥契印","1":"战勋 +4","2":"传承牌","3":"借势牌","4":"险境秘宝"}.get(label,"")
			if cost=="scar":item="oath"
		elif label in CURSES:label=""
		else:
			for key in treasures(r):
				if label==SIGNS[key][0]:
					item=key
					break
		pairs[cost]=[item,label]
	if "scar" in r.curses and "oath" in r.signs:pairs.scar=["oath","断桥契印"]
	return pairs

# A price shares its treasure's icon. One-off rewards use a receipt instead.
# Only active prices are projected, so cleansing or expiry reveals the base item.
static func inventory(r):
	var battle=r.has("foe")
	var hex=r.get("v",{}).get("hex",{})
	var prices=hex.get("all",r.curses)
	if not battle and r.get("trial",false):prices=prices+["ban"]
	var pairs=r.get("deals",{}) if battle else bindings(r)
	var entries={}
	for id in treasures(r):
		var data=SIGNS[id]
		if (not r.has("v") if battle else r.get("rules",1)<2) and id in OLD:data=OLD[id]
		entries[id]={"id":id,"name":data[0],"gain":data[1],"cost":"","loss":""}
	for cost in prices:
		var pair=pairs.get(cost,["",""])
		var id=pair[0]
		var text=Hex.text(cost,hex.get("terms",{}),CURSES) if battle else curse_text(r,cost)
		if id not in entries or entries[id].cost!="":
			id=cost
			var gain=""
			if pair[1] and not pair[0]:
				var parts=pair[1].split(" · ",true,1)
				gain="已获得"+pair[1] if parts.size()==1 else "已为「%s」附魔「%s」。"%[parts[0],parts[1]]
			entries[id]={"id":id,"name":text.get_slice(" · ",0),"gain":gain}
		elif id=="oath":entries[id].gain="每个行动阶段一次，出牌差 1 点能量时自动补足。"
		entries[id].cost=cost
		entries[id].loss=text.get_slice(" · ",1)
	return entries

static func owner(id):
	for race in EXCLUSIVE.size():
		if id in EXCLUSIVE[race]:return race
	return -1

static func pool(race):
	return EXCLUSIVE[race]+UNIVERSAL

static func blessings():
	var out=LEGACY_SIGNS.duplicate()
	for id in Items.OLD:out.erase(id)
	return out.merged(Prayers.EXTRA)

const HERO = {
	0:["wall","lion","白石营火",137,"守誓扈从"],
	1:["heat","gear","轮轴重燃",47,"炉心工兵"],
	2:["hunt","fang","深林鸟信",149,"巡夜幼狼"],
	3:["blood","coal","断链余烬",121,"焚血侍者"],
	4:["drum","clan","鼓声未歇",129,"裂阵斧手"],
	5:["mirror","glass","水庭试镜",153,"星渡行者"],
	6:["frost","wake","冬关灯誓",161,"引霜幼龙"],
	7:["soul","ghost","暮钟归舟",113,"渡灯侍者"],
}
const BASE_CURSES = {
	"weight":"负重行军 · 下一战首次己方行动，英雄少 1 个行动点。",
	"scar":"血色契约 · 英雄生命上限降低 4 点。净化后恢复上限，失去断桥契印。",
	"night":"漫长寒夜 · 下一战，英雄每次最多恢复 1 点生命。",
	"burden":"沉重行囊 · 每战打出的第一张牌，附魔不生效。",
	"ban":"封印 · 试炼期间无法使用英雄技能。",
}
static var CURSES=BASE_CURSES.merged(Items.PRICES).merged(Hex.EXTRA).merged(Hex.BAN)
const Enchant=preload("res://data/festival_enchants.gd")
const BRANCH=Enchant.NAMES
const EXTRAS=Enchant.TEXT
# Edition ids have a separate run identity. The carrier supplies legal targets,
# cost, stats and art, while the edition adds one explicit deployment effect.
const EDITIONS = {
	137:"若已结阵，四邻友军各获得护甲 1。",
	47:"同时维修四邻的己方机械与建筑，各恢复 1 点生命。",
	149:"若己方有陷阱，额外获得 1 点行动点。",
	121:"若支付了血契，己方英雄额外恢复 1 点生命。",
	129:"若己方英雄已受伤，额外获得 1 点行动点。",
	153:"可免费移动至四邻空格一次。",
	161:"脚下变为霜地。",
	113:"获得 1 份余魂。"
}
static func extra(card):
	if card.has("rite"):return Hex.CARDS[card.rite][3]
	if card.get("echo",false):return "回响副本 · 费用 +1"
	if card.mod==3:return EXTRAS[3]+EDITIONS.get(card.k,"")
	return EXTRAS[card.mod]

const REGION_CARD = [13,79,59,85,43,47,65,71]
const REGION_PRICE = ["weight","night","burden","weight","night","burden","weight","night"]
const LINK = {
	"wall":[137,31,42,41],"lion":[43,44,46,139],"heat":[47,48,105],"gear":[107,49,50],
	"hunt":[53,54,57,145],"fang":[149,13,14,151],"blood":[59,60,121,122],"coal":[61,123,124],
	"drum":[65,66,129],"clan":[133,134,135],"mirror":[71,72,153,154],"glass":[73,74,155,156],
	"frost":[77,79,161,163],"wake":[165,166,167],"soul":[83,113,117],"ghost":[117,118,119],
	"torch":[4,89,90,96],"watch":[21,25,27],"trail":[6,22,23],"banner":[6,7],"anchor":[15,16],
}
static func tags(k):
	var out=[DB.PURPOSE[k]]
	for race in 8:
		for i in 3:
			var row=path(race,i)
			if k in row.pics or (DB.CARDS[k].race==race and k in row.opening+row.payoff):
				out.append(TRACKS[race][i])
	return out
const DIFFICULTY = ["初行","精锐","传奇"]
const TRACKS = [["结阵","圣盾","行军"],["维修","超载","护甲"],["标记","游射","野兽"],["血契","汲取","献祭"],["破阵","狂怒","远袭"],["残影","夹击","连攻"],["霜地","击退","余能"],["余魂","怨咒","幻魂"]]
const STARTER_TIPS = {
	"结阵":"让执盾扈从站在队友身边，就能打到两格外。",
	"圣盾":"在巡礼堂旁治疗伤兵，还能给他们加上圣盾。",
	"行军":"先让步兵行动，再让重骑带着圣盾冲锋。",
	"维修":"用石墙挡住敌人，再派工兵修好受损的建筑。",
	"超载":"让炮手轮流超载，避免下一轮都无法开火。",
	"护甲":"破城机进攻时可以消耗护甲，提高伤害。",
	"标记":"先标记敌人，再让猎隼使攻击，伤害更高。",
	"游射":"让弓手射完就退一步，给队友腾出位置。",
	"野兽":"把狼王放在陷阱旁，能让野兽的攻击更强。",
	"血契":"用英雄的一部分生命换取更高的伤害。",
	"汲取":"水蛭为英雄回血后，翼魔能打伤周围的敌兵。",
	"献祭":"把灰庭哨卫送进敌阵，再献祭它炸伤敌兵。",
	"破阵":"用破阵令击败敌兵，就能占住它的位置。",
	"狂怒":"血斧斗士受伤后，下一次攻击的伤害更高。",
	"远袭":"让奔卒离己方英雄至少 3 格，攻击士兵伤害 +2。",
	"残影":"让镜湖行者上前攻击，再回影。",
	"夹击":"让两名队友站在敌人的两侧，夹击同一个目标。",
	"连攻":"让铃先攻击两次，再派雾尾追迹者追击。",
	"霜地":"在路口铺上霜地，让地面敌人一踩上去就停下。",
	"击退":"先在敌人身后铺上霜地，再把它推上去。",
	"余能":"结束行动时留 2 点能量，让翼龙落雷伤敌。",
	"余魂":"让归魂灯收集阵亡士兵的余魂，替队友挡伤害。",
	"怨咒":"给敌人施加怨咒，它下次攻击后也会受伤。",
	"幻魂":"召唤幻魂挡住去路，为队友争取时间。"
}

static func path(race, lane):
	return Roads.LISTS[3*race + lane]

static func start(race, lane):
	return path(race,lane).initial.duplicate()

static func guest(r):
	return HERO[r.route[r.choice].rival][3]

static func edition(k):
	for a in HERO.values():
		if a[3] == k: return a[4]
	return "驿路前锋"

static func title(card):
	if card.has("rite"):return Hex.CARDS[card.rite][1]
	if card.mod == 4: return "王庭行军令"
	if card.mod == 3: return edition(card.k)
	return DB.CARDS[card.k].n + ("" if card.mod == 0 else "·"+BRANCH[card.mod])

static func name_list(cards):
	return "  ".join(cards.map(func(k):return DB.CARDS[k].n))

static func effects(ids):
	return "  ".join(ids.map(func(id):return SIGNS[id][0] if id in SIGNS else CURSES[id].split(" · ")[0]))

static func curse_text(r,id):
	var terms=r.get("terms",{})
	var text=Hex.text(id,terms,CURSES)
	if id=="erosion" and id in terms:
		for card in r.get("cards",[]):
			if card.id==terms[id]:return text.replace("契约指定的附魔牌","「"+title(card)+"」")
	return text

static func lane_for(r):
	var best = -1
	var lane = r.lane
	for i in 3:
		var road = path(r.race,i)
		var score = 2 if i == r.lane else 0
		for c in r.cards:
			if not c.get("bench",false) and c.k in road.opening+road.payoff+road.support:
				score += 1 + int(c.mod != 0)
		if score > best:
			best = score
			lane = i
	return lane

extends RefCounted
## Three stable IDs per hero, ordered like the three constructed decks.
const DB = preload("res://data/cards.gd")
const TIPS = [
	"白石卫队结阵后用坚守抵挡伤害",
	"晨钟卫士带着圣盾发动强化攻击",
	"其他人类先行动，再让逐日重骑行动获得圣盾",
	"岩钉工兵入场时为受损建筑恢复生命值",
	"熔芯炮台以超载开火",
	"履带破城机花费两点护甲强化攻击",
	"消耗已有标记并使目标失去生命",
	"攻击后使用游射移动一格",
	"棘背山猫拆除己方陷阱强化攻击",
	"支付血契并以强化的赤焰敕令命中",
	"汲取恢复生命后，噬夜翼魔在行动结束时伤敌",
	"深井刑官献祭恶魔并伤害敌方士兵",
	"破门先锋击败目标后让四邻友军免费推进",
	"血斧斗士受伤获得狂怒，再以狂怒反攻",
	"荒原奔卒在远袭时攻击敌方士兵",
	"同一角色用回影步留影、攻击并回影",
	"侧翼刀客夹击，令对侧士兵增加狂怒",
	"铃在同一次行动中用流光双刃攻击两次",
	"冰川守卫在己方霜地上用坚守抵挡伤害",
	"将敌人击退到己方霜地",
	"触发余能 2，让龙崽加甲、龙巢授予新圣盾",
	"归魂灯消耗余魂为友军抵挡伤害",
	"让敌人攻击后因怨咒失去生命",
	"用墓园路标延续即将消散的幻魂"
]
const LABELS = ["未掌握","已学会","已精通"]

static func title(id):
	return DB.DECKS[DB.ROUTES[id/3][id%3]].name

static func advance(progress, achieved, practice, source):
	var earned = []
	var rank = 1 if practice else 2
	for id in achieved:
		var record = progress.get(id,{"level":0})
		if record.level>=rank: continue
		record.level = rank
		record["learned" if practice else "mastered"] = source
		progress[id] = record
		earned.append(id)
	return earned

# Only recommend challenges supported by the deck the player actually took.
const SUPPORT = [
	[42],[140],[143],[47],[49],[111],[57],[55,58,148,56,147],[151],[59],[124],[127],
	[66],[67],[133],[71],[155],[38],[78],[80,82,163,164],[165,166],[83],[86,87,115,85],[118]
]

static func recommend(race,counts,progress):
	for j in 3:
		var id = race*3+j
		if progress.get(id,{}).get("level",0)>=2: continue
		var has_card = func(k):return counts[k]>0
		if id==20:
			if SUPPORT[id].all(has_card): return id
		elif SUPPORT[id].any(has_card): return id
	return -1

extends RefCounted
## One clock for the two armies. Never sample the deck RNG or derive a
## forecast from occupied cells. A forecast is a promise, even if blocked.
enum { GROVE, ICE, FIRE, SOUL, FLAG, RAIL, DRUM, MIRROR }
enum Phase { QUIET, PREVIEW, ACTIVATE }
const FIRST_ACTIVE_ROUND = 4
const TITLES = ["林草蔓生","冰川封路","地火喷发","暮钟回荡","王旗升起","矿轨启动","战鼓擂响","月镜相通"]
const FORECAST = ["嫩芽初现","冰纹初现","地面开裂","魂灯微亮","王旗将升","矿轨预热","战鼓将鸣","月镜初明"]
const NOTES = ["草中隐身 · 贴身侦察","地面单位踏冰后停止移动","己方行动结束时受 1 点伤害","伤者回 1 血 · 每格一次","每轮首次受伤减 1","沿箭头免费滑行一格","每格每轮首击伤害 +1","传至空镜 · 每方每轮一次"]
const SHORT = ["侧翼长草 · 可隐身","踏冰停止移动","行动结束时地火伤害","魂火治疗伤者","旗下首次减伤","沿轨免费滑行","首击伤害加一","双镜互通"]
const COLORS = ["98e976","a2eeff","ff7946","5dffde","ffd761","ffb15e","ff957c","f7a2ff"]
var cells = []
var forecast = []
var used = {}
var halted = {}
var message = ""


func copy():
	var result = get_script().new()
	result.cells = cells.duplicate()
	result.forecast = forecast.duplicate()
	result.used = used.duplicate()
	result.halted = halted.duplicate()
	result.message = message
	return result


func state():
	return [cells,forecast,used,halted,message]


# Each entry is an origin and its optional exit. Rotate both by 180°.
# The central avenue, spawn tiles and the outer lane remain available.
func candidates(g):
	var options = []
	for z in [20,21,22,23,24,29,30,31,32,33]:
		if z in g.obstacles or z in cells:
			continue
		if g.terrain == MIRROR and g.dist(z,40)>3:
			continue
		if g.terrain == RAIL:
			var exit_cell = z + (1 if z%9 < 4 else -1)
			if exit_cell in g.obstacles or exit_cell in cells:
				continue
		if g.terrain == ICE and not detour(g,z):
			continue
		options.append(z)
	return options


func detour(g, z):
	# Both spawns must still be connected even if the pair is avoided.
	var start = 40 - int(g.SIZES[g.mode].x/2)
	var queue = [start]
	var seen = {start:true, z:true, (80-z):true}
	while not queue.is_empty():
		var at = queue.pop_back()
		if at == 80-start:
			return true
		for n in g.adj(at):
			if n not in seen and g.inside(n) and n not in g.obstacles:
				seen[n] = true
				queue.append(n)
	return false


# Both forest and object realms advance only when the starting seat acts.
static func phase(round_no):
	if round_no < FIRST_ACTIVE_ROUND-1:
		return Phase.QUIET
	return Phase.ACTIVATE if (round_no-FIRST_ACTIVE_ROUND)%2==0 else Phase.PREVIEW


func advance(g,s):
	message = ""
	halted.clear()
	if s != g.first_side:
		return
	if g.terrain != SOUL:
		used.clear()
	var round_no = g.round_number()
	var stage = phase(round_no)
	if stage == Phase.QUIET:
		return
	if stage == Phase.PREVIEW:
		var options = candidates(g)
		var z = options[posmod(hash([g.forest_seed,g.terrain,g.mode,round_no]),options.size())]
		forecast = [z,80-z]
		message = FORECAST[g.terrain]
	else:
		cells = forecast
		forecast = []
		message = TITLES[g.terrain]
		if g.terrain == SOUL:
			used.clear()
			for z in cells:
				if z in g.units:
					collect(g,g.units[z])


func collect(g,u):
	if g.terrain != SOUL or u.z not in cells or u.z in used or u.k in g.DB.BUILDINGS:
		return
	if g.heal(u,1):
		used[u.z] = true
		g.events.back().source = "魂火"


func finish(g):
	if g.terrain != FIRE:
		return
	for z in cells:
		var u = g.units.get(z)
		if u and u.s == g.side and u.k not in g.DB.BUILDINGS:
			g.hit(z,1,false,"地火")


func land(g,u):
	if u.hp <= 0 or u.z not in cells:
		return
	if g.terrain == ICE and u.k not in g.FLY:
		halted[u.id] = true
	collect(g,u)


func exit_at(theme,z):
	if theme == MIRROR:
		return 80-z
	var start = mini(z,80-z)
	var delta = 1 if start%9<4 else -1
	return z+delta if z==start else z-delta


func destination(g,u):
	if g.terrain not in [RAIL,MIRROR] or u.z not in cells or u.k in g.DB.BUILDINGS:
		return -1
	if u.s != g.side or u.hp <= 0 or u.id in halted or not g.steps.is_empty():
		return -1
	var key = u.s if g.terrain == MIRROR else u.id
	if key in used:
		return -1
	var dst = exit_at(g.terrain,u.z)
	return dst if g.free_cell(dst) else -1


func travel(g,u,z):
	if z < 0 or destination(g,u) != z:
		return false
	var portal = g.terrain == MIRROR
	used[u.s if portal else u.id] = true
	# Free displacement, like a bonus step, preserves the first action.
	var index = g.events.size()
	g.move_to(u,z,[z])
	g.events[index].blink = portal
	g.last = "月镜传送" if portal else "矿轨滑行"
	return true


func position_value(g,u,z):
	if cells.is_empty() and forecast.is_empty():
		return 0
	if z in cells:
		match g.terrain:
			FIRE: return -40 if u.hp <= 1 else -10
			ICE: return -3 if u.k not in g.FLY else 0
			FLAG: return 6 if u.id not in used else 0
			SOUL: return 12 if z not in used and u.hp < g.maxhp(u) else 0
			DRUM: return 6 if z not in used and not u.used else 0
			MIRROR, RAIL:
				var dst = exit_at(g.terrain,z)
				if g.free_cell(dst) and (u.s if g.terrain==MIRROR else u.id) not in used:
					return clampi(g.dist(z,g.heroes[1-u.s].z)-g.dist(dst,g.heroes[1-u.s].z),0,3)*2
	if z in forecast:
		return -3 if g.terrain==FIRE else 2 if g.terrain in [FLAG,DRUM,SOUL] else 0
	return 0

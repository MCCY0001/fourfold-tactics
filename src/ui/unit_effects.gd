extends RefCounted
## Snapshot the visible unit. Never advance the simulation to estimate expiry.
const R = preload("res://src/core/realm_event.gd")
const WIDTH = 544.
const MAX_ROWS = 12
const ON_HIT = "下次普攻消耗"
const WHILE_NEAR = "离开相邻格解除"
const GREEN = Color("87ecbc")
const CORAL = Color("ff9589")


# A turn is one side's turn. Absolute expiry ticks are inclusive.
static func until(g,last):
	if last<=g.turn:
		return "本回合结束"
	var left = last-g.turn+1
	var side = (g.side+left-1)%2
	return "剩 %d 回合 · %s回合结束"%[left,"我方" if side==0 else "敌方"]


static func collect(g,u,armor):
	var good = []
	var bad = []
	if not u or u.get("unseen",false) or (u.s==1 and g.concealed(u)):
		return [good,bad]
	var owner = "我方" if u.s==0 else "敌方"
	var next = "下个%s回合开始（剩 %d 回合）"%[owner,2 if u.s==g.side else 1]
	var attacks = "攻击消耗 · 最迟"+next
	var temporary = maxi(0,armor-u.armor)
	var building = u.k in g.DB.BUILDINGS
	if u.shield:
		good.append(["圣盾","挡住下一次伤害。血契、疲劳可穿透","抵挡后消失"])
	if temporary:
		good.append(["临时护甲","优先抵挡 %d 点伤害"%temporary,"耗尽或"+next])
	if armor>temporary:
		good.append(["护甲","抵挡 %d 点伤害，可累加"%(armor-temporary),"保留至耗尽"])
	if u.bonus:
		good.append(["狂怒战吼","普攻伤害 +%d"%u.bonus,next])
	if u.boost:
		good.append(["攻击强化","下次普攻伤害 +%d，重复强化取最高值"%u.boost,attacks])
	if u.rage:
		good.append(["狂怒","下次普攻伤害 +%d，重复狂怒取最高值"%u.rage,ON_HIT])
	if u.brand:
		good.append(["烙印","下次普攻伤害 +%d"%u.brand,ON_HIT])
	if u.w==122 and u.get("blood_bolt",-1)==g.turn:
		good.append(["血契","下次普攻伤害 +2","攻击消耗 · 本回合结束"])
	if u.steal:
		good.append(["汲取","按主目标实际掉血量为英雄回血，最多 %d 点"%u.steal,attacks])
	if u.flank:
		good.append(["镜中伏击","下次普攻伤害 +1，夹击时改为 +3",attacks])
	if u.shatter:
		good.append(["突破","下次攻击击败主目标后可走入其原格",attacks])
	if u.charge:
		good.append(["冲锋","击败主目标后可免费走 1 格",next])
	if u.shade_end>=g.turn and u.shadow>=0:
		var text = "残影可配合夹击"
		if g.can_return(u): text+="，可免费返回"
		elif not g.in_shadow(u.shadow,u.s): text="原格暂不可用"
		good.append(["残影",text,"替换或消耗解除 · "+until(g,u.shade_end)])
	if u.soul:
		var effect = {83:"替 1 格内友方角色减伤 3",84:"攻击伤害 +2，攻击后自身回 1 血",87:"攻击伤害 +2",113:"己方回合末为英雄恢复 2 生命",114:"攻击伤害 +2，另造成 1 点溅射"}
		good.append(["余魂 ×1",effect.get(u.k,"已收集 1 份余魂"),"生效后消耗 · 最多 1 份"])
	if u.phantom:
		var expires = u.get("expires",u.birth+2)
		bad.append(["幻魂消散","到期消散，续命可延长",until(g,expires)])
	if u.slow:
		bad.append(["迟缓","行动点 −%d，最低为 0，重复取最高值"%u.slow,next])
	if u.mark>=g.turn:
		bad.append(["标记","作为普攻或伤害技能主目标时，所受伤害 +2","命中消耗 · "+until(g,u.mark)])
	if u.curse>=g.turn:
		bad.append(["怨咒","下次攻击后受到 %d 点伤害，重复取最高值"%u.curse_damage,"触发解除 · "+until(g,u.curse)])
	if u.rest:
		bad.append(["超载后休整","下次轮到该单位时，不能攻击 1 回合","下个%s回合结束"%owner])
	elif u.exhaust and g.side==u.s:
		bad.append(["休整","无法攻击，移动能力不受影响","本回合结束"])
	if u.salvo or g.neighbors(u,51):
		var effects=g.overload_effects(u)
		if not effects.is_empty():
			good.append(["超载强化",g.AttackEffects.summary(effects),attacks if u.salvo else WHILE_NEAR])
	if not building:
		terrain(g,u,good,bad,next)
	passives(g,u,good)
	return [good,bad]


static func terrain(g,u,good,bad,next):
	if not g.grass.is_empty() and (u.z in g.grass or u.get("revealed",false)):
		if g.concealed(u):
			good.append(["隐身","敌方无法看见或锁定，范围伤害仍可命中","离草、被侦察或主动出击解除"])
		elif u.get("revealed",false):
			bad.append(["显形","进入草丛也无法隐身",next])
		else:
			bad.append(["被侦察","敌方全队可锁定该单位","最后一名相邻侦察者离开或阵亡"])
	if u.id in g.realm.halted:
		bad.append(["踏冰","不能继续移动或瞬移，仍可攻击","本回合结束"])
	if u.z not in g.realm.cells:
		return
	var left = "离开该格或方境换位"
	match g.terrain:
		R.FLAG:
			if u.id not in g.realm.used:
				good.append(["王旗","每轮首次穿透护甲的伤害 −1","减伤后消耗 · 离格失效"])
		R.DRUM:
			if g.drum_ready(u):
				good.append(["战鼓","本格每轮首次普攻对主目标伤害 +1","攻击后消耗 · 离格失效"])
		R.FIRE:
			bad.append(["地火","己方回合结束时受到 1 点伤害",left])
		R.RAIL,R.MIRROR:
			var portal = g.terrain==R.MIRROR
			if (u.s if portal else u.id) not in g.realm.used:
				var effect = "可传送至空镜，每方每轮 1 次" if portal else "沿轨滑行 1 格，每人每轮 1 次"
				if not g.free_cell(g.realm.exit_at(g.terrain,u.z)): effect+="，出口被占"
				good.append(["月镜" if portal else "矿轨",effect,left])


static func passives(g,u,good):
	var unit = u.k not in g.DB.BUILDINGS
	if unit and g.neighbors(u,26):
		good.append([g.C[26].n,"普攻伤害 +1，同类效果不叠加",WHILE_NEAR])
	if unit and g.nearest(u.z,u.s,1,"lamp"):
		good.append(["引魂灯","附近魂灯可消耗 1 份余魂减伤 3","余魂用尽或离开范围"])
	if unit and g.neighbors(u,56) and not u.skate:
		good.append(["游射","攻击后可免费走 1 格，每回合 1 次",WHILE_NEAR])
	if unit and g.neighbors(u,74):
		good.append(["夹击支援","夹击增伤至少 1 点，对面友军恢复 1 生命",WHILE_NEAR])
	if u.k in g.DB.ARMY and g.neighbors(u,68):
		good.append(["伤兵激励","受伤后下次攻击增伤至少 1 点",WHILE_NEAR])
	if unit and g.neighbors(u,63):
		var cap=3 if g.paid and u.s==g.side else 1
		good.append(["汲取支援","本次汲取上限至少 %d，多个上限取最高值"%cap,WHILE_NEAR])
	if unit and g.adj(u.z).any(func(n):return n in g.units and g.units[n].s==u.s and g.units[n].k==62 and not g.units[n].proc):
		good.append(["汲取光环","主目标实损回血，吸血上限至少 2 点","相邻时生效 · 每回合首次"])
	if u.k==157 and g.heroes[u.s].used>=2 and not g.heroes[u.s].get("unseen",false):
		good.append(["连击增势","英雄本回合已攻击两次，普攻伤害 +2","下次英雄行动点重置时解除"])
	if u.k==148 and g.adj(u.z).any(func(n):return n in g.units and g.units[n].s!=u.s and g.units[n].k in g.DB.ARMY):
		good.append(["近身作战","普攻伤害 +1","与敌方士兵相邻时生效"])
	if unit and g.neighbors(u,72):
		good.append(["月镜台","主动移动留下残影，下回合可返回",WHILE_NEAR])
	if unit and g.neighbors(u,44) and not u.blessed:
		good.append(["治疗赐盾","每回合首次被治疗后获得圣盾",WHILE_NEAR])
	if not u.guard and g.side!=u.s:
		if u.k==106 and g.beside(u,true):
			good.append(["要塞防线","首次受到穿透护甲的伤害 −2","本回合限 1 次 · 须相邻友方建筑"])
		if u.k==42 and g.formed(u):
			good.append(["结阵防护","首次受到穿透护甲的伤害 −1","本回合限 1 次 · 保持结阵"])
		if u.k==78 and u.z in g.ice and g.ice[u.z].s==u.s:
			good.append(["霜地防护","首次受到穿透护甲的伤害 −2","本回合限 1 次 · 须站在己方霜地"])
	if g.formed(u):
		if u.k in [31,138] or u.w==33:
			good.append(["结阵","普攻伤害 +2",WHILE_NEAR])
		if u.k==137:
			good.append(["结阵","攻击距离提升至 2 格",WHILE_NEAR])
	if u.k==47 and g.beside(u,true):
		good.append(["协作","普攻伤害 +1","离开友方建筑解除"])
	if u.k==140 and u.shield:
		good.append(["圣盾强化","普攻伤害 +2","圣盾消失时解除"])
	if u.k==46 and g.adj(u.z).any(func(n):return n in g.units and g.units[n].s==u.s and g.units[n].shield):
		good.append(["圣盾协同","普攻伤害 +1","须与有圣盾的友军相邻"])
	if u.k==30 and u.hp<=3:
		good.append(["负伤奋战","普攻伤害 +3","生命高于 3 时解除"])
	if u.k==132 and u.hp<=4:
		good.append(["负伤奋战","普攻伤害 +1","生命高于 4 时解除"])
	if u.w==36 and u.hp*2<=g.health_cap:
		good.append([g.C[36].n,"普攻伤害 +3","生命超过一半或换武器解除"])
	if u.k in [133,134,135] and not g.heroes[u.s].get("unseen",false) and g.far(u):
		var effect = {133:"攻击士兵时伤害 +2",134:"己方回合末相邻兽人获得 1 点临时护甲",135:"攻击使目标下回合少 1 行动点"}
		good.append(["前哨",effect[u.k],"与己方英雄相距至少 3 格"])


# Fit all rows at once so a touch can stay on the unit. No nested scroller
# competes with the drag target or the long-press release.
static func draw(h,groups,prefer_left):
	var rows = []
	for group in 2:
		for data in groups[group]:
			rows.append([group,data])
	if rows.is_empty(): return false
	var columns = 2 if rows.size()>MAX_ROWS else 1
	var per_column = ceili(rows.size()/float(columns))
	var extra = 0.
	if not groups[0].is_empty() and groups[0][0].size()>3:
		extra=24.
	var stride = minf(62.,floorf((752.-extra)/per_column))
	for col in columns:
		var list = rows.slice(col*per_column,(col+1)*per_column)
		var headers = 1+int(list.front()[0]!=list.back()[0])
		var height = headers*40.+stride*list.size()+20.+(extra if col==0 else 0.)
		var left = col==0 if columns==2 else prefer_left
		var x = 26. if left else 1030.
		var y = clampf(312.-height*.5,16.,884.-height)
		var rect=Rect2(x,y,WIDTH,height)
		h.draw_texture_rect(h.shadow_map,rect.grow(24.),false,Color("050d19ab"))
		h.box(rect,Color("0e2035"),h.EDGE)
		var prior=-1
		y+=8.
		for entry in list:
			var group=entry[0]
			var hue = GREEN if group==0 else CORAL
			if prior!=group:
				h.jewel(Vector2(x+22,y+20),6.,hue)
				var title = ("装备与增益" if groups[0][0].size()>3 else "增益") if group==0 else "减益"
				if col>0 and group==rows[per_column-1][0]: title+="（续）"
				h.txt("%s  %d"%[title,groups[group].size()],x+39,y+27,21,hue)
				h.txt("剩余时间 / 解除条件",x+348,y+26,16,h.MUTED)
				y+=40.
				prior=group
			var data=entry[1]
			h.draw_line(Vector2(x+16,y),Vector2(x+WIDTH-16,y),Color("34516a"),1.)
			var indent = 18
			if data.size()>3:
				h.art(data[3],Rect2(x+18,y+2,22,22))
				indent+=30
			h.txt(data[0],x+indent,y+22,19,hue)
			var w = h.bold.get_string_size(data[2],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
			h.txt(data[2],x+WIDTH-18-w,y+22,16,h.GOLD)
			if data.size()>3:
				h.paragraph(data[1],x+18,y+47,WIDTH-36,18,h.CREAM,2)
				y+=stride+extra
				continue
			var size = 18
			while size>14 and h.bold.get_string_size(data[1],HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>WIDTH-36:
				size-=1
			h.txt(data[1],x+18,y+stride-9,size,h.CREAM)
			y+=stride
	return columns==2

extends RefCounted
## One paired illustration. The portrait is drawn from the player's actual
## race atlas, clipped against the raised gem at the bottom of the socket.
const C = preload("res://data/campaign.gd")
const CRESTS = preload("res://assets/outcomes.png")
const K = preload("res://src/ui/command_theme.gd")


static func portrait(h, win, race, tint):
	var center = Vector2(627, 306 if win else 895)
	var radius = 152.
	var tex = h.PORTRAITS
	var cell = Vector2.ONE * tex.get_width() * .25
	var offset = Vector2(race % 4, int(race / 4)) * cell
	var points = PackedVector2Array()
	var uv = PackedVector2Array()
	for i in 96:
		var d = Vector2.from_angle(i * TAU / 96.)
		var p = d * radius
		p.y = minf(p.y, (110. if win else 124.) + .53 * absf(p.x))
		points.append(center + p)
		uv.append((offset + cell * (.5 * Vector2.ONE + .464 * p / radius)) / tex.get_size())
	h.draw_colored_polygon(points, tint, uv, tex)


# Report achieved progress only. In-play labels contain instructions such as
# “粮车抵达金格” that would describe a victory on the results screen.
static func expired(g):
	var o = g.objective
	match o.rule:
		"guard": return "盾兵在桥心结阵守住 %d / 3 次" % o.points[0]
		"muster": return "远哨占住 %d / 2 处鼓印" % o.marks.filter(func(z):return o.runner(g,z)).size()
		"escort":
			if o.marks[0]==31: return "粮车未到北哨，消耗标记 %d / 2" % o.points[0]
			return "粮车未到东岸" if o.points[0]>=2 else "只消耗了 %d / 2 次标记" % o.points[0]
		"breach": return "已摧毁 %d / 2 道门廊" % (2-o.targets.size())
		"gale": return "回风 %d / 2 次，拆塔 %d / 2 座" % [o.points[0],2-o.targets.size()]
		"beacon": return "已点亮 %d / %d 盏航灯" % [o.points[0],o.LIGHTS.size()]
		"mirror": return "两镜尚未换边" if o.first_mirror>=0 else "两镜未同时照见一人一影"
		"return": return "夜纱未携幻魂取回麦壳" if o.marks[0]==41 else "夜纱未带两魂回到渡口"
	return "未完成目标"


static func result_reason(m):
	var g = m.g
	if g.objective != null and g.objective.result != "":
		if m.strategy == C.FLAGS:
			return ("我方" if g.winner == 0 else "对方")+"先夺得 4 枚旗印"
		if m.strategy == C.PUZZLE and g.objective.result == "本次行动已结束":
			return "本次行动结束，对方英雄仍在场"
		if g.objective.result=="错过期限":
			return "时间已到，"+expired(g)
		if m.strategy==C.STORY and g.winner==0:
			match g.objective.rule:
				"guard": return "盾兵结阵，三度守住桥心"
				"muster": return "两支远哨同时占住鼓印"
				"escort": return "消耗两次标记，粮车经北哨抵达东岸"
				"breach": return "血契生效，摧毁两道熔岩门廊"
				"gale": return "回风两次，拆毁双塔"
				"beacon": return "已点亮三盏航灯"
				"mirror": return "一人一影，两镜换边"
				"return": return "夜纱与两只幻魂带回麦壳"
		return g.objective.result
	if not g.festival.is_empty() and g.winner==1 and g.heroes[0].hp>0: return "试炼超时 · 带伤继续"
	var fallen = g.heroes[1-g.winner]
	var loser = ("我方" if fallen.s == 0 else "对方") + g.H.ALL[fallen.race].name
	if g.fatigue_loss() > 0:
		return "%s受到 %d 点疲劳伤害" % [loser,g.fatigue_loss()]
	# The public log keeps the actual source even when a trap or an end-of-turn
	# hit wins a battle. Never consult enemy hands or concealed unit positions.
	for i in range(m.history.entries.size()-1,-1,-1):
		var row = m.history.entries[i]
		if row.verb == "击败" and row.target.get("side",-1)==fallen.s and row.target.get("art",-1)==g.H.PORTRAIT_BASE + fallen.race:
			var source = row.actor.name
			if row.actor.has("skill"):
				source = g.H.ALL[row.actor.skill].skill
			return "%s击败%s" % [source,loser]
	return loser+"生命耗尽"


static func draw(h):
	var m = h.m
	var g = m.g
	var course = m.guide.course
	var win = course != null or g.winner == 0
	var age = maxf(0., m.tick - m.impact.final_at - m.impact.FALL - m.impact.FREEZE - m.impact.RESULT_DELAY)
	if course != null:
		age = maxf(0.,m.tick-course.cleared_at-.28)
	var t = age if m.animals else 1.
	if course != null and m.profile.reduced_motion: t = 1.
	var show = smoothstep(0., .38, t)
	var crest_scale = .775 if course != null else .69
	var scale = crest_scale * (1. - .24 * (1. - show) + (.065 if win else .025) * sin(PI * show))
	var gold = Color("ffca53") if win else Color("fe6734")
	var center = Vector2(800, 325 if win else 307)
	if course == null:center.y -= 56.
	var fade = smoothstep(0., .22, t)
	h.draw_rect(Rect2(0, 0, 1600, 900), Color(Color("05091a" if win else "090817"), .79 * fade))
	h.draw_texture_rect(h.shadow_map, Rect2(50,-106,1500,1060), false, Color(Color("184396" if win else "621c27"), .69 * fade))
	if win and show > .003:
		for i in 26:
			var a = i * TAU / 26. + t * .044
			var length = (433. + 56. * (i % 4)) * show
			var ray = PackedVector2Array([center, center + Vector2.from_angle(a) * length, center + Vector2.from_angle(a + .098) * length])
			h.draw_polygon(ray, PackedColorArray([Color(gold, .32), Color(gold, 0.), Color(gold, 0.)]))
	var socket = Vector2(627, 306 if win else 895)
	var shift = Vector2.DOWN * (1. - show) * (72. if win else -122.)
	h.draw_set_transform(center + shift - socket * scale, 0., Vector2.ONE * scale)
	var region = Rect2(0, 0, 1254, 619) if win else Rect2(0, 619, 1254, 635)
	h.draw_texture_rect_region(CRESTS, region, region, Color(Color.WHITE, fade))
	portrait(h, win, g.heroes[0].race, Color(Color.WHITE if win else Color("c5bfd0"), fade))
	h.draw_set_transform(Vector2.ZERO)
	var title = "战斗胜利" if win else "战斗失利"
	if course != null:
		title = "第 %d 关完成" % (course.level+1)
		if course.graduated: title = "五关全部完成"
	elif win and m.strategy == C.STORY:
		title = "远征通关" if m.journey.next_page(m)<0 else "此章告捷"
	elif win and m.strategy == C.PUZZLE:
		title = "残局已解"
	elif win and m.strategy == C.FESTIVAL and m.stage == C.FINALS-1:
		title = "大典夺魁"
	if m.tryout!=null: title = "试战胜利" if win else "试战失利"
	var title_pos = Vector2(550, center.y + 229. * crest_scale + 22. + 13. * (1. - show))
	var text_alpha = smoothstep(.17, .36, t)
	h.draw_string_outline(h.bold, title_pos, title, HORIZONTAL_ALIGNMENT_CENTER, 500, 56, 9, Color(Color("27101e"), text_alpha))
	h.draw_string(h.bold, title_pos, title, HORIZONTAL_ALIGNMENT_CENTER, 500, 56, Color(Color("fff2be" if win else "fff0df"), text_alpha))
	if m.animals:
		for i in 42:
			var time = fposmod(t * (.21 + .025 * (i % 5)) + .618 * i, 1.)
			var x = fposmod(145.8 * i, 1430) + 85 + 32 * sin(i + time * 5.)
			var p = Vector2(x, 780 - time * 753)
			if absf(x - 800.) < 177. and p.y > 156.:
				continue
			var alpha = sin(PI * time) * fade
			var glint = Color(gold.lerp(h.CREAM, .16 * (i % 5)), alpha)
			if win:
				h.jewel(p, (2 + i % 5) * (.54 + .46 * alpha), glint)
			else:
				h.draw_line(p, p + Vector2(-2, 3 + i % 7), glint, 1. + i % 3, true)
	if course != null:
		lesson_result(h,course,age,t)
		return
	var detail = result_reason(m)
	var done = smoothstep(.26,.55,t)
	var y = 518+17*(1.-done)
	var progress = m.journey.result_progress(m)
	if m.guide.active(m) and not m.guide.totals.is_empty():
		var actions = m.guide.totals
		progress = "出牌 %d 张    ·    移动 %d 次    ·    攻击 %d 次" % [actions.card,actions.walk,actions.hit]
	var summary = "第 %d 轮    ·    "%g.round_number()+detail
	h.ThemeKit.label(h,summary,221,y,1158,26,Color(h.CREAM,done),true,true)
	var label = "再来一局"
	if C.fixed(m.strategy):
		if not win:
			label = "重试本关" if m.strategy == C.STORY else "重试本题"
		elif m.journey.next_page(m)<0:
			label = "返回选章" if m.strategy == C.STORY else "返回选题"
		else:
			label = "继续远征" if m.strategy==C.STORY else "下一题"
	elif m.strategy == C.FESTIVAL:
		label = "查看战纪" if m.profile.saga.run.phase=="report" else ("领取奖励" if m.profile.saga.run.phase in ["reward","boon"] else "返回地图")
	if not g.festival.is_empty() and done>=1.:
		var r=m.profile.saga.run
		h.festival_view.Icons.label(h,h.festival_view.Icons.MONEY+str(r.coins),1067,y+48,160,23,h.GOLD)
	if progress != "":
		h.ThemeKit.label(h,progress,202,y+48,1196,23,Color(h.ThemeKit.TEAL,done),true)
	if m.strategy == C.STORY:
		var page = C.PAGES[m.stage]
		var lines = h.card_lines(page.win if win else page.loss,1170,21)
		for i in lines.size():
			h.ThemeKit.label(h,lines[i],161,y+92+i*30,1278,21,Color(h.MUTED,done),true)
	var road_top = y + 32 + (47 if progress != "" else 0)
	if m.strategy == C.STORY:road_top = y + 145
	if m.journey.save_failed:
		h.mid("进度暂未保存  ·  "+m.profile.last_issue,0,882,1600,18,h.RED)
	if t > .34:
		var top = road_top + (191 if m.tryout!=null else 135)
		if m.journey.save_failed:
			K.button(h,"start",Rect2(625,top,350,73),"重试保存",K.Role.PRIMARY)
		elif m.tryout!=null:
			K.navigation(h,"result_back",Rect2(39,39,300,65),m.tryout.source_label())
			draw_tryout(h,m,top)
		elif m.strategy==C.FESTIVAL and m.journey.settled and m.profile.saga.run.result=="夺冠":
			K.button(h,"menu",Rect2(352,top,202,73),"主菜单")
			K.button(h,"start",Rect2(575,top,249,73),label)
			K.button(h,"try_crown",Rect2(845,top,402,73),"试用冠军打法",K.Role.PRIMARY,false,true,27)
		elif C.fixed(m.strategy) and not label.begins_with("返回"):
			h.ThemeKit.button(h,"menu",Rect2(355,top,256,73),"主菜单")
			h.ThemeKit.button(h,"story_select",Rect2(638,top,283,73),"选择章节" if m.strategy==C.STORY else "选择残局")
			h.ThemeKit.button(h,"start",Rect2(948,top,297,73),label,h.ThemeKit.Role.PRIMARY,false,true,26)
		elif m.strategy in [C.DUEL,C.FLAGS]:
			K.button(h,"menu",Rect2(338,top,245,73),"主菜单")
			K.button(h,"result_back",Rect2(609,top,275,73),"调整阵容")
			K.button(h,"start",Rect2(910,top,352,73),label,K.Role.PRIMARY,false,true,27)
		else:
			h.ThemeKit.button(h,"menu",Rect2(490,top,275,77),"返回主菜单")
			h.ThemeKit.button(h,"start",Rect2(790,top,320,77),label,h.ThemeKit.Role.PRIMARY,false,true,27)
		if m.strategy==C.FESTIVAL and not m.journey.save_failed and m.profile.saga.run.phase!="report":
			K.navigation(h,"result_back",Rect2(39,39,260,65),"本届战绩")
	if done>=1. and m.guide.course == null:
		h.road.report(h,t,road_top)
		if m.tryout!=null and m.tryout.detail>=0: draw_changes(h,m.tryout)
	if done < 1.:
		h.buttons.clear()

static func lesson_result(h,course,age,t):
	var m = h.m
	var mask = m.profile.lesson_mask
	var shown = smoothstep(.32,.68,t)
	var name = course.page().name
	if course.graduated: name = "第 %d 关  ·  "%(course.level+1)+name
	K.label(h,name+"     %d / 5"%course.count(mask),200,606,1200,28,Color(K.GOLD,shown),true,true)
	K.label(h,course.page().result,140,663,1320,24,Color(K.CREAM,shown),true)
	if age < (.2 if m.profile.reduced_motion else .78): return
	var next = course.following(mask)
	var label = "前往自由切磋"
	if next == course.level+1: label = "继续下一关"
	elif next >= 0: label = "继续学习 · 第 %d 关"%(next+1)
	if m.journey.save_failed:
		label = "重试保存"
		h.mid("进度暂未保存  ·  "+m.profile.last_issue,0,854,1600,19,h.RED)
	if not m.journey.save_failed:
		K.button(h,"learn_list",Rect2(439,723,319,79),"返回新人引导")
		K.navigation(h,"menu",Rect2(1325,35,216,61),"主菜单",K.Nav.HOME)
	K.button(h,"learn_more",Rect2(784,723,377,79),label,K.Role.PRIMARY,false,true,27)


static func draw_tryout(h,m,y):
	var trial=m.tryout
	var saved=trial.bookmarked(m)
	var label=trial.style(m).name if trial.style_id>=0 else "冠军试战"
	var record=trial.score(m,trial.counts)
	if not trial.previous.is_empty():
		record="上版  "+trial.score(m,trial.previous)+"     ›     本版  "+record
		K.button(h,"try_delta",Rect2(1110,y-64,165,53),"换牌明细",K.Role.SECONDARY,false,true,20)
	K.label(h,label+"    ·    "+record,260,y-28,1000,23,K.TEAL,true)
	K.navigation(h,"menu",Rect2(1340,43,196,59),"主菜单",K.Nav.HOME)
	K.button(h,"try_save",Rect2(369,y,254,74),"已收藏" if saved else ("收藏此版" if trial.style_id>=0 else "收藏"),K.Role.NORMAL,saved,not saved,24)
	K.button(h,"try_edit",Rect2(644,y,247,74),"改牌",K.Role.NORMAL,false,true,25)
	K.button(h,"start",Rect2(912,y,318,74),"再战",K.Role.PRIMARY,false,true,27)
	if trial.issue: K.label(h,trial.issue,250,y+125,1100,22,K.DANGER,true)

static func draw_changes(h,trial):
	h.buttons.clear()
	h.draw_rect(Rect2(0,0,1600,900),Color("030919de"))
	K.panel(h,Rect2(323,130,954,630))
	if trial.comparison: K.label(h,trial.comparison,382,691,338,20,K.TEAL)
	K.label(h,"上版    ›    本版",376,204,810,28,K.GOLD)
	var rows=trial.D.LIST.filter(func(k):return trial.previous[k]!=trial.counts[k])
	var pages=ceili(rows.size()/12.)
	for j in mini(12,rows.size()-12*trial.detail):
		var k=rows[12*trial.detail+j]
		var delta=trial.counts[k]-trial.previous[k]
		var x=376+439*(j/6)
		var y=237+66*(j%6)
		var rect=Rect2(x,y,54,54)
		h.art(k,rect)
		K.edge(h,rect,K.LINE,8.,1.5)
		K.label(h,"%+d  "%delta+trial.D.CARDS[k].n,x+69,y+35,215,21,K.TEAL if delta>0 else K.DANGER)
		if delta>0:
			var used=trial.played.get(k,0)
			var state=trial.badge(h.m,k)
			if not state:state="打出 ×%d"%used if used else "未打出"
			elif used>0:state="出%d · "%used+("已联动" if state=="联动达成" else state)
			K.label(h,state,x+277,y+35,149,19,K.TEAL if state.ends_with("已联动") else K.SUB)
	if pages>1: K.button(h,"try_more",Rect2(728,655,161,64),"翻页   %d / %d"%[trial.detail+1,pages])
	K.button(h,"try_close",Rect2(904,655,315,64),"返回结算",K.Role.PRIMARY)

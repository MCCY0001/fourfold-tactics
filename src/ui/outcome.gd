extends RefCounted
## One paired illustration. The portrait is drawn from the player's actual
## race atlas, clipped against the raised gem at the bottom of the socket.
const C = preload("res://data/campaign.gd")
const CRESTS = preload("res://assets/outcomes.png")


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


static func draw(h):
	var m = h.m
	var g = m.g
	var win = g.winner == 0
	var age = maxf(0., m.tick - m.impact.final_at - m.impact.FALL - m.impact.FREEZE - m.impact.RESULT_DELAY)
	var t = age if m.animals else 1.
	var show = smoothstep(0., .38, t)
	var scale = .775 * (1. - .31 * (1. - show) + (.085 if win else .045) * sin(PI * show))
	var gold = Color("ffca53") if win else Color("fe6734")
	var center = Vector2(800, 325 if win else 307)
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
	var title = "战斗胜利" if win else "败 北"
	if win and m.strategy == C.STORY:
		title = "远征通关" if m.journey.next_page(m)<0 else "此章告捷"
	elif win and m.strategy == C.PUZZLE:
		title = "残局已解"
	elif win and m.strategy == C.FESTIVAL and m.stage == C.FINALS-1:
		title = "大典夺魁"
	var title_pos = Vector2(550, center.y + 229. * .775 + 22. + 13. * (1. - show))
	var text_alpha = smoothstep(.17, .36, t)
	h.draw_string_outline(h.bold, title_pos, title, HORIZONTAL_ALIGNMENT_CENTER, 500, 56, 9, Color(Color("27101e"), text_alpha))
	h.draw_string(h.bold, title_pos, title, HORIZONTAL_ALIGNMENT_CENTER, 500, 56, Color(Color("fff2be" if win else "fff0df"), text_alpha))
	if m.animals:
		for i in 82:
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
	var detail = h.H.ALL[g.heroes[1 - g.winner].race].name + "落败"
	if g.objective != null and g.objective.result != "":
		detail = g.objective.result
	if g.fatigue_loss() > 0:
		detail = ("我方" if g.side == 0 else "敌方") + "疲劳失去 %d 点生命" % g.fatigue_loss()
	var done = smoothstep(.26, .55, t)
	var y = 620 + 20 * (1. - done)
	h.mid("第 %d 轮    ·    " % g.round_number() + detail, 500, y, 600, 24, Color(h.CREAM, done))
	for s in [-1, 1]:
		var pin = Vector2(800 + s * 204, y - 10)
		h.draw_line(pin, pin + Vector2.RIGHT * s * 130., Color(gold, .62 * done), 2.)
		h.jewel(pin, 6., Color(gold, done))
	var label = "再来一局"
	var text = ""
	if C.fixed(m.strategy):
		var pages = C.chapters(m.strategy)
		var page = pages[m.stage]
		text = page.win if win else page.get("loss",page.get("hint",""))
		if not win:
			label = "重试本关"
		elif m.journey.next_page(m)<0:
			label = "返回选章"
		else:
			label = "继续远征" if m.strategy==C.STORY else "下一题"
	elif m.strategy == C.FESTIVAL:
		label = "回到大典"
		if not win:
			text = "刻印散去，你走下擂台。八族的集市还没散，下届大典再见。"
		elif m.stage == C.FINALS-1:
			text = "八色旗一齐升起。抄书人在大典的名册上，给你的名字描了一圈金。"
		else:
			text = "刻印还剩 %d 点生命。下一站可以休整，也可以带甲上阵。" % g.heroes[0].hp
			label = "选择下一站"
	if text != "":
		var rows = h.card_lines(text,1070,23)
		for i in rows.size():
			h.mid(rows[i],180,y+48+i*32,1240,23,Color(h.CREAM,done))
		y += 80
	if m.journey.save_failed:
		h.mid("进度暂未保存  ·  "+m.profile.last_issue,0,882,1600,18,h.RED)
	if t > .34:
		if C.fixed(m.strategy) and label != "返回选章":
			h.btn("menu",Rect2(355,y+55,256,73),"主菜单")
			h.btn("story_select",Rect2(638,y+55,283,73),"选择章节" if m.strategy==C.STORY else "选择残局")
			h.btn("start",Rect2(948,y+55,297,73),label,true)
		else:
			h.btn("menu", Rect2(514, y + 55, 268, 77), "主菜单")
			h.btn("start", Rect2(815, y + 55, 268, 77), label, true)
	if done < 1.:
		h.buttons.clear()

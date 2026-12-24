extends RefCounted

const LINES = [
	"跟我冲锋！",
	"铜锤在此，谁来试试我的手艺？",
	"我的箭不会偏。",
	"跪下，我赐你一线生机。",
	"跟紧我，杀出一条路！",
	"猜猜看，哪一个才是我呀？",
	"北境之上，唯我为王。",
	"别怕，黑夜会记住你的名字。"
]
const ARRIVAL = 3.85
const DURATION = 4.25
var active = false
var age = 0.
var speaker = -1


func begin(m):
	active = true
	age = 0.
	speaker = -1
	m.feedback.settle()
	for hero in m.g.heroes:
		m.bodies[hero.id].hide()


func advance(m, delta):
	# Hold the portraits while each actual recording plays. A mirrored
	# match needs only one reading. Skipping always stops the current line.
	if age >= .65 and age < 2.65 and not m.quiet and m.profile.volume > 0 and m.sound.speech:
		if not m.sound.speech.playing:
			if speaker == -1:
				speaker = 1
				m.sound.say("intro", m.g.heroes[1].race)
			elif speaker == 1 and m.g.heroes[0].race != m.g.heroes[1].race:
				speaker = 0
				m.sound.say("intro", m.g.heroes[0].race)
			else:
				speaker = -2
		if speaker >= 0:
			age = minf(2.55, age + delta)
			return
	age += delta * (1.5 if m.haste else 1.)
	if age >= ARRIVAL:
		var t = smoothstep(ARRIVAL, DURATION, age)
		for hero in m.g.heroes:
			var body = m.bodies[hero.id]
			body.show()
			body.scale = Vector3.ONE * (.15 + .85 * t + .14 * sin(PI * t))
	if age >= DURATION:
		finish(m)


func finish(m):
	if not active:
		return
	active = false
	m.sound.stop_voice()
	for hero in m.g.heroes:
		var body = m.bodies[hero.id]
		body.show()
		body.scale = Vector3.ONE
	m.feedback.start_turn(m, 0)
	m.wait = m.feedback.deal_time()
	m.change_time = m.tick
	m.mark_key = []
	m.touch.reset()


func path(start, end, side, t):
	var bend = Vector2(172, -84) if side == 0 else Vector2(-172, -84)
	return start.lerp(end, t) + bend * sin(PI * t)


func draw(h):
	var m = h.m
	var fade = 1. - smoothstep(2.68, 3.62, age)
	var shrink = smoothstep(2.65, 3.14, age)
	var flight = smoothstep(3.09, ARRIVAL, age)
	h.draw_rect(Rect2(0, 0, 1600, 900), Color(.016, .041, .093, .85 * fade))
	for side in [1, 0]:
		var hero = m.g.heroes[side]
		var enemy = side == 1
		var spec = h.H.ALL[hero.race]
		var accent = Color("ff8673") if enemy else Color("76dcff")
		var at = Vector2(1100, 234) if enemy else Vector2(500, 666)
		var delay = .05 if enemy else .28
		var enter = smoothstep(delay, delay + .42, age)
		var dir = -1 if enemy else 1
		if shrink < 1. and enter > 0.:
			var pos = at - Vector2(dir * 1300. * (1. - enter), 0.)
			h.draw_set_transform(pos, 0., Vector2.ONE * (1. - shrink))
			var text_x = -650 if enemy else 140
			var base = Color("641f31") if enemy else Color("0f416e")
			h.wash(Rect2(-900, -117, 900, 234), Color(base, 0.), base)
			h.wash(Rect2(0, -117, 900, 234), base, Color(base, 0.))
			for j in [-1, 1]:
				h.draw_line(Vector2(0, j * 117), Vector2(dir * 650, j * 117), Color(accent, .65), 2.)
				h.diamond(Vector2(dir * 650, j * 117), 6, h.GOLD)
			h.mid(("敌方" if enemy else "我方") + "    /    " + spec.race + "    ·    " + spec.role, text_x, -62, 510, 21, accent)
			h.mid(spec.name, text_x, 9, 510, 54, h.CREAM)
			var opacity = smoothstep(delay + .35, delay + .61, age)
			h.mid("「" + LINES[hero.race] + "」", text_x, 78, 510, 26, Color(h.GOLD if side == speaker else Color.WHITE, opacity))
			h.box(Rect2(-144, -144, 288, 288), h.INK, h.GOLD)
			h.art(200 + hero.race, Rect2(-133, -133, 266, 266))
			h.draw_set_transform(Vector2.ZERO)
		if shrink > 0.:
			var dest = m.board_c[hero.z] + Vector2.UP * 26
			var orb = path(at, dest, side, flight)
			var arrive = smoothstep(ARRIVAL, DURATION, age)
			var power = shrink * (1. - arrive)
			for i in 13:
				var q = path(at, dest, side, maxf(0., flight - i * .017))
				h.draw_circle(q, (14. - i) * power, Color(accent, power * .48))
			var radius = 90. + 81. * arrive
			h.draw_texture_rect(h.shadow_map, Rect2(orb - Vector2.ONE * radius, Vector2.ONE * radius * 2), false, Color(accent, power))
			h.draw_circle(orb, 21. * power, accent)
			h.draw_circle(orb, 14. * power, Color.WHITE)
			h.draw_circle(orb, 26. + arrive * 66., Color(accent, power), false, 2.5, true)
	if age < 3.1:
		var scale = smoothstep(.28, .67, age) * (1. - shrink)
		if scale > 0.:
			h.draw_set_transform(Vector2(800, 450), 0., Vector2.ONE * scale)
			h.wings(Vector2.ZERO, 78, 170, h.EDGE)
			h.mid("VS", -100, 22, 200, 63, h.GOLD)
			h.draw_set_transform(Vector2.ZERO)
		h.mid("轻触跳过" if m.handheld else "点击或按 Esc 跳过", 0, 866, 1600, 18, Color(h.CREAM, fade))

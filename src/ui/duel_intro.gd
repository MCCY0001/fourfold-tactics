extends RefCounted

const LINES = [
	"跟紧我，我来开路。",
	"这回，让我来砸！",
	"我看见他们了。",
	"你还真敢来啊。",
	"让开，我来撞门！",
	"哎，你找到我啦？",
	"谁敢闯进我的领地？",
	"你也听见了吧？"
]
const Arrival = preload("res://src/ui/arrival.gd")
const ARRIVAL = 4.42
const DURATION = 5.27
const BLACK_AT=.74
const REVEAL_AT=BLACK_AT+.10
const FADE_END=REVEAL_AT+.84
const TITLE_IN=.42
const TITLE_HOLD=1.65
const TITLE_OUT=.78
const SWEEP = FADE_END + TITLE_IN + TITLE_HOLD + TITLE_OUT
const ASSEMBLE = .42
var lesson_pieces = []
var active = false
var age = 0.
var speaker = -1
var orbs = []
var departure:ImageTexture
var map_point=Vector2.INF
var contact=Vector2.ZERO
var launch_time=-10.
var interlude=false


func clear():
	active = false
	departure = null
	interlude=false
	launch_time=-10.
	for orb in orbs:
		orb.hide()
		orb.queue_free()
	orbs.clear()
	for body in lesson_pieces:
		if is_instance_valid(body):
			body.show()
			body.scale=Vector3.ONE
	lesson_pieces.clear()


func begin(m,lesson_only=false):
	clear()
	active = true
	age = .65 if m.profile.reduced_motion else -SWEEP
	speaker = -1
	m.feedback.settle()
	m.position_view()
	if lesson_only:
		# A prepared exercise has its own formation and no opening hand.
		# Keep it off the empty arena until the camera has almost settled.
		for body in m.bodies.values():
			if body.visible:
				lesson_pieces.append(body)
				body.hide()
		return
	for hero in m.g.heroes:
		m.bodies[hero.id].hide()
		var orb = Arrival.create(hero.race)
		orbs.append(orb)
		m.world.add_child(orb)
		# Give each material a single occluded warm-up render during the sweep.
		orb.position=Vector3(0,-.7,0)
		orb.scale=Vector3.ONE*.001


func advance(m, delta):
	if not lesson_pieces.is_empty():
		age+=delta
		if age>=0.:
			finish(m)
		elif age>-ASSEMBLE:
			var size=smoothstep(-ASSEMBLE,0.,age)
			for body in lesson_pieces:
				body.scale=Vector3.ONE*maxf(.01,size)
				body.show()
		return
	# Hold the portraits while each actual recording plays. A mirrored
	# match needs only one reading.
	if age >= .65 and age < 2.65 and not m.quiet and m.profile.volume > 0 and m.profile.mix.Voice>0 and m.sound.speech:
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
	# The opening camera and curtain share a real-time clock, even in fast battles.
	age += delta * (1.5 if m.haste and (age>=0. or launch_time<0.) else 1.)
	if m.profile.reduced_motion and age >= 2.65:
		finish(m)
		return
	for hero in m.g.heroes:
		Arrival.place(m,self,hero,orbs[hero.s])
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
	var lesson_only=not lesson_pieces.is_empty()
	clear()
	m.position_view()
	if lesson_only:
		m.guide.last_pointer=m.hud.mouse
		m.sound.turn_start()
	else:
		m.sound.stop_voice()
		for hero in m.g.heroes:
			var body = m.bodies[hero.id]
			body.show()
			body.scale = Vector3.ONE
		m.story_view.open_duel(m)
	m.change_time = m.tick
	m.mark_key = []
	m.touch.reset()


func path(start, end, side, t):
	var bend = Vector2(172, -84) if side == 0 else Vector2(-172, -84)
	return start.lerp(end, t) + bend * sin(PI * t)


# Hold just the last rendered frame while the live board warms up underneath.
# Lessons and resumed games share this curtain with regular matches.
func launch(m,between_stages=false):
	map_point=Vector2.INF
	departure=null
	interlude=false
	m.hud.pointer.held=false
	m.hud.pointer.ripples.clear()
	if m.profile.reduced_motion or DisplayServer.get_name()=="headless":return
	var frame=m.get_viewport().get_texture().get_image()
	if not frame or frame.is_empty():return
	departure=ImageTexture.create_from_image(frame)
	interlude=between_stages
	# The curtain consumes the corresponding release as well as new presses.
	if interlude:m.touch.reset()
	launch_time=m.tick
	contact=m.hud.press_pos if Time.get_ticks_msec()-m.hud.pressed_at<1000 else Vector2(1310,811)

func covered(m):
	return departure!=null and m.tick-launch_time<lerpf(REVEAL_AT,FADE_END,.75 if interlude else .4)

func sparks(h,t):
	var fade=1.-smoothstep(.14,BLACK_AT,t)
	h.draw_texture_rect(h.shadow_map,Rect2(contact-Vector2(125,78),Vector2(250,156)),false,Color(h.GOLD,.7*fade))
	for i in 38:
		var direction=Vector2.from_angle(i*2.4)
		var distance=(1.-exp(-7.*t))*(44.+(i*37)%101)
		var p=contact+direction*Vector2(1.28,.65)*distance+Vector2.UP*t*55.
		var c=Color(h.GOLD if i%3 else h.CREAM,fade)
		h.draw_line(p-direction*11.,p,c,1.8,true)
		h.jewel(p,2.5+i%4,c)

func transition(h):
	var t=h.m.tick-launch_time
	if t>=FADE_END or h.m.screen!=("menu" if interlude else "battle"):
		departure=null
		interlude=false
		return
	var screen=h.ThemeKit.SHEET
	if t<BLACK_AT:
		h.draw_texture_rect(departure,screen,false)
		if map_point.is_finite():preload("res://src/ui/festival_chart.gd").arrival(h,map_point,51.,t)
	var shade=smoothstep(.1,BLACK_AT,t)*(1.-smoothstep(REVEAL_AT,FADE_END,t))
	h.draw_rect(screen,Color(.008,.015,.036,shade))
	if not interlude and t<BLACK_AT and (not map_point.is_finite() or not h.festival_view.stage.map_area.has_point(contact)):
		sparks(h,t)

func draw(h):
	var m = h.m
	if m.animals:
		h.weather(m.tick,m.scenery)
	if age < 0.:
		var elapsed=age+SWEEP
		var start=FADE_END if launch_time>=0. else 0.
		if elapsed<=start:return
		var alpha = smoothstep(start, start + TITLE_IN, elapsed) * (1. - smoothstep(-TITLE_OUT, 0., age))
		var p = Vector2(800.,747.)
		h.draw_texture_rect(h.shadow_map, Rect2(353,601,894,284),false,Color(Color("030817"),alpha))
		h.mid(m.g.THEMES[m.scenery], 0, p.y, 1600, 46, Color(h.CREAM,alpha))
		h.Metal.trim_line(h, p.y+28., 606,388, Color(h.GOLD,alpha))
		return
	var shrink = smoothstep(2.65, 3.14, age)
	var flight = smoothstep(3.09, ARRIVAL, age)
	# Keep the board at gameplay brightness as the portraits become orbs.
	for side in [1, 0]:
		var hero = m.g.heroes[side]
		var enemy = side == 1
		var spec = h.H.ALL[hero.race]
		var accent = Color("ff8673") if enemy else Color("76dcff")
		var at = Vector2(1100, 234) if enemy else Vector2(500, 666)
		var delay = .05 if enemy else .28
		var enter = 1. if m.profile.reduced_motion else smoothstep(delay, delay + .42, age)
		var dir = -1 if enemy else 1
		if shrink < 1. and enter > 0.:
			var pos = at - Vector2(dir * 1300. * (1. - enter), 0.)
			h.draw_set_transform(pos, 0., Vector2.ONE * (1. - shrink))
			var text_x = -650 if enemy else 140
			var base = Color("641f31") if enemy else Color("0f416e")
			h.draw_texture_rect(h.shadow_map,Rect2(Vector2(text_x-190,-160),Vector2(890,320)),false,Color("061020e0"))
			h.wash(Rect2(-900, -117, 900, 234), Color(base, 0.), base)
			h.wash(Rect2(0, -117, 900, 234), base, Color(base, 0.))
			for j in [-1, 1]:
				h.draw_line(Vector2(0, j * 117), Vector2(dir * 650, j * 117), Color(accent, .65), 2.)
				h.diamond(Vector2(dir * 650, j * 117), 6, h.GOLD)
			h.mid(("对方" if enemy else "我方") + "    /    " + spec.race + "    ·    " + spec.role, text_x, -62, 510, 21, accent)
			h.mid(spec.name, text_x, 9, 510, 54, h.CREAM)
			var opacity = 1. if m.profile.reduced_motion else smoothstep(delay + .35, delay + .61, age)
			h.mid("「" + LINES[hero.race] + "」", text_x, 78, 510, 26, Color(h.GOLD if side == speaker else Color.WHITE, opacity))
			h.box(Rect2(-144, -144, 288, 288), h.INK, h.GOLD)
			h.art(h.H.PORTRAIT_BASE + hero.race, Rect2(-133, -133, 266, 266))
			if not enemy:
				h.road.marks(h,hero.race,Vector2(-112,111),25)
				var honor=h.road.Path.title(h.road.Path.read(m.profile.saga,hero.race),hero.race)
				if honor!="": h.mid(honor,165,-142,460,26,h.GOLD)
			h.draw_set_transform(Vector2.ZERO)
		if shrink > 0.:
			var dest = m.board_c[hero.z] + Vector2.UP * 26
			Arrival.draw(h, self, hero, at, dest, flight, shrink)
	if age < 3.1:
		var scale = smoothstep(.28, .67, age) * (1. - shrink)
		if scale > 0.:
			h.draw_set_transform(Vector2(800, 450), 0., Vector2.ONE * scale)
			h.draw_texture_rect(h.shadow_map,Rect2(-229,-92,458,184),false,Color("061020ed"))
			h.wings(Vector2.ZERO, 78, 170, h.EDGE)
			h.mid("VS", -100, 22, 200, 63, h.GOLD)
			if m.guide.active(m):
				h.ThemeKit.label(h,"你指挥蓝方，击败红方英雄即可获胜",-355,62,710,23,h.CREAM,true)
			h.draw_set_transform(Vector2.ZERO)

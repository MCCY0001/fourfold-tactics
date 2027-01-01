extends "res://tests/festival_play.gd"

func check(ok,message):
	if ok:return
	printerr("FAIL ",message)
	quit(1)
	assert(ok,message)

func shot(label):
	if "shots" in OS.get_cmdline_user_args():
		root.get_texture().get_image().save_png("res://build/launch-"+label+".png")

func play_guided_lesson():
	var course=m.guide.course
	check(m.intro.active and m.intro.age<0. and not m.guide.showing,"lesson opens on the empty venue")
	await frame(.65)
	check(m.bodies.values().all(func(body):return not body.visible) and not h.buttons.has("guide_skip"),"no pieces or guide over title")
	shot("lesson-title-"+str(course.level))
	tap(h.card_rect(0).get_center())
	check(m.chosen<0 and course.step==0,"title does not pass input through to the hand")
	await frame(-m.intro.age-m.intro.ASSEMBLE*.5)
	check(m.bodies.values().all(func(body):return body.visible and body.scale.x>0. and body.scale.x<1.),"formation rises as camera settles")
	await frame(m.intro.ASSEMBLE)
	check(not m.intro.active and not m.opening_hand.active and m.guide.showing and course.step==0,"start at the original lesson hint")
	shot("lesson-ready-"+str(course.level))
	var cues=m.guide.Bubble
	if course.level==0:
		for stage in [cues.ALLY,cues.RIVAL,cues.ENERGY]:
			if stage!=cues.ALLY:await frame(m.guide.HERO_TIME)
			await frame(.26)
			check(m.guide.bubble==stage and course.step==0,"introduce one subject at a time "+str(stage))
			check(("执盾扈从" in m.guide.hint_title)==(stage==cues.ENERGY),"only ask for the card with the energy hint")
			shot("bubble-"+str(stage))
		await frame(4.)
		check(m.guide.bubble==cues.ENERGY,"wait for the player to deploy")
	else:
		check(m.guide.bubble==cues.NONE,"no repeated introductions in the next lesson")
	for i in 48:
		for j in 240:
			if course.cleared_at>=0. or (m.wait<=0 and m.g.side==0 and not course.current().is_empty()):break
			m._process(.08)
		await frame(.12)
		if course.cleared_at>=0.:break
		if course.level==0:
			var expected={"card":cues.ENERGY,"walk":cues.MOVE,"hit":cues.ATTACK,"end":cues.NONE}
			check(m.guide.bubble==expected[course.current()[0]],"bubble follows action "+str(course.step))
			if course.step in [1,7] and m.focused>=0:
				await frame(.25)
				shot("action-"+str(course.step))
		var cue=m.guide.guidance(m,m.g)
		check(not cue.is_empty(),"guided touch %d / %d"%[course.level,course.step])
		var target=cue[2]
		tap(target.get_center() if target is Rect2 else target)
	check(course.cleared_at>=0. and not h.buttons.has("learn_more"),"finish before buttons")
	await frame(3.)
	check(m.guide.course==course and h.buttons.has("learn_more") and h.buttons.has("learn_list"),"wait for choice")


func check_pages():
	await press("settings")
	await frame(.1)
	check(m.page_fade.covered() and h.section=="settings","hold previous page")
	tap(h.buttons.prev.get_center())
	m.system_back()
	check(h.section=="settings","no click or back through the fade")
	await frame(.14)
	var picture=root.get_texture().get_image()
	for uv in [Vector2(.1,.1),Vector2(.5,.5),Vector2(.92,.83)]:
		check(picture.get_pixelv(Vector2(picture.get_size())*uv).get_luminance()<.06,"black between pages")
	await frame(.35)
	check(not m.page_fade.previous,"release page capture")
	await press("prev")
	await frame(.12)
	check(m.page_fade.covered() and h.section=="home","return also fades")
	await frame(.5)
	m.profile.reduced_motion=true
	await press("book")
	await frame(.1)
	check(m.book and not m.page_fade.previous,"reduced motion opens immediately")
	m.system_back()
	await frame(.1)
	check(not m.book and not m.page_fade.previous,"reduced motion returns immediately")
	m.profile.reduced_motion=false
	await press("heroes")
	await frame(m.page_fade.END)
	for tab in ["home","dress","home"]:
		await press("road:"+tab)
		await frame(.10)
		check(not m.page_fade.previous and h.section=="heroes","same hall when switching "+tab)
	await press("race5")
	await frame(.10)
	check(not m.page_fade.previous and h.trying==5,"change hero in place")
	await press("road:atlas")
	await frame(.10)
	check(m.page_fade.covered(),"entering the standalone atlas still fades")
	await frame(m.page_fade.END)
	await press("road:pick:3")
	await frame(.10)
	check(not m.page_fade.previous and h.road.pick==3,"tactic selection stays in place")
	await press("prev")
	await frame(.10)
	check(m.page_fade.covered() and h.road.page=="home","back from atlas enters the hall")
	await frame(m.page_fade.END)
	await press("prev")
	await frame(m.page_fade.END)

func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.profile.volatile_mode=true
	m.quiet=true
	m.handheld=true
	h=m.hud
	await check_pages()
	for mode in [0,1,2,3,4,5]:
		m.lobby()
		await press("modes")
		if mode==5:
			await press("game5")
			check(m.screen=="menu","tutorial opens lesson list")
			await press("learn_0")
		else:
			h.select_mode(mode)
			if mode==4:
				await press("cup:open")
				await receive(0)
				await finish_fade()
				await frame(.45)
				var point=h.buttons["cup:route:1"].get_center()
				tap(point)
				await frame(.15)
				check(m.screen=="menu" and m.profile.saga.run.choice==1,"single tap selects")
				tap(point)
			else:
				await press("begin")
		check(m.screen=="battle" and m.strategy==mode and m.intro.covered(m),"departure mode "+str(mode))
		await frame(.16)
		check(not m.page_fade.previous,"only one battle transition")
		if mode==0:shot("sparks")
		await frame(m.intro.BLACK_AT+.04-.16)
		var screen=root.get_texture().get_image()
		check(screen.get_pixelv(screen.get_size()/2).get_luminance()<.08,"fade to black "+str(mode))
		await frame(.5)
		check(m.intro.departure!=null and not m.intro.covered(m),"board fading in "+str(mode))
		if mode==0:shot("arrival")
		await frame(.5)
		check(m.intro.departure==null and m.screen=="battle","reveal board "+str(mode))
		if mode==0:
			await frame(.6)
			shot("title")
			await frame(1.35)
			check(m.intro.age<=-m.intro.TITLE_OUT,"location remains fully visible after reveal")
			shot("title-held")
	await play_guided_lesson()
	await press("learn_more")
	check(m.guide.course.level==1 and m.intro.covered(m),"continue to next lesson")
	await frame(m.intro.FADE_END)
	await play_guided_lesson()
	await press("learn_list")
	check(m.screen=="menu" and m.strategy==5 and m.journey.lesson==2 and m.profile.lesson_mask==3,"return to recommended lesson")
	m.lobby()
	m.profile.reduced_motion=true
	m.strategy=m.Campaign.TUTORIAL
	m.journey.lesson=0
	m.begin_run()
	await frame(.05)
	check(not m.intro.active and not m.intro.departure and m.guide.showing,"reduced motion goes directly to the exercise")
	check(m.guide.bubble==m.guide.Bubble.ALLY,"restart resets the first bubble")
	tap(h.card_rect(0).get_center())
	await frame(.05)
	check(m.chosen==0 and m.guide.bubble==m.guide.Bubble.ENERGY,"early selection goes straight to deployment")
	m.cancel()
	await frame(.05)
	check(m.chosen<0 and m.guide.bubble==m.guide.Bubble.ENERGY,"cancelling does not replay the opening")
	m.lobby()
	await press("modes")
	await press("begin")
	check(m.screen=="battle" and not m.intro.departure,"reduced motion")
	print("BATTLE_TRANSITION_OK all modes")
	m.finish()

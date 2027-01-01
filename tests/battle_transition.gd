extends "res://tests/festival_play.gd"

func check(ok,message):
	if ok:return
	printerr("FAIL ",message)
	quit(1)
	assert(ok,message)

func shot(label):
	if "shots" in OS.get_cmdline_user_args():
		root.get_texture().get_image().save_png("res://build/launch-"+label+".png")


func play_redraw():
	var hand=m.opening_hand
	await frame(m.intro.DURATION-m.intro.age+.01)
	check(hand.active and m.guide.bubble_text.is_empty(),"no hints over initiative")
	await frame(hand.LOT_TIME+.01)
	await frame(.71)
	await frame(.28)
	check("换掉" in m.guide.bubble_text,"redraw only after cards arrive")
	shot("redraw-card")
	tap(hand.center(0))
	await frame(.1)
	check(hand.marked.is_empty() and "换掉" in m.guide.bubble_text,"keep hint on wrong card")
	tap(hand.center(m.guide.course.SWAP))
	await frame(.28)
	check(hand.marked.size()==1 and m.guide.bubble_text.is_empty(),"pass focus to confirm")
	shot("redraw-confirm")
	tap(hand.center(m.guide.course.SWAP))
	await frame(.1)
	check(hand.marked.is_empty() and "换掉" in m.guide.bubble_text,"unmark restores the card hint")
	tap(hand.center(m.guide.course.SWAP))
	await frame(.1)
	tap(hand.ACCEPT.get_center())
	await frame(3.)
	await frame(m.wait+.12)


func play_guided_lesson():
	var course=m.guide.course
	var badge=h.CampaignView.battle_label(m)
	check(badge.begins_with("新人引导") and course.page().name in badge and "%d/5"%(course.level+1) in badge,"lesson name and progress")
	check(m.intro.active and m.intro.age<0. and not m.guide.showing,"lesson opens on the empty venue")
	await frame(.65)
	check(m.bodies.values().all(func(body):return not body.visible) and not h.buttons.has("guide_skip"),"no pieces or guide over title")
	shot("lesson-title-"+str(course.level))
	tap(h.card_rect(0).get_center())
	check(m.chosen<0 and course.step==0,"title does not pass input through to the hand")
	if course.level==course.FINAL:
		await play_redraw()
	else:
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
	var seen={}
	for i in course.page().steps.size()*3:
		for j in 240:
			if course.cleared_at>=0. or (m.wait<=0 and m.g.side==0 and not course.current().is_empty()):break
			m._process(.08)
			if m.revealed_card==m.DB.CRYSTAL and not seen.has("crystal"):
				await frame(.12)
				await frame(.36)
				check("幸运水晶" in m.guide.bubble_text and not m.guide.showing,"only public enemy crystal gets a hint")
				seen.crystal=true
				shot("crystal")
		await frame(.12)
		if course.cleared_at>=0.:break
		if course.level==0:
			var expected={"card":cues.ENERGY,"walk":cues.MOVE,"hit":cues.ATTACK,"end":cues.NONE}
			check(m.guide.bubble==expected[course.current()[0]],"bubble follows action "+str(course.step))
			if course.step in [1,7] and m.focused>=0:
				await frame(.25)
				shot("action-"+str(course.step))
		else:
			var hint=course.callout()
			if hint.is_empty():
				check(m.guide.bubble==cues.NONE,"no stale hints on familiar actions")
			else:
				var text=hint.aim if m.casting=="skill" else hint.text
				check(m.guide.bubble==cues.TOPIC and m.guide.bubble_text==text,"contextual hint "+text)
				await frame(.28)
				var aimed=m.focused>=0 or m.chosen>=0 or m.casting=="skill"
				shot("topic-%d-%d-%d"%[course.level+1,course.step,int(aimed)])
				seen[text]=true
		var cue=m.guide.guidance(m,m.g)
		check(not cue.is_empty(),"guided touch %d / %d"%[course.level,course.step])
		var target=cue[2]
		tap(target.get_center() if target is Rect2 else target)
		if course.level==3 and m.g.side==1:
			await frame(.6)
			shot("lesson-turn")
	check(course.cleared_at>=0. and not h.buttons.has("learn_more"),"finish before buttons")
	check(seen.size()==[0,5,4,4,5][course.level] and m.guide.bubble_text.is_empty(),"all lesson topics shown and cleared "+str(seen))
	await frame(3.)
	check(m.guide.course==course and h.buttons.has("learn_more") and h.buttons.has("learn_list"),"wait for choice")


func check_mode_badge(mode):
	await frame(m.intro.DURATION-m.intro.age+.01)
	if m.story_view.panel=="duel":m.story_view.close(m)
	if m.opening_hand.active:
		await frame(m.opening_hand.LOT_TIME+.01)
		await frame(.8)
		tap(m.opening_hand.ACCEPT.get_center())
		await frame(3.)
	await frame(.66)
	check(not m.intro.active and not m.opening_hand.active and m.story_view.panel=="","reached board "+str(mode))
	var label=h.CampaignView.battle_label(m)
	check(label.begins_with(m.Campaign.MODES[mode]),"mode name "+label)
	var rect=h.mode_rect
	check(rect.end.x>1500 and not rect.intersects(h.goal_rect),"mode clear of goal "+label)
	var image=root.get_texture().get_image()
	var pixel=Vector2(image.get_size())*(rect.position+Vector2(15,12))/h.size
	check(image.get_pixelv(pixel).get_luminance()<.19,"dark mode badge at upper right "+label)
	shot("mode-"+str(mode))
	var tracker=m.g.research
	m.g.research=preload("res://src/core/tactic_tracker.gd").new(m.g.heroes[0].race)
	m.g.research.learned.append(0)
	await frame(.32)
	var toast=h.tactic_center()
	check(h.showing_tactic() and toast.x==800,"visible and centred achievement "+label)
	if mode in [m.Campaign.FLAGS,m.Campaign.PUZZLE]:
		check(toast.y-50>h.buttons.objective.end.y,"clear of objective "+label)
	if h.belt.visible_in(h):
		check(toast.y-50>h.belt.strip.end.y,"clear of relics")
	check(h.goal_rect.get_center().x==800 and toast.y-50>h.goal_rect.end.y,"clear of centred goal "+label)
	shot("notice-mode-"+str(mode))
	m.g.research=tracker
	if mode==m.Campaign.FESTIVAL:
		check("第 1 战" in label,"first tournament match")
		var run=m.profile.saga.run
		var stage=run.stage
		run.stage=4
		check("第 5 战" in h.CampaignView.battle_label(m),"actual match number beyond difficulty tiers")
		run.trial=true
		check("传承试炼" in h.CampaignView.battle_label(m),"trials do not count as a numbered match")
		m.g.festival.limit=6
		await frame(.1)
		var parts=h.CampaignView.goal_parts(h)
		check("/6" in parts[0][1] and "禁技能" in parts[0][1] and "击败" in parts[1][1],"trial limit and sealed skill")
		check(not h.goal_rect.intersects(h.belt.strip),"trial objective clear of inventory")
		shot("trial")
		m.g.festival.limit=0
		run.stage=stage
		run.trial=false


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
		if mode!=m.Campaign.TUTORIAL:await check_mode_badge(mode)
	await play_guided_lesson()
	await press("learn_more")
	check(m.guide.course.level==1 and m.intro.covered(m),"continue to next lesson")
	await frame(m.intro.FADE_END)
	await play_guided_lesson()
	await press("learn_list")
	check(m.screen=="menu" and m.strategy==5 and m.journey.lesson==2 and m.profile.lesson_mask==3,"return to recommended lesson")
	for level in [2,3,4]:
		await press("learn_2" if level==2 else "learn_more")
		check(m.guide.course.level==level,"enter lesson "+str(level))
		await frame(m.intro.FADE_END)
		await play_guided_lesson()
	check(m.guide.course.graduated and m.g.winner==0,"finish all five lessons using touch input")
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

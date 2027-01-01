extends "res://tests/festival_play.gd"

func check(ok,label):
	if ok:return
	printerr("FAIL ",label)
	quit(1)
	assert(ok,label)

func capture(label):
	await frame()
	await frame(.5)
	if "shots" in OS.get_cmdline_user_args():
		await create_timer(.32).timeout
		await frame()
		root.get_texture().get_image().save_png("res://build/signup-"+label+".png")

func wheel(pos,direction):
	var e=InputEventMouseButton.new()
	e.button_index=direction
	e.position=pos
	e.pressed=true
	root.push_input(e,true)

func swipe(pos,to):
	var down=InputEventScreenTouch.new()
	down.position=pos
	down.pressed=true
	root.push_input(down,true)
	var move=InputEventScreenDrag.new()
	move.position=to
	root.push_input(move,true)
	var up=InputEventScreenTouch.new()
	up.position=to
	root.push_input(up,true)

func check_layout(v):
	var box=Rect2(56,404,348,109)
	var edges=[Vector2(230,404),Vector2(404,458.5),Vector2(230,513),Vector2(56,458.5),Vector2(230,404)]
	for i in edges.size():
		check(v.K.rim_point(box,14.,i*.25).is_equal_approx(edges[i]),"rim quarter "+str(i))
	check(v.K.rim_phase(.01)>.016 and v.K.rim_phase(.26)-.25<.004,"fast glint at centre and slow edge")
	for length in v.R.LENGTHS:
		for row in v.R.S.HINT[length]:
			check(h.reading.get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x<=270,"duration fits "+str(length))
	for race in v.F.ROSTER:
		for lane in 3:
			var tip=v.F.STARTER_TIPS[v.F.TRACKS[race][lane]]
			check(h.reading.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x<=440,"tip fits "+tip)
			for k in v.F.start(race,lane):
				var text=v.DB.mechanic(k)
				for rect in [v.SUMMARY,v.RULES]:
					var size=h.rules.fit(text,rect.size,19 if rect==v.SUMMARY else 24)
					var lines=h.rules.lines(text,rect.size.x,size)
					check(lines.size()*(size+5)<=rect.size.y,"fits "+str(k))
					for row in lines:
						var last=row.back()
						var font=h.rules.emphasis if last[1] else h.rules.body
						check(last[2]+font.get_string_size(last[0],HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=rect.size.x,"line width "+str(k))

func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.profile.volatile_mode=true
	m.quiet=true
	h=m.hud
	var v=h.festival_view
	check_layout(v)
	await press("modes")
	await press("game4")
	await press("cup:hero:0")
	await capture("default")
	check(not h.buttons.has("cup:style") and not h.buttons.has("cup:path"),"simple navigation")
	check(not h.buttons.has("cup:lane:1"),"locked deck")
	await press("cup:hero:4")
	await press("cup:len:8")
	await press("cup:diff:1")
	await capture("elite")
	var pos=v.LIST.get_center()
	swipe(v.TRACK.position+Vector2(3,85),v.TRACK.end)
	check(v.first_card==5,"scrollbar drag")
	tap(v.TRACK.position+Vector2(3,5))
	check(v.first_card==0,"scrollbar tap")
	for j in 7:wheel(pos,MOUSE_BUTTON_WHEEL_DOWN)
	await capture("bottom")
	check(v.first_card==5 and not h.buttons.has("cup:starter:0"),"only visible cards selectable")
	swipe(pos,pos+Vector2(0,118))
	await frame()
	check(v.first_card==3 and v.starting==-1,"swipe without opening")
	check(v.F.start(v.race,v.lane)[5]==65,"破阵令 fixture")
	# Supply the HUD's pointer position without warping the desktop cursor.
	m.handheld=false
	m.touch.active=0
	m.touch.position=h.buttons["cup:starter:5"].get_center()
	await frame(.4)
	await capture("hover")
	check(h.rules.subject==["signup",4,0,5] and v.starting<0,"hover without opening")
	m.touch.position=Vector2(1280,393)
	await frame()
	check(h.rules.subject.is_empty(),"hover clears")
	m.touch.active=-1
	m.handheld=true
	await press("cup:starter:5")
	await capture("detail")
	check(v.starting==5 and h.buttons.keys()==["cup:unpeek"],"modal owns input")
	tap(v.PREVIEW.get_center())
	await frame()
	check(v.starting==5,"inside stays open")
	wheel(Vector2(200,450),MOUSE_BUTTON_WHEEL_UP)
	tap(Vector2(200,450))
	await frame()
	check(v.starting<0 and v.first_card==3 and m.journey.modern(m),"outside dismisses without changing mode")
	await press("cup:starter:5")
	await press("cup:unpeek")
	await press("cup:starter:5")
	await frame()
	tap(Vector2(1390,803))
	check(v.starting<0 and m.profile.saga.run.is_empty(),"outside does not submit")
	await press("cup:diff:2")
	await press("cup:len:3")
	await capture("legend")
	await press("cup:hero:0")
	check(v.first_card==0,"new hero resets list")
	m.profile.saga.heroes[0]=v.R.hero(m.profile.saga,0).duplicate(true)
	m.profile.saga.heroes[0].xp=4
	await frame()
	wheel(pos,MOUSE_BUTTON_WHEEL_DOWN)
	await press("cup:lane:2")
	await capture("unlocked")
	check(v.lane==2 and v.first_card==0,"new starting deck")
	await press("cup:hero:5")
	m.profile.saga.heroes[5]=v.R.hero(m.profile.saga,5).duplicate(true)
	m.profile.saga.heroes[5].xp=4
	await press("cup:len:5")
	await capture("ling")
	await press("cup:hero:0")
	await press("cup:len:3")
	await press("cup:lane:2")
	await press("cup:open")
	var run_data=m.profile.saga.run
	check(run_data.lane==2 and run_data.diff==2 and run_data.length==3 and run_data.initial==v.F.start(0,2),"submitted selections")
	print("FESTIVAL_SIGNUP_OK 24 decks")
	m.finish()

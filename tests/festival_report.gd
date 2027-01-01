extends "res://tests/festival_scenes.gd"

func check(ok,label):
	if ok:return
	printerr("FAIL ",label)
	quit(1)
	assert(ok,label)

func shot(label):
	await frame(.6)
	if "shots" in OS.get_cmdline_user_args():
		root.get_texture().get_image().save_png("res://build/report-"+label+".png")

func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.profile.volatile_mode=true
	m.quiet=true
	m.handheld=true
	h=m.hud
	await press("modes")
	await press("game4")
	await press("cup:hero:5")
	await press("cup:len:8")
	await press("cup:open")
	var before=m.profile.saga.duplicate(true)
	await press("prev")
	await press("game0")
	await press("game4")
	await frame()
	check(h.buttons.has("game0") and h.buttons.has("cup:resume") and h.buttons.has("cup:summary:3:0"),"active edition stays in setup")
	check(not h.buttons.has("cup:open") and not h.buttons.has("cup:again") and not h.buttons.has("cup:peek:0:0"),"no automatic entry")
	await press("cup:archive")
	await press("cup:back")
	await press("cup:resume")
	check(before==m.profile.saga,"initial offers preserved")
	await receive(0)
	await press("prev")
	await shot("current")
	check(h.buttons.has("cup:summary:1:0") and not h.buttons.has("cup:locate"),"current blessing visible in setup")
	await press("cup:resume")
	await frame()
	check(h.buttons.has("cup:route:0") and not h.buttons.has("game0"),"resume map")
	await press("cup:leave")
	await press("cup:yes")
	await shot("retired")
	var v=h.festival_view
	var report=v.report
	var r=m.profile.saga.run
	var groups=report.groups(r)
	check(groups[3].size()==9 and groups[3][0].count==2,"combine identical cards")
	check(not h.buttons.has("cup:deckpage") and not h.buttons.has("cup:prevfight"),"summary only")
	await press("cup:summary:3:0")
	await shot("card")
	check(report.pinned!="","tap to inspect")
	tap(Vector2(420,200))
	check(report.pinned=="","tap away")
	var record=r.duplicate(true)
	record.relics=R.F.RELICS.keys().slice(0,5)
	record.slots=record.relics.slice(0,3)
	record.signs=R.F.BLESSINGS.keys().slice(0,6)
	record.curses=["scar","weight","night"]
	record.cards[1].mod=1
	R.give(record,12)
	record.cards.back().bench=true
	var old=record.duplicate(true)
	check(report.groups(record)[3].size()==10,"enchant distinct and bench excluded")
	m.profile.saga.history.append(record)
	await press("cup:archive")
	await shot("build")
	check(h.buttons.has("cup:summary:0:4"),"backpack visible")
	m.handheld=false
	m.touch.active=0
	m.touch.position=h.buttons["cup:summary:0:4"].get_center()
	await frame()
	await frame(.5)
	check(report.popup.has_area() and report.pinned=="","hover without pinning")
	m.touch.active=-1
	m.handheld=true
	await press("cup:summary:2:1")
	await shot("curse")
	tap(Vector2(420,200))
	check(record==old,"read only")
	await press("cup:older")
	await frame()
	check(not h.buttons.has("cup:summary:0:4"),"changing edition clears items")
	await press("cup:newer")
	for k in range(18,32):R.give(record,k)
	record.signs=R.F.BLESSINGS.keys().slice(0,16)
	await press("cup:report_next:1")
	await press("cup:report_next:3")
	await shot("overflow")
	check(h.buttons.has("cup:summary:3:15") and h.buttons.has("cup:summary:1:10"),"independent pages")
	await press("cup:back")
	await press("cup:again")
	await frame()
	check(h.buttons.has("cup:open"),"another edition")
	await press("cup:open")
	await receive(0)
	await press("cup:fight:0")
	check(m.screen=="battle","begin battle")
	m.lobby()
	await press("modes")
	await press("game4")
	await frame()
	check(m.screen=="menu" and h.buttons.has("cup:resume"),"saved fight waits for resume")
	await press("cup:resume")
	check(m.screen=="battle","resume saved fight")
	print("FESTIVAL_REPORT_OK ")
	m.finish()

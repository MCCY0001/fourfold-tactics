extends SceneTree
## Real pixels, real HUD input and an isolated disk save.
const Store=preload("res://src/app/profile.gd")
const History=preload("res://src/ui/battle_log.gd")
var m
var h
var failures=0
var count=0

class Notes extends "res://src/ui/card_rules.gd":
	var shown={}
	var elapsed=0.
	func draw_note(hud,label,term,rect,size):
		shown[term]=rect
		super.draw_note(hud,label,term,rect,size)

func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	call_deferred("run")

func check(ok,label):
	count+=1
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func frame(shot=""):
	m._process(.58)
	if shot:h.pointer.ripples.clear()
	h.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	if shot and "shots" in OS.get_cmdline_user_args():
		root.get_texture().get_image().save_png("res://build/"+shot+".png")

func press(id):
	await frame()
	check(id in h.buttons,id)
	if id not in h.buttons:return
	var pos=h.buttons[id].get_center()
	check(h.button_at(pos)==id,"hit "+id)
	for down in [true,false]:
		var event=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		event.position=pos
		root.push_input(event,true)

func run():
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.handheld=false
	m.quiet=true
	h=m.hud
	m.profile.path="user://selection-%d.cfg"%Time.get_ticks_usec()
	m.profile.volatile_mode=false
	var file=m.profile.path
	var logbook=History.new()
	await press("heroes")
	await frame()
	await frame("hall")
	for race in 8:
		var key=logbook.unit_label({"k":12,"race":race,"s":0}).art
		check(key==h.H.PORTRAIT_BASE+race and key not in h.D.LIST and key!=h.D.CRYSTAL,"portrait")
		check(logbook.card_label(200+race,0).art==200+race,"card")
	await press("prev")
	if h.section=="heroes":h.go("home")
	await press("modes")
	await press("game0")
	for race in 8:
		if race:await press("hero_"+str(race))
		for idx in h.D.ROUTES[race]:
			await press("pick"+str(idx))
			var saved=Store.new()
			saved.path=file
			var state={"Game":m.Game}
			saved.read_data(state)
			check(m.deck==idx and not saved.blocked and saved.hero==race and state.deck==idx,["restore",race,idx])
			if race==0 and idx==5:await frame("selection")
	await press("prev")
	m.book=true
	h.library.page=h.library.TREASURES
	h.library.treasure_filter=0
	h.library.detail=h.library.treasure_groups[0].find("anchor")
	h.rules=Notes.new()
	await frame()
	await frame()
	m.handheld=true
	for word in ["护甲 2","结阵"]:
		var id="lookup_"+word
		check(id in h.buttons,id)
		if id not in h.buttons:continue
		var motion=InputEventScreenTouch.new()
		motion.pressed=true
		motion.position=h.buttons[id].get_center()
		root.push_input(motion,true)
		await frame("anchor" if word=="护甲 2" else "")
		motion.pressed=false
		motion.canceled=true
		root.push_input(motion,true)
		var box=h.rules.shown.get(word.get_slice(" ",0),Rect2())
		check(box.has_area() and box.position.x>=766 and box.end.x<=1423 and box.end.y<=884 and not box.intersects(h.buttons[id]),[word,box])
	# Check each atlas keyword via the keyboard focus path as well.
	var tips=0
	for index in h.library.treasure_groups[0].size():
		h.library.detail=index
		await frame()
		var labels=h.buttons.keys().filter(func(id):return str(id).begins_with("lookup_"))
		for id in labels:
			var hit=h.buttons[id]
			h.keyboard_id=id
			h.rules.shown.clear()
			await frame()
			h.keyboard_id=""
			var notes=h.rules.shown.values()
			check(notes.size()==1,[index,id,"hover"])
			for box in notes:
				tips+=1
				check(box.has_area() and box.position.x>=766 and box.end.x<=1423 and box.position.y>440 and box.end.y<=884 and not box.intersects(hit),[index,id,box])
	check(tips>=2,"atlas keywords")
	print("ATLAS ",h.library.treasure_groups[0].size()," items ",tips," keywords")
	await festival_book()
	m.profile.volatile_mode=true
	DirAccess.remove_absolute(file)
	m.free()
	print("SELECTION_OK ",count," ERRORS ",failures)
	quit(int(failures>0))


func festival_book():
	m.handheld=false
	var b=h.library
	var f=b.festival
	await press("back")
	await frame("treasure-list")
	await press("treasure_pick_"+str(b.treasure_groups[0].find("anchor")))
	await press("lookup_护甲 2")
	check(b.page==b.TERMS and b.detail<0,"armor glossary")
	await press("back")
	check(b.page==b.TREASURES and b.detail==b.treasure_groups[0].find("anchor"),"return to banner")
	await press("back")
	await press("back")
	await frame("book-home")
	await press("tab_book_5")
	await press("festival_book_1")
	await frame("enchant")
	check(f.rows.size()==22 and f.rows.back().key==0,"21 permanent seals and preparation")
	for entry in f.rows:
		if entry.key==0:continue
		for k in h.D.LIST:
			var allowed=entry.key in f.E.pool(k) or entry.key in f.E.forbidden(k)
			check((k in entry.cards)==allowed,["applicability",entry.key,k])
	await press("festival_group_3")
	await press("festival_entry_1")
	await frame("amplify")
	check(f.rows[f.selected].key==13 and f.rows[f.selected].cards.size()==3,"three damage spells")
	await press("festival_cards")
	await frame("eligible")
	await press("item15")
	await frame()
	check(b.detail==15 and f.related,"card view")
	await press("back")
	await press("back")
	check(not f.related and f.group==3 and f.selected==1,"back to seal")
	await press("festival_group_6")
	await press("festival_entry_5")
	await frame("forbidden")
	check(f.rows.size()==6 and f.rows[5].key==23,"forbidden pool")
	await press("festival_book_2")
	await frame("prices")
	b.atlas.scroll(h,900)
	await frame("prices-end")
	await press("festival_entry_"+str(f.rows.size()-1))
	check(f.selected==f.rows.size()-1,"last price")
	await press("festival_book_3")
	await frame("editions")
	check(f.rows.size()==16,"editions and rites")
	await press("festival_group_2")
	await press("festival_entry_7")
	await frame("rites")
	await press("festival_book_1")
	await press("festival_entry_0")
	await frame()
	var terms=h.buttons.keys().filter(func(id):return str(id).begins_with("lookup_"))
	check(terms.size()>0,"linked effect")
	if terms:
		await press(terms[0])
		check(b.page==b.TERMS,"dictionary")
		await press("back")
		check(b.page==b.TREASURES and f.chapter==f.RUNES,"back to enchantments")
	for chapter in [f.RUNES,f.COSTS,f.SPECIAL]:
		for group in f.FILTERS[chapter].size():
			f.choose_section(b,chapter,group)
			await frame()
			check(f.rows.size()>0,[chapter,group,"not empty"])
			if group:continue
			for index in f.rows.size():
				f.selected=index
				await frame()
				var row=f.rows[index]
				check(row.text!="" and row.name!="" and row.hint!="",[chapter,index,"complete"])
		print("BOOK ",chapter," ",f.sections[chapter].size())

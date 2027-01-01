extends SceneTree
const Main = preload("res://main.tscn")
const R = preload("res://src/app/festival_run.gd")
const G = R.G
var m
var file
var total=0

func check(ok,label):
	total+=1
	if not ok:
		printerr("FAIL ",label)
		quit(1)
		assert(ok,label)

func boot():
	m=Main.instantiate()
	m.profile.path=file
	root.add_child(m)
	m.set_process(false)
	m.profile.volatile_mode=false
	m.profile.read_data(m)
	m.strategy=m.Campaign.FESTIVAL

func reopen():
	var before=m.profile.saga.duplicate(true)
	m.free()
	boot()
	check(before==m.profile.saga and not m.profile.blocked,"profile readback")
	return m.profile.saga.run

func reopen_legacy():
	var config=ConfigFile.new()
	check(config.load(file)==OK,"load legacy fixture")
	var book=config.get_value("chronicle","pilgrimage")
	book.run.erase("atlas")
	config.set_value("chronicle","pilgrimage",book)
	check(config.save(file)==OK,"save legacy fixture")
	m.free()
	boot()
	var restored=m.profile.saga.duplicate(true)
	check(not m.profile.blocked and restored.run.has("atlas"),"upgrade on load")
	restored.run.erase("atlas")
	check(restored==book,"preserve all run data")
	return m.profile.saga.run

func change(op,index=0,arg=0):
	var rev=m.profile.saga.rev
	check(m.journey.save_change(m,rev,op,index,arg),op)
	check(not m.journey.save_change(m,rev,op,index,arg),"stale "+op)

func _initialize():
	call_deferred("run")

func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	file="user://festival-%d.cfg"%Time.get_ticks_usec()
	boot()
	check(m.journey.save_change(m,0,"open",0,0,[3,0,5,0,16,1491]),"enroll")
	change("take")
	change("fight")
	var r=reopen()
	m.begin_run()
	check(m.journey.open_hand(m,[]),"opening")
	var spells=0
	for j in 180:
		var g=m.g
		if g.winner>=0:break
		var cmd=g.choose()
		cmd.append_array([false,-1].slice(cmd.size()-3))
		check(m.journey.perform(m,cmd,[]),"confirmed action "+str(cmd))
		var cast=not g.pending_magic.is_empty()
		g.finish_magic()
		g.finish_fatigue(g.side)
		if j==4 or cast or g.pending_fatigue:
			if cast:spells+=1
			var state=[g.side,g.players,g.units,g.festival,g.winner]
			reopen()
			m.begin_run()
			check([m.g.side,m.g.players,m.g.units,m.g.festival,m.g.winner]==state,"interrupt and resume")
	check(m.g.winner>=0,"complete")
	m.journey.settle(m)
	m.journey.settle(m)
	r=reopen()
	if r.phase=="report":
		change("again")
		check(m.journey.save_change(m,m.profile.saga.rev,"open",0,0,[0,0,5,0,m.profile.year,2]),"next")
		change("take")
		change("fight")
		m.begin_run()
		m.g.winner=0
		m.journey.settle(m)
		r=reopen()
	check(r.phase=="reward","reward")
	var saved=r.offers.duplicate(true)
	r=reopen()
	check(saved==r.offers,"no reroll")
	change("chest")
	r=reopen_legacy()
	check(r.opened and r.offers==saved,"persist reveal")
	change("take",0,1)
	change("take",1)
	r=reopen()
	var sealed=r.dark.list.duplicate(true)
	change("unlock")
	r=reopen()
	check(r.dark.open and r.dark.list==sealed,"frozen secret offers")
	var snapshot=r.duplicate(true)
	m.profile.blocked=true
	check(not m.journey.save_change(m,m.profile.saga.rev,"pledge",1) and m.profile.saga.run==snapshot,"reject both sides on write failure")
	m.profile.blocked=false
	change("refuse")
	check(not reopen().dark and not m.profile.saga.run.curses,"keep normal reward")
	change("branch","event")
	change("event",1)
	check(not m.journey.save_change(m,m.profile.saga.rev,"train",0,1),"no camp activity at event")
	check(not m.journey.save_change(m,m.profile.saga.rev,"swap",0,10),"no reserve swaps")
	change("remove",1)
	r=reopen()
	check(R.active(r)==r.cards and r.curses==["weight"],"all rewards enter the deck")
	var old_book=m.profile.saga.duplicate(true)
	old_book.run.cards.back().bench=true
	var ids=r.cards.map(func(c):return c.id)
	R.upgrade(old_book)
	check(R.valid(old_book) and R.active(old_book.run).map(func(c):return c.id)==ids,"restore old reserve without changing ids")
	var rev=m.profile.saga.rev
	check(not m.journey.save_change(m,rev,"buy",0),"no resale")
	m.profile.blocked=true
	check(not m.journey.save_change(m,rev,"clean",0) and m.profile.saga.run.curses==["weight"],"atomic rollback")
	m.profile.blocked=false
	check(not m.journey.save_change(m,rev,"clean",0),"cannot buy extra activity")
	change("fight")
	m.begin_run()
	m.g.winner=0
	m.journey.settle(m)
	change("chest")
	change("take")
	change("take")
	change("fight",2)
	m.begin_run()
	var prior=m.profile.year
	var tier=m.g.festival.difficulty
	m.g.winner=1
	m.g.heroes[0].hp=7
	m.journey.settle(m)
	r=reopen()
	check(r.phase=="camp" and r.tried and r.hp==7 and r.stage==2 and m.profile.year==prior,"nonlethal trial")
	change("fight")
	m.begin_run()
	check(m.g.festival.difficulty==tier+1,"next stronger after trial")
	m.g.winner=1
	m.g.heroes[0].hp=0
	m.journey.settle(m)
	r=reopen()
	check(r.phase=="report" and m.profile.year==prior+1,"year")
	change("again")
	check(m.profile.saga.run.is_empty(),"reset")
	check(m.journey.save_change(m,m.profile.saga.rev,"open",0,0,[0,0,3,0,m.profile.year,12]),"short")
	change("take")
	for j in 2:
		change("fight")
		m.begin_run()
		m.g.winner=0
		m.journey.settle(m)
		change("chest")
		change("take")
		if j==1: change("take")
		if m.profile.saga.run.grant:change("pass_grant")
		if j==0:
			change("branch","camp")
			r=m.profile.saga.run
			var stamp=R.F.Enchant.offers(r,r.cards[0])[0]
			change("train",0,stamp)
			r=reopen()
			check(R.Camp.here(r,"camp") and r.cards[0].mod==stamp and r.activity!="","same spent camp after load")
			check(not m.journey.save_change(m,m.profile.saga.rev,"heal"),"cannot rest after engraving")
			change("leave_stop")
			r=reopen()
			check(r.cards[0].mod==stamp and r.stop_closed and not R.Camp.here(r,"camp"),"enchant and departure persisted")
	change("branch","market")
	change("buy",0)
	r=reopen_legacy()
	check(r.market[0]==null and r.coins==4 and not m.journey.save_change(m,m.profile.saga.rev,"buy",0),"sold out")
	check(R.Camp.here(r,"market"),"shop remains accessible after reload")
	var bought=m.profile.saga.duplicate(true)
	m.profile.blocked=true
	check(not m.journey.save_change(m,bought.rev,"fight",r.choice) and m.profile.saga==bought,"failed start preserves visit")
	m.profile.blocked=false
	check(R.Camp.here(m.profile.saga.run,"market"),"failed start does not close shop")
	change("leave_stop")
	r=reopen()
	check(r.stop_closed and not m.journey.save_change(m,m.profile.saga.rev,"buy",8),"no shopping after exit and reload")
	m.free()
	DirAccess.remove_absolute(file)
	print("PASS ",total," festival persistence checks, staged spells ",spells)
	quit()

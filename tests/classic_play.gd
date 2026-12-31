extends SceneTree
## Drive the real staged combat paths. Use legal actions throughout, including fatal hits.
const Main = preload("res://main.tscn")
const Snapshot = preload("res://src/core/classic_snapshot.gd")
var m
var count = 0
var turns = 0

func check(ok,label):
	count += 1
	if not ok:
		printerr("FAIL ",label)
		quit(1)
		assert(ok,str(label))

func play(pass_only):
	for i in 850:
		if m.g.winner>=0 and m.wait<=0: break
		if m.g.winner<0 and m.g.side==0 and m.wait<=0:
			var cmd = ["end"] if pass_only else m.g.choose()
			m.command.callv(cmd)
		m._process(maxf(.02,m.wait+.02))
		if i%40==0: await process_frame
	check(m.g.winner>=0 and m.ai_failures==0,"no stall in staged battle")
	check(m.classic.committed and m.journey.settled,"real terminal effect reached settlement")
	check(m.classic.result.reason!="" and m.classic.result.timeline.size()>0,"recorded actual final hit")

func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	m = Main.instantiate()
	root.add_child(m)
	m.set_process(false)
	m.haste = true
	m.quiet = true
	var p = m.profile
	for race in 8:
		p.hero = race
		m.deck = m.DB.ROUTES[race][race%3]
		m.hud.activate("wc_list")
		m.hud.activate("wc_enroll")
		m.journey.enroll(m)
		m.stage = 0
		m.start(914137+race,-1,true,race%2)
		m.intro.clear()
		m.g.confirm_opening([0] if race%2 else [])
		await play(true)
		check(m.g.winner==1 and p.year==17+race,"real loss ends year")
		var id = m.classic.source
		var saved = m.classic.frames.turns
		var n = saved.keys()[saved.size()/2]
		turns += saved.size()
		m.lobby()
		check(m.classic.launch(m,id,n),"replay archived loss")
		check(Snapshot.take(m.g)==saved[n],"identical actionable turn")
		await play(false)
		m.journey.proceed(m)
		check(p.year==17+race and p.classic.rows.size()==race+1,"no duplicate row")
		check(p.classic.rows[0].tries==1 and m.hud.section=="warbook","one attempt and correct return")
		m.lobby()
	print("CLASSIC_PLAY_OK ",count," checks, ",turns," turns, 16 battles")
	m.finish()

func _initialize():
	call_deferred("run")

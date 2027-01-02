extends "res://tests/festival_play.gd"
## A controlled two-victory fixture for rendering and testing every facility.
## Full games without injected outcomes run under festival_play.gd.
const R=preload("res://src/app/festival_run.gd")

func hold(n=30):
	for j in n:await frame(1./24.)

func win(hp):
	var p=m.profile
	var r=p.saga.run
	assert(R.start_fight(r,r.choice))
	var foe=r.matchup
	var g=R.G.new()
	assert(g.reset(0,0,foe.seed,1,foe.realm,[],false,[r.race,foe.rival],[],0,true,[],R.config(r)))
	g.heroes[0].hp=hp
	g.winner=0
	assert(R.settle(p,g))
	p.saga.rev+=1

func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	movie=true
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.profile.volatile_mode=true
	m.profile.mix.Music=0
	m.profile.mute_unfocused=false
	m.quiet=false
	m.set_volume()
	h=m.hud
	await press("modes")
	await press("game4")
	await press("cup:hero:5")
	seed(3592)
	await press("cup:open")
	map_fixture(4)
	await receive(0)
	await hold(22)
	win(15)
	await hold(33)
	await press("cup:chest")
	await receive(0)
	await receive(0)
	await hold(23)
	m.profile.saga.run.curses.append("weight")
	await press("cup:branch:camp")
	await hold()
	await hold(30)
	await press("cup:spring")
	await press("cup:clean:0")
	await press("cup:yes")
	await hold(36)
	assert(m.profile.saga.run.curses.is_empty())
	assert(not h.buttons.has("cup:cart"))
	await press("cup:back")
	win(19)
	await hold(25)
	await press("cup:chest")
	await receive(1)
	# Exercise the honor reveal and collection even when this seed rolls lower grades.
	var boon=m.profile.saga.run
	assert("scroll" not in R.F.treasures(boon))
	if "scroll" not in boon.offers:boon.offers[2]="scroll"
	await hold(46)
	var stage=h.festival_view.stage
	print("REVEALS ",stage.reveal_log)
	# A high-grade relic can occupy any slot after the offer shuffle.
	var offers=m.profile.saga.run.offers
	assert(stage.reveal_log.size()==3)
	for i in 3:
		assert(stage.reveal_log[i][0]==i and stage.reveal_log[i][1]==stage.rank(offers[i]))
	var slot=offers.find_custom(func(item):return stage.rank(item)==4 and item in R.F.RELICS)
	assert(slot>=0)
	var token=m.profile.saga.rev
	var offer=offers[slot]
	var where=h.buttons["cup:pack:"+str(slot)].get_center()
	for click in 2:
		for down in [true,false]:
			var e=InputEventMouseButton.new()
			e.button_index=MOUSE_BUTTON_LEFT
			e.position=where
			e.pressed=down
			e.double_click=click==1 and down
			root.push_input(e,true)
		await hold(5)
	assert(m.profile.saga.rev==token+1 and offer in m.profile.saga.run.relics)
	if m.profile.saga.run.get("dark",{}):await press("cup:refuse")
	await hold(30)
	await press("cup:branch:market")
	await hold(30)
	await press("cup:stock:0")
	await hold(30)
	assert(not h.buttons.has("cup:deck") and not h.buttons.has("cup:settings"))
	await press("cup:buy:0")
	await hold(30)
	assert(m.profile.saga.run.market[0]==null)
	await press("cup:shelf")
	await hold(24)
	await press("cup:stock:2")
	await press("cup:buy:8")
	await hold(22)
	assert(m.profile.saga.run.potions==1)
	await press("cup:back")
	win(15)
	await press("cup:chest")
	await receive(0)
	await receive(1)
	await press("cup:branch:smith")
	await press("cup:enchant")
	await hold(31)
	var r=m.profile.saga.run
	var seal=R.F.Enchant.offers(r,r.cards[0])[0]
	if "shots" in OS.get_cmdline_user_args():root.get_texture().get_image().save_png("res://build/seal-camp.png")
	await press("cup:train:"+str(seal))
	await hold(28)
	if "shots" in OS.get_cmdline_user_args():root.get_texture().get_image().save_png("res://build/seal-confirm.png")
	await press("cup:yes")
	await finish_fade()
	await hold(9)
	assert(stage.pulse.op=="train" and stage.pulse.mod==seal and stage.pulse.has("charging"))
	await hold(9)
	assert(stage.pulse.has("struck"))
	if "shots" in OS.get_cmdline_user_args():root.get_texture().get_image().save_png("res://build/seal-hit.png")
	await hold(32)
	assert(stage.pulse.is_empty())
	assert(m.profile.saga.run.cards[0].mod==seal and m.profile.saga.run.activity=="")
	assert(not h.buttons.has("cup:plan"))
	win(15)
	await press("cup:chest")
	await receive(0)
	if m.profile.saga.run.phase=="boon":await receive(0)
	if m.profile.saga.run.grant=="train":await enchant()
	await press("cup:branch:camp")
	await press("cup:plan")
	await hold(17)
	await press("cup:card:1")
	await hold(23)
	await press("cup:prepare")
	await press("cup:yes")
	await hold(44)
	assert(h.buttons.has("cup:back"))
	for id in ["heal","plan","enchant","spring","visitor","depart"]:assert(not h.buttons.has("cup:"+id))
	assert(m.profile.saga.run.armor==5 and m.profile.saga.run.prepared==2)
	await press("cup:back")
	m.profile.reduced_motion=true
	await frame()
	assert(h.buttons.has("cup:fire"))
	await press("cup:fire")
	await frame()
	assert(not h.buttons.has("cup:heal") and m.profile.saga.run.armor==5 and m.profile.saga.run.prepared==2)
	print("FESTIVAL_SCENES_OK ",frames)
	m.finish()

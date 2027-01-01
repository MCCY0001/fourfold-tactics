extends "res://tests/festival_equipment.gd"
## A fixed victory opens the real chest. Only the clock and battle result are staged.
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
	await press("cup:hero:3")
	await press("cup:len:5")
	m.profile.saga.heroes[3]=R.hero(m.profile.saga,3)
	m.profile.saga.heroes[3].xp=10
	seed(3592)
	await press("cup:open")
	map_fixture(75)
	await hold(46)
	await press("cup:forbidden")
	await hold(62)
	await press("cup:shadow:0")
	await press("cup:shadow_confirm:0")
	await press("cup:yes")
	await hold(36)
	await receive(0)
	require(m.profile.saga.run.terms.get("legacy")==3,"inherit")
	await press("cup:hazard:0")
	require(m.profile.saga.run.challenge and h.festival_view.prompt=="","one tap challenge")
	await hold(25)
	win(14)
	await hold(24)
	await press("cup:chest")
	await receive(0)
	if m.profile.saga.run.phase=="boon":await receive(0)
	await press("cup:branch:event")
	await hold(30)
	await press("cup:pact_kind:0")
	await hold(18)
	await press("cup:pact_kind:4")
	await hold(30)
	await press("cup:pact_check")
	await hold(16)
	await press("cup:yes")
	await hold(36)
	var r=m.profile.saga.run
	require("erosion" in r.curses and r.terms.erosion>0 and not r.activity and r.event,"signed terms")
	require(not h.buttons.has("cup:visitor") and not h.buttons.has("cup:cart"),"contract gives no facility access")
	win(16)
	await hold(30)
	await press("cup:chest")
	await receive(1)
	if m.profile.saga.run.phase=="boon":await receive(0)
	r=m.profile.saga.run
	# Select a stock seed with a discounted item.
	for number in 40:
		r.seed=number+1
		R.Contracts.merchant(r)
		if r.bargain:break
	await press("cup:branch:market")
	await hold(39)
	r=m.profile.saga.run
	var price=r.bargain.price
	var before=r.coins
	await press("cup:discount")
	await hold(25)
	await press("cup:cancel")
	require(m.profile.saga.run.coins==before,"cancel")
	await press("cup:discount")
	await press("cup:yes")
	await hold(40)
	r=m.profile.saga.run
	require(not r.bargain and r.coins==before-price and not h.buttons.has("cup:discount"),"paid once")
	await press("cup:deck")
	await press("cup:back")
	await hold(14)
	require(not h.festival_view.basic and h.buttons.has("cup:shelf"),"inspecting deck keeps market open")
	await press("cup:shelf")
	await hold(14)
	require(h.festival_view.basic and h.buttons.has("cup:stock:2"),"switch to supplies")
	await press("prev")
	await frame()
	require(h.buttons.has("cup:store") and not h.buttons.has("cup:branch:market"),"same market accessible")
	var purchased=m.profile.saga.duplicate(true)
	await press("cup:store")
	await hold(14)
	require(h.festival_view.basic and m.profile.saga==purchased,"stock, shelf and cost unchanged")
	await press("cup:back")
	win(16)
	await press("cup:chest")
	await receive(0)
	if m.profile.saga.run.phase=="boon":await receive(0)
	r=m.profile.saga.run
	r.visitor=9
	await press("cup:branch:camp")
	await press("cup:visitor")
	await press("cup:select_hex:0")
	await press("cup:visitor_choice:0")
	await hold(15)
	await press("cup:yes")
	await hold(26)
	r=m.profile.saga.run
	require(not r.activity and r.visited_guest and "hunger" not in r.curses,"visitor")
	print("FESTIVAL_TRADES_OK ",frames)
	m.finish()

extends SceneTree
## Real scene, menu hit regions, staged animations and AI. The blue seat is
## driven by the same public-information policy as in headless comparisons.
var m
var h
var frames=0
var directory=""
var movie=false

func _initialize():
	call_deferred("run")

func frame(dt=.26,hold=1):
	for j in (hold if movie else 1):
		m._process(dt/hold if movie else dt)
		await process_frame
		await RenderingServer.frame_post_draw
		if movie:frames+=1
	if not directory.is_empty():
		var image=root.get_texture().get_image()
		for i in hold:
			frames+=1
			image.save_jpg(directory+"/%05d.jpg"%frames,.89)

func tap(pos):
	for down in [true,false]:
		var e=InputEventScreenTouch.new()
		e.position=pos
		e.pressed=down
		root.push_input(e,true)

func finish_fade():
	if m.intro.interlude:
		var left=m.intro.FADE_END-(m.tick-m.intro.launch_time)
		if left>=0.:await frame(left+.02,maxi(1,ceili(left*24)))

func press(id):
	await frame(.36,6)
	await finish_fade()
	if not h.buttons.has(id) or h.button_at(h.buttons[id].get_center())!=id:
		printerr("FAIL missing ",id," ",h.buttons.keys())
		quit(1)
		return
	tap(h.buttons[id].get_center())

func receive(i,leave_sealed=true):
	await finish_fade()
	for j in 42:await frame(.05)
	if m.profile.saga.run.phase!="reward":await press("cup:peek:%d:0"%i)
	await press("cup:take:"+str(i))
	if not leave_sealed or not m.profile.saga.run.get("dark",{}):return
	if not OS.get_cmdline_user_args().has("hex"):
		await press("cup:refuse")
		return
	await press("cup:unlock")
	for j in 50:await frame(.05)
	var r=m.profile.saga.run
	var index=0 if r.stage==1 or r.dark.tier==0 else 1
	await press("cup:shadow:"+str(index))
	await press("cup:shadow_confirm:"+str(index))
	await press("cup:yes")
	await frame(1.47,24)

# Pin the map independently from the encounter/offer RNG in scene fixtures.
func map_fixture(number):
	var r=m.profile.saga.run
	var schedule=m.journey.Run.S
	r.atlas=schedule.Map.generate({"seed":number,"length":r.length},schedule.PLAN)

func enchant():
	await press("cup:enchant")
	await frame(.12,3)
	var r=m.profile.saga.run
	var card=r.cards[h.festival_view.at]
	var choices=m.journey.Run.F.Enchant.offers(r,card)
	await press("cup:train:"+str(choices[0]))
	await press("cup:yes")
	await frame(1.2,18)

func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	var args=OS.get_cmdline_user_args()
	var race=int(args[0]) if args.size() else 0
	movie=args.size()>1 and args[1]=="movie"
	if args.size()>1 and not movie and args[1]!="play":
		directory="res://build/"+args[1]
		DirAccess.make_dir_recursive_absolute(directory)
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.profile.path="res://build/cup-"+str(OS.get_process_id())+".cfg"
	m.profile.volatile_mode=false
	m.quiet=not movie
	if movie:
		m.profile.mix.Music=0
		m.profile.mute_unfocused=false
		m.set_volume()
	m.haste=true
	m.handheld=not movie
	h=m.hud
	await press("modes")
	await press("game4")
	await press("cup:hero:"+str(race))
	var length=int(args[2]) if args.size()>2 else 3
	await press("cup:len:"+str(length))
	seed(int(args[3]) if args.size()>3 else 701+race)
	await press("cup:open")
	await receive(0)
	var camp=0
	var r=m.profile.saga.run
	for n in length:
		if r.phase=="report":break
		if r.phase=="camp":
			camp+=1
			if r.grant=="train":await enchant()
			r=m.profile.saga.run
			var places=m.journey.Run.S.places(r)
			if "market" in places:
				await press("cup:branch:market")
				if r.coins>=m.journey.Run.price(r,0):
					await press("cup:stock:0")
					await press("cup:buy:0")
					await frame(.7,9)
				if m.profile.saga.run.coins>=3:
					await press("cup:shelf")
					await press("cup:stock:2")
					await press("cup:buy:8")
					await frame(.68,9)
				await press("cup:back")
			elif "event" in places and not args.has("hex"):
				await press("cup:branch:event")
				await press("cup:event:1")
				await press("cup:yes")
				await frame(1.2,18)
			else:
				places.erase("trial")
				var stop="camp" if "camp" in places else places.front()
				await press("cup:branch:"+stop)
				await frame(.4)
				if m.profile.saga.run.grant:
					await press("cup:pass")
					await press("cup:yes")
				elif stop in ["event","contract"]:await press("prev")
			await press("cup:deck")
			await press("cup:card:1")
			await frame()
			assert(not h.buttons.has("cup:move") and not h.buttons.has("cup:swap"))
			await press("cup:back")
			r=m.profile.saga.run
			if r.branch=="camp":
				if r.hp<23:
					await press("cup:heal")
					await press("cup:yes")
				elif r.curses and not args.has("hex"):
					await press("cup:spring")
					await press("cup:clean:0")
					await press("cup:yes")
				elif camp%2==0:await enchant()
				else:
					await press("cup:plan")
					await press("cup:prepare")
					await press("cup:yes")
				await frame(1.37,23)
				await press("cup:back")
		print("SIZE ",m.journey.Run.active(m.profile.saga.run).size())
		await press("cup:fight:"+str(m.profile.saga.run.choice))
		print("START ",race," ",m.profile.saga.run.seed," ",n," ",m.g.players[0].pile.size())
		for j in 2100:
			await frame()
			if m.story_view.panel=="duel":
				await press("story_next")
			elif m.opening_hand.active:
				if m.opening_hand.phase==1 and m.opening_hand.elapsed>.65: tap(m.opening_hand.ACCEPT.get_center())
			elif not m.intro.active and m.g.winner<0 and m.g.side==0 and m.wait<=0:
				var cmd=m.g.choose()
				m.command.callv(cmd)
			elif m.g.winner>=0 and h.buttons.has("start"):break
		r=m.profile.saga.run
		if m.ai_failures!=0 or m.g.winner<0:
			printerr("FAIL incomplete or illegal action")
			quit(1)
			return
		print("FINISHED ",m.g.winner," ",r.phase," ",m.g.players[0].round," ",m.ai_failures," ",r.hp)
		await press("start")
		if r.phase=="reward":
			await press("cup:resume")
			await press("cup:chest")
			await receive(0)
			if m.profile.saga.run.phase=="boon":await receive(0)
			r=m.profile.saga.run
	await frame(.5,12)
	print("RECORD ",JSON.stringify(r))
	await press("cup:again")
	await frame(.5)
	print("FESTIVAL_PLAY_OK ",race," ",frames)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(m.profile.path))
	m.finish()

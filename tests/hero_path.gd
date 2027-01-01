extends SceneTree
const Main=preload("res://main.tscn")
const R=preload("res://src/app/festival_run.gd")
const P=R.Path
const D=P.D
const C=P.C
var checks=0
var failed=0
var m
var file

func check(ok,label):
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",label)

func data(race,mode,foe=1):
	return {"race":race,"rival":foe,"mode":mode,"key":"","trial":false,"style":-1,"modern":false,"year":16,"cards":D.preset(D.ROUTES[race][0],race).counts}

func result(b,a,ids,won=false,cup=false):
	var tr=P.Tracker.new(a.race,P.read(b,a.race).found)
	for i in ids: tr.totals[i]={"count":3,"ways":["甲","乙"]}
	return P.commit_result(b,a,tr,won,cup)

# Optional full AI pass across all 72 openings. Replay the actual commands
# with staged effects, as on resume, and compare the resulting tactic evidence.
func play_opening(g,r,p,foe):
	var mirror=R.G.new()
	check(mirror.reset(0,0,foe.seed,1,foe.realm,[],false,[r.race,foe.rival],[],0,true,[],R.config(r)),"resume board")
	var seen=P.read(p.saga,r.race).found
	g.research=P.Tracker.new(r.race,seen)
	mirror.research=P.Tracker.new(r.race,seen)
	var slots=g.opening_discards(0)
	check(g.confirm_opening(slots),"live opening")
	r.journal.append(["deal",slots])
	for step in 400:
		if g.winner>=0: break
		var cmd=g.choose()
		if not g.act.callv(cmd):
			check(false,["failed command",r.race,cmd])
			return
		r.journal.append(cmd)
	var tag=[r.race,r.lane,r.length]
	check(g.winner>=0 and preload("res://src/app/journey.gd").replay(mirror,r),["recovery",tag])
	check(mirror.winner==g.winner and mirror.units==g.units and mirror.players==g.players,["position",tag])
	check(mirror.research.totals==g.research.totals and mirror.research.learned==g.research.learned,["tactics",tag])
	check(R.settle(p,g) and r.phase==("reward" if g.winner==0 else "report"),["live settlement",tag])
	print("OPENING ",tag," winner ",g.winner," tactics ",g.research.totals.size())

func rules():
	for race in 8:
		var b=R.fresh()
		var a=data(race,C.TUTORIAL)
		check(P.level(b,race)==0 and not R.open(b,race,1,3,0,16,1),"locked")
		result(b,a,[0])
		var h=P.read(b,race)
		check(P.level(b,race)==1 and h.found.size()==1 and not h.mastered,"first")
		for mode in [C.STORY,C.PUZZLE,C.TUTORIAL]:
			a.mode=mode
			result(b,a,[0,1],true)
			check(not h.mastered and P.level(b,race)==1 and not h.games,"discovery only")
		a.mode=C.FLAGS
		result(b,a,[0,0])
		check(P.level(b,race)==1 and h.mastered.size()==1 and h.found[0].ways.size()==2,"alternative")
		a.mode=C.DUEL
		result(b,a,range(8))
		check(P.level(b,race)==2 and h.mastered.size()==2 and h.found.size()==8 and h.games==2,"loss, two")
		result(b,a,range(7))
		check(P.honors(h)==0,"seven")
		result(b,a,[11])
		var news=result(b,a,[11])
		check(P.honors(h)==2 and news.front().contains("宗师"),"hidden")
		check(not result(b,a,[11]).front().contains("荣誉"),"one award")
		for value in [0,1,4,10]:
			var older=R.fresh()
			older.heroes[race]=R.hero(older,race)
			older.heroes[race].xp=value
			check(P.level(older,race)==[0,1,4,10].find(value) and not P.read(older,race).found,"old xp")
		for lane in 3:
			for length in R.LENGTHS:
				var p=preload("res://src/app/profile.gd").new()
				p.saga=b.duplicate(true)
				check(R.open(p.saga,race,lane,length,0,16,race*231+length),"lane")
				var r=p.saga.run
				check(r.cards.size()==10 and R.valid(p.saga) and R.change(p,"take") and R.change(p,"fight"),"start")
				var foe=r.matchup
				var g=R.G.new()
				check(g.reset(0,0,foe.seed,1,foe.realm,[],false,[race,foe.rival],[],0,true,[],R.config(r)),"legal")
				if "--simulate" in OS.get_cmdline_user_args():
					play_opening(g,r,p,foe)
					continue
				check(g.heroes[0].race==race and g.confirm_opening([]) and g.act("end"),"resume")
				g.winner=0
				check(R.settle(p,g) and r.phase=="reward","first reward")
	var b=R.fresh()
	var a=data(5,C.FESTIVAL,0)
	for i in 3:
		a.rival=i
		result(b,a,[0],true,i==2)
	var h=P.read(b,5)
	check(h.cups==1 and h.rivals.size()==3 and not P.honors(h),"cup first")
	a.modern=true
	a.trial=true
	a.rival=3
	result(b,a,[1],true)
	check(h.rivals.size()==3,"trial")
	a.trial=false
	for i in [0,3,4]:
		a.rival=i
		result(b,a,[],true)
	check(h.rivals.size()==5 and P.honors(h)==1,"cross edition")
	a.rival=6
	result(b,a,[],false)
	check(h.rivals.size()==5,"defeat")
	check(result(b,a,[],true).front().ends_with("6 / 7") and P.honors(h)==1,"next rival target")
	check(P.valid(b),"validate")
	b.road_version=2
	check(not P.valid(b),"newer protected")

# Availability is a deck inspection rather than an assertion about a random
# opponent. A = available, R = requires a response, - = unavailable.
func inspect(race,c):
	var out="AAAAAAAAAA"
	var contains=func(keys):return keys.any(func(k):return c[k]>0)
	match race:
		0:out="RAAARRARRA"
		1:
			if not contains.call([48,47,50,91,109,110,34]):out[6]="-"
			else:out[6]="R"
			if not contains.call(D.MACHINES):out[8]="-"
		2:
			if not contains.call([53,57,54,145]):out[4]="-"
			out[5]="R" if contains.call([13,14,149]) else "-"
			if not D.ARMY.any(func(k):return c[k] and D.CARDS[k].r>=2):out[1]="-";out[7]="-"
		3:
			if not contains.call([2,21,36,62,63,64,123,124,125]):
				out[3]="-"
				out[7]="-"
		5:
			if not contains.call([71,72,75,76,153]):return "A-A--AAA--"
			if c[154]==0:out[9]="-"
		6:
			out[3]="R"
			if not contains.call([165,166,167]):out[5]="-"
			if not c[167] or not contains.call([79,80,82,163,164]):out[9]="-"
		7:out="AAARARRAAA"
	return out

func coverage():
	var n=0
	for race in 8:
		var routes=D.ROUTES[race]
		var mixed=D.preset(routes[0],race).counts.duplicate()
		var other=D.preset(routes[1],race).counts
		var from=D.LIST.filter(func(k):return mixed[k]>0)[0]
		var add=D.LIST.filter(func(k):return other[k]>0 and mixed[k]==0)[0]
		mixed[from]-=1
		mixed[add]+=1
		for j in 4:
			var c=mixed if j==3 else D.preset(routes[j],race).counts
			check(D.compatible(c,race),"legal "+str([race,j]))
			var codes=inspect(race,c)
			check(codes.length()==10 and codes.count("-")<=2,[race,j,codes])
			n+=codes.length()
	check(n==320,"deck matrix")

func boot():
	m=Main.instantiate()
	m.profile.path=file
	root.add_child(m)
	m.set_process(false)
	m.quiet=true
	m.profile.volatile_mode=false
	m.profile.read_data(m)
	m.strategy=C.FESTIVAL

func deck_history():
	boot()
	var p=m.profile
	p.hero=5
	m.deck=D.PRESETS
	var first=D.preset(D.ROUTES[5][0],5).counts
	var second=D.preset(D.ROUTES[5][1],5).counts
	p.decks.append(p.make_deck("镜影",first))
	m.strategy=C.DUEL
	m.start(821,0,false,0)
	m.g.winner=0
	p.blocked=true
	var before=[p.saga.duplicate(true),p.decks.duplicate(true)]
	m.journey.settle(m)
	check(m.journey.save_failed and m.journey.identity.style==-1 and before==[p.saga,p.decks],"rollback first score and deck history")
	p.blocked=false
	m.journey.settle(m)
	m.journey.settle(m)
	var id=P.linked(p,5,m.deck)
	var s=P.deck_history(p,5,m.deck)
	check(id==0 and P.score(s,first)==[1,0] and s.versions.size()==1,"first duel counted once")
	p.decks[0].counts=second.duplicate()
	check(P.track_deck(p,5,m.deck,first)==id and s.versions.size()==2,"automatic version on edit")
	check(s.versions[0].counts==first and s.versions[1].counts==second,"immutable snapshots")
	p.decks.append(p.make_deck("副本",second))
	var other=P.track_deck(p,5,m.deck+1)
	check(other!=id and P.score(P.deck_history(p,5,m.deck+1),second)==[0,0],"independent copy")
	var preset=P.track_deck(p,5,D.ROUTES[5][0])
	check(preset not in [id,other] and not P.collections(p,5),"preset history is separate")
	var a=P.read(p.saga,5)
	var old=P.create(a,"往届收藏")
	a.styles[old].last=first.duplicate()
	a.styles[old].modern=false
	check(P.collections(p,5)==[old] and not a.styles[old].versions,"read legacy without mutating")
	P.link(p,5,D.ROUTES[5][1],id)
	var separate=P.track_deck(p,5,D.ROUTES[5][1])
	check(separate!=id and P.linked(p,5,m.deck)==id and s.wins==1,"split old shared mapping without double credit")
	check(P.valid(p.saga) and m.save_options(),"save automatic histories")
	var frozen=p.saga.duplicate(true)
	m.free()
	boot()
	check(frozen==m.profile.saga and P.linked(m.profile,5,m.deck)==id,"reload history without migration writes")
	m.free()
	DirAccess.remove_absolute(file)

func scorecards():
	var b=R.fresh()
	var h=P.write(b,6)
	var a=data(6,C.DUEL)
	a.style=P.create(h,"甲")
	var s=h.styles[0]
	var first=a.cards
	var other=D.preset(27,6).counts
	s.wins=5
	check(P.valid(b) and P.score(s,first)==[0,0],"legacy aggregate is not a version result")
	result(b,a,[],true)
	s.versions.append(P.version("原版",first))
	s.versions.append(P.version("重命名",first))
	var snapshots=s.versions.duplicate(true)
	a.mode=C.FLAGS
	result(b,a,[],false)
	a.mode=C.FESTIVAL
	a.key="classic/20/2"
	result(b,a,[],true)
	result(b,a,[],true)
	a.key=""
	a.cards=other
	result(b,a,[],false)
	check(P.score(s,first)==[2,1] and P.score(s,other)==[0,1],"pre-favorite, duplicate and changed list")
	check(P.score(s,first,C.DUEL)==[1,0] and P.score(s,first,C.FLAGS)==[0,1] and P.score(s,first,C.FESTIVAL)==[1,0],"mode filter")
	a.modern=true
	a.cards=[{"k":167,"mod":1,"bench":false}]
	result(b,a,[],true)
	a.trial=true
	result(b,a,[],true)
	check(s.wins==8 and s.losses==2 and s.trials==1 and s.deck_results.size()==2,"pilgrimage separate from decks")
	check(s.versions==snapshots and P.valid(b),"frozen versions")
	a=data(6,C.DUEL)
	a.style=P.create(h,"乙")
	result(b,a,[],false)
	check(P.score(h.styles[1],first)==[0,1] and P.score(s,first)==[2,1],"same list in independent styles")
	var key=P.deck_key(first)
	var history=s.deck_results
	for bad in [{"invalid":{}},{key:{C.STORY:[1,0]}},{key:{C.DUEL:[-1,0]}},{key:{C.DUEL:[1]}},{key:{C.DUEL:[9,1]}}]:
		s.deck_results=bad
		check(not P.valid(b),"invalid result record")
	s.deck_results=history
	check(P.valid(b),"scores restored")

func extraction():
	for race in 8:
		for lane in 3:
			var v={"cards":[],"signs":[],"lane":lane}
			for k in P.F.start(race,lane): v.cards.append({"k":k,"mod":0})
			var plan=P.core_draft(v,race)
			check(plan.picked.size() in range(1,9) and not plan.has("style"),["seed",race,lane])
			var draft=plan.picked.duplicate()
			for k in P.core_fill(plan,race):
				if draft.size()==D.DECK_SIZE: break
				if k not in draft: draft.append(k)
			var counts=[]
			counts.resize(D.CARDS.size())
			counts.fill(0)
			for k in draft: counts[k]+=1
			check(D.compatible(counts,race),["legal draft",race,lane])
	var v={"cards":[{"k":167,"mod":1},{"k":167,"mod":2},{"k":167,"mod":0},
		{"k":161,"mod":3},{"k":23,"mod":4},{"k":137,"mod":3},{"k":165,"mod":0,"bench":true}],
		"lane":2,"style":0,"signs":["wake"]}
	var original=v.duplicate(true)
	var plan=P.core_draft(v,6)
	check(plan.pool=={167:2,161:1} and plan.picked.size()==3,"base copies, cap, no treasure, guest or bench")
	check(P.toggle_core(plan,167) and plan.picked==[161] and not P.toggle_core(plan,137),"deselect stack")
	check(v==original,"extraction leaves champion intact")
	var many={"cards":[],"lane":0,"signs":[]}
	for k in D.LIST:
		if D.allowed(k,6): many.cards.append({"k":k,"mod":0})
	var large=P.core_draft(many,6)
	for k in large.pool:
		if k not in large.picked: P.toggle_core(large,k)
	check(large.picked.size()==D.DECK_SIZE,"large archives cannot overflow")

func championship():
	boot()
	var p=m.profile
	const Legacy=preload("res://tests/legacy_records.gd")
	for race in 8: check(m.journey.valid_tour(Legacy.tour(race)),"old tour is readable")
	p.hero=6
	var h=P.write(p.saga,6)
	var style=P.create(h,"逆风龙巢")
	var counts=D.preset(27,6).counts.duplicate()
	counts[100]-=1
	counts[79]+=1
	check(D.compatible(counts,6),"mixed wing")
	p.decks.append(p.make_deck("实战",counts))
	m.deck=D.PRESETS
	P.link(p,6,m.deck,style)
	var rival=1
	var info=data(6,C.FESTIVAL,rival)
	info.merge({"key":"classic/16/2","cards":counts,"style":style,"style_name":h.styles[style].name},true)
	for i in 8:
		if i!=6 and i!=rival and h.rivals.size()<4:h.rivals[i]=true
	for i in range(7)+[9]:
		h.found[i]={"count":1,"ways":["风峡枪兵"]}
		if i!=9:h.mastered[i]=true
	h.styles[style].name="已改名"
	m.strategy=C.DUEL
	m.start(821,0,false,0)
	var g=m.g
	check(g.heroes[0].race==6,"registered hero")
	g.obstacles=[]
	g.realm.cells.clear()
	g.units.clear()
	g.heroes[0].z=38
	g.heroes[1].z=16
	g.units[38]=g.heroes[0]
	g.units[16]=g.heroes[1]
	g.spawn(4,1,40)
	g.spawn(167,0,43)
	g.players[0].energy=10
	g.players[0].hand=[79]
	check(g.preview_copy().research==null and g.act("card",0,40,false,-1,true),"staged")
	g.finish_magic()
	check(9 not in g.research.totals,"no lightning yet")
	check(g.act("end") and 9 in g.research.totals,"same target")
	# The retired mode no longer starts battles. Import the result and a
	# matching report, then check migration and attribution on actual disk.
	P.commit_result(p.saga,info,g.research,true,true)
	P.commit_result(p.saga,info,g.research,true,true)
	check(Legacy.add(p,2,true,6,rival,counts),"write final report")
	p.hero=0
	p.decks.clear()
	m.deck=4
	p.cups=1
	p.year=17
	check(m.save_options(),"save combined records")
	h=P.read(p.saga,6)
	check(P.honors(h)==3 and h.mastered.size()==8 and h.cups==1 and h.rivals.size()==5,"double honor")
	check(P.score(h.styles[0],counts,C.FESTIVAL)==[1,0],"registered deck after repeat import")
	check(h.styles[0].wins==1 and h.crowns[0].counts==counts and "逆风龙巢" in h.crowns[0].name,"frozen snapshot")
	check(p.cups==1 and p.year==17 and P.valid(p.saga),"single settlement")
	var before=p.saga.duplicate(true)
	m.free()
	boot()
	check(before==m.profile.saga and not m.profile.blocked,"full disk read")
	check(P.score(P.read(m.profile.saga,6).styles[0],counts)==[1,0],"scores persist independently of deck slots")
	check(P.read(m.profile.saga,0).cups==0,"no cross attribution")
	var legacy=m.profile.saga.duplicate(true)
	var prior=P.read(legacy,6).styles[0]
	prior.erase("deck_results")
	var wrong=legacy.duplicate(true)
	P.read(wrong,6).crowns[0].counts=D.preset(27,6).counts.duplicate()
	P.migrate(wrong,m.profile)
	check(not P.read(wrong,6).styles[0].has("deck_results"),"mismatched archive ignored")
	P.migrate(legacy,m.profile)
	P.migrate(legacy,m.profile)
	check(prior.wins==1 and P.score(prior,counts)==[1,0],"recover verified old result once")
	# Recreate a legacy archive from the actual on-disk classic final.
	var archived=R.fresh()
	P.migrate(archived,m.profile)
	P.migrate(archived,m.profile)
	var old=P.read(archived,6)
	check(old.games==1 and old.cups==1 and old.rivals=={rival:true} and old.found.is_empty(),"classic archive migrated once")
	check(old.crowns.size()==1 and old.crowns[0].counts==counts and P.valid(archived),"classic final read from report")
	Legacy.remove(m.profile,m.profile.classic.rows[0].revision,"report")
	prior.erase("deck_results")
	P.migrate(legacy,m.profile)
	check(P.score(prior,counts)==[0,0],"no report, no invented win")
	var missing=R.fresh()
	P.migrate(missing,m.profile)
	check(P.read(missing,6).cups==1 and P.read(missing,6).crowns.is_empty(),"missing report preserves only reliable information")
	m.free()
	DirAccess.remove_absolute(file+".classic")

func archive():
	for race in 8:
		for flags in 4:
			var b=R.fresh()
			var a=P.write(b,race)
			if flags&1:
				a.cups=1
				for i in range(1,6):a.rivals[(race+i)%8]=true
			if flags&2:
				for i in 8:
					a.found[i]={"count":2,"ways":["测试"]}
					a.mastered[i]=true
			check(P.honors(a)==flags and P.title(a,race).is_empty()==(flags==0),"honor state")
	var b=R.fresh()
	var r={"race":6,"result":"夺冠","year":21,"length":3,"diff":2,"lane":1,"style":-1,"style_name":"试训",
		"cards":[{"k":167,"id":1,"mod":1,"bench":false},{"k":79,"id":2,"mod":0,"bench":true}],
		"signs":["frost"],"fights":[]}
	var info=data(6,C.FESTIVAL,3)
	info.merge(r,true)
	info.modern=true
	info.key="run/21/3"
	result(b,info,[1],true,true)
	check(result(b,info,[1],true,true).is_empty(),"same fight cannot pay twice")
	var h=P.read(b,6)
	check(h.crowns.size()==1 and h.crowns[0].cards.size()==1 and h.crowns[0].cards[0].mod==1 and h.crowns[0].signs==["frost"],"exclude bench")
	r.fights.append({"win":true,"trial":true,"rival":0})
	r.fights.append({"win":true,"trial":false,"rival":3,"cards":r.cards,"signs":r.signs})
	var legacy=R.fresh()
	legacy.history=[r]
	legacy.run=r.duplicate(true)
	P.migrate(legacy)
	P.migrate(legacy)
	check(P.read(legacy,6).cups==1 and P.read(legacy,6).rivals=={3:true} and P.valid(legacy),"history migrates once")
	var profile=preload("res://src/app/profile.gd").new()
	var config=ConfigFile.new()
	config.set_value("chronicle","cups",13)
	profile.read_chronicle(config)
	check(profile.cups==13 and P.read(profile.saga,6).cups==0,"unattributed legacy cups")
	legacy.road_version=999
	config.set_value("chronicle","pilgrimage",legacy)
	profile.read_chronicle(config)
	check(profile.blocked,"unknown version protected")

func forge_progress():
	var old=P.blank()
	for i in 8:
		old.found[i]={"ways":["原始记录"],"count":2}
		old.mastered[i]=true
	P.create(old,"旧流派")
	old.styles[0].tactics={0:3,1:4}
	var book=R.fresh()
	book.roads={1:old}
	book.road_version=1
	P.migrate(book)
	var snapshot=book.duplicate(true)
	P.migrate(book)
	check(P.valid(book) and book==snapshot and P.honors(old)==2,"keep honour on repeated migration")
	check(old.styles[0].tactics=={0:4} and old.past.found[0].ways==["原始记录"] and not old.has("plays"),"retire old actions without inventing a method")
	var h=P.blank()
	book=R.fresh()
	book.roads={1:h}
	book.road_version=1
	var id=P.create(h,"借甲反冲")
	var info=data(1,C.DUEL,3)
	info.style=id
	var original=info.cards.duplicate()
	var other=D.preset(D.ROUTES[1][1],1).counts
	var s=h.styles[id]
	for j in 3:
		if j==1:info.cards=other
		var tr=P.Tracker.new(1,h.found)
		var method="常驻甲增伤" if not j else "临时甲增伤"
		for repeat in 3:tr.forge.record(tr,8,method,[48,111])
		var notes=P.commit_result(book,info,tr,false,false)
		check(P.valid(book),["forge valid",j])
		if not j:
			check(h.found.size()==1 and h.mastered.is_empty() and s.plays[method].games==1,"three activations one game")
		if j==1:
			check(h.mastered.size()==1 and notes.any(func(x):return x.begins_with("变招")) and not s.has("signature"),"mastery plus new method")
		if j==2:
			check(s.signature==method and s.plays[method].games==2 and h.plays[method].games==2,"verified signature")
			check(P.Forge.rate(s,P.deck_key(original),C.DUEL,method)=="0/1" and P.Forge.rate(s,P.deck_key(other),C.DUEL,method)=="2/2","one hit per battle")
	var corrupt=book.duplicate(true)
	corrupt.roads[1].styles[id].signature="未知"
	check(not P.valid(corrupt),"invalid signature")
	var crown={"cards":[],"lane":0,"signs":[],"forge_links":{"临时甲增伤":{"id":8,"cards":[111,48],"only":false}}}
	for k in [11,4,5,47,49,50,51,52,110,111,48]:
		crown.cards.append({"k":k,"mod":0})
	var plan=P.core_draft(crown,1)
	check(111 in plan.picked and 48 in plan.picked and plan.picked.size()<=8,"protect a working pair")
	check(not P.Forge.priority({"禁忌":{"id":8,"cards":[111],"only":true}}),"no rite transfer")

func _initialize():
	call_deferred("run")

func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	file="user://hero-test-%d.cfg"%Time.get_ticks_usec()
	rules()
	forge_progress()
	coverage()
	deck_history()
	scorecards()
	extraction()
	archive()
	championship()
	DirAccess.remove_absolute(file)
	print("HERO_PATH_OK ",checks," ERRORS ",failed)
	quit(int(failed>0))

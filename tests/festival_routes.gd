extends SceneTree
const R=preload("res://src/app/festival_run.gd")
const S=R.S
const M=S.Map
const P=preload("res://src/app/profile.gd")
var failures=0

func check(ok,msg):
	if not ok:
		if failures<10:printerr("FAIL ",msg)
		failures+=1

func samples(length):
	var tally={"camp":[0,0,0],"market":[0,0,0]}
	var avoid=0
	for number in 1000:
		var r={"length":length,"seed":number,"phase":"gift","stage":0}
		var map=M.generate(r,S.PLAN)
		r.atlas=map
		check(M.valid(r,S.NAMES) and map==M.generate(r,S.PLAN),"valid repeatable map")
		var reachable=[0]
		var bypass=[0]
		for y in map.links.size():
			var edges=map.links[y]
			check(reachable.size()==edges.size(),"all columns reachable")
			var next=[]
			var skip=[]
			for j in reachable:
				check(edges[j].size()>0,"no dead end")
				for k in edges[j]:
					if k not in next:next.append(k)
					if j not in bypass or k in skip:continue
					if y%2 and map.stops[y/2][k] in tally:continue
					skip.append(k)
			reachable=next
			bypass=skip
		check(reachable==[0],"only final")
		if bypass:avoid+=1
		var limits=M.LIMITS[length]
		for id in tally:
			var rows=[]
			for i in map.stops.size():
				var row=map.stops[i]
				if id not in row:continue
				rows.append(i)
				tally[id][signi(2*row.find(id)+1-row.size())+1]+=1
				check(i-1 not in rows,"adjacent "+id)
			check(rows.size() in range(limits[0],limits[1]+1) if id=="camp" else rows.size()==limits[2],"quota "+id)
	for id in tally:check(tally[id].min()>0,"left, middle, right "+id)
	check(avoid>0,"can miss both facilities")
	print("MAPS ",length," bypass=",avoid," positions=",tally)

func legacy(p):
	var book=bytes_to_var(var_to_bytes(p.saga))
	book.run.erase("atlas")
	var before=book.run.duplicate(true)
	R.upgrade(book)
	var saved=book.duplicate(true)
	for i in 2:
		book=bytes_to_var(var_to_bytes(book))
		R.upgrade(book)
		check(R.valid(book) and book==saved,"stable migration "+before.phase)
	for key in before:check(book.run[key]==before[key],"migration changed "+key)
	return book

func fixture(stage=1):
	var p=P.new()
	R.open(p.saga,0,0,8,0,16,23)
	R.change(p,"take")
	var r=p.saga.run
	r.visited=range(8)
	r.visited.erase(r.host)
	r.visited.resize(stage)
	r.stage=stage
	r.hp=19
	r.coins=20
	for y in stage:r.fights.append({"realm":r.visited[y],"win":true})
	R.next_camp(r)
	r.dark={}
	r.grant=""
	for y in stage:
		r.atlas.path.append(0)
		if y+1<stage:r.atlas.path.append(0)
	return p

func travel():
	var p=fixture()
	var r=p.saga.run
	var before=r.duplicate(true)
	check(not R.change(p,"branch","camp") and not R.change(p,"fight",0) and not R.change(p,"route",1),"no shortcut")
	check(before==r,"rejected actions are inert")
	check(R.change(p,"branch","event"),"connected fork")
	check(not R.change(p,"route",1) and not R.change(p,"fight",1) and not R.change(p,"branch","supply"),"locked exits")
	check(R.change(p,"challenge",0) and R.change(p,"fight",0),"enter fight")
	r.journal=[["deal",[]]]
	p.saga=legacy(p)
	r=p.saga.run
	var path=r.atlas.duplicate(true)
	check(R.change(p,"restart_fight") and r.atlas==path and r.challenge and not r.journal,"restart keeps path")
	var g=R.G.new()
	var foe=r.matchup
	g.reset(0,0,foe.seed,1,foe.realm,[],false,[r.race,foe.rival],[],0,true,[],R.config(r))
	g.winner=0
	check(R.settle(p,g) and r.stage==2,"advance")
	p.saga=legacy(p)
	check(R.change(p,"chest") and not R.change(p,"chest"),"one chest")
	p.saga=legacy(p)
	check(R.change(p,"take",0) and p.saga.run.phase=="boon","boon")
	p.saga=legacy(p)
	check(R.change(p,"take",0) and not R.change(p,"take",0) and S.places(p.saga.run),"new fork after reward")
	p=fixture(2)
	r=p.saga.run
	r.atlas.path=[0,1,2,1]
	r.trail=[[1,"camp",1]]
	check(R.change(p,"fight",2),"trial reachable")
	p.saga=legacy(p)
	r=p.saga.run
	var opponent=r.route[r.choice].duplicate()
	foe=r.matchup
	g.reset(0,0,foe.seed,1,foe.realm,[],false,[r.race,foe.rival],[],0,true,[],R.config(r))
	g.winner=1
	g.heroes[0].hp=13
	check(R.settle(p,g) and R.change(p,"fight",r.choice) and r.matchup==opponent,"trial returns to same opponent")

func migration():
	var p=fixture(4)
	var r=p.saga.run
	r.trail=[[1,"camp",0],[1,"camp",0],[2,"camp",1],[3,"camp",2],[4,"market",3]]
	r.branch="market"
	r.choice=1
	check(R.change(p,"buy",0),"shop before upgrade")
	p.saga=legacy(p)
	r=p.saga.run
	check(r.market[0]==null and not R.change(p,"buy",0),"no restock")
	check(not M.visible(r.atlas,9,0) and M.visible(r.atlas,9,1),"only the locked opponent survives")
	check(r.atlas.links[9][1].size()==r.atlas.stops[4].size(),"new fork reachable from preserved opponent")
	var future=r.atlas.stops.slice(4)
	check(future.all(func(row):return "camp" not in row) and future.filter(func(row):return "market" in row).size()==1,"count old visits")
	check(R.change(p,"leave_stop"),"exit shop")
	p.saga=legacy(p)
	check(not R.change(p,"buy",1) and not R.change(p,"route",0) and R.change(p,"fight",1),"closed shop, locked opponent")
	p=fixture(7)
	r=p.saga.run
	r.trail=range(1,8).map(func(y):return [y,"camp",0])
	r.branch="camp"
	r.activity="heal"
	p.saga=legacy(p)
	check(p.saga.run.atlas.stops.size()==7 and not R.change(p,"prepare",0) and R.change(p,"fight",0),"over quota, no extra fork")
	p=fixture()
	p.saga=legacy(p)
	check(not S.places(p.saga.run).is_empty(),"open fork")
	p.saga.run.atlas.links[0]=[[]]
	check(not R.valid(p.saga),"reject broken map")

func _initialize():
	for length in R.LENGTHS:samples(length)
	travel()
	migration()
	print("FESTIVAL_ROUTES_OK 3000 maps, failures ",failures)
	quit(int(failures>0))

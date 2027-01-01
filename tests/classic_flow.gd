extends SceneTree
## Old reports remain at the same revision. Existing players never have to
## enter the former tournament in order to finish a pending enrollment.
const Legacy=preload("res://tests/legacy_records.gd")
const View=preload("res://src/ui/classic_view.gd")
const Path=preload("res://src/app/hero_path.gd")
var failures=0
var checks=0
var file

func check(ok,label):
	checks+=1
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func boot():
	var m=load("res://main.tscn").instantiate()
	m.profile.path=file
	root.add_child(m)
	m.set_process(false)
	m.profile.volatile_mode=false
	m.profile.read_data(m)
	return m

func _initialize():
	call_deferred("run")

func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	file="user://archive-%d.cfg"%Time.get_ticks_usec()
	var m=boot()
	var p=m.profile
	check(View.catalog(p).is_empty(),"no manufactured records")
	p.classic.progress[18]={"origin":1,"level":2}
	check(View.catalog(p)[0].race==6,"mastery without sidecar")
	for stage in 3: check(Legacy.add(p,stage,true,6,stage),"write historical game")
	p.cups=1
	p.year=17
	p.festival=Legacy.tour(1)
	p.festival.run=4
	check(Legacy.add(p,0,true,1,0,[],4),"incomplete bracket")
	check(p.save(m),"persist old index")
	var tour=p.festival.duplicate(true)
	var index=p.classic.duplicate(true)
	p.path=file+".missing/index"
	check(not p.seal_legacy(m) and p.festival==tour and p.classic==index,"stale index leaves original intact")
	p.path=file
	DirAccess.make_dir_absolute(file+".new")
	check(not p.seal_legacy(m) and p.festival==tour and p.classic==index,"failed write releases nothing")
	DirAccess.remove_absolute(file+".new")
	m.free()
	m=boot()
	p=m.profile
	check(p.festival.is_empty() and p.classic.withdrawals[0].sealed==tour,"unfinished stored")
	check(p.cups==1 and p.year==17 and p.classic.progress==index.progress,"no additional credit")
	check(Path.read(p.saga,6).cups==1 and Path.read(p.saga,6).mastered.is_empty(),"historical honors separate")
	check(p.saga.history.is_empty(),"live history untouched")
	var catalog=View.catalog(p)
	check(catalog.size()==2 and catalog[1].status=="已封存" and catalog[1].rows.size()==1,"group partial")
	check(catalog[0].rows[0].stage==0 and catalog[0].status=="夺冠","first stage first")
	check(p.archive.report(p,3).id==3,"read original file")
	var before=p.saga.duplicate(true)
	m.free()
	m=boot()
	p=m.profile
	check(p.saga==before and p.classic.withdrawals.size()==1,"second read is idempotent")
	check(m.journey.save_change(m,p.saga.rev,"open",-1,1,[1,0,3,0,p.year,457]),"start new edition")
	check(m.journey.save_change(m,p.saga.rev,"leave"),"finish new edition")
	catalog=View.catalog(p)
	check(catalog.size()==3 and catalog[2].modern and catalog[2].year==17,"same-year modern entry follows sealed")
	check(p.saga.history.size()==1 and p.classic.rows==index.rows,"independent indexes")
	for i in 4: Legacy.remove(p,i+1,"report")
	check(p.archive.report(p,1).is_empty() and View.catalog(p)[0].rows.size()==3,"missing file preserves summary")
	DirAccess.remove_absolute(file+".classic")
	DirAccess.remove_absolute(file)
	m.free()
	print("CLASSIC_FLOW_OK ",checks," ERRORS ",failures)
	quit(int(failures>0))

extends SceneTree
## Regression for the only playable tournament and its regular duel bridge.
const R=preload("res://src/app/festival_run.gd")
const P=R.Path
const D=P.D
var count=0
var failed=0

func check(ok,desc):
	count+=1
	if not ok:
		failed+=1
		printerr("FAIL ",desc)

func _initialize():
	call_deferred("run")

func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	var m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.quiet=true
	var p=m.profile
	for i in p.LIMIT: p.decks.append(p.make_deck(str(i),D.preset(3,0).counts))
	var saved=[p.decks.duplicate(true),m.deck,p.hero]
	for race in 8:
		for lane in 3:
			var v={"cards":[],"lane":lane,"signs":[]}
			for k in P.F.start(race,lane): v.cards.append({"k":k,"mod":0})
			var original=v.duplicate(true)
			check(m.Tryout.from_crown(m,race,v),"crown "+str([race,lane]))
			var trial=m.tryout
			check(m.strategy==P.C.DUEL and m.journey.identity.race==race and m.g.heroes[0].race==race,"hero")
			check(m.journey.identity.cards==trial.counts and D.compatible(trial.counts,race),"exact list")
			for k in P.core_draft(v,race).picked: check(trial.counts[k]>0,"retain core")
			check(v==original and m.g.festival.is_empty() and not m.journey.identity.trial,"no enchantment or relic")
			if lane!=2:
				m.lobby()
				continue
			m.g.research.totals[1]={"count":2,"ways":["测试"]}
			m.g.winner=1
			p.blocked=true
			m.journey.settle(m)
			check(m.journey.save_failed and trial.pending.losses==0,"failed settlement")
			p.blocked=false
			m.journey.settle(m)
			m.journey.settle(m)
			var a=P.read(p.saga,race)
			check(a.games==1 and a.styles.is_empty() and trial.pending.losses==1,"independent before favorite")
			p.blocked=true
			trial.collect(m)
			check(trial.style_id<0 and P.read(p.saga,race).styles.is_empty(),"favorite rollback")
			p.blocked=false
			trial.collect(m)
			trial.collect(m)
			a=P.read(p.saga,race)
			var s=trial.style(m)
			check(a.games==1 and a.found[1].count==2 and a.styles.size()==1 and s.tactics[1]==2,"no double credit")
			check(s.versions.size()==1 and s.losses==1 and s.foes[trial.opponent[1]]==[0,1],"transfer debut")
			var old=trial.counts.duplicate()
			var arena=[m.g.heroes[1].race,m.scenery]
			var changed=old.duplicate()
			var remove=D.LIST.filter(func(k):return old[k]>0)[0]
			var add=D.LIST.filter(func(k):return not old[k] and D.allowed(k,race))[0]
			changed[remove]-=1
			changed[add]+=1
			trial.edit(m)
			trial.finish_editor(m,changed)
			check(arena==[m.g.heroes[1].race,m.scenery] and m.journey.identity.cards==changed,"controlled rematch")
			m.g.winner=0
			m.journey.settle(m)
			check(trial.previous==old and trial.style(m).versions.size()==1,"manual bookmark")
			trial.collect(m)
			s=trial.style(m)
			check(P.score(s,old,P.C.DUEL)==[0,1] and P.score(s,changed,P.C.DUEL)==[1,0],"compare")
			check(s.versions.size()==2 and s.versions[0].counts==old and P.valid(p.saga),"immutable versions")
			m.lobby()
			check(m.tryout==null and saved==[p.decks,m.deck,p.hero],"full deck slots untouched")
	m.free()
	print("CLASSIC_PLAY_OK ",count," ERRORS ",failed)
	quit(int(failed>0))

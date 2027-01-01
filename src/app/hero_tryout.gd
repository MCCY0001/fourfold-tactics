extends RefCounted
## A real Duel using a temporary list. Only a favorite enters the hero's
## styles. Neither testing nor bookmarking needs a slot in the deck library.
const Path = preload("res://src/app/hero_path.gd")
const D = Path.D
const C = Path.C

var race = -1
var style_id = -1
var counts = []
var previous = []
var first = []
var pending = {}
var opponent = []
var realm = -1
var editing = false
var detail = -1
var played = {}
var issue = ""
var core=-1
var draft_core=-1
var suggestions=[]
var comparison=""
var holding=""
var started=0

func pin(h,slot):
	var i=int(slot.substr(3))
	if i<0 or i>=h.draft.size():return
	var k=h.draft[i]
	draft_core=-1 if draft_core==k else k
	h.tip("取消核心" if draft_core<0 else "核心 · "+D.CARDS[k].n)
	h.m.sound.fx("tap")

func handle_card(h,event):
	if not editing or race!=1 or not event is InputEventMouseButton or not h.section_is_editor():return false
	if event.button_index!=MOUSE_BUTTON_LEFT:return false
	var slot=h.button_at(event.position)
	if event.pressed:
		holding=slot if slot.begins_with("cut") else ""
		started=Time.get_ticks_msec()
		return holding!=""
	if holding=="":return false
	var press=holding
	holding=""
	if not event.canceled and press==slot:
		if Time.get_ticks_msec()-started>=480: pin(h,slot)
		else: h.activate(slot)
	return true

static func from_crown(m,hero,v):
	var plan=Path.core_draft(v,hero)
	var cards=plan.picked.duplicate()
	# Preserve the chosen core, then use the same order as manual completion.
	for k in Path.core_fill(plan,hero):
		if cards.size()==D.DECK_SIZE: break
		cards.append(k)
	var deck=[]
	deck.resize(D.CARDS.size())
	deck.fill(0)
	for k in cards: deck[k]+=1
	return launch(m,hero,deck,-1,D.H.ALL[hero].name+"·"+Path.F.TRACKS[hero][v.lane]+"流")

static func launch(m,hero,deck,id,label):
	if not D.compatible(deck,hero): return false
	var trial=new()
	trial.race=hero
	trial.style_id=id
	trial.first=deck.duplicate()
	trial.counts=deck.duplicate()
	if id<0:
		var temp=Path.blank()
		Path.create(temp,label)
		trial.pending=temp.styles[0]
	elif Path.style(Path.read(m.profile.saga,hero),id).is_empty(): return false
	trial.core=trial.style(m).get("core",-1)
	if m.screen=="battle" and m.strategy!=C.DUEL: m.layout=m.normal_layout
	m.hud.go("home")
	m.tryout=trial
	m.strategy=C.DUEL
	m.begin_run()
	return true

func loadout(m):
	# Subsequent edits face the same hero, deck and arena. The draw is fresh.
	if opponent.is_empty():
		opponent=D.setup(C.DUEL,-1,0,race,randi_range(0,6),randi_range(0,99))
		realm=m.next_terrain()
	return {"race":race,"rival":opponent[1],"counts":counts.duplicate(),"foe":opponent[0],"realm":realm,"size":m.normal_layout}

func style(m):
	return pending if style_id<0 else Path.style(Path.read(m.profile.saga,race),style_id)

func bookmarked(m):
	return style_id>=0 and style(m).versions.any(func(v):return v.counts==counts)

func collect(m):
	if bookmarked(m) or not m.journey.settled: return
	var p=m.profile
	var old=p.saga
	p.saga=old.duplicate(true)
	var a=Path.write(p.saga,race)
	var next=style_id
	if next<0:
		var stem=pending.name.left(8)
		var label=stem
		var i=1
		while a.styles.any(func(s):return s.name==label):
			i+=1
			label=stem+str(i)
		next=Path.create(a,label)
		var copy=pending.duplicate(true)
		copy.name=label
		copy.quick=true
		copy.versions.append(Path.version(label+" · 初版",first))
		a.styles[next]=copy
	var s=a.styles[next]
	if core>=0: s.core=core
	else: s.erase("core")
	if not s.versions.any(func(v):return v.counts==counts):
		s.versions.append(Path.version(s.name+" · 第%d版"%(s.versions.size()+1),counts))
	if not m.save_options():
		p.saga=old
		issue="收藏未保存，请重试"
		return
	issue=""
	style_id=next
	pending={}
	m.journey.identity.style=next

func edit(m):
	var cards=[]
	for k in D.LIST:
		for n in counts[k]: cards.append(k)
	editing=true
	draft_core=core
	if race==1:suggestions=Path.Forge.arrange(cards,m.g.research.forge.hint(),core)
	m.screen="menu"
	m.world.hide()
	m.hud.edit_deck(-1,false,{"name":style(m).name,"cards":cards})
	m.hud.input.hide()

func finish_editor(m,deck=[]):
	editing=false
	holding=""
	m.hud.go("home")
	m.screen="battle"
	m.world.show()
	if deck.is_empty(): return
	core=draft_core if draft_core>=0 and deck[draft_core] else -1
	if counts!=deck:
		previous=counts
		counts=deck.duplicate()
	m.begin_run()

func settled(m):
	if race!=1:return
	var s=style(m)
	if not previous.is_empty():
		comparison=Path.Forge.compare(s,previous,counts,Path.deck_key(previous),Path.deck_key(counts),C.DUEL,m.g.research.forge.links)
	if style_id>=0: core=s.get("core",-1)

func badge(m,k):
	if race!=1:return ""
	var forge=m.g.research.forge
	if k not in forge.drawn and k not in played:return "未抽到"
	if k not in played:return "未打出"
	return "联动达成" if k in forge.joined else "未联动"

func score(m,deck):
	var pair=Path.score(style(m),deck,C.DUEL)
	return "%d 胜 %d 负"%pair

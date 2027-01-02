extends RefCounted
## Second-edition vows. All state is values inside the match, never Nodes or unit references.
static var Data=preload("res://data/festival_vows.gd").DATA.merged(preload("res://data/festival_hex.gd").SIGNS)
const D=preload("res://data/cards.gd")
const Items=preload("res://data/festival_items.gd")
const Answers=preload("res://src/core/festival_answers.gd")
const BLOOD=[59,60,64,121,122,194]
const AIMED=[16,21,23,24,41,43,48,52,53,57,59,64,65,70,71,75,85,88,156,172,176,182,186,189,196,198,207]

static func install(g,cfg):
	var f=g.festival
	f.v={"uses":{},"chain":{},"responses":[],"queue":[],"seq":0,"paid":0,"discount":0,
		"issued":0,"field":{},"grass":[],"seeded":[],"sides":[],"reserve":cfg.get("reserve",[]).duplicate(true),"swap_top":not cfg.has("reserve"),
		"empty":cfg.get("slots",[]).size()<3-int("seal" in f.curses),"extra":false,"played":false,"skill":false,"valor":0}
	# A sealed third slot can never satisfy the voluntary empty-slot rule.
	if "seal" in f.curses:f.v.empty=cfg.get("slots",[]).size()<2

static func has(g,id):
	return g.festival.has("v") and id in g.festival.signs and g.winner<0

static func ready(g,id,once=false,key=""):
	if not has(g,id):return false
	var v=g.festival.v
	var tag=key if key else id
	return tag not in v.chain and (tag not in v.uses or (not once and v.uses[tag]!=g.turn))

static func fire(g,id,once=false,key=""):
	if not ready(g,id,once,key):return false
	var v=g.festival.v
	var tag=key if key else id
	v.uses[tag]=g.turn
	v.chain[tag]=true
	log_event(g,id)
	return true

static func log_event(g,id):
	g.Festival.note(g,0,Data[id][0],id)

static func real(u):
	return u!=null and u.k in D.ARMY and not u.phantom and not u.get("spirit",false)

static func friend(u):
	return u!=null and u.s==0 and real(u)

static func find(g,uid):
	for u in g.units.values():
		if u.id==uid:return u
	return null

static func near(g,z):
	var a=g.adj(z)
	a.sort()
	return a.filter(func(x):return x in g.units).map(func(x):return g.units[x])

static func spaces(g,z):
	var a=g.adj(z).filter(func(x):return g.free_cell(x) and x not in g.traps)
	a.sort()
	return a

static func machine(g,u):
	return u.k in g.MACHINES or u.k in D.BUILDINGS

static func hurt(g,units):
	units=units.filter(func(u):return u.hp>0 and u.s==0 and u.hp<g.maxhp(u))
	units.sort_custom(func(a,b):return [a.hp-g.maxhp(a),a.z]<[b.hp-g.maxhp(b),b.z])
	return units.front() if units else null

static func offer(g,id,kind,u,targets,detail="",data=null):
	if targets.is_empty() or g.winner>=0:return
	var v=g.festival.v
	var entry={"id":id,"kind":kind,"unit":u.id if u else -1,"targets":targets.duplicate(),"text":detail,"data":data}
	if entry not in v.responses:v.responses.append(entry)

static func stash(g,card):
	var v=g.festival.v
	if not card.has("id"):
		v.seq+=1
		card.id=-100000-v.seq
		card.mod=0
		card.temp=true
	v.queue.append(card)
	flush(g)

static func flush(g):
	var v=g.festival.v
	var p=g.players[0]
	while v.queue and p.hand.size()<g.HAND_LIMIT:
		var card=v.queue.pop_front()
		p.hand.append(card.k)
		p.tags.append(card)

static func check_side(g,u):
	return u and u.hp>0 and u.s==0 and u.id not in g.realm.halted

static func link(g,z):
	if not has(g,"join") or not friend(g.units.get(z)):return false
	var chain=[g.heroes[0].z]
	var i=0
	while i<chain.size():
		for n in g.adj(chain[i]):
			if n==z:return true
			if n not in chain and friend(g.units.get(n)):chain.append(n)
		i+=1
	return false

static func field(g,key,z,expiry,owner=-1):
	g.festival.v.field[key]=[z,expiry,owner]

static func at(g,key):
	var a=g.festival.v.field.get(key)
	return a[0] if a and a[1]>=g.turn else -1

static func fort(g,u):
	if u.s!=0 or not has(g,"fort"):return false
	var z=at(g,"fort")
	return z>=0 and g.dist(u.z,z)==1 and near(g,z).filter(func(a):return a.s==0 and a.k not in D.BUILDINGS).size()>=2

static func banner(g,u):
	if u.s!=0 or u.hp<=0:return
	if u.k in D.BUILDINGS or (real(u) and g.formed(u)):
		if fire(g,"fort",true):field(g,"fort",u.z,999999,u.id)
	if u.k in D.BUILDINGS and not u.has("temporary") and ready(g,"oldwall",true):
		var spots=spaces(g,u.z)
		fire(g,"oldwall",true)
		offer(g,"oldwall","move",u,spots,"平移建筑")

static func broken(g,u):
	if u.s==0 and fire(g,"white"):field(g,"white",u.z,g.turn+(2 if g.side==0 else 1))

static func healing(g,u,amount,spill):
	if not g.festival.has("v") or u.s!=0:return
	var v=g.festival.v
	v.last_heal=mini(4,amount)
	if friend(u) and g.side==0 and fire(g,"shelter"):
		offer(g,"shelter","move",u,spaces(g,g.heroes[0].z),"撤至英雄身边")
	if not machine(g,u) or g.side!=0:return
	if spill>0:
		var next=hurt(g,near(g,u.z).filter(func(a):return machine(g,a)))
		if next and fire(g,"heat"):g.heal(next,spill,u.id)
	elif u.hp==g.maxhp(u) and g.C[u.k].atk>0 and fire(g,"heat"):
		u.borrow=g.turn

static func extra_skill(g):
	return has(g,"still") and g.festival.v.get("free_until",-1)>=g.turn and g.skill_access[0] and g.heroes[0].race==3

static func skill(g,r,z,source,old_shadow):
	if g.side or not g.festival.has("v"):return
	var v=g.festival.v
	v.skill=true
	g.Festival.F.Auto.apply(g,"skill")
	var h=g.heroes[0]
	match r:
		0:
			if g.dist(h.z,z)>3:log_event(g,"join")
			var spill=4-source
			var other=hurt(g,near(g,z))
			if source>0 and spill>0 and other and fire(g,"light"):g.heal(other,spill)
		1:
			if z in g.units:banner(g,g.units[z])
		2:
			if z in g.units and fire(g,"hunt",false,"arrow"):g.give_mark(g.units[z])
		4:g.units[z].shout=g.turn
		5:
			if h.hp>0 and fire(g,"silk"):
				h.shadow=source
				h.returning=g.RETURN_NOW|g.RETURN_NEXT
				h.shade_end=g.turn+2
				if old_shadow[1]>=g.turn and old_shadow[0]>=0:
					offer(g,"silk","old",h,[old_shadow[0]],"保留旧影",old_shadow)
		6:
			if fire(g,"frost",false,"breath"):g.freeze_ground(z,0)

static func riposte(g,u,z):
	if not has(g,"range") or not real(u) or g.weapon(u).r<=1:return
	u.archery=g.turn

static func mark(g,u,amount):
	if not g.festival.has("v") or g.side or u.s==0 or not ready(g,"quiver"):return
	var options=g.units.values().filter(func(a):return a.s!=0 and a.id!=u.id and a.mark<g.turn and g.dist(u.z,a.z)<=2 and not g.concealed(a))
	options.sort_custom(func(a,b):return [g.dist(u.z,a.z),a.z]<[g.dist(u.z,b.z),b.z])
	if options and fire(g,"quiver"):g.give_mark(options[0],amount)

static func trap(g,u,z,actual):
	if u.s!=1 or not g.festival.has("v"):return
	if u.hp>0 and actual>0 and beast_range(g,z) and fire(g,"pathfinder"):
		g.give_mark(u)
	if fire(g,"beast",true):
		var cells=spaces(g,z)
		if cells:
			var a=g.spawn(149,0,cells[0])
			a.hp=2
			a.ap=2
			a.spirit=true
			a.birth=g.turn-int(g.side==1)
			g.events.append({"t":"card","id":a.id,"z":a.z,"k":149})

static func beast_range(g,z):
	return near(g,z).any(func(a):return a.s==0 and D.unit_type(a.k)=="野兽")

static func soul(g,u):
	if not g.festival.has("v") or u.s!=0:return
	g.Festival.F.Auto.apply(g,"soul")
	if not fire(g,"soul",true):return
	if not ghost(g,u.z):g.festival.v.retry=[u.id,u.z]

static func ghost(g,center):
	var cells=spaces(g,center)
	if not cells:return false
	summon(g,cells.front(),4)
	return true

static func summon(g,z,k):
	var w=g.spawn(k,0,z)
	w.phantom=true
	w.spectral=k
	w.k=4
	w.hp=2
	w.birth=g.turn-int(g.side==1)
	g.events.append({"t":"card","id":w.id,"z":z,"k":k})

static func harm(g,u,amount,source):
	if not g.festival.has("v") or amount<=0:return
	if u.s==0 and u.hp>0:
		if u.k==12:
			if source=="血契":g.Festival.F.Auto.apply(g,"blood",null,amount)
			g.Festival.F.Auto.apply(g,"hurt")
		elif machine(g,u):g.Festival.F.Auto.apply(g,"repair",u)
	if source=="血契" and u.s==0:g.festival.v.discount=0
	var v=g.festival.v
	if u.s==0:
		if u.k==12:
			if source=="血契" and fire(g,"blood"):v.paid=amount
			if u.hp>0 and u.hp<8 and fire(g,"still",true):v.free_until=g.turn+(2 if g.side==0 else 1)
			if u.hp>0 and u.hp<=12 and g.side and not source.begins_with("代价·") and (v.swap_top or v.reserve) and fire(g,"rescue",true):v.rescue=true
		if real(u) and u.hp>0 and g.side and v.has("attacker") and has(g,"rage") and not u.has("rival"):
			u.rival=v.attacker
			log_event(g,"rage")
	elif source=="怨咒" and u.hp>0 and ready(g,"lullaby"):
		var ghosts=g.units.values().filter(func(a):return a.s==0 and a.phantom)
		ghosts.sort_custom(func(a,b):return [g.dist(a.z,u.z),a.z]<[g.dist(b.z,u.z),b.z])
		if ghosts and fire(g,"lullaby"):v.apparition=[ghosts[0].id,u.id]

static func loss(g,u,source):
	if not g.festival.has("v") or source=="消散":return
	var v=g.festival.v
	if u.s==1 and u.curse>=g.turn and u.curse_damage and ready(g,"whisper"):
		for a in near(g,u.z):
			if a.s==1 and a.curse<g.turn and not g.concealed(a) and fire(g,"whisper"):
				a.curse=u.curse
				a.curse_damage=u.curse_damage
				u.curse=-1
				break
	if u.get("detonate",-1)>=g.turn:
		for a in near(g,u.z):
			if a.s and a.k not in D.BUILDINGS:g.hit(a.z,3,false,"伏火陶罐")
	if real(u):g.Festival.F.Auto.apply(g,"loss" if u.s==0 else "kill")
	if real(u) and fire(g,"ash",true):field(g,"ash",u.z,999999)
	if u.s==0:
		if real(u) and g.Hex.active(g):
			var contract="lament" in v.hex.terms
			g.Hex.hurt(g,2 if contract else 1,"lament",contract)
			g.Hex.hurt(g,1,"dues")
		if real(u) and fire(g,"pyre"):field(g,"pyre",u.z,g.turn+(2 if g.side==0 else 1))
		if real(u):
			if not v.has("graves"):v.graves=[]
			v.graves.push_front(u.k)
			if v.graves.size()>3:v.graves.pop_back()
		if u.k in D.BUILDINGS and not u.has("temporary") and not u.has("rebuilt") and fire(g,"cast",true):
			stash(g,{"k":u.k,"plan":true})
	elif u.k in D.BUILDINGS and g.side==0 and fire(g,"raid"):
		field(g,"raid",u.z,g.turn)
		for a in near(g,u.z):
			if friend(a) and a.k not in g.FLY:offer(g,"raid","move",a,[u.z],"进占缺口")

# Cost and ownership are evaluated for the concrete instance in hand.
static func price(g,base):
	return maxi(1,base-g.festival.v.discount) if g.side==0 and g.festival.has("v") else base

static func raw_cost(g,k,card):
	if card.get("summon",-1)>=0:return 1
	var n=g.Hex.cost(g,card,g.Festival.F.Enchant.cost(k,card))
	if card.get("ice",-1)==g.turn:n-=3
	if not card.has("rite") and g.festival.v.get("affinity",-2)==g.C[k].race:n-=2
	return maxi(0,n)

static func shortage(g,k,c):
	return raw_cost(g,k,c)==g.players[0].energy+1

static func can_pay_blood(g,k,c):
	return k in BLOOD and shortage(g,k,c) and ready(g,"firebrand",true) and g.heroes[0].hp>price(g,g.blood_price(k))+2+g.Hex.card_price(g,c)

static func cost(g,k,card):
	var n=raw_cost(g,k,card)
	if n==g.players[0].energy+1 and (ready(g,"oath") or can_pay_blood(g,k,card)):return n-1
	return n

static func pay(g,k,c,plus):
	var v=g.festival.v
	if shortage(g,k,c):
		if plus and can_pay_blood(g,k,c):fire(g,"firebrand",true)
		else:fire(g,"oath")
	if not c.has("rite") and v.get("affinity",-2)==g.C[k].race:
		v.erase("affinity")
		log_event(g,"accord")
	if not c.get("temp",false):v.played=true
	if k in AIMED:
		v.field.erase("trail")
		v.field.erase("lens")
	if k in [59,64]:v.erase("caster")
	if g.C[k].c>=4 and fire(g,"stones",true):
		offer(g,"stones","wall",null,spaces(g,g.heroes[0].z),"放置临时矮墙")

static func replace_weapon(g,u,card):
	if not g.festival.has("v") or u.s:return
	if u.w>=0 and u.dur>0 and u.has("held") and not u.get("copy",false) and fire(g,"craft",true):
		var old=u.held.duplicate(true)
		old.left=u.dur
		old.refit=true
		stash(g,old)
	u.held=card.duplicate(true)
	u.erase("copy")


static func relic_price(g,id):
	if has(g,"attune") and g.festival.v.empty and ready(g,"attune",true):return 0
	return g.Festival.F.RELICS[id][4]

static func origin(id):
	for i in Items.SPECIAL.size():
		if id in Items.SPECIAL[i]:return i
	return -1

static func relic(g,id):
	if not g.festival.has("v"):return
	var v=g.festival.v
	var race=origin(id)
	if race>=0 and race!=g.heroes[0].race and fire(g,"accord",true):v.affinity=race
	if not fire(g,"motor"):return
	var anchors=g.units.values().filter(func(u):return u.s==0 and u.k in D.BUILDINGS)
	if not anchors:anchors=[g.heroes[0]]
	for a in g.units.values():
		if not friend(a) or not anchors.any(func(u):return g.dist(a.z,u.z)==1):continue
		var options=spaces(g,a.z)
		for z in options.duplicate():
			var dest=2*z-a.z
			if dest in spaces(g,z):options.append(dest)
		offer(g,"motor","rail",a,options,"直线滑行")

static func reach(g,k,s,z):
	if s!=0 or not g.festival.has("v") or k not in AIMED:return false
	var pivot=at(g,"trail")
	var v=g.festival.v
	var caster=find(g,v.caster[1]) if k in [59,64] and v.has("caster") and v.caster[0]==g.turn else null
	for a in [pivot,at(g,"lens"),caster.z if caster else -1]:
		if a>=0 and g.dist(a,z)<=g.C[k].r:return true
	return false

static func targets(g,k,out,theoretical=false):
	var h=g.heroes[0]
	var v=g.festival.v
	var army=k in D.ARMY
	var ground=army and k not in g.FLY
	var wide=army and ready(g,"surge") and not v.get("soldier",false) and not g.units.values().any(func(u):return u.s==0 and u.k in D.BUILDINGS)
	var trap=k in [13,14,175] and has(g,"pathfinder")
	var dragon=army and g.C[k].race==6 and ready(g,"hatch") and not v.get("dragon",false)
	if army and has(g,"harbor"):
		for u in g.units.values():
			if u.phantom and u.s==0 and (g.dist(h.z,u.z)<=2 or near(g,u.z).any(func(a):return a.k==9 and a.s==0)):out.append(u.z)
	if not army and not trap and k not in D.BUILDINGS:return out
	for z in 81:
		if z in out or not g.inside(z):continue
		if not theoretical and (not g.landing_cell(z,0) or z in g.traps):continue
		if army and z==at(g,"cinder"):out.append(z)
		elif k in D.BUILDINGS and v.has("site") and v.site[0]==g.turn and g.dist(v.site[1],z)<=1:out.append(z)
		elif not trap and v.has("bearer") and v.bearer[0]>=g.turn and find(g,v.bearer[1]) and g.dist(find(g,v.bearer[1]).z,z)<=2:out.append(z)
		elif trap and beast_range(g,z):out.append(z)
		elif wide and g.dist(h.z,z)==3:out.append(z)
		elif dragon and z in g.ice and g.ice[z].s==0:out.append(z)
		elif ground and z==at(g,"raid"):out.append(z)
		elif army and z==at(g,"pyre") and D.unit_type(k)=="恶魔":out.append(z)
		else:
			for id in (["white","torch","settle","coals"] if army else ["settle"] if k in D.BUILDINGS else []):
				var point=at(g,id)
				if point>=0 and g.dist(z,point)==1:
					out.append(z)
					break
	return out

static func prepare(g,k,z,card):
	if not g.festival.has("v") or g.side!=0:return false
	var v=g.festival.v
	var shield=false
	if k in D.ARMY:
		if z in g.units and g.units[z].s==0 and g.units[z].phantom:
			shield=g.units[z].shield
			g.hit(z,g.units[z].hp,true,"消散")
			log_event(g,"harbor")
		var remote=g.dist(g.heroes[0].z,z)>2 and not near(g,z).any(func(a):return a.k==9 and a.s==0)
		if not v.get("dragon",false) and g.C[k].race==6:
			v.dragon=true
			if remote and z in g.ice and g.ice[z].s==0 and fire(g,"hatch"):g.ice.erase(z)
		if z==at(g,"raid") and k not in g.FLY:v.field.erase("raid")
		if not v.get("soldier",false) and g.dist(g.heroes[0].z,z)==3 and not g.units.values().any(func(a):return a.s==0 and a.k in D.BUILDINGS) and fire(g,"surge"):
			v.advance=true
		v.soldier=true
		for key in ["white","torch","coals"]:v.field.erase(key)
	if k in D.BUILDINGS or k in D.ARMY:
		if k in D.BUILDINGS:v.erase("site")
		if v.has("bearer") and find(g,v.bearer[1]) and g.dist(z,find(g,v.bearer[1]).z)<=2:v.erase("bearer")
		if at(g,"settle")>=0 and g.dist(z,at(g,"settle"))==1:v.field.erase("settle")
	return shield

static func wall(g,u):
	if not u.shield:u.shield=true
	else:
		var list=near(g,u.z).filter(func(a):return a.s==0 and not a.shield)
		list.sort_custom(func(a,b):return [float(a.hp)/g.maxhp(a),a.z]<[float(b.hp)/g.maxhp(b),b.z])
		if list:list.front().shield=true

static func enter(g,u,card,shield):
	if not u or u.s or u.hp<=0 or not g.festival.has("v"):return
	var v=g.festival.v
	if shield:u.shield=true
	if card.get("plan",false):u.rebuilt=true
	banner(g,u)
	if u.k in D.BUILDINGS:g.Festival.F.Auto.deploy(g,u)
	if not real(u):return
	u.printed=card.duplicate(true)
	if card.has("recalled"):
		u.hp=maxi(1,u.hp-card.recalled[0])
		if card.recalled[1]==g.turn:u.used=card.recalled[2]
	if at(g,"cinder")==u.z:
		v.field.erase("cinder")
		offer(g,"cinder","brand",u,[u.z],"受地火 1 伤换移步")
	if g.formed(u) and fire(g,"wall"):wall(g,u)
	if v.erase("advance"):g.offer_walk(u,"无旗之军")
	if u.z==at(g,"pyre") and D.unit_type(u.k)=="恶魔":
		v.field.erase("pyre")
		offer(g,"pyre","strike",u,enemies(g,u),"立即攻击")
	if g.dist(u.z,g.heroes[0].z)==1 and fire(g,"torch"):
		offer(g,"torch","move",u,spaces(g,u.z),"移步并接力")
	if g.players[0].energy==0 and fire(g,"sprint"):
		offer(g,"sprint","move",u,spaces(g,u.z),"免费移步")
		offer(g,"sprint","strike",u,enemies(g,u),"免费攻击")
	if g.weapon(u).r>1 and fire(g,"fern",true,"plant"):
		offer(g,"fern","grass",u,spaces(g,u.z).filter(func(z):return z not in g.grass),"种下草丛")

static func range_limit(g,u):
	var base=2 if u.w in [2,38,159] or u.k in [102,123] else 1
	return 2 if u.get("second",-1)==g.turn else base

static func enemies(g,u,from=-1):
	if not u or u.exhaust or u.hp<=0 or u.used>=range_limit(g,u):return []
	var out=[]
	var a=u.z if from<0 else from
	for w in g.units.values():
		if w.s==u.s or g.concealed(w) or (u.k==102 and w.k==12):continue
		if u.k in [32,183] and g.dist(a,w.z)<2:continue
		if u.w in [17,171] and not g.can_push(a,w.z):continue
		if u.used and u.get("second",-1)==g.turn and w.id==u.get("last_target",-1):continue
		if g.dist(a,w.z)<=(2 if u.k==137 and g.formed(u) else g.weapon(u).r):out.append(w.z)
	return out

static func second(g,u):
	if u.k==12 and u.race==5 and u.used==1 and fire(g,"double"):u.second=g.turn

static func returned(g,u,z):
	if not g.festival.has("v") or u.s or u.hp<=0:return
	second(g,u)
	g.Festival.F.Auto.apply(g,"return",u)
	g.Hex.lineage(g,"return",z)
	if g.Hex.count(g) and fire(g,"malice"):
		for a in near(g,z):
			if a.s:g.hit(a.z,1,false,"镜中恶意")
	if fire(g,"mirror"):
		offer(g,"mirror","angle",u,[z,u.z],"选择攻击起点")
		u.mirror=g.turn
		u.origins=[z,u.z]
	if fire(g,"shimmer",true):
		u.shadow=z
		u.shade_end=g.turn+2
		u.returning=g.RETURN_NOW|g.RETURN_NEXT

static func relay(g,u,z):
	for a in near(g,z):
		if a.id==u.id or not friend(a) or a.used:continue
		if fire(g,"march"):
			a.bonus=3
			return

static func combat(g,u,w,actual,armed,start,target,formed,shout,weapon,other_weapon):
	if not g.festival.has("v") or g.winner>=0:return
	var v=g.festival.v
	v.erase("attacker")
	if actual>0:g.Festival.F.Auto.attack(g,u,w,g.dist(start,target),armed)
	if u.k==12 and w.k==12 and actual>0 and g.dist(start,target)==1 and g.heroes[0].hp>0:
		var blade=weapon if u.s else other_weapon
		var bare=other_weapon if u.s else weapon
		if blade>=0 and bare<0 and fire(g,"parry",true):
			var h=g.heroes[0]
			h.w=blade
			h.dur=1
			h.copy=true
			h.tempered=false
			h.erase("held")
	if u.s!=0:return
	if g.Hex.active(g):
		if actual>0 and v.hex.erase("slow"):w.slow+=1
		if real(w) and w.hp<=0 and u.get("enchant",0)==21 and u.get("feast",-1)!=g.turn:
			u.feast=g.turn
			g.heal(g.heroes[0],1)
	u.last_target=w.id
	u.erase("mirror")
	if u.hp<=0:return
	if v.has("arrow") and v.arrow[0]==g.turn and v.arrow[1]==w.id and g.weapon(u).r>1 and actual>0:
		var next=find(g,v.arrow[2])
		v.erase("arrow")
		if next and not g.concealed(next):
			g.give_mark(next)
			g.hit(next.z,mini(3,actual))
	riposte(g,u,start)
	if armed:
		if u.rest and u.k in g.MACHINES and g.heroes[0].armor>=2 and fire(g,"thunder"):
			offer(g,"thunder","pay",u,[u.z],"代付 2 护甲")
		if u.get("relay",-1)!=g.turn and ready(g,"boiler"):
			var options=near(g,u.z).filter(func(a):return a.s==0 and not a.used and machine(g,a) and g.C[a.k].atk>0 and not a.exhaust)
			if options and fire(g,"boiler"):offer(g,"boiler","pass",u,options.map(func(a):return a.z),"传递超载")
	if shout and w.hp<=0:relay(g,u,u.z)
	var melee=g.dist(start,target)==1
	if real(u) and formed and melee:
		var rear=2*start-target
		var a=g.units.get(rear)
		if friend(a) and not a.used and g.dist(start,rear)==1 and fire(g,"cavalry"):offer(g,"cavalry","swap",u,[rear],"后撤换位")
	if v.extra or v.get("instant",false):
		if w.hp>0:return
	if w.hp<=0:
		if melee and g.free_cell(target) and fire(g,"drum"):offer(g,"drum","move",u,[target],"进占原格")
		if fire(g,"canyon"):field(g,"canyon",target,g.turn+2,u.id)
	elif melee and (real(u) or u.k==12):
		var a=g.units.get(2*target-start)
		if friend(a) and not a.used and w.z in enemies(g,a) and fire(g,"pinch"):offer(g,"pinch","strike",a,[w.z],"夹击接击")
	if start in g.grass and fire(g,"fern"):
		var cells=spaces(g,u.z).filter(func(n):return n in g.grass or g.dist(n,target)>g.dist(u.z,target))
		offer(g,"fern","move",u,cells,"隐入林下")

static func guard(g,u,w,amount,spend):
	if not g.festival.has("v") or u.s!=1 or u.k in D.BUILDINGS:return amount
	var v=g.festival.v
	var hero=g.heroes[0]
	if v.get("protected",-1)!=w.id:return amount
	var n=mini(amount,hero.armor)
	if spend:
		v.erase("protected")
		g.Festival.spend_armor(hero,n)
		if n:log_event(g,"truce")
	return amount-n

static func terrain(g,u,from,path):
	if not g.festival.has("v") or u.hp<=0:return
	var v=g.festival.v
	if g.side==0 and friend(u) and path:
		if g.far(u):g.Festival.F.Auto.apply(g,"far",u)
		if u.z in g.ice and g.ice[u.z].s==0:g.Festival.F.Auto.apply(g,"ice",u)
	if at(g,"fort")>=0 and v.field.fort[2]==u.id:v.field.fort[0]=u.z
	if at(g,"lantern")==u.z and u.hp<g.maxhp(u):
		var n=v.get("last_heal",1)
		v.field.erase("lantern")
		g.heal(u,n)
		log_event(g,"lantern")
	if path and at(g,"bell")==u.z and u.hp<g.maxhp(u):
		v.field.erase("bell")
		g.heal(u,3)
	if path and at(g,"dust")==u.z and not u.shield:
		v.field.erase("dust")
		u.shield=true
	if u.s or g.side or not path:return
	var z=u.z
	if z in g.realm.cells and fire(g,"trail"):field(g,"trail",z,g.turn)
	if u.get("archery",-1)==g.turn and z not in g.grass and fire(g,"range"):
		v.hidden=z
		g.grass.append(z)
		u.revealed=false
	if u.hp<g.maxhp(u) and fire(g,"lantern",true):field(g,"lantern",from,999999)
	if real(u) and not u.k in g.FLY and fire(g,"floe",true,"bridge") and from not in g.ice:g.freeze_ground(from,0)
	if u.k not in g.FLY and z in g.ice and g.ice[z].s==0 and u.id not in g.realm.halted:
		var prev=path[-2] if path.size()>1 else from
		var dest=2*z-prev
		if dest in spaces(g,z) and fire(g,"floe"):offer(g,"floe","move",u,[dest],"顺冰滑行")
	if friend(u) and not u.used and at(g,"canyon")==z and u.id!=v.field.canyon[2]:
		v.field.erase("canyon")
		offer(g,"canyon","strike",u,enemies(g,u),"战鼓追击")
	if u.k!=12:return
	if path.size()>=2 and fire(g,"ripples",true):
		field(g,"in",from,g.turn+2)
		field(g,"out",z,g.turn+2)
		v.sides=[]
	if g.free_cell(from) and ready(g,"bannerlight"):
		var followers=near(g,from).filter(friend)
		if followers and fire(g,"bannerlight"):
			for a in followers:offer(g,"bannerlight","move",a,[from],"跟入起点")
	if g.dist(z,g.heroes[1].z)<=2 and not g.concealed(g.heroes[1]) and g.players[0].stock.size()>1 and fire(g,"scout",true):
		var p=g.players[0]
		var options=[[0,1],[1,0]] if p.stock.size()==2 else [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]
		offer(g,"scout","order",null,range(options.size()),"牌顶优先",options)

static func portal(g,u):
	if not g.festival.has("v") or u.k in D.BUILDINGS or u.s in g.festival.v.sides or u.id in g.realm.halted:return -1
	var a=at(g,"in")
	var b=at(g,"out")
	var z=a if u.z==b else (b if u.z==a else -1)
	return z if z>=0 and g.free_cell(z) and z not in g.traps and not g.unscouted(z,u.s) else -1

static func cross(g,u,z):
	if z<0 or u.s!=g.side or z!=portal(g,u):return false
	g.festival.v.sides.append(u.s)
	g.move_to(u,z,[z],false,true)
	log_event(g,"ripples")
	g.last="水纹 · 镜门"
	return true

static func intercept(g,u):
	if not g.festival.has("v") or not u.s or not g.side or u.hp<=0 or g.winner>=0:return
	var v=g.festival.v
	var a=find(g,v.get("watch",-1))
	if not a or u.z not in enemies(g,a):return
	v.erase("watch")
	var before=g.steps.duplicate(true)
	var skip=v.responses.duplicate(true)
	g.side=0
	log_event(g,"watch")
	free_attack(g,a,u.z)
	g.steps=before
	v.responses=skip
	g.side=1

static func free_attack(g,u,z):
	if z not in enemies(g,u):return false
	var v=g.festival.v
	var old=u.ap
	u.ap+=1
	v.extra=true
	g.begin_action(u)
	g.fight(u,g.units[z],false)
	v.extra=false
	u.ap=old
	return true

static func spread(g):
	var f=g.festival.v
	f.seeded=f.seeded.filter(func(z):return z in g.ice and g.ice[z].get("spread",false))
	if f.seeded.size()>=3 or not ready(g,"rime"):return
	var cells=g.ice.keys().filter(func(z):return g.ice[z].s==0)
	if cells.is_empty():return
	cells.sort_custom(func(a,b):return [g.ice[a].until,a]<[g.ice[b].until,b])
	var origin=cells.front()
	var enemy=g.heroes[1].z
	if g.concealed(g.heroes[1]):return
	var spots=spaces(g,origin).filter(func(z):return z not in g.ice and g.dist(z,enemy)<g.dist(origin,enemy))
	spots.sort_custom(func(a,b):return [g.dist(a,enemy),a]<[g.dist(b,enemy),b])
	if spots and fire(g,"rime"):
		var z=spots[0]
		g.freeze_ground(z,0)
		g.ice[z].spread=true
		f.seeded.append(z)

static func finish(g):
	var v=g.festival.v
	var ash=at(g,"ash")
	if ash in g.units:
		var a=g.units[ash]
		var hp=a.hp
		g.hit(ash,1,false,"地火")
		if not a.s and a.hp<hp:v.ashes=true
	if g.side or g.winner>=0:return
	spread(g)
	g.Festival.F.Auto.finish(g)
	v.paid=0
	if v.skill and not v.played and v.valor<2 and fire(g,"valor"):
		v.valor+=1
		v.early=true
	if has(g,"settle"):
		for z in g.realm.cells:
			var u=g.units.get(z)
			if friend(u):
				v.kept=[z,u.id]
				break
	for u in g.units.values():
		if u.s==0 and u.phantom and g.due(u) and fire(g,"wick",true):stash(g,{"k":119,"summon":u.get("spectral",u.k)})
	for tag in g.players[0].tags:
		if tag.get("ice",-1)==g.turn:tag.erase("ice")
	# A borrowed gun is not repairable or recyclable.
	v.field.erase("trail")

static func begin(g):
	var v=g.festival.v
	for key in v.field.keys():
		if v.field[key][1]<g.turn:v.field.erase(key)
	v.responses=[]
	v.chain={}
	if g.side:return
	v.soldier=false
	v.refund=0
	for unit in g.units.values():
		if unit.s==0:unit.home=[g.turn,unit.z]
	v.dragon=false
	v.played=false
	v.skill=false
	v.erase("protected")
	v.erase("watch")
	if v.has("hidden"):
		if v.hidden not in v.grass:g.grass.erase(v.hidden)
		v.erase("hidden")
	for z in v.grass:
		if z not in g.grass:g.grass.append(z)
	for a in g.units.values():
		if a.get("temporary",false) and a.birth<g.turn:g.hit(a.z,a.hp,true,"消散")
	if v.erase("early"):g.heroes[0].ready=mini(g.heroes[0].ready,g.players[0].round)
	if v.erase("ashes") and at(g,"ash")>=0:field(g,"coals",at(g,"ash"),g.turn)
	if v.has("retry"):
		var w=find(g,v.retry[0])
		ghost(g,w.z if w else v.retry[1])
		v.erase("retry")
	if v.has("kept"):
		var w=find(g,v.kept[1])
		if w and w.z==v.kept[0] and fire(g,"settle"):field(g,"settle",w.z,g.turn)
		v.erase("kept")
	if v.has("apparition"):
		var w=find(g,v.apparition[0])
		var a=find(g,v.apparition[1])
		if a and w and not g.concealed(a):offer(g,"lullaby","move",w,spaces(g,a.z),"移至怨咒目标身旁")
		v.erase("apparition")
	for u in g.units.values():
		if not friend(u):continue
		if u.has("rival") and not u.has("pursued"):
			u.pursued=true
			var enemy=find(g,u.rival)
			if enemy and not g.concealed(enemy):
				var options=spaces(g,u.z).filter(func(z):return g.dist(z,enemy.z)<g.dist(u.z,enemy.z) and enemy.z in enemies(g,u,z))
				if options and u.ap>0:offer(g,"rage","pursue",u,options,"逼近并攻击",enemy.id)
		if u.hp<g.maxhp(u) and g.beside(u,true) and has(g,"morning"):u.morning=g.turn

static func dawn(g):
	var p=g.players[0]
	var v=g.festival.v
	if p.round<2 or not p.pile or p.hand.size()>=g.HAND_LIMIT:return false
	var variants=[]
	if v.has("bottom") and p.stock[0].id==v.bottom:variants.append(["sundown",0])
	v.erase("bottom")
	if g.units.values().filter(func(a):return not a.s).size()==1 and ready(g,"vigil",true):
		for i in range(p.stock.size()-1,-1,-1):
			if p.stock[i].k in D.ARMY:
				variants.append(["vigil",i])
				v.uses.vigil=g.turn
				break
	if not variants:return false
	v.drawing=true
	for pick in variants:offer(g,pick[0],"draw",null,[pick[1]],"改抽 "+g.C[p.pile[pick[1]]].n)
	return true

static func rescue(g):
	var v=g.festival.v
	var p=g.players[0]
	if v.erase("rescue"):
		if v.swap_top and not p.stock:return
		var choices=[0] if v.swap_top else range(v.reserve.size())
		for i in p.tags.size():
			if p.tags[i].get("id",0)>0:
				offer(g,"rescue","swapcard",null,choices,"换出 "+g.C[p.hand[i]].n,i)

static func attack_origin(g,u,z):
	if u.has("muzzle"):return u.muzzle
	if u.get("mirror",-1)==g.turn:
		var origin=u.get("angle",u.origins[0])
		if z in enemies(g,u,origin):return origin
	return u.z

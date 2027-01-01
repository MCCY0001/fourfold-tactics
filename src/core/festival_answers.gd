extends RefCounted
## Prompts are consequences of a completed command. No effect runs while inspecting.
static func swap(g,u,w):
	var from=u.z
	var to=w.z
	if u.id in g.realm.halted or w.id in g.realm.halted:return false
	g.units.erase(to)
	g.move_to(u,to,[to],false,true)
	w.z=-1
	g.move_to(w,from,[from],false,true)
	g.events.filter(func(e):return e.t=="walk" and e.id==w.id).back().origin=to
	return true

static func drawn(g):
	g.festival.v.erase("drawing")
	g.draw_card(0)
	g.V.rescue(g)

static func release_partner(g):
	for a in g.units.values():
		if a.get("fan_step",-1)==g.turn:
			a.erase("fan_step")
			g.offer_walk(a,"调位")

static func resolve(g,index,z):
	var v=g.festival.v
	var p=g.players[0]
	if not v.responses:return false
	if index==-1:
		v.responses=[]
		release_partner(g)
		if v.has("drawing"):drawn(g)
		g.last="继续行动"
		return true
	if index not in range(v.responses.size()):return false
	var q=v.responses[index]
	if z not in q.targets or (v.has("drawing") and q.kind!="draw"):return false
	if q.kind=="swapcard" and (q.data not in range(p.tags.size()) or (v.swap_top and not p.stock)):return false
	var u=g.V.find(g,q.unit)
	if q.unit>=0 and not u:return false
	var from=u.z if u else -1
	var a=g.units.get(z)
	var left=v.responses.filter(func(r):return r.id!=q.id)
	v.responses=[]
	match q.kind:
		"draw":
			p.pile.append(p.pile.pop_at(z))
			p.stock.append(p.stock.pop_at(z))
			left=left.filter(func(r):return r.kind!="draw")
			drawn(g)
		"order":
			var top=p.stock.slice(-q.data[z].size())
			for i in top.size():
				p.stock[-1-i]=top[-1-q.data[z][i]]
				p.pile[-1-i]=p.stock[-1-i].k
		"swapcard":
			var source=p.stock if v.swap_top else v.reserve
			var pick=-1 if v.swap_top else z
			var tag=p.tags[q.data]
			p.tags[q.data]=source[pick]
			p.hand[q.data]=source[pick].k
			source[pick]=tag
			if v.swap_top:p.pile[-1]=tag.k
		"old":
			u.shadow=q.data[0]
			u.shade_end=q.data[1]
			u.returning=q.data[2]
		"suppress":g.Hex.suppress(g,q.data[z],g.turn)
		"shield":a.shield=true
		"mark":a.mark=g.turn+2
		"brand":
			var hp=u.hp
			g.hit(from,1,false,"地火")
			if u.hp>0 and u.hp<hp:g.offer_walk(u,"祭坛烙铁")
		"echo":
			v.echoing=true
			g.resolve_spell(q.data,z,false,-1)
			v.erase("echoing")
		"angle":u.angle=z
		"pay":
			if g.heroes[0].armor<2:return false
			g.Festival.spend_armor(g.heroes[0],2)
			u.rest=false
		"pass":
			if not a or a.used:return false
			a.borrow=g.turn
			a.relay=g.turn
		"strike":
			if not g.V.free_attack(g,u,z):return false
		"swap":
			if not a or not swap(g,u,a):return false
		"wall":
			if not g.free_cell(z):return false
			g.spawn(11,0,z).temporary=true
		"grass":
			if z not in g.grass:
				v.grass.append(z)
				g.grass.append(z)
		"move","rail","pursue":
			if not g.free_cell(z) or u.id in g.realm.halted:return false
			if q.kind=="rail" and g.dist(from,z)>1:
				var n=(from+z)/2
				if not g.free_cell(n):return false
				g.move_to(u,n,[n],false,true)
			if u.hp>0 and u.id not in g.realm.halted:g.move_to(u,z,[z],false,true)
			if u.hp>0:
				match q.id:
					"raid":v.field.erase("raid")
					"torch":g.V.field(g,"torch",u.z,g.turn)
					"floe":g.freeze_ground(u.z,0)
					"drum":
						if g.free_cell(from):
							for w in g.V.near(g,from):
								if w.id!=u.id and g.V.friend(w):g.V.offer(g,"drum","move",w,[from],"跟进原格",true)
					"rage":
						var enemy=g.V.find(g,q.data)
						if enemy and enemy.z in g.strikes(u):
							v.extra=true
							g.begin_action(u)
							g.fight(u,enemy,false)
							v.extra=false
		_:return false
	if q.id=="drum" and q.data!=null:v.responses=v.responses.filter(func(r):return r.id!="drum")
	for r in left:
		if r.unit>=0 and not g.V.find(g,r.unit):continue
		if r.kind in ["move","rail","pursue","wall","grass"]:
			r.targets=r.targets.filter(func(n):return g.free_cell(n))
		if r.targets:v.responses.append(r)
	if q.id=="pinch":release_partner(g)
	if q.kind in ["draw","swapcard","order"]:g.V.log_event(g,q.id)
	g.last=("逆转命运" if q.id=="rite" else g.Festival.F.SIGNS[q.id][0])+" · "+q.text
	return true

static func end_options(g):
	var p=g.players[0]
	var h=g.heroes[0]
	var options={}
	if p.energy>=2 and g.V.ready(g,"watch"):
		options.watch=g.units.values().filter(func(a):return not a.s and not a.used and not a.exhaust and a.k not in g.DB.BUILDINGS and a.birth<g.turn).map(func(a):return a.z)
	if h.armor and not h.used and g.V.ready(g,"truce"):
		options.truce=g.V.near(g,h.z).filter(g.V.friend).map(func(a):return a.z)
	var cards=range(p.tags.size()).filter(func(i):return p.tags[i].get("id",0)>0)
	if p.energy>=3 and g.V.ready(g,"reserve"):options.reserve=cards.filter(func(i):return g.C[p.hand[i]].race==6)
	if g.V.ready(g,"sundown",true):options.sundown=cards
	for key in options.keys():
		if not options[key]:options.erase(key)
	return options

static func pay_end(g,choices):
	var p=g.players[0]
	var v=g.festival.v
	var options=end_options(g)
	var take={}
	for pair in choices:
		if not pair is Array or pair.size()!=2 or pair[0] in take or pair[1] not in options.get(pair[0],[]):return false
		take[pair[0]]=pair[1]
	if take.get("reserve",-1)==take.get("sundown",-2):return false
	if take.has("watch") and take.has("reserve") and p.energy<5:return false
	if take.has("watch"):v.watch=g.units[take.watch].id
	if take.has("truce"):v.protected=g.units[take.truce].id
	if take.has("reserve"):
		p.energy-=3
		p.tags[take.reserve].ice=g.turn+2
	if take.has("sundown"):
		var tag=p.tags.pop_at(take.sundown)
		v.bottom=tag.id
		p.stock.push_front(tag)
		p.pile.push_front(p.hand.pop_at(take.sundown))
	for id in take:g.V.fire(g,id)
	return true

static func plan(g):
	var v=g.festival.v
	if not g.side and v.responses:
		for i in v.responses.size():
			var q=v.responses[i]
			if v.has("drawing") and q.kind!="draw":continue
			for z in q.targets:
				if g.preview_copy().act("answer",i,z):return ["answer",i,z]
		return ["answer",-1,-1]
	for a in g.units.values():
		if a.s!=g.side:continue
		var z=g.V.portal(g,a)
		var enemy=g.heroes[1-g.side]
		if z>=0 and not g.concealed(enemy) and g.dist(z,enemy.z)<g.dist(a.z,enemy.z):return ["cross",a.z,z]
	return []

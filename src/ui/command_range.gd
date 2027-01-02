extends RefCounted
## Only geometry goes into the gold outline. The game still owns all legal
## destinations, attack targets and paths. Never test occupancy here.
const D = preload("res://data/cards.gd")
const H = preload("res://data/heroes.gd")


static func area(g, cells, center, radius, diagonal = false):
	if center < 0 or radius < 0:return
	for z in 81:
		if not g.inside(z):continue
		var distance = g.dist(center,z)
		if diagonal:
			distance = maxi(absi(z%9-center%9),absi(int(z/9)-int(center/9)))
		if distance <= radius:cells[z] = true


static func piece(g, cells, u):
	if u.k in D.BUILDINGS:
		var radius = g.weapon(u).r
		match u.k:
			54,86: radius = 3
			69,142: radius = 2
			9,25,26,29,44,45,51,56,62,63,68,72,74,81,83,110,118,126,166,190,200: radius = 1
		if radius > 0:area(g,cells,u.z,radius)
		return
	var radius = u.ap
	if u.s or radius <= 0:
		var cap = mini(g.players[u.s].round+1,D.CARDS[12].ap) if u.k==12 else g.action_cap(u)
		radius = cap-u.slow
	elif u.get("limited",false):
		radius = 1
	elif u.k in D.ARMY and u.k not in g.FLY and g.Hex.ready(g,"permafrost"):
		radius = maxi(1,radius-1)
	if radius>0:area(g,cells,u.z,radius,g.can_step_diagonally(u))


static func spell(g, cells, k):
	area(g,cells,g.heroes[0].z,D.CARDS[k].r)
	if g.festival.has("v"):
		for z in 81:
			if g.inside(z) and g.V.reach(g,k,0,z):cells[z] = true


static func card(m, cells):
	var g = m.g
	var p = g.players[0]
	var hero = g.heroes[0].z
	var k = p.hand[m.chosen]
	var tags = p.get("tags",[])
	var tag = tags[m.chosen] if m.chosen<tags.size() else {}
	if tag.has("summon"):
		area(g,cells,hero,1)
		return
	match tag.get("rite",-1):
		0:
			area(g,cells,hero,2)
			return
		3,4,7:return # Self or an unrestricted choice.
	if k in D.ARMY or k in D.BUILDINGS or k in [13,14,175,22]:
		area(g,cells,hero,g.DEPLOY_RANGE)
		if k in D.ARMY:
			for u in g.units.values():
				if u.k==9 and u.s==0:area(g,cells,u.z,1)
		if g.festival.has("v"):
			for z in g.V.targets(g,k,[],true):cells[z]=true
	elif k in D.SPELLS:
		if k==208 and m.aim and m.aim[0] not in g.units:
			area(g,cells,hero,1)
		else:
			spell(g,cells,k)


# Most second choices are four-neighbours of the first. A third choice
# may instead be a step from the selected soldier, not the deployed card.
static func follow_up(m,cells):
	var g = m.g
	var k = g.players[0].hand[m.chosen]
	var z = m.anchor
	var picks = m.card_picks
	var hero = g.heroes[0].z
	if picks and k in [9,96,141,185,194]:
		area(g,cells,picks[0],1)
		return
	match k:
		119,144:spell(g,cells,k)
		136:return # Choose from the outpost orcs, regardless of distance.
		160:area(g,cells,hero,2)
		158,170,202:
			# The guide's printed range is its own melee attack. The hero
			# can blink up to three tiles while landing beside the guide.
			for n in g.adj(z):
				if not g.inside(n):continue
				if g.dist(hero,n)<=3:cells[n]=true
		188:
			if not picks:area(g,cells,z,1)
		127:area(g,cells,z,1 if picks.is_empty() else 2)
		71,75,115,120,128,129,141,150,152,168,185,191:area(g,cells,z,2)
		146:area(g,cells,z,3)
		_:area(g,cells,z,1)


static func selection(m):
	var g = m.g
	var cells = {}
	var source = m.hud.belt.answers.end_source()
	if source in g.units:
		area(g,cells,source,2 if g.units[source].k==205 else 1)
		return cells
	if m.chosen>=0 and m.chosen<g.players[0].hand.size():
		if m.crystal_selected():return cells
		if m.anchor>=0:follow_up(m,cells)
		else:card(m,cells)
	elif m.casting=="skill":
		area(g,cells,g.heroes[0].z,H.RANGE[g.heroes[0].race])
	elif not g.steps.is_empty():
		var sources = m.bonus_sources()
		if sources.size()>1 and m.bonus_actor<0:
			for z in sources:cells[z]=true
			return cells
		var radius = 0
		for z in m.bonus_targets():
			var kind = m.bonus_kind(z)
			cells[z] = true
			if kind not in ["补位","突破","撞城"]:
				radius = maxi(radius,2 if kind=="转甲" else 1)
		if radius>0:
			var origin = sources[0] if sources.size()==1 else m.bonus_actor
			area(g,cells,origin if origin>=0 else g.heroes[0].z,radius)
		return cells
	elif m.focused in g.units:
		piece(g,cells,g.units[m.focused])
	# A special effect can grant individual targets beyond the normal area.
	for z in m.aim:
		if g.inside(z):cells[z]=true
	return cells

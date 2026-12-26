extends RefCounted
## Derive both hints from legal player actions. The UI may ask once per
## frame, so only rebuild after the board, hand or optional steps change.
var actors = []
var drained = false
var dirty = true
var last_state = []


func has_card(g):
	var p = g.players[0]
	for k in p.hand:
		if k == g.DB.CRYSTAL:
			if p.energy < 10:
				return true
		elif g.C[k].c <= p.energy and not g.targets(k,0).is_empty():
			# Every mandatory extra choice has a legal candidate by construction.
			# If no such candidate exists, the entry effect is optional.
			return true
	return false


func update(g):
	var p = g.players[0]
	var state = [g.turn,g.side,g.serial,p.energy,hash(p.hand),hash(g.steps),g.winner,g.drafting]
	if not dirty and state == last_state:
		return
	dirty = false
	last_state = state
	actors.clear()
	drained = false
	if g.side != 0 or g.winner >= 0 or g.drafting or not g.steps.is_empty():
		return
	for u in g.units.values():
		if u.s == 0 and (g.can_return(u) or g.realm.destination(g,u) >= 0 or not g.strikes(u).is_empty() or not g.routes(u).is_empty()):
			actors.append(u.z)
	drained = actors.is_empty() and g.skill_targets(0).is_empty() and not has_card(g)

extends RefCounted
## Optional league observer. Count matches with at least one successful action,
## not forecasts, drawn cards or repeated actions in a long game.
const D = preload("res://data/cards.gd")
var seen = [{}, {}]


func before(g, cmd):
	var keys = seen[g.side]
	var hero = g.heroes[g.side]
	if cmd[0] == "card":
		var k = g.players[g.side].hand[cmd[1]]
		if cmd.size() > 3 and cmd[3] and k in [59, 60, 64, 121, 122, 194]:
			keys["blood"] = true
		if k in [160, 202] and hero.used >= 2:
			keys["relay"] = true
		return
	if cmd[0] not in ["walk", "hit"]:
		return
	var u = g.units[cmd[1]]
	if u.k == 143 and u.acted_turn != g.turn and g.human_moved:
		keys["cavalry"] = true
	if cmd[0] != "hit":
		return
	var z = cmd[2]
	if u.shield and u.k in D.ARMY:
		keys["shield"] = true
	if u.k == 10:
		keys["tower"] = true
	if u.k == 47 and g.beside(u, true):
		keys["sapper"] = true
	if u.k == 111 and cmd.size() > 4 and cmd[4] != -1:
		keys["armor"] = true
	if u.rage > 0:
		keys["rage"] = true
	if u.k == 157 and hero.used >= 2:
		keys["relay"] = true
	if u.k == 12 and u.used == 1:
		keys["double"] = true
	if u.w == 162 and z in g.ice and g.ice[z].s == g.side:
		keys["ice"] = true
	if u.k == 80:
		keys["wind_tower"] = true


func after(g, cmd):
	if cmd[0] in ["hit", "card"]:
		for event in g.events:
			if event.t == "walk" and event.side != g.side:
				seen[g.side]["push"] = true

extends SceneTree
const D = preload("res://data/cards.gd")
const KEYS = ["opening","payoff","support","response"]
var failures = 0


func check(condition, detail):
	if not condition:
		printerr("FAIL ",detail)
		failures += 1


static func load_lists():
	return preload("res://data/route_decks.gd").LISTS.duplicate(true)


func _init():
	for i in D.PRESETS:
		var race = maxi(0,D.deck_race(i))
		var deck = D.preset(i,race)
		var curve = []
		curve.resize(D.MAX_COST)
		curve.fill(0)
		for k in D.LIST:
			if not deck.counts[k]:
				continue
			var price = D.CARDS[k].c
			check(price>=1 and price<=D.MAX_COST and D.allowed(k,race),[i,k,"visible on cost curve"])
			curve[price-1] += deck.counts[k]
		check(curve.reduce(func(a,b):return a+b,0)==D.DECK_SIZE,[i,"workshop shows full set"])
		for field in ["tag","goal","start","cost"]:
			check(not "回合" in D.action_text(deck.get(field,"")),[i,"consistent timing",field])
	var rows = load_lists()
	var seen = []
	var game = preload("res://src/core/battle.gd").new()
	var included = {}
	var original = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/league_v4.json"))
	check(rows.size()==24 and original.samples.size()==64, "24 routes and 64 design samples")
	for r in 8:
		for lane in 3:
			var i = r*3+lane
			var row = rows[i]
			var idx = D.ROUTES[r][lane]
			var cards = row.opening+row.payoff+row.support+row.response
			var counts = []
			counts.resize(D.CARDS.size())
			counts.fill(0)
			for k in cards:
				counts[k]+=1
				if D.crest(k)>=0:
					included[k] = true
			check(row.id=="HDEMOFLS"[r]+"ABC"[lane] and row.id==original.samples[i][0], row.id)
			check(D.compatible(counts,r) and counts not in seen, [row.id,"unique legal list"])
			check(cards.size()==20 and row.response.size()<=8, [row.id,"role distribution"])
			check(row.opening.filter(func(k):return D.CARDS[k].c<=3).size()>=4, [row.id,"low-cost entry"])
			check(row.payoff.size()>=4 and row.pics.size()==3 and row.pics.all(func(k):return k in cards), [row.id,"examples"])
			check(not row.start.is_empty() and not row.goal.is_empty() and not row.cost.is_empty(), "play guide")
			seen.append(counts)
			var preset = D.preset(idx,r)
			check(preset.counts==counts and preset.pics==row.pics and preset.start==row.start,row.id+" current preset")
			check(preset.name==original.presets[idx].name,row.id+" stable name")
			check(preset==D.DECKS[idx] and preset.tag==row.tag and preset.goal==row.goal,row.id+" preview")
			var previous = original.presets[idx].cards.map(func(k):return int(k))
			check(D.LIST.any(func(k):return previous.count(k)!=counts[k]),row.id+" updated")
			var profile = preload("res://src/app/profile.gd").new()
			profile.hero = r
			check(profile.get_deck(idx)==preset, row.id+" existing slot")
			for first in 2:
				check(game.reset(idx,idx,802+i,1,0,[],false,[r,r],[],first),row.id+" preset battle")
				for seat in 2:
					var actual = game.players[seat].hand+game.players[seat].pile
					check(actual.count(D.CRYSTAL)==int(seat!=first),[row.id,seat,"crystal"])
					actual.erase(D.CRYSTAL)
					check(actual.size()==D.DECK_SIZE and D.LIST.all(func(k):return actual.count(k)==counts[k]),[row.id,seat,"dealt"])
			var copy = profile.make_deck(preset.name,counts)
			check(copy.counts==counts, row.id+" copied")
			profile.decks.append(copy)
			copy.counts[cards[0]]-=1
			check(profile.get_deck(D.PRESETS).counts!=D.DECKS[idx].counts and D.DECKS[idx].counts==counts, row.id+" copy independent")
	for j in 4:
		var cards = original.presets[j].cards.map(func(k): return int(k))
		check(D.LIST.all(func(k): return cards.count(k)==D.DECKS[j].counts[k]), "neutral list "+str(j))
	print("IDENTITY_OK ",rows.size()," decks, ",included.size()," profession cards, ERRORS ",failures)
	quit(int(failures>0))

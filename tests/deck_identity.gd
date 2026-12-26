extends SceneTree
const D = preload("res://data/cards.gd")
const KEYS = ["opening","payoff","support","response"]
var failures = 0


func check(condition, detail):
	if not condition:
		printerr("FAIL ",detail)
		failures += 1


static func load_lists():
	var result = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/deck_candidates.json"))
	for row in result:
		for key in KEYS + ["pics"]:
			row[key] = row[key].map(func(k): return int(k))
	return result


func _init():
	var rows = load_lists()
	var seen = []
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
			if D.DECKS[idx].has("start"):
				check(D.DECKS[idx].counts==counts and D.DECKS[idx].pics==row.pics and D.DECKS[idx].start==row.start, row.id+" sync")
	for j in 4:
		var cards = original.presets[j].cards.map(func(k): return int(k))
		check(D.LIST.all(func(k): return cards.count(k)==D.DECKS[j].counts[k]), "neutral list "+str(j))
	print("IDENTITY_OK ",rows.size()," decks, ",included.size()," profession cards, ERRORS ",failures)
	quit(int(failures>0))

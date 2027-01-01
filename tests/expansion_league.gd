extends SceneTree
## Shard with -- worker workers. Counts, hands and first player are read back
## from the same game used for normal play, before any choices are made.
const Battle = preload("res://tests/league_battle.gd")
const D = preload("res://data/cards.gd")
const SAMPLES = [
	["HA",0,[41,41,42,42,137,137,138,138,4,4,5,5,31,31,16,16,0,0,6,6]],
	["HB",0,[43,43,44,44,139,139,140,140,99,99,4,4,93,93,25,25,6,6,15,15]],
	["HC",0,[141,141,142,142,143,143,144,89,89,4,4,5,5,6,6,8,8,16,16,24]],
	["DA",1,[47,47,48,48,105,105,106,106,11,11,92,92,93,93,10,10,102,15,15,104]],
	["DB",1,[49,49,50,50,107,107,108,108,91,91,4,4,5,5,28,28,24,24,101,15]],
	["DC",1,[109,109,110,110,111,111,112,91,91,32,32,5,5,16,16,0,0,24,24,101]],
	["EA",2,[53,53,54,54,145,145,146,146,90,90,4,4,5,5,93,93,20,20,101,101]],
	["EB",2,[55,55,56,56,147,147,148,148,90,90,96,96,5,5,13,13,16,16,8,8]],
	["EC",2,[149,149,150,150,151,151,152,90,90,93,93,7,7,5,5,15,15,13,13,0]],
	["MA",3,[59,59,60,60,121,121,122,122,94,94,4,4,0,0,101,101,16,16,6,6]],
	["MB",3,[61,61,62,62,123,123,124,124,98,98,4,4,18,18,5,5,15,15,7,7]],
	["MC",3,[125,125,126,126,127,127,128,98,98,94,94,4,4,27,27,15,15,101,101,24]],
	["OA",4,[65,65,66,66,129,129,130,130,89,89,3,3,95,95,6,6,100,100,24,24]],
	["OB",4,[67,67,68,68,131,131,132,132,99,99,4,4,30,30,25,25,101,101,95,95]],
	["OC",4,[133,133,134,134,135,135,136,95,95,4,4,16,16,6,6,15,15,0,0,100]],
	["FA",5,[71,71,72,72,153,153,154,154,90,90,96,96,5,5,20,20,15,15,7,7]],
	["FB",5,[73,73,74,74,155,155,156,156,96,96,90,90,4,4,6,6,15,15,23,23]],
	["FC",5,[157,157,158,158,159,159,160,96,96,4,4,16,16,2,2,15,15,21,21,24]],
	["LA",6,[77,77,78,78,161,161,162,162,11,11,92,92,5,5,28,28,15,15,102,10]],
	["LB",6,[79,79,80,80,163,163,164,164,11,11,13,13,92,92,5,5,101,101,6,6]],
	["LC",6,[165,165,166,166,167,167,168,97,97,27,27,4,4,16,16,15,15,24,98,98]],
	["SA",7,[83,83,84,84,113,113,114,114,98,98,89,89,94,94,5,5,29,29,6,6]],
	["SB",7,[85,85,86,86,115,115,116,116,98,98,95,95,5,5,28,28,16,16,101,15]],
	["SC",7,[117,117,118,118,119,119,120,98,98,4,4,5,5,26,26,15,15,103,16,16]],
	["HA+HB",0,[41,41,42,42,137,137,138,138,4,4,5,5,16,16,0,0,44,44,139,139]],
	["HC+HA",0,[141,141,142,142,143,143,144,89,89,4,4,5,5,16,16,24,41,41,138,138]],
	["HC+HB",0,[141,141,142,142,143,143,144,89,89,5,5,6,6,16,16,24,44,44,139,139]],
	["DA+DB",1,[47,47,48,48,105,105,106,106,11,11,93,93,10,10,102,104,51,52,107,107]],
	["DC+DA",1,[109,109,110,110,111,111,112,91,91,5,5,16,16,0,0,101,47,47,48,48]],
	["DC+DB",1,[109,109,110,110,111,111,112,91,91,5,5,0,0,24,24,101,50,50,51,52]],
	["EA+EB",2,[53,53,54,54,145,145,146,146,90,90,5,5,93,93,101,101,55,55,57,58]],
	["EC+EA",2,[149,149,150,150,151,151,152,90,90,93,93,7,7,15,15,0,53,53,145,145]],
	["EC+EB",2,[149,149,150,150,151,151,152,90,90,93,93,7,7,13,13,0,55,55,56,56]],
	["MA+MB",3,[59,59,60,60,121,121,122,122,94,94,4,4,101,101,6,6,61,61,63,64]],
	["MC+MA",3,[125,125,126,126,127,127,128,98,98,94,94,27,27,101,101,24,121,121,60,60]],
	["MC+MB",3,[125,125,126,126,127,127,128,98,98,94,94,27,27,15,15,24,124,124,62,62]],
	["OA+OB",4,[65,65,66,66,129,129,130,130,89,89,95,95,6,6,100,100,67,67,69,70]],
	["OC+OA",4,[133,133,134,134,135,135,136,95,95,4,4,16,16,6,6,100,65,65,66,66]],
	["OC+OB",4,[133,133,134,134,135,135,136,95,95,4,4,15,15,0,0,100,68,68,131,131]],
	["FB+FA",5,[73,73,74,74,155,155,156,156,96,96,90,90,4,4,15,15,71,71,75,76]],
	["FC+FA",5,[157,157,158,158,159,159,160,96,96,16,16,2,2,15,15,24,153,153,71,71]],
	["FC+FB",5,[157,157,158,158,159,159,160,96,96,4,4,15,15,21,21,24,73,73,155,155]],
	["LA+LB",6,[77,77,78,78,161,161,162,162,11,11,92,92,5,5,15,15,79,79,81,82]],
	["LC+LA",6,[165,165,166,166,167,167,168,97,97,27,27,16,16,24,98,98,78,78,161,161]],
	["LB+LC",6,[79,79,80,80,163,163,164,164,11,11,13,13,92,92,5,5,166,166,167,167]],
	["SA+SB",7,[83,83,84,84,113,113,114,114,98,98,89,89,94,94,29,29,85,85,86,87]],
	["SA+SC",7,[83,83,84,84,113,113,114,114,98,98,89,89,94,94,29,29,117,117,118,118]],
	["SB+SC",7,[85,85,86,86,115,115,116,116,98,98,95,95,5,5,101,15,117,117,119,119]],
	["HABC",0,[41,42,137,138,43,44,139,140,141,142,143,144,89,89,4,4,5,5,15,15]],
	["DABC",1,[47,48,105,106,49,50,107,108,109,110,111,112,89,89,4,4,5,5,15,15]],
	["EABC",2,[53,54,145,146,55,56,147,148,149,150,151,152,89,89,4,4,5,5,15,15]],
	["MABC",3,[59,60,121,122,61,62,123,124,125,126,127,128,89,89,4,4,5,5,15,15]],
	["OABC",4,[65,66,129,130,67,68,131,132,133,134,135,136,89,89,4,4,5,5,15,15]],
	["FABC",5,[71,72,153,154,73,74,155,156,157,158,159,160,89,89,4,4,5,5,15,15]],
	["LABC",6,[77,78,161,162,79,80,163,164,165,166,167,168,89,89,4,4,5,5,15,15]],
	["SABC",7,[83,84,113,114,85,86,115,116,117,118,119,120,89,89,4,4,5,5,15,15]],
	["HC−",0,[141,141,142,142,143,143,89,89,4,4,5,5,6,6,8,8,16,16,24,101]],
	["DC−",1,[109,109,110,110,111,111,91,91,32,32,5,5,16,16,0,0,24,24,101,102]],
	["EC−",2,[149,149,150,150,151,151,90,90,93,93,7,7,5,5,15,15,13,13,0,6]],
	["MC−",3,[125,125,126,126,127,127,98,98,94,94,4,4,27,27,15,15,101,101,24,97]],
	["OC−",4,[133,133,134,134,135,135,95,95,4,4,16,16,6,6,15,15,0,0,100,30]],
	["FC−",5,[157,157,158,158,159,159,96,96,4,4,16,16,2,2,15,15,21,21,24,0]],
	["LC−",6,[165,165,166,166,167,167,97,97,27,27,4,4,16,16,15,15,24,98,98,102]],
	["SC−",7,[117,117,118,118,119,119,98,98,4,4,5,5,26,26,15,15,103,16,16,7]]
]
# Additional games exercise the cards outside the 64 design samples.
# They are deliberately excluded from the balance matrix.
var samples = SAMPLES.duplicate(true)
var decks = []
var orders = []
var games = 0
var log_file
var workers = 1
var worker = 0
var initial_seed = 43129
var played = {}
var g = Battle.new()
var completed = 0
var tracing = false
var trace_dir = "res://build/logs"


static func digest(state):
	# Keep insertion order. It determines ties in the original AI.
	return hash([state.players, state.heroes, state.units, state.events, state.ice, state.traps,
		state.steps, state.active_structures, state.fallen, state.first_side, state.winner,
		state.side, state.turn, state.serial, state.paid, state.drained, state.human_moved,
		state.pending_fatigue, state.pending_magic, state.rng.state])


func run_game(i,j,layout,terrain,swap,starter):
	var number = games
	games += 1
	if tracing:
		if i>=24 or j!=i+1 or layout or terrain or swap or (starter and j!=23):
			return true
		trace_ids[number] = true
	if number%workers != worker or (replay_ids and number not in replay_ids): return true
	var a = j if swap else i
	var b = i if swap else j
	var seed_no = initial_seed + layout*(9 if g.live_fields else 5) + terrain
	var roles = [samples[a][1],samples[b][1]]
	var key = [number,samples[a][0],samples[b][0],seed_no,layout,terrain,starter]
	var access = [bool(skill_mask & 1),bool(skill_mask & 2)]
	var engines = modes.duplicate()
	if swap:
		access.reverse()
		engines.reverse()
	g.skill_access = access
	g.audit=[]
	g.orders=[orders[a],orders[b]]
	if not g.reset(0,1,seed_no,layout,terrain,decks[a],false,roles,[],starter,true,decks[b]):
		printerr("FAIL reset ",key)
		return false
	for owner in 2:
		var cards = g.players[owner].hand+g.players[owner].pile
		var expected = decks[a if owner==0 else b]
		if cards.size()!=D.DECK_SIZE or cards.any(func(k): return cards.count(k)!=expected[k]):
			printerr("FAIL deck init ",key)
			return false
	if detailed: g.observe([samples[a][0],samples[b][0]],openings)
	var trace = {}
	var record = tracing or record_all or number in replay_ids
	g.explain=record and detailed
	if record:
		trace = {"key":key,"roles":roles,"initial":g.players.duplicate(true),
			"replace":[g.opening_discards(0),g.opening_discards(1)],"commands":[]}
	if not g.confirm_opening(g.opening_discards(0)):
		printerr("FAIL mulligan ",key)
		return false
	if record:
		trace.opening = g.players.duplicate(true)
		if detailed:
			trace.frames=[g.frame()]
			trace.obstacles=g.obstacles
	var commands = []
	var per_turn = 0
	while g.winner<0 and commands.size()<600:
		var start = Time.get_ticks_usec()
		var cmd = g.choose(engines[g.side])
		times.append(Time.get_ticks_usec()-start)
		commands.append(cmd)
		if cmd[0] == "card":
			var k = g.players[g.side].hand[cmd[1]]
			played[k] = played.get(k,0)+1
		per_turn = 0 if cmd[0]=="end" else per_turn+1
		if per_turn>55 or not g.act.callv(cmd):
			printerr("FAIL illegal ",key," ",commands)
			return false
		if record:
			trace.commands.append([cmd,digest(g)]+([g.ai_stats] if detailed else []))
			if detailed: trace.frames.append(g.frame())
	if record:
		if detailed:
			trace.outcome=[g.winner,g.turn,commands.size()]
			trace.route_metrics=g.audit
		var path = trace_dir + "/trace-%02d.json" % ((j if starter==1 else i) if tracing else number)
		var dest = FileAccess.open(path,FileAccess.WRITE)
		dest.store_string(JSON.stringify(trace))
		dest.close()
	if g.winner<0:
		printerr("FAIL stalled ",key," ",commands)
		return false
	completed += 1
	log_file.store_line(JSON.stringify(key+[g.winner,g.turn,commands.size()]+([g.audit,engines,access] if detailed else [])))
	return true


# Workloads are specified by explicit pairs rather than by deck names.
const Identity = preload("res://tests/deck_identity.gd")
var variants = []
var skill_mask = 3
var job = "original"
var depth = 0
var modes = [0,0]
var times = []
var started = 0
var detailed = false
var pairs = []
var original = {}
var openings = {}
var record_all = false
var focus = ""
var swap_out = -1
var swap_in = -1
var replay_ids = []


func _init():
	var args = OS.get_cmdline_user_args()
	if args.size()>=2:
		worker = int(args[0])
		workers = int(args[1])
	if args.size()>=3:
		initial_seed = int(args[2])
	if D.LIST.size()!=208 or workers<=0 or worker<0 or worker>=workers:
		quit(2)
		return
	if OS.has_environment("FOURFOLD_TACTICS_LEAGUE_DIR"):
		trace_dir = OS.get_environment("FOURFOLD_TACTICS_LEAGUE_DIR")
	else:
		trace_dir += "/%s-%d" % ["_".join(args.slice(3)),initial_seed]
	DirAccess.make_dir_recursive_absolute(trace_dir)
	log_file = FileAccess.open(trace_dir+"/league-%d.ndjson"%worker, FileAccess.WRITE)
	if not log_file:
		quit(2)
		return
	original = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/league_v4.json"))
	variants = Identity.load_lists()
	tracing = args.has("--traces")
	record_all = args.has("--record")
	detailed = args.has("--stats")
	g.live_fields=args.has("--live-fields")
	depth = -1 if args.has("--legacy") else int(args.has("--deep"))
	for arg in args:
		if arg.begins_with("--job="): job = arg.get_slice("=",1)
		if arg.begins_with("--focus="): focus=arg.get_slice("=",1)
		if arg.begins_with("--replace="):
			var change=arg.get_slice("=",1)
			swap_out=int(change.get_slice(",",0))
			swap_in=int(change.get_slice(",",1))
		if arg.begins_with("--replay="):
			for number in arg.get_slice("=",1).split(","): replay_ids.append(int(number))
		if arg.begins_with("--mask="): skill_mask = int(arg.get_slice("=",1))
	if args.has("--control"): job="control"
	if args.has("--coverage"): job="coverage"
	if tracing and job!="original":
		quit(2)
		return
	started = Time.get_ticks_usec()
	samples.clear()
	if not prepare_pairs():
		printerr("FAIL configuration ",job)
		quit(1)
		return
	if not focus.is_empty():
		pairs=pairs.filter(func(pair):
			return samples[pair[0]][0].trim_prefix("~").begins_with(focus) or samples[pair[1]][0].trim_prefix("~").begins_with(focus))
		if pairs.is_empty():
			printerr("FAIL no matching pair")
			quit(2)
			return
	for pair in pairs:
		modes = pair.slice(2,4) if pair.size()>2 else [depth,depth]
		if not play_pair(pair[0],pair[1]):
			quit(1)
			return
	log_file.close()
	var expected = 0
	for n in range(worker,games,workers):
		if (not tracing or trace_ids.has(n)) and (not replay_ids or n in replay_ids):
			expected+=1
	if completed!=expected or (tracing and trace_ids.size()!=24):
		printerr("FAIL incomplete ",completed,"/",expected)
		quit(1)
		return
	times.sort()
	if times.size():
		print("TIMING ",JSON.stringify([times.size(),times[times.size()/2],times[int(times.size()*.95)],times[-1],Time.get_ticks_usec()-started]))
	print("PLAYED ",JSON.stringify(played))
	print("LEAGUE_OK ",worker,"/",workers, " completed ",completed)
	quit(0)


func register(row):
	var counts = []
	counts.resize(D.CARDS.size())
	counts.fill(0)
	for k in row[2]:
		counts[int(k)] += 1
	if not D.compatible(counts,row[1]):
		return false
	samples.append(row)
	decks.append(counts)
	var pile=g.deck_pile(0,counts)
	if row[0].begins_with('~'):
		pile=Battle.paired(orders[variants.find_custom(func(d):return d.id==row[0].substr(1,2))],pile)
	if swap_out>=0 and row[0]=="~"+focus:
		if swap_out not in pile or swap_in not in D.LIST or D.CARDS[swap_out].c!=D.CARDS[swap_in].c: return false
		pile[pile.find(swap_out)] = swap_in
		counts[swap_out]-=1
		counts[swap_in]+=1
		if not D.compatible(counts,row[1]): return false
	orders.append(pile)
	return true


func prepare_pairs():
	if job=="control":
		for list in 4:
			for r in 8:
				if not register(["%s%d"%["HDEMOFLS"[r],list],r,original.presets[list].cards]): return false
		for i in samples.size():
			for j in range(i+1,8*(int(i/8)+1)): pairs.append([i,j])
		return pairs.size()==112
	for i in SAMPLES.size():
		if SAMPLES[i][0]!=original.samples[i][0] or SAMPLES[i][2]!=original.samples[i][2].map(func(k):return int(k)):
			return false
		if not register(SAMPLES[i]): return false
		if i<24:
			var old = original.presets[D.ROUTES[i/3][i%3]].cards.map(func(k):return int(k))
			if D.LIST.any(func(k):return old.count(k)!=decks[i][k]): return false
		openings[SAMPLES[i][0]] = variants[i%24].opening
	for i in variants.size():
		var row = variants[i]
		var cards = row.opening+row.payoff+row.support+row.response
		if not register(["~"+row.id,i/3,cards]): return false
		openings["~"+row.id] = row.opening
	if job=="pilot":
		pairs = [[2,17],[23,20],[66,81],[87,84]] if g.live_fields else [[2,17],[23,20]]
	elif job=="realms":
		# Same pairings for original and trial lists. Cover every profession
		# and route in both seats with both opening orders on the live boards.
		if not g.live_fields: return false
		for base in [0,64]:
			for race in 8:
				for lane in 3:
					var other = (race+1+lane)%8
					pairs.append([base+race*3+lane,base+other*3+(lane+1)%3])
	elif job=="control":
		return false
	elif job=="coverage":
		for r in 8:
			var ids = [33+r,33+r,4,4,5,5,6,6,9,9,14,14,22,22,15,15,16,16]
			var weapon = [1,17,19][r%3]
			ids.append_array([45,46] if r==0 else [88,98] if r==7 else [weapon,weapon])
			if not register(["extra%d"%r,r,ids]): return false
			for d in 3: pairs.append([samples.size()-1,3*((r+1+2*d)%8)+d])
	elif job.begins_with("wave"):
		for r in [[0,5],[6,7],[1,2],[3,4]][int(job[-1])-1]:
			for lane in 3:
				for other in 3:
					for base in [0,64]:
						pairs.append([base+3*r+lane,3*((r+other+1)%8)+other])
	elif job=="swap-list":
		for i in 24:
			for j in 24:
				if i/3!=j/3: pairs.append([64+i,j])
	elif job in ["original","new","cross","swap-ai"]:
		var offset = 0 if job in ["original","swap-ai"] else 64
		for i in 24:
			for j in range(i+1,24):
				if i/3==j/3 and job in ["cross","swap-ai"]: continue
				if job=="swap-ai":
					pairs.append([i,j,0,-1])
					pairs.append([i,j,-1,0])
				else:
					pairs.append([i+offset,j+offset])
		if job in ["original","new"]:
			for i in range(24,64):
				var r = samples[i][1]
				for d in 3: pairs.append([i,offset+3*((r+1+2*d)%8)+d])
	else:
		return false
	return not pairs.is_empty()


var trace_ids = {}


func play_pair(i,j):
	for layout in 3:
		for terrain in (g.THEMES.size() if g.live_fields else 4):
			for swap in 2:
				for starter in 2:
					if not run_game(i,j,layout,terrain,swap,starter):
						return false
	return true

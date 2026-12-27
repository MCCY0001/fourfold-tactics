extends SceneTree
## Use the live policy for both seats. Fail on a stall, rejected action or
## inaccessible objective, not on an arbitrary win-rate threshold.
const Battle = preload("res://src/core/battle.gd")
const C = Battle.Campaign
const EXPECTED = ["全员过桥","两哨回鼓","粮车抵达","城门大开","","航灯齐明","双镜同明","末船归岸","夺得四枚旗印"]
var games = 0
var orders = 0
var errors = 0


func check(ok, what):
	if not ok:
		printerr("FAIL ",what)
		errors += 1


func sample(page, i):
	var g = Battle.new()
	var seed_id = 9877+i*34
	var starter = i%2
	if page<C.PAGES.size():
		var data = C.PAGES[page]
		check(g.reset(data.decks[0],data.decks[1],seed_id,1,data.realm,[],false,data.cast,[],starter,true),"fixed face-off")
		g.set_objective(C.STORY,page)
	else:
		var a = i%8
		var b = (a+3)%8
		var area = (int(i/2)+5)%8
		check(g.reset(g.DB.ROUTES[a][i%3],g.DB.ROUTES[b][(i+1)%3],seed_id,2,area,[],true,[a,b],[],starter,true),"banner face-off")
		g.set_objective(C.FLAGS,0)
	check(g.confirm_opening(g.opening_discards(0)),"deal")
	var actions = 0
	while g.winner<0 and actions<300:
		var cmd = g.choose()
		if not g.act.callv(cmd):
			check(false,["illegal",page,i,cmd,g.side,g.turn])
			break
		actions += 1
	orders += actions
	games += 1
	check(g.winner>=0,["stall",page,i])
	if g.objective.result == "":
		check(g.winner>=0 and g.heroes[1-g.winner].hp==0,"combat outcome")
	return g


func _init():
	for i in EXPECTED.size():
		var completions = 0
		for j in 24:
			var g = sample(i,j)
			if g.winner==0 and g.objective.result==EXPECTED[i]:
				completions += 1
		check(completions>0,["no objective victory",i])
		print("Scenario ",i+1," objective victories ",completions," / 24")
	print("CHRONICLE_MATCHES_OK ",games," games, ",orders," actions, ERRORS ",errors)
	quit(int(errors>0))

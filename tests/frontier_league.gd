extends SceneTree
## Round robin. Give each list both initiative positions for the same board and deal seed.
const G=preload("res://src/core/battle.gd")
const D=preload("res://data/cards.gd")

func _init():
	var args=OS.get_cmdline_user_args()
	var shard=int(args[0]) if args else 0
	var count=int(args[1]) if args else 1
	var boards=int(args[2]) if args else 1
	# Optional independent sets of deals. Keep the original one-set command
	# reproducible, including its pair order and seed for each map.
	var sets=int(args[3]) if args.size()>3 else 1
	var seed_base=int(args[4]) if args.size()>4 else 872611
	var patterns=args.size()>5 and args[5]=="patterns"
	var pair=0
	var games=0
	for board in boards*sets:
		for a in 24:
			for b in range(a+1,24):
				pair+=1
				if pair%count!=shard:continue
				var seed_no=seed_base+(board/boards)*1000003+((pair-1)%(276*boards)+1)*113
				for start in 2:
					var g=G.new()
					var left=D.ROUTES[a/3][a%3]
					var right=D.ROUTES[b/3][b%3]
					if not g.reset(left,right,seed_no,1,board%8,[],false,[a/3,b/3],[],start,true) or not g.confirm_opening(g.opening_discards(0)):
						printerr("FAIL setup ",a," ",b)
						quit(1)
						return
					var commands=0
					var played={}
					var observer=preload("res://tests/route_signatures.gd").new() if patterns else null
					while g.winner<0 and commands<650:
						var action=g.choose(0)
						if action[0]=="card":
							var k=g.players[g.side].hand[action[1]]
							played[k]=played.get(k,0)+1
						if observer:observer.before(g,action)
						if not g.act.callv(action):
							printerr("FAIL ",[a,b,board,start,g.turn,action,g.players[g.side].hand])
							quit(1)
							return
						if observer:observer.after(g,action)
						commands+=1
					if g.winner<0:
						printerr("FAIL timeout ",[a,b,board,start])
						quit(1)
						return
					games+=1
					var result=[a,b,board,start,g.winner,g.turn,commands,played]
					if observer:result.append(observer.seen)
					print("MATCH ",JSON.stringify(result))
	print("LEAGUE_OK ",games)
	quit()

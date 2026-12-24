extends SceneTree
const G = preload("res://src/core/battle.gd")
const D = preload("res://data/cards.gd")


func _init():
	var size = int(OS.get_cmdline_user_args()[0])
	var n = 0
	var turns = []
	var used = {}
	var wins = {}
	var first = 0
	var fatigue = 0
	var m = G.new()
	for a in range(4, 20):
		wins[a] = 0
	for a in range(4, 20):
		for b in range(a + 1, 20):
			if int(a / 2) == int(b / 2):
				continue
			for theme in 4:
				var number = 1234 + a * 1000 + b * 10 + theme
				for swap in 2:
					var x = a if swap == 0 else b
					var y = b if swap == 0 else a
					var log = []
					var ok = m.reset(
						x,
						y,
						number,
						mini(size, 2),
						theme,
						[],
						size == 3,
						[int((x - 4) / 2), int((y - 4) / 2)]
					)
					while ok and m.winner < 0 and log.size() < 400:
						var cmd = m.choose()
						log.append(cmd)
						if cmd[0] == "card":
							var k = m.players[m.side].hand[cmd[1]]
							used[k] = used.get(k, 0) + 1
						ok = m.act.callv(cmd)
					if not ok or m.winner < 0:
						print("FAIL ", [number, x, y, theme, size], log)
						quit(1)
						return
					wins[x if m.winner == 0 else y] += 1
					n += 1
					first += int(m.winner == 0)
					fatigue += int("疲劳" in m.last)
					turns.append(m.players[0].round)
	turns.sort()
	print("LEAGUE ", JSON.stringify([size, n, first, fatigue, (turns[447] + turns[448]) * .5, wins, used]))
	quit()

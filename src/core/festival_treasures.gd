extends RefCounted
## Generate choices from the visible state in cell order. The journal stores the
## primary cell and the complete choice, never an index into a transient menu.
const DB=preload("res://data/cards.gd")
const DATA=preload("res://data/festival_treasures.gd").DATA
static var ALL=DATA.merged(preload("res://data/festival_hex.gd").RELICS)
var g
var h
var p
var v
var f
var id
var army=[]
var mates=[]
var foes=[]
var buildings=[]
var empty=[]
var ice=[]
var traps=[]
var offers=[]

func _init(game,key):
	g=game
	id=key
	h=g.heroes[0]
	p=g.players[0]
	f=g.festival
	v=f.v
	for z in 81:
		if not g.inside(z):continue
		if z in g.ice and not g.ice[z].s:ice.append(z)
		if z in g.traps and not g.traps[z].s:traps.append(z)
		if clear(z):empty.append(z)
		var a=g.units.get(z)
		if not a:continue
		if a.s:
			if not g.hidden_at(z,0):foes.append(z)
		else:
			mates.append(z)
			if g.V.real(a):army.append(z)
			if a.k in DB.BUILDINGS:buildings.append(z)

func clear(z):
	return g.free_cell(z) and not g.unscouted(z,0) and z not in g.traps

func mobile(z):
	return g.units[z].id not in g.realm.halted

func add(a,b=-1,c=-1,d=-1,e=-1):
	var pair=[a,[b,c,d,e]]
	offers.append(pair)

func ray(z,d,n,open=false):
	var path=[]
	for i in n:
		if not g.inside(z+d) or g.dist(z,z+d)!=1 or z+d in g.obstacles:break
		z+=d
		if open and (not g.free_cell(z) or g.unscouted(z,0)):break
		path.append(z)
	return path

func strike(z):
	var u=g.units[z]
	return not u.exhaust and not u.rest and u.used<g.V.range_limit(g,u) and (u.ap>0 or u.birth<g.turn) and g.weapon(u).atk+u.bonus>0

func line(z,d):
	var row=[]
	for i in 3:
		var n=z+i*d
		if n not in army or not mobile(n) or g.dist(z,n)!=i:break
		row.append(n)
		for delta in ([-1,1] if d==9 else [-9,9]):
			if row.all(func(a):return a+delta in empty and g.dist(a,a+delta)==1):add(z,z+delta,n)

func knife(z,horizontal):
	var n=g.units[z].shadow
	var result=[]
	for horizontal_first in [horizontal,not horizontal]:
		var delta=(z%9-n%9) if horizontal_first else (z/9-n/9)
		var step=signi(delta)*(1 if horizontal_first else 9)
		for j in absi(delta):
			n+=step
			if n in g.obstacles or not g.inside(n) or n in buildings or (n in foes and g.units[n].k in DB.BUILDINGS):return result
			result.append(n)
			if result.size()==4:return result
	return result

func trail(path,n):
	add(path[0],path.back(),path)
	if path.size()<n:
		for a in g.adj(path.back()):
			if a not in path and g.inside(a) and a not in g.obstacles and a not in ice:trail(path+[a],n)

func plans():
	var b=h.z
	var allies=mates.filter(func(z):return z not in buildings)
	var near=empty.filter(func(z):return g.dist(b,z)==1)
	var dirs=[-9,-1,1,9]
	match id:
		"casket","reverse","chalice":
			if id!="casket" or g.Hex.count(g):
				for z in foes:
					if g.dist(z,b)<=3 and (id!="reverse" or g.units[z].k in DB.ARMY):add(z)
		"censer":
			for key in g.Hex.options(g):add(b,-1,key)
		"lion":
			for z in army:
				line(z,1)
				line(z,9)
		"vow":
			for z in allies:
				if g.units[z].shield and strike(z):
					for a in g.V.enemies(g,g.units[z]):add(z,a)
		"marshal":
			for z in army:
				if g.formed(g.units[z]):add(z)
		"gear":
			for z in mates:
				if (z in buildings or g.units[z].k in g.MACHINES) and strike(z):
					for pivot in [z]+buildings.filter(func(a):return a!=z):
						for n in g.V.enemies(g,g.units[z],pivot):add(z,n,pivot)
		"kiln":
			for z in buildings:
				if not g.units[z].get("temporary",false):
					if p.energy<10:add(z,-1,0)
					add(z,-1,1)
		"rivet":
			for z in mates:
				var a=g.units[z]
				if g.V.machine(g,a) and a.hp<g.maxhp(a):
					add(z)
					if a.hp+3>=g.maxhp(a) and mobile(z):
						for n in army:
							if g.dist(z,n)==1 and mobile(n) and g.units[n].k in g.MACHINES:add(z,n)
		"fang":
			for z in empty:
				if g.dist(z,b)<=2 or traps.any(func(a):return g.dist(z,a)==1):
					add(z)
					for t in traps:
						if g.dist(t,z)<=2:
							for n in g.adj(z):
								if n in empty:add(z,n,t)
		"lure":
			for z in empty+traps:
				if g.dist(z,b)>3 or z in g.units:continue
				if z in empty:add(z)
				for n in foes:
					if g.units[n].k not in DB.ARMY or g.dist(z,n)>2 or not g.can_push(z,n):continue
					var to=n+(z-n)/g.dist(n,z)
					if g.free_cell(to) and not g.unscouted(to,0):add(z,n,to)
		"arrow":
			for z in foes:
				if g.units[z].mark<g.turn:add(z)
				else:
					for n in foes:
						if g.dist(n,z)<=2 and g.units[n].mark<g.turn:add(z,n)
		"coal":
			for i in range(1,mini(4,f.charges.coal)+1):
				if h.hp<g.maxhp(h):add(b,-1,i)
				for z in army:
					if strike(z):add(z,-1,i)
		"pact","ember":
			for z in army:
				if g.dist(z,b)>3:continue
				if id=="pact":
					add(z)
					if mobile(b):add(z,b)
				elif 59 in p.hand or 64 in p.hand or foes.any(func(n):return g.dist(n,z)==1 and g.units[n].k not in DB.BUILDINGS):add(z)
		"clan","rail":
			for z in (army if id=="clan" else buildings):
				if not mobile(z) or g.units[z].k in g.FLY:continue
				for d in dirs:
					for n in ray(z,d,3 if id=="clan" else 2,true):
						add(z,n)
						if id=="rail":
							for t in army:
								if g.dist(t,z)==1 and mobile(t) and not g.can_push(t,z+d) and ray(t,d,g.dist(n,z),true).size()==g.dist(n,z):add(z,n,t)
						elif n+d in foes and g.units[n+d].k in DB.ARMY and g.dist(n,n+d)==1 and g.push_pos(n,n+d)>=0:add(z,n,n+d)
		"howl":
			for z in army:
				var a=g.units[z]
				if a.hp>=g.maxhp(a) or not strike(z) or g.weapon(a).r!=1:continue
				for n in army:
					if g.dist(z,n)>2 or not mobile(z) or not mobile(n) or g.weapon(g.units[n]).r!=1:continue
					for t in g.V.enemies(g,a,n):
						if g.dist(t,n)==1:add(z,t,n)
		"charge":
			for z in army:
				if g.dist(z,b)<3:continue
				if mobile(z):
					for n in near:add(z,n)
				for a in army:
					if mobile(a) and g.dist(a,b)==1:
						for n in g.adj(z):
							if n in empty:add(z,n,a)
		"glass","veil","crescent":
			if id=="veil" and mobile(b):
				for n in near:add(b,n)
			for z in allies:
				var a=g.units[z]
				if a.shade_end<g.turn or a.shadow not in empty:continue
				if id=="glass" and mobile(z):add(z,a.shadow)
				if id=="veil":
					for n in army:
						if n!=z and mobile(n) and g.dist(n,a.shadow)<=3:add(z,n,a.shadow)
				if id=="crescent":
					var paths=[]
					for mode in [1,0]:
						var path=knife(z,mode)
						if path in paths or not path.any(func(n):return n in foes):continue
						paths.append(path)
						var first=path.filter(func(n):return n in foes and g.units[n].k in DB.ARMY)
						var sides=[]
						if first:
							var n=first[0]
							var step=n-(path[path.find(n)-1] if path.find(n)>0 else a.shadow)
							for delta in ([-1,1] if absi(step)==9 else [-9,9]):
								if n+delta in empty and g.dist(n,n+delta)==1:sides.append(n+delta)
						for n in (sides if sides else [-1]):add(z,n,path,first[0] if first else -1)
		"wake":
			for i in range(1,mini(10-p.energy,f.charges.wake)+1):add(b,-1,i)
			for z in 81:
				if g.inside(z) and z not in g.obstacles and z not in ice and allies.any(func(n):return (n==b or g.C[g.units[n].k].race==6) and g.dist(n,z)==1):trail([z],f.charges.wake)
		"wing","scale","sleet","grove":
			for z in 81:
				if not g.inside(z) or z in g.obstacles:continue
				if id=="scale":
					if z not in ice:continue
				elif g.dist(z,b)>3:continue
				if id=="wing" and z not in ice and z not in empty:continue
				if id=="grove":
					add(z)
					continue
				if id=="sleet":add(z)
				for d in dirs:
					var path=ray(z,d,3)
					if id=="wing":
						if path.any(func(n):return n in foes and g.units[n].k not in DB.BUILDINGS and g.push_pos(z,n)>=0):add(z,path[0],path)
					elif id=="scale":
						var cells=[z]
						for n in path:
							if n not in ice or cells.size()==3:break
							cells.append(n)
						var last=cells.back()+d
						if last not in empty or g.dist(last,cells.back())!=1:last=-1
						if last>=0 or cells.any(func(n):return n in foes and g.units[n].k in DB.ARMY):add(z,z+d,cells,last)
					elif path:
						add(z,path[0],[z]+path)
						if z in allies and mobile(z) and g.units[z].k not in g.FLY:
							for n in ray(z,d,3,true):add(z,n,[z]+path,n)
		"ghost":
			for z in near:
				for k in v.get("graves",[]):add(z,-1,k)
		"ferry":
			for z in allies:
				if not g.units[z].phantom or not mobile(z):continue
				for n in army:
					if mobile(n) and g.dist(z,n)<=3:
						add(z,n)
						if g.due(g.units[z]):add(z,n,1)
		"chime":
			for z in mates:
				if not g.units[z].soul:continue
				for n in foes:
					if g.dist(z,n)<=3 and g.units[n].k not in DB.BUILDINGS:add(z,n)
		"banner":
			for z in army:
				var u=g.units[z]
				if u.birth!=g.turn or not u.has("printed") or not mobile(z):continue
				for n in army:
					if n==z or g.dist(z,n)>2:continue
					for dest in g.adj(n):
						if dest not in empty:continue
						add(z,dest,n)
						if mobile(n):
							for t in g.adj(n):
								if t!=dest and (t in empty or t==z):add(z,dest,n,t)
		"anchor","scroll":
			for z in army:
				if g.dist(z,b)>3:continue
				if id=="anchor" and h.armor>=2:add(z)
				if id=="scroll" and p.hand.size()<g.HAND_LIMIT and g.units[z].has("printed") and not g.units[z].printed.has("recalled"):add(z)
		"salve":
			if h.hp<g.maxhp(h):add(b,-1,2)
			var hurt=army.filter(func(z):return g.dist(b,z)<=3 and g.units[z].hp<g.maxhp(g.units[z]))
			for z in hurt:
				add(z,-1,4)
				for n in hurt:
					if g.dist(n,z)==1:
						for i in [1,2,3]:add(z,n,i)
		"lens","dust","torchpot","beat":
			for z in foes:
				var a=g.units[z]
				if id=="lens" and a.mark>=g.turn:add(z)
				if id=="dust" and a.shield:
					var receivers=mates.filter(func(n):return not g.units[n].shield and g.dist(z,n)<=2)
					for n in (receivers if receivers else [-1]):add(z,n)
				if id=="torchpot" and z in foes and a.k in DB.BUILDINGS and g.dist(b,z)<=4:
					add(z)
					add(z,-1,1)
				if id=="beat" and a.k in DB.ARMY and a.hp<g.maxhp(a):
					for n in army:
						if not strike(n) or g.dist(n,z)>2 or g.weapon(g.units[n]).r!=1:continue
						for t in [n]+g.adj(n):
							if (t==n or (t in empty and mobile(n))) and g.dist(t,z)==1 and z in g.V.enemies(g,g.units[n],t):add(z,n,t)
		"stone":
			for z in empty:
				if g.dist(z,b)<=2:add(z)
			for z in foes:
				if g.units[z].k in DB.ARMY and g.dist(z,b)<=2:
					for n in g.adj(z):
						if n in empty:add(z,n)
		"oil":
			if h.w>=0 and h.dur>0 and not h.get("copy",false) and g.C[h.w].dur>0:
				if h.dur<g.C[h.w].dur+int(h.get("tempered",false)):add(b)
				for z in army:
					if g.dist(z,b)!=1 or not strike(z) or not g.units[z].ap:continue
					var temp=g.units[z].duplicate()
					temp.w=h.w
					for n in g.V.enemies(g,temp):add(z,n)
		"sand":
			for z in allies:
				var home=g.units[z].get("home",[])
				if home and home[0]==g.turn and home[1] in empty and mobile(z):add(z,home[1])
		"rope":
			for z in army:
				if not mobile(z) or g.dist(z,b) not in [2,3]:continue
				for n in near:add(z,n)
				for t in g.adj(z):
					if (t in buildings or (t in foes and g.units[t].k in DB.BUILDINGS)) and 2*t-z in empty and g.dist(t,2*t-z)==1:add(z,2*t-z,t)
		"plume":
			for i in p.tags.size():
				if p.tags[i].get("id",0)<=0:continue
				for j in 4:
					var category=[DB.ARMY,DB.SPELLS,DB.WEAPONS,DB.BUILDINGS][j]
					if p.pile.any(func(k):return k in category):add(b,-1,i,j)
		"cinder":
			for z in empty:
				if g.dist(z,b)<=3:add(z)
		"bell":
			for n in near:add(n)
			for z in allies:
				if not g.units[z].phantom:continue
				for n in army:
					if mobile(n) and g.units[n].hp<g.maxhp(g.units[n]):add(z,n)
		"castle":
			for z in army:
				if g.dist(z,b)>2:continue
				for n in [b,z]:
					var receiver=z+b-n
					if g.units[receiver].shield:continue
					if g.units[n].shield:add(n,receiver)
					if g.units[n].armor>=2:add(n,receiver,1)
		"moon":
			for z in allies:
				if not mobile(z) or g.dist(b,z)>2:continue
				for n in empty:
					if g.dist(z,n)>2:continue
					add(z,n)
					for gate in [z,n]:
						if g.terrain==g.Realm.MIRROR and gate in g.realm.cells and 0 not in g.realm.used:
							var exit=g.realm.exit_at(g.terrain,gate)
							if exit in empty:add(z,n,exit,1)
						if 0 not in v.sides and gate in [g.V.at(g,"in"),g.V.at(g,"out")]:
							var exit=g.V.at(g,"in")+g.V.at(g,"out")-gate
							if exit in empty:add(z,n,exit,2)
	return offers

func move(z,n,warp=false):
	if not g.units.has(z) or not g.free_cell(n):return
	var u=g.units[z]
	if u.id in g.realm.halted:return
	g.move_to(u,n,[n],false,not warp)
	if warp:
		for event in g.events:
			if event.t=="walk" and event.id==u.id:event.blink=true

func blast(z,n):
	for cell in g.adj(z):
		if cell in foes and g.units.has(cell) and g.units[cell].k in DB.ARMY:g.hit(cell,n)

func fire(a,z,muzzle=-1,over=false):
	var ap=a.ap
	a.ap+=1
	if muzzle>=0:a.muzzle=muzzle
	a.revealed=true
	g.begin_action(a)
	v.instant=true
	g.fight(a,g.units[z],over)
	v.erase("instant")
	a.erase("muzzle")
	a.ap=ap

func drive(u,dest,carrier=-1):
	var delta=(dest-u.z)/g.dist(u.z,dest)
	while u.z!=dest and u.hp>0 and g.winner<0 and mobile(u.z):
		var next=u.z+delta
		if not g.free_cell(next) or (carrier>=0 and (carrier not in g.units or not mobile(carrier) or not g.free_cell(carrier+delta))):return
		var stop=next in g.traps or (next in g.ice and g.ice[next].s!=0)
		move(u.z,next)
		if carrier>=0:
			stop=stop or carrier+delta in g.traps or (carrier+delta in g.ice and g.ice[carrier+delta].s!=0)
			move(carrier,carrier+delta)
			carrier+=delta
		if stop or u.z!=next:return

func use(z,choice):
	var n=choice[0]
	var c=choice[1]
	var d=choice[2]
	var u=g.units.get(z)
	var w=g.units.get(n)
	var cost=g.V.relic_price(g,id)
	if cost==0 and ALL[id][4]>0:g.V.fire(g,"attune",true)
	p.energy-=cost
	f.uses[id]-=1
	f.next_use[id]=p.round+ALL[id][3]
	g.Festival.note(g,0,"发动 · "+ALL[id][0],id)
	if "toll" in f.curses and not f.has("toll"):
		f.toll=true
		if g.Hex.active(g):g.Hex.hurt(g,1,"toll",true)
		else:g.hit(h.z,1,true,"荆冠")
	if id in ["ember","cinder"]:g.hit(h.z,2,true,"血契")
	match id:
		"casket":
			if g.Hex.count(g)>=3:u.slow+=1
			g.hit(z,mini(5,g.Hex.count(g)),false,"万咒之匣")
		"reverse":v.hex.redirect=u.id
		"chalice":
			var amount=f.charges.chalice
			f.charges.chalice=0
			g.hit(z,amount,false,"猩红圣杯")
		"censer":g.Hex.suppress(g,c,g.turn+2)
		"lion":
			var line=[u]
			if c!=z:
				for t in ray(z,9 if z%9==c%9 else 1,g.dist(z,c)):line.append(g.units[t])
			for a in line:move(a.z,a.z+n-z)
			var targets=line.filter(func(a):return a.hp>0 and g.formed(a) and not a.shield)
			g.V.offer(g,id,"shield",null,targets.map(func(a):return a.z),"为列阵友兵赐盾")
		"vow":
			u.shield=false
			g.V.broken(g,u)
			fire(u,n)
			if w.hp<=0 and u.hp>0:g.V.offer(g,id,"shield",null,g.V.near(g,u.z).filter(func(a):return g.V.friend(a) and not a.shield).map(func(a):return a.z),"传递圣盾")
		"marshal":u.sealed=g.turn
		"gear":
			f.charges.gear-=3
			u.borrow=g.turn
			fire(u,n,c,true)
		"kiln":
			g.hit(z,u.hp,true,"拆除")
			if c:v.site=[g.turn,z]
			else:p.energy=mini(10,p.energy+2)
		"rivet":
			g.heal(u,3)
			if w and u.hp==g.maxhp(u):g.V.Answers.swap(g,u,w)
		"fang":
			var a=g.spawn(149,0,z)
			a.hp=2
			a.ap=2
			a.spirit=true
			g.events.append({"t":"card","k":149,"z":z,"id":a.id})
			if n>=0:
				g.traps[n]=g.traps[c]
				g.traps.erase(c)
		"lure":
			if z not in g.traps:g.traps[z]={"s":0,"k":14}
			if w:g.move_to(w,c,[c],true)
		"arrow":
			if w:v.arrow=[g.turn,u.id,w.id]
			else:u.mark=g.turn+2
		"coal":
			f.charges.coal-=c
			if u==h:g.heal(h,c)
			else:u.cup=[g.turn,c]
		"pact":
			var amount=mini(3,u.hp)
			g.hit(z,u.hp,true,"献祭")
			if n>=0 and g.free_cell(z):move(h.z,z,true)
			else:blast(z,amount)
		"ember":
			v.caster=[g.turn,u.id]
			for t in g.adj(z):
				if t in foes and g.units.has(t) and g.units[t].k not in DB.BUILDINGS:g.hit(t,2)
		"clan","rail":
			drive(u,n,c if id=="rail" else -1)
			if id=="clan" and c in g.units and u.hp>0 and u.z==n and mobile(n):
				g.push(g.units[c],n)
				if g.free_cell(c):move(n,c)
		"howl":
			if c!=z:g.V.Answers.swap(g,u,g.units[c])
			if u.hp>0 and n in g.V.enemies(g,u):fire(u,n)
		"charge":move(z if c<0 else c,n,true)
		"glass":
			move(z,n)
			u.shadow=z
			g.V.second(g,u)
		"veil":
			if c<0:
				move(z,n)
				h.shadow=z
				h.shade_end=g.turn+2
				h.returning=g.RETURN_NOW|g.RETURN_NEXT
			else:
				consume(u)
				move(n,c,true)
		"crescent":
			consume(u)
			for cell in c:
				if cell in foes and cell in g.units:g.hit(cell,2)
			if n>=0 and d in g.units and g.free_cell(n):g.push(g.units[d],2*d-n)
		"wake":
			if c is Array:
				for cell in c:g.freeze_ground(cell,0)
				f.charges.wake-=c.size()
			else:
				p.energy+=c
				f.charges.wake-=c
				v.refund+=c
		"wing":
			v.gust=[]
			var path=c.duplicate()
			path.reverse()
			for cell in path:
				var a=g.units.get(cell)
				if not a or cell not in foes or a.id in v.gust:continue
				g.push(a,z)
				if a.z!=cell:g.freeze_ground(cell,0)
			v.erase("gust")
		"scale":
			for cell in c:
				g.ice.erase(cell)
				if cell in foes and cell in g.units and g.units[cell].k in DB.ARMY:g.hit(cell,2)
			if d>=0 and g.free_cell(d):wall(d)
		"ghost":g.V.summon(g,z,c)
		"ferry":
			g.V.Answers.swap(g,u,w)
			if c==1:g.extend_phantom(u)
		"chime":
			u.soul=false
			g.V.soul(g,u)
			if w.curse<g.turn:g.apply_curse(w,2)
			else:
				var amount=w.curse_damage
				w.curse_damage=0
				w.curse=-1
				g.hit(n,amount,false,"怨咒")
		"banner":
			move(z,n)
			if d>=0:move(c,d)
		"anchor":
			g.Festival.spend_armor(h,2)
			v.bearer=[g.turn+2,u.id]
		"scroll":
			var tag=u.printed.duplicate(true)
			tag.recalled=[g.maxhp(u)-u.hp,g.turn,u.used]
			g.units.erase(z)
			p.tags.append(tag)
			p.hand.append(tag.k)
		"salve":
			g.heal(u,c)
			if w:g.heal(w,4-c)
		"lens":
			u.mark=-1
			g.V.mark(g,u)
			g.V.field(g,"lens",z,g.turn)
		"stone":
			if u:g.push(u,2*z-n)
			if g.free_cell(z):wall(z)
		"oil":
			if not w:h.dur=mini(g.C[h.w].dur+int(h.get("tempered",false)),h.dur+2)
			else:
				h.dur-=1
				if not h.dur:h.w=-1
				g.begin_action(u)
				g.fight(u,w,false)
		"sand","rope":move(z,n)
		"dust":
			u.shield=false
			if w:w.shield=true
			else:g.V.field(g,"dust",z,g.turn+2)
		"plume":
			var types=[DB.ARMY,DB.SPELLS,DB.WEAPONS,DB.BUILDINGS][d]
			for i in range(p.pile.size()-1,-1,-1):
				if p.pile[i] in types:
					p.hand.append(p.pile.pop_at(i))
					p.tags.append(p.stock.pop_at(i))
					p.pile.push_front(p.hand.pop_at(c))
					p.stock.push_front(p.tags.pop_at(c))
					break
		"torchpot":
			if c==1:u.detonate=g.turn+2
			else:g.hit(z,4)
		"grove":
			v.scout=[g.turn,[z]+g.adj(z)]
			var revealed=v.scout[1].filter(func(t):return t in g.units and g.units[t].s==1)
			g.V.offer(g,id,"mark",null,revealed,"标记侦察目标")
			for a in army:
				if g.weapon(g.units[a]).r>1:g.V.offer(g,id,"move",g.units[a],v.scout[1].filter(func(t):return t in g.grass and g.free_cell(t)),"进入草丛")
		"sleet":
			for t in (c if c is Array else [z]+g.adj(z)):g.freeze_ground(t,0)
			if d>=0:drive(u,d)
		"cinder":g.V.field(g,id,z,g.turn+2)
		"bell":
			if w:
				g.hit(z,u.hp,true,"消散")
				move(n,z)
				g.heal(w,3)
			else:g.V.field(g,id,z,g.turn+2)
		"castle":
			if c==1:g.Festival.spend_armor(u,2)
			else:u.shield=false
			w.shield=true
		"beat":
			if n!=c:move(n,c)
			if w.hp>0 and z in g.V.enemies(g,w):
				fire(w,z)
				if u.hp>0 and w.hp>0 and g.weapon(u).r==1 and w.z in g.V.enemies(g,u):
					var used=u.used
					g.side=1
					fire(u,w.z)
					g.side=0
					u.used=used
		"moon":
			if d==1:g.realm.used[0]=true
			if d==2:v.sides.append(0)
			move(z,c if d>0 else n,true)
	g.V.relic(g,id)
	p.cap=maxi(p.cap,p.energy)
	g.last="发动 · "+ALL[id][0]
	return true

func consume(a):
	a.shade_end=-1
	a.returning=0
	g.V.second(g,a)

func wall(z):
	var a=g.spawn(11,0,z)
	a.temporary=true
	g.events.append({"t":"card","id":a.id,"z":z,"k":11})

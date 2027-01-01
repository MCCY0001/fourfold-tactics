extends RefCounted
const Data=preload("res://data/festival_hex.gd")
const D=preload("res://data/cards.gd")

static func install(g,cfg):
	var v=g.festival.v
	v.hex={"terms":cfg.get("terms",{}).duplicate(),"purged":cfg.get("purged",0),"trigger":{},"suppressed":{},"count":0,"damage":0,"turn":-1,"all":g.festival.curses.duplicate(),"blood":0}
	if "chalice" in g.festival.slots:g.festival.charges.chalice=0
	var n=Data.count(g.festival.curses)
	if n and g.V.fire(g,"favor",true):g.heroes[0].armor+=mini(n,4)
	for key in ["rust","snare","forget","ban","seal"]:
		if key=="rust" and cfg.get("armor",0)<=0:continue
		if key in g.festival.curses and (key!="seal" or g.festival.slots.size()==3):trigger(g,key,true)

static func active(g):
	return g.festival.get("v",{}).has("hex")

static func has(g,id):
	return active(g) and id in g.festival.curses

static func count(g):
	return Data.count(g.festival.v.hex.all) if active(g) else 0

static func options(g):
	return g.festival.curses.filter(func(key):return Data.permanent(key) and key not in ["levy","sorrow","debt"])

static func suppress(g,id,until):
	var v=g.festival.v.hex
	v.suppressed[id]=until
	g.festival.curses.erase(id)
	if id=="scar":g.festival.signs.erase("oath")

static func expire(g):
	var v=g.festival.v.hex
	for id in v.suppressed.keys():
		if v.suppressed[id]<=g.turn:
			v.suppressed.erase(id)
			if id=="scar" and "oath" not in g.festival.signs:g.festival.signs.append("oath")
	g.festival.curses=v.all.filter(func(id):return id not in v.suppressed)

static func ready(g,id,once=false):
	if not has(g,id):return false
	var v=g.festival.v.hex
	return id not in v.trigger or (not once and v.trigger[id]!=g.round_number())

static func trigger(g,id,once=false):
	if not ready(g,id,once):return false
	var v=g.festival.v.hex
	v.trigger[id]=g.round_number()
	v.turn=g.turn
	g.Festival.note(g,0,g.Festival.F.CURSES[id].get_slice(" · ",0),id)
	if g.V.fire(g,"transfer"):v.slow=true
	lineage(g,"curse")
	for a in g.units.values():
		if a.s or a.get("rite",-1)!=5 or a.get("pulse",-1)==g.turn:continue
		a.pulse=g.turn
		for w in g.V.near(g,a.z):
			if w.s:g.hit(w.z,1,false,"咒纹法阵")
	return true

static func hurt(g,n,id,once=false):
	if not trigger(g,id,once):return
	var v=g.festival.v.hex
	var h=g.heroes[0]
	if v.has("redirect"):
		var u=g.V.find(g,v.redirect)
		if u and u.hp>0:
			var amount=mini(3,n)
			v.erase("redirect")
			g.hit(u.z,amount,true,"逆命铜镜")
			n-=amount
	if n<=0 or h.hp<=0 or g.winner>=0:return
	var before=h.hp
	g.hit(h.z,n,true,"代价·"+g.Festival.F.CURSES[id].get_slice(" · ",0))
	n=before-maxi(0,h.hp)
	if n<=0 or g.winner>=0:return
	if g.Festival.Relics.equipped(g.festival,"chalice"):g.festival.charges.chalice=mini(6,g.festival.charges.chalice+n)
	lineage(g,"lost")
	if g.V.fire(g,"redsong"):
		# Rage is included in attack power. Track only the increase for the curse feat.
		v.blood=maxi(v.blood,2-h.rage)
		h.rage=maxi(h.rage,2)
	if g.V.fire(g,"redguard"):h.armor+=mini(3,n)
	if g.V.fire(g,"convert"):g.players[0].energy=mini(10,g.players[0].energy+1)
	if g.V.fire(g,"revive"):v.revive=true
	if g.V.ready(g,"hexmark"):
		var list=g.units.values().filter(func(a):return a.s and not g.concealed(a))
		list.sort_custom(func(a,b):return [g.dist(h.z,a.z),a.z]<[g.dist(h.z,b.z),b.z])
		if list and g.V.fire(g,"hexmark"):list[0].mark=g.turn+2

static func begin(g):
	if g.side:return
	var p=g.players[0]
	var v=g.festival.v.hex
	v.count=0
	if p.round==2 and trigger(g,"spent",true):p.energy=maxi(0,p.energy-1)
	if p.round==1:
		for key in ["dusk","weight","silence"]:trigger(g,key,true)

static func finish(g):
	if not g.side:
		g.festival.v.hex.erase("leech")
		if not g.heroes[0].used:hurt(g,1,"backbeat")
		g.festival.v.hex.erase("redirect")
	expire(g)

static func cost(g,tag,base):
	if not active(g):return base
	var v=g.festival.v.hex
	var mod_id=tag.get("mod",0)
	if tag.has("rite"):base=Data.CARDS[tag.rite][2]
	if mod_id==18 or (mod_id==20 and v.turn==g.turn) or (mod_id==22 and v.purged):base-=1
	if v.count==2 and has(g,"fetters"):base+=1
	if tag.k in D.BUILDINGS and ready(g,"overheat"):base+=1
	return maxi(0,base)

static func etched(g,tag):
	return tag.get("mod",0)>0 and g.festival.v.hex.terms.get("erosion",tag.id)==tag.id

static func card_price(g,tag):
	if not active(g):return 0
	return int(tag.get("mod",0)==18)+2*int(tag.get("rite",-1)==3)+int(tag.get("mod",0)>0 and etched(g,tag) and ready(g,"erosion",true))

static func skill_price(g):
	return 2*int(ready(g,"thirst",true))+int(ready(g,"offering"))

static func play(g,tag):
	var v=g.festival.v.hex
	var p=g.players[0]
	var k=tag.k
	var mod_id=tag.mod
	v.count+=1
	if v.count==3:trigger(g,"fetters")
	if k in D.BUILDINGS:trigger(g,"overheat")
	if etched(g,tag):hurt(g,1,"erosion",true)
	if mod_id==18:g.hit(g.heroes[0].z,1,true,"血铸")
	var can_proc="burden" not in g.festival.curses or g.festival.has("burden")
	if mod_id==19 and count(g) and can_proc:g.heroes[0].armor+=2
	if mod_id==23 and can_proc and g.heroes[0].hp>2 and not v.has("echo"+str(tag.id)):
		v["echo"+str(tag.id)]=true
		g.hit(g.heroes[0].z,2,true,"禁忌回响")
		g.V.stash(g,{"k":k,"echo":true})
	if k in D.SPELLS:hurt(g,1,"abyss",true)
	var kind=0 if k in D.ARMY else 1 if k in D.SPELLS else 2 if k in D.WEAPONS else 3
	if count(g)>=4 and v.has("type") and v.type!=kind and g.V.fire(g,"crown"):p.energy=mini(10,p.energy+1)
	v.type=kind
	if not p.energy:hurt(g,2,"hunger",true)

static func entered(g,u):
	if not u or u.hp<=0 or u.s or not g.V.real(u):return
	lineage(g,"deploy",u)
	if count(g)>=3 and g.V.fire(g,"walker",true):
		u.ap+=1
		u.shield=true
	if not g.V.near(g,u.z).any(func(a):return a.s==0) and trigger(g,"alone"):g.hit(u.z,1,false,"孤立无援")

static func after(g,shields):
	if not active(g):return
	if ready(g,"fracture",true):
		for u in g.units.values():
			if u.s==0 and u.shield and u.id not in shields and trigger(g,"fracture",true):
				u.shield=false
				u.armor+=2
				break

static func walk(g,u,path):
	if not active(g) or u.s or u.hp<=0:return
	if u.k==12 and path.size()>2:hurt(g,1,"tracks")
	if u.z in g.grass and trigger(g,"thorns"):g.hit(u.z,1,false,"荆棘密林")
	if u.k in D.ARMY and u.k not in g.FLY:trigger(g,"permafrost")
	if trigger(g,"lost",true):u.ap=maxi(0,u.ap-1)

static func strike(g,u,w,spent):
	if not active(g):return 0
	var v=g.festival.v.hex
	if u.s:
		if g.V.friend(w) and not w.get("isolated",false) and has(g,"solitary") and not g.V.near(g,w.z).any(func(a):return not a.s):
			if spent:
				w.isolated=true
				trigger(g,"solitary")
			return 1
		return 0
	if spent and u.k==12:
		v.damage+=v.blood
		v.blood=0
	var n=0
	if g.dist(u.z,w.z)==1 and g.V.friend(g.units.get(2*w.z-u.z)) and count(g) and g.V.ready(g,"breakpin"):
		if spent:g.V.fire(g,"breakpin")
		n+=mini(count(g),3)
	if spent:v.damage+=n
	return n

static func targets(g,tag):
	match tag.rite:
		0:return g.units.keys().filter(func(z):return g.units[z].s and g.dist(g.heroes[0].z,z)<=2 and not g.concealed(g.units[z]))
		3:return [g.heroes[0].z] if g.heroes[0].hp>2 else []
		4:return [g.heroes[0].z] if options(g) else []
		7:return g.units.keys().filter(func(z):return g.V.friend(g.units[z]))
	return g.targets(tag.k,0)

static func draw(g):
	var p=g.players[0]
	var n=p.hand.size()
	g.draw_card(0)
	if p.hand.size()>n:hurt(g,1,"greed",true)

static func cast(g,tag,z):
	var v=g.festival.v.hex
	var u=g.units.get(z)
	var h=g.heroes[0]
	var row=Data.CARDS[tag.rite]
	g.last=row[1]
	g.Festival.note(g,0,g.last)
	if "burden" in g.festival.curses and not g.festival.has("burden"):
		g.festival.burden=true
		trigger(g,"burden",true)
	if tag.k in D.SPELLS:g.events.append({"t":"effect","k":tag.k,"z":z})
	match tag.rite:
		0:g.hit(z,2+mini(3,count(g)),false,row[1])
		3:
			g.hit(h.z,2,true,row[1])
			draw(g)
			if g.winner<0:draw(g)
		4:g.V.offer(g,"rite","suppress",null,range(options(g).size()),"压制代价",options(g))
		7:
			var n=mini(5,u.hp)
			g.hit(z,u.hp,true,"献祭")
			g.heal(h,n)
		_:
			var shield=g.V.prepare(g,tag.k,z,tag)
			var a=g.spawn(tag.k,0,z)
			a.rite=tag.rite
			a.hp=3 if tag.rite==2 else 5
			a.extra_hp=a.hp-g.C[a.k].hp
			a.rite_power=3 if tag.rite==6 else 2
			if tag.rite==1:a.armor=mini(3,count(g))
			if tag.rite==6 and v.purged:a.shield=true
			g.V.enter(g,a,tag,shield)
			entered(g,a)
			g.events.append({"t":"card","id":a.id,"k":a.k,"z":z})
			if tag.rite==2 and count(g):draw(g)

static func lineage(g,kind,u=null):
	if not active(g):return
	var v=g.festival.v.hex
	var race=v.terms.get("legacy",-1)
	if race<0 or g.side!=0 or g.winner>=0 or v.get("oath_turn",-1)==g.turn:return
	match kind:
		"lost":
			if race not in [1,3,4]:return
			v.oath_turn=g.turn
			if race==1:
				for a in g.V.near(g,g.heroes[0].z):
					if not a.s and a.k in g.MACHINES:a.armor+=1
			elif race==3:v.leech=true
			else:
				for a in g.units.values():
					if g.V.friend(a) and a.hp<g.maxhp(a):a.rage=2
		"curse":
			if race not in [2,6,7]:return
			v.oath_turn=g.turn
			if race==7:
				for a in g.units.values():
					if not a.s and a.k in [83,84,87,113,114,206] and not a.soul:
						a.soul=true
						g.Festival.note(g,0,"禁忌传承 · 余魂")
						return
			var list=g.units.values().filter(func(a):return a.s and a.k not in D.BUILDINGS and not g.concealed(a))
			var z=g.heroes[0].z
			list.sort_custom(func(a,b):return [g.dist(z,a.z),a.z]<[g.dist(z,b.z),b.z])
			if not list:return
			if race==2:list[0].mark=g.turn+2
			elif race==6:g.freeze_ground(list[0].z,0)
			else:g.apply_curse(list[0],1)
		"return":
			if race!=5 or not count(g):return
			v.oath_turn=g.turn
			for a in g.V.near(g,u):
				if a.s:g.hit(a.z,1,false,"禁忌传承")
		"deploy":
			if race!=0 or v.has("sworn") or not v.purged or not g.formed(u):return
			v.sworn=true
			u.shield=true
	g.Festival.note(g,0,"禁忌传承")

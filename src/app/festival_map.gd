extends RefCounted
## Row 0 is the start. Odd rows are fights, even rows are stops.
## links[y][x] lists the columns reachable in row y+1. Only path grows.
const LIMITS={3:[1,1,1],5:[1,2,1],8:[2,3,2]}

static func fights(length,index):
	# Reserve the host for the final. Seven other realms are available.
	return 1 if index==length-1 else mini(2,7-index)

static func shuffle(rng,items):
	for i in range(items.size()-1,0,-1):
		var j=rng.randi_range(0,i)
		var tmp=items[i]
		items[i]=items[j]
		items[j]=tmp

# Choose a complete layout, so an unlucky first choice cannot force adjacent
# camps. A nearly finished legacy edition may have fewer open rows than stops.
static func distribute(rng,slots,left,previous):
	var best=[]
	var low=100
	for mask in (1<<slots.size()):
		var chosen=[]
		var cost=0
		for j in slots.size():
			if mask & (1<<j):
				var y=slots[j]
				if y-1 in previous or y-1 in chosen:cost+=1
				chosen.append(y)
		if chosen.size()!=clampi(left,0,slots.size()) or cost>low:continue
		if cost<low:
			low=cost
			best.clear()
		best.append(chosen)
	return best[rng.randi_range(0,best.size()-1)]

static func facilities(r,rng,past):
	var limits=LIMITS[r.length]
	var slots=range(past.size()+1,r.length)
	var counts={"camp":rng.randi_range(limits[0],limits[1]),"market":limits[2]}
	var result={}
	for id in counts:
		var used=past.keys().filter(func(y):return past[y]==id)
		var chosen=distribute(rng,slots,counts[id]-used.size(),used)
		for y in chosen:
			result[y]=id
			slots.erase(y)
	return result

static func incoming(rng,width,stops):
	var n=stops.size()
	if width==1:return [range(n)]
	if n==1:return [[0],[0]]
	if n==4:return [[0,1],[2,3]]
	if n==3:return [[0,1],[1,2]]
	# One shared destination and one exclusive destination.
	var shared=rng.randi_range(0,1)
	if "trial" in stops:shared=1-stops.find("trial")
	return [[0],[0,1]] if shared==0 else [[0,1],[1]]

static func outgoing(rng,stops,width):
	var edges=[]
	for j in stops.size():
		var side=2*j+1-stops.size()
		if width==1:edges.append([0])
		elif side!=0:edges.append([int(side>0)])
		elif stops[j] in ["trial","contract","event"]:edges.append([rng.randi_range(0,1)])
		else:edges.append([0,1])
	return edges

static func generate(r,plan,past={}):
	var rng=RandomNumberGenerator.new()
	rng.seed=hash([r.seed,"festival-map",r.length])
	var extras=facilities(r,rng,past)
	var map={"stops":[],"links":[[[0,1]]],"path":[0]}
	for y in range(1,r.length):
		var stops=plan[r.length][y-1][2].duplicate()
		if y in past:
			stops=[past[y]]
		else:
			if y in extras:stops.append(extras[y])
			shuffle(rng,stops)
			# Leave a non-trial exit on each side.
			if stops.size()==3 and stops[1]=="trial" and y in extras:
				var j=stops.find(extras[y])
				stops[1]=stops[2-j]
				stops[2-j]="trial"
		map.stops.append(stops)
		map.links.append(incoming(rng,fights(r.length,y-1),stops))
		map.links.append(outgoing(rng,stops,fights(r.length,y)))
	return map

static func next(map):
	var row=map.path.size()-1
	if row>=map.links.size():return []
	return map.links[row][map.path.back()]

# Only the selected column survives on a legacy row. Do not draw a second
# opponent with no incoming line or send new stops down that missing path.
static func visible(map,row,column):
	if row==0 or row%2==0:return true
	return map.links[row-1].any(func(edge):return column in edge)

# Follow the remaining edges from the current node. A market's stock is
# generated before its branch is selected, so start at that market instead.
static func reachable(map,wanted,market_row=-1):
	var row=map.path.size()-1
	var columns=[map.path.back()]
	if market_row in range(map.stops.size()) and "market" in map.stops[market_row]:
		row=2*market_row+2
		columns=[map.stops[market_row].find("market")]
	while row<map.links.size():
		var options=[]
		for column in columns:
			for j in map.links[row][column]:
				if j not in options:options.append(j)
		if row%2:
			for j in options:
				if map.stops[row/2][j] in wanted:return true
		columns=options
		row+=1
	return false

static func places(r):
	if r.phase!="camp" or r.branch!="" or r.atlas.path.size()!=2*r.stage:return []
	var stops=r.atlas.stops[r.stage-1]
	return next(r.atlas).map(func(j):return stops[j])

static func enter(r,id):
	var map=r.atlas
	var column=map.stops[r.stage-1].find(id)
	map.path.append(column)
	var options=next(map)
	if r.choice not in options:
		r.choice=options.front()
		if r.has("challenge"):r.challenge=false

# A normal reward has already advanced stage, but branch and choice still
# describe the previous fork and the battle just won. Trials never advance it.
static func migrate(r,plan,names):
	if r.has("atlas") or r.get("phase","report")=="report" or r.get("length") not in LIMITS:return
	if r.stage<0 or r.stage>=r.length or not r.get("trail") is Array or r.get("choice") not in [0,1]:return
	var pending=r.phase in ["reward","boon"] and not r.get("trial",false)
	var locked=r.stage>0 and not pending and (r.get("branch","") in names or r.phase=="battle" or r.get("trial",false))
	var past={}
	var count=maxi(0,r.stage-int(not locked))
	for y in range(1,count+1):
		# Old archives contain only the chosen stop, never its neighbours.
		for entry in r.trail:
			if entry is Array and entry.size()>=2 and entry[0]==y and entry[1] in names:
				past[y]=entry[1]
				break
		if y==r.stage and locked and r.get("branch","") in names:past[y]=r.branch
		if y not in past:past[y]="supply"
	var map=generate(r,plan,past)
	for y in range(1,r.stage+1):
		var column=r.choice if y==r.stage and pending else 0
		map.path.append(column)
		if y in past:
			map.path.append(0)
	if r.phase=="battle" and not r.get("trial",false):map.path.append(r.choice)
	for i in range(r.stage+int(locked)):
		var row=2*i+1
		var target=map.path[row] if row<map.path.size() else r.choice
		map.links[row-1]=[[target]]
		if row<map.links.size() and target in range(map.links[row].size()):
			map.links[row][target]=range(map.stops[i].size())
	r.atlas=map

static func valid(r,names):
	if r.phase=="report":return true
	var map=r.get("atlas")
	if not map is Dictionary or not map.get("stops") is Array or not map.get("links") is Array or not map.get("path") is Array:return false
	if map.stops.size()!=r.length-1 or map.links.size()!=r.length*2-1:return false
	if map.path.is_empty() or map.path[0]!=0 or map.path.size()>map.links.size()+1:return false
	for stops in map.stops:
		if not stops is Array or stops.size() not in range(1,5):return false
		for id in stops:
			if id not in names or stops.count(id)!=1:return false
	var width=1
	for y in map.links.size():
		var edges=map.links[y]
		if not edges is Array or edges.size()!=width:return false
		width=fights(r.length,y/2) if y%2==0 else map.stops[y/2].size()
		for destinations in edges:
			if not destinations is Array or destinations.is_empty():return false
			for j in destinations:
				if j not in range(width):return false
		if y+1<map.path.size() and map.path[y+1] not in edges[map.path[y]]:return false
	return position_valid(r)

static func position_valid(r):
	var map=r.atlas
	var depth=map.path.size()-1
	if r.phase in ["gift","road"]:return depth==0 and r.stage==0
	if r.phase=="battle" and not r.get("trial",false):
		return depth==2*r.stage+1 and map.path.back()==r.choice
	if r.stage<1:return false
	if r.phase in ["reward","boon"] and not r.get("trial",false):
		return depth==2*r.stage-1 and map.path.back()==r.choice
	if r.get("branch","")=="":
		return r.phase=="camp" and depth==2*r.stage-1
	return depth==2*r.stage and map.stops[r.stage-1][map.path.back()]==r.branch and r.choice in next(map)

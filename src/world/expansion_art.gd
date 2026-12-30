extends RefCounted
## A shared skeleton keeps feet, weapons and hit anchors on the same tracks.
## Only rig ids are shared. Each new troop is sculpted in tools/figures/expansion.mjs.
const TROOPS = {
	89:31,90:6,91:32,92:47,93:55,
	94:60,95:66,96:73,97:82,98:84,
	107:47,109:32,111:32,112:50,113:84,
	114:58,115:87,117:84,120:87,
	121:60,123:6,124:60,125:60,127:60,
	128:60,129:66,130:32,132:66,133:66,
	134:66,135:6,136:66,
	137:42,138:31,139:46,140:46,141:4,
	143:6,145:55,146:58,148:6,149:6,
	150:55,151:6,152:6,
	153:73,155:76,157:73,158:73,160:76,
	161:6,163:78,165:6,167:82,168:82
}
const WEAPONS = {99:34,104:17,116:18,122:20,147:35,159:38,162:1,164:19}
const BUILDINGS = {102:49,105:11,106:49,108:49,110:51,118:83,126:62,142:45,166:81}


static func body(k):
	return TROOPS.get(k, BUILDINGS.get(k, k))


static func gear(w):
	return WEAPONS.get(w, w)


static func embellish_weapon(f, w):
	if w not in WEAPONS or not f.joints.has("grip"):
		return
	var mesh = f.library("rack")["w%d.grip" % w]
	f.joints.grip.get_child(0).mesh = mesh
	if w == 159:
		f.joints.second.get_child(0).mesh = mesh

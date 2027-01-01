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
	161:6,163:78,165:6,167:82,168:82,
	169:42,174:58,177:6,178:47,179:32,183:58,184:60,185:42,187:6,188:47,192:55,193:6,194:60,195:60,197:66,199:66,201:76,203:78,205:82,206:84
}
const MOTION = {169:137,174:146,177:149,178:107,179:109,183:146,184:94,185:137,187:143,188:92,192:93,193:151,194:121,195:127,197:136,199:129,201:155,203:163,205:167,206:117}
const WEAPONS = {99:34,104:17,116:18,122:20,147:35,159:38,162:1,164:19,171:17,181:17}
const BUILDINGS = {102:49,105:11,106:49,108:49,110:51,118:83,126:62,142:45,166:81,173:11,180:54,190:51,200:83}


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

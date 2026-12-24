extends Node2D

# The original illustration doubles as the atlas. Each drawing is rigid and
# attached to a pivot in the original 1672 x 941 canvas, including its children.
const ART = preload("res://assets/titlepic.png")
const VALLEY = preload("res://assets/valley.png")
var bones = {}
var pivots = {}
var rest = {}
var clock = 0.
var lights = Node2D.new()
var eyes = []
var haze = GradientTexture2D.new()


func _ready():
	scale = Vector2(1600., 900.) / ART.get_size()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	visible = false
	haze.gradient = Gradient.new()
	haze.gradient.colors = PackedColorArray([Color.WHITE, Color(1., 1., 1., 0.)])
	haze.fill = GradientTexture2D.FILL_RADIAL
	haze.fill_from = Vector2(.5,.5)
	haze.fill_to = Vector2(1.,.5)
	bones.root = self
	pivots.root = Vector2.ZERO
	mage()
	rivals()
	reaper()
	leader()
	scout()
	archer()
	smith()
	foreground()
	for id in ["point", "trace", "glove"]:
		bones[id].z_index = 1
	lights.z_index = 2
	add_child(lights)
	lights.draw.connect(illuminate)


func joint(id, parent, x, y):
	var bone = Node2D.new()
	bone.name = id
	bones[parent].add_child(bone)
	pivots[id] = Vector2(x, y)
	bones[id] = bone
	rest[id] = pivots[id] - pivots[parent]
	bone.position = rest[id]


# Dark overlaps extend sleeves and collars behind each articulated piece.
func piece(id, outline, ink = ""):
	var layer = Polygon2D.new()
	var uv = PackedVector2Array()
	var vertices = PackedVector2Array()
	for i in range(0, outline.size(), 2):
		var p = Vector2(outline[i], outline[i + 1])
		uv.append(p)
		vertices.append(p - pivots[id])
	layer.polygon = vertices
	if ink.is_empty():
		layer.texture = ART
		layer.uv = uv
	else:
		layer.color = Color(ink)
	layer.antialiased = true
	bones[id].add_child(layer)


func mage():
	joint("shade", "root", 706, 648)
	piece("shade", [
		609,678,575,621,578,601,592,585,619,567,628,556,615,544,615,532,628,509,649,482,
		677,463,724,441,765,474,779,495,811,489,821,562,790,688])
	joint("hood", "shade", 735, 473)
	piece("hood", [
		648,449,659,421,678,400,696,387,713,382,746,385,774,399,777,408,775,424,785,442,
		784,457,776,466,757,479,737,496,712,486,670,475,649,480])
	joint("staff", "shade", 677, 527)
	piece("staff", [
		657,365,638,365,622,370,610,382,603,394,602,409,609,421,625,428,643,429,659,449,
		662,466,675,504,690,516,693,532,711,582,699,596,676,544,663,558,648,551,646,532,
		660,516,640,476,621,470,619,451,594,438,581,422,576,407,579,385,592,367,607,356,628,351,643,354])
	joint("prism", "staff", 634, 402)
	piece("prism", [610,405,632,373,656,397,637,427])
	joint("wand_arm", "shade", 786, 516)
	piece("wand_arm", [
		773,505,784,476,797,455,810,444,819,444,819,449,812,455,828,455,844,447,850,452,
		849,459,833,471,810,477,802,511,793,523,782,519])


func rivals():
	joint("axe", "root", 1004, 470)
	piece("axe", [
		955,391,981,335,1003,315,1027,305,1047,308,1041,325,1045,335,1055,343,1069,329,
		1086,341,1076,357,1088,362,1092,345,1101,357,1106,374,1105,391,1094,413,
		1074,436,1068,415,1058,403,1042,399,1011,461,991,461])
	joint("orc", "root", 977, 582)
	piece("orc", [992,561,1098,562,1116,594,1102,635,1074,642,1043,656,998,632], "3c2420")
	piece("orc", [1028,606,1116,586,1112,618,1094,628,1078,628,1052,646], "4e3429")
	piece("orc", [
		804,614,821,526,846,501,837,496,848,484,838,479,844,454,830,458,850,422,839,425,
		860,406,841,409,871,396,895,384,960,395,992,436,1026,452,1037,488,1057,498,1081,495,
		1099,507,1123,526,1112,527,1125,546,1118,546,1119,587,1115,613,1096,622,1062,639,1031,636,969,527,891,541,851,575])
	piece("orc", [982,460,1023,450,1038,460,1050,492,1020,509,978,518,963,499], "542d22")
	piece("orc", [972,472,1008,454,1036,474,1026,498,978,494], "371e1d")
	joint("topknot", "orc", 946, 336)
	piece("topknot", [
		953,333,946,310,928,300,913,293,902,299,888,301,877,309,877,316,889,316,
		862,331,856,343,849,353,854,358,866,355,880,346,871,363,873,370,860,384,860,394,
		889,382,901,389,923,364,944,354])
	piece("orc", [889,372,904,346,934,335,965,356,928,398,906,383,886,382], "3d2121")
	joint("orc_head", "orc", 969, 413)
	piece("orc_head", [
		899,383,913,357,923,333,940,324,955,325,961,332,982,334,999,344,1014,365,1009,384,
		1017,393,1004,430,998,436,978,434,958,420,949,408,927,396])
	joint("green_arm", "orc", 910, 455)
	piece("green_arm", [875,450,898,433,918,426,938,433,958,459,999,453,1011,462,1014,509,976,513,922,501,889,489,876,474])
	joint("green_fist", "green_arm", 993, 486)
	piece("green_fist", [
		966,464,1003,453,1019,447,1033,450,1064,434,1079,428,1087,416,1103,408,
		1121,407,1134,413,1139,425,1141,449,1133,458,1117,461,1100,457,
		1094,473,1065,492,1037,505,1029,519,1008,518,995,510,970,509])
	joint("drake", "root", 1292, 599)
	piece("drake", [
		1113,624,1111,529,1137,514,1162,509,1181,488,1193,443,1224,424,1282,403,1349,399,
		1367,382,1378,385,1386,398,1384,435,1398,495,1401,604,1343,640,1291,602,1298,545,1224,558,1194,508,1179,552,1163,580])
	piece("drake", [1189,466,1213,429,1268,435,1272,476,1230,505,1208,491], "221a23")
	piece("drake", [1162,550,1194,501,1226,539,1242,556,1302,542,1293,613,1207,625], "283355")
	piece("drake", [1164,562,1193,502,1217,533,1212,586], "181f39")
	piece("drake", [1226,542,1274,555,1301,541,1292,582,1251,590], "263251")
	piece("drake", [1194,500,1213,510,1233,529,1259,542,1275,553,1242,565,1202,531,1179,534], "192046")
	piece("drake", [1210,508,1226,514,1241,530,1261,542,1249,549,1231,534], "26365a")
	joint("drake_head", "drake", 1267, 423)
	piece("drake_head", [
		1197,400,1208,387,1199,378,1199,367,1208,372,1219,348,1229,342,1235,328,1265,310,
		1281,298,1284,311,1280,318,1306,312,1332,308,1349,293,1349,307,1343,319,1324,332,
		1298,345,1322,341,1351,344,1336,358,1318,366,1332,366,1355,374,1346,380,1321,386,
		1344,392,1326,400,1304,405,1276,431,1259,444,1244,433,1238,418,1215,431,1208,414])
	joint("blue_arm", "drake", 1289, 451)
	piece("blue_arm", [1279,421,1260,433,1226,430,1212,449,1201,481,1234,501,1276,486,1303,455])
	joint("blue_fist", "blue_arm", 1230, 461)
	piece("blue_fist", [
		1251,448,1223,430,1208,427,1193,429,1182,412,1165,405,1148,408,1141,417,
		1141,450,1147,455,1165,459,1177,476,1196,486,1227,489,1246,477])
	piece("drake", [1231,443,1249,427,1270,444,1276,430,1297,411,1321,399,1348,400,1368,410,
		1383,429,1390,455,1378,487,1352,470,1321,466,1274,480,1254,486,1238,471])


func reaper():
	joint("demon", "root", 1511, 631)
	piece("demon", [
		1374,471,1393,427,1406,416,1453,415,1508,412,1542,425,1569,478,1604,558,1635,640,
		1630,667,1594,677,1553,707,1382,656,1384,494])
	piece("demon", [1441,361,1478,345,1507,349,1525,383,1500,403,1464,421], "591728")
	joint("horns", "demon", 1456, 433)
	piece("horns", [
		1418,421,1414,410,1419,395,1409,373,1410,354,1417,364,1420,346,1430,326,1449,311,
		1465,306,1481,306,1498,312,1509,322,1529,326,1545,333,1557,350,1564,377,
		1561,394,1551,404,1538,406,1527,399,1526,391,1538,395,1545,383,1539,371,1528,368,
		1513,374,1500,387,1522,379,1505,400,1490,413,1484,440,1448,443,1426,438])
	joint("folded", "demon", 1467, 469)
	piece("folded", [1375,471,1390,442,1411,433,1435,437,1457,450,1482,458,1518,422,1540,420,
		1556,432,1554,445,1565,478,1553,536,1530,542,1495,531,1484,535,1462,532,1428,525,1404,505,1391,480])
	joint("scythe", "root", 1540, 590)
	piece("scythe", [
		1535,592,1573,453,1572,443,1561,438,1570,429,1589,438,1578,416,1562,409,1572,398,
		1589,397,1579,383,1562,373,1545,371,1561,355,1583,348,1605,348,1627,359,1646,377,
		1658,403,1662,431,1659,468,1647,496,1620,529,1632,497,1632,465,1620,433,1607,441,
		1593,462,1556,598])


func leader():
	joint("knight", "root", 955, 767)
	piece("knight", [775,693,805,612,817,582,843,557,859,553,880,561,905,569,961,589,1014,584,
		1030,581,1039,604,1053,621,1041,645,1023,673,1038,704,1100,764,991,772,921,776,782,811])
	piece("knight", [1015,644,1037,658,1050,685,1045,699,1011,685,999,667], "231a35")
	piece("knight", [902,565,956,547,1005,589,1017,607,1003,632,969,636,931,626], "39212a")
	piece("knight", [899,711,944,702,979,744,977,772,924,776,914,750], "19192b")
	piece("knight", [913,739,953,738,963,752,920,767], "181637")
	joint("explain", "knight", 1033, 673)
	piece("explain", [
		1010,660,1025,652,1046,654,1054,662,1063,647,1087,629,1094,633,1093,641,1080,655,
		1093,662,1115,660,1123,663,1124,670,1114,679,1116,684,1101,697,1077,703,1067,704,1060,711,1044,710,1025,696,1008,682])
	joint("leon", "knight", 955, 627)
	piece("leon", [
		881,585,875,571,882,563,874,551,881,551,876,536,891,533,886,526,895,520,904,519,
		917,506,928,500,940,503,957,497,974,499,988,507,997,519,1010,527,1008,534,1021,550,
		1020,564,1009,568,1002,586,1008,594,1000,625,993,633,969,630,957,642,936,632,914,613,898,609])
	lid("leon", 978, 587, 10, .24, "ffbe8e")
	joint("pauldron", "knight", 874, 636)
	piece("pauldron", [
		812,631,836,609,866,600,886,603,908,615,921,642,911,659,909,680,881,704,856,689,843,666,838,639,818,648])
	joint("point", "pauldron", 881, 692)
	piece("point", [
		857,685,877,670,904,663,924,681,941,702,956,705,977,727,981,745,976,757,987,788,
		985,796,977,798,970,792,964,775,947,778,925,775,918,754,901,740,869,721,857,705])


func scout():
	joint("brush", "root", 1279, 744)
	piece("brush", [
		1259,638,1291,615,1314,620,1336,616,1326,627,1351,638,1361,655,1341,642,
		1367,670,1372,692,1385,701,1399,753,1391,800,1352,827,1285,806])
	joint("fox", "root", 1265, 793)
	piece("fox", [
		1155,809,1151,783,1163,759,1198,722,1174,686,1141,684,1148,663,1134,667,1142,644,
		1170,628,1218,627,1286,634,1306,654,1296,653,1308,694,1322,702,1328,727,1343,753,
		1340,795,1360,812,1365,838,1274,849,1212,840])
	joint("ears", "fox", 1216, 636)
	piece("ears", [
		1175,571,1185,530,1196,507,1205,514,1230,546,1234,564,1265,551,1299,544,1296,573,
		1288,592,1299,588,1286,610,1255,622,1206,594])
	joint("bell", "fox", 1213, 653)
	piece("bell", [1167,579,1182,550,1215,545,1246,564,1274,582,1244,622,1175,618], "cfbeda")
	piece("bell", [
		1150,638,1130,638,1123,628,1136,630,1148,619,1138,616,1157,598,1143,601,1158,586,
		1139,585,1156,583,1171,566,1169,550,1185,556,1197,553,1240,560,1266,579,1286,610,
		1305,620,1322,610,1312,624,1296,630,1272,626,1282,638,1265,632,1274,648,1252,641,
		1256,650,1243,662,1224,653,1208,655,1182,657,1174,648,1161,645,1144,653])
	lid("bell", 1203, 618, 13, -.14, "ffc694")
	lid("bell", 1176, 611, 4, -.03, "ffb787")
	joint("elbow", "fox", 1182, 671)
	piece("elbow", [1161,663,1173,664,1193,678,1187,703,1163,727,1140,723,1135,710,1152,680])
	joint("trace", "elbow", 1149, 714)
	piece("trace", [1137,701,1155,706,1167,724,1149,750,1134,774,1130,786,1122,787,1115,778,
		1096,797,1089,798,1088,791,1105,764,1106,752,1115,729,1115,722])
	joint("blades", "fox", 1292, 714)
	piece("blades", [1267,724,1282,696,1306,704,1326,722,1322,741,1343,772,1332,797,
		1328,781,1311,750,1311,771,1299,800,1296,785,1285,751,1273,744])


func archer():
	joint("elf", "root", 1465, 818)
	piece("elf", [
		1346,855,1365,825,1359,788,1379,754,1370,742,1374,700,1393,654,1452,631,
		1486,608,1503,636,1536,671,1556,765,1598,797,1648,820,1659,836,1619,838,1608,852,1508,850,1399,873])
	joint("quiver", "elf", 1518, 664)
	piece("quiver", [1494,642,1515,600,1528,587,1533,595,1540,587,1543,597,1553,590,1553,604,
		1567,600,1559,618,1551,633,1543,667,1527,693,1510,678])
	joint("sylph", "elf", 1429, 643)
	piece("sylph", [
		1363,609,1356,592,1364,573,1372,559,1390,542,1426,531,1450,532,1487,547,1506,564,
		1497,581,1507,604,1511,631,1490,627,1475,639,1458,658,1424,651,1407,657,1384,654,
		1369,643,1366,627,1376,622,1374,603])
	lid("sylph", 1396, 619, 12, -.19, "ffc798")
	joint("braid", "sylph", 1430, 623)
	piece("braid", [1415,605,1435,616,1444,630,1456,641,1455,660,1462,674,1456,701,1446,706,1441,689,1442,674,1429,653])
	joint("bow", "root", 1520, 830)
	piece("bow", [1537,803,1577,672,1579,672,1539,803], "ffe4a3")
	piece("bow", [1491,837,1512,819,1542,809,1571,783,1595,742,1591,707,1577,681,1557,671,
		1559,639,1592,658,1583,672,1608,704,1616,732,1601,768,1593,777,1602,797,1573,810,1528,836,1510,853])


func smith():
	joint("dwarf", "root", 714, 825)
	piece("dwarf", [
		574,802,585,762,583,742,606,717,600,704,615,673,637,663,664,647,718,647,
		756,659,820,682,841,738,838,780,815,827,764,855,747,880,634,882])
	joint("helm", "dwarf", 758, 680)
	piece("helm", [
		659,646,645,624,663,626,644,610,660,611,644,597,644,586,687,595,686,580,714,592,746,588,
		739,568,751,575,747,554,776,568,786,591,797,608,806,632,820,640,819,660,836,673,824,689,
		787,714,757,701,732,677,701,658,673,654])
	joint("beard", "helm", 786, 674)
	piece("beard", [732,690,750,677,780,656,791,677,805,674,810,651,832,671,842,695,832,718,824,728,
		826,746,815,767,801,751,795,731,781,733,772,763,759,748,758,723,745,716])
	piece("dwarf", [731,768,763,768,813,799,807,832,762,830,735,817], "3d2626")
	joint("glove", "dwarf", 684, 728)
	piece("glove", [
		648,730,685,716,715,725,733,743,768,769,780,769,805,779,832,798,832,813,815,810,
		825,823,819,829,797,823,785,836,752,833,705,812,677,789,661,771])
	piece("root", [529,844,534,810,544,789,563,773,596,785,621,747,651,762,616,805,635,824,622,868,584,876])


func foreground():
	piece("root", [
		0,893,473,889,490,851,527,845,551,856,577,877,620,869,657,872,684,877,742,876,764,844,
		817,835,846,858,1220,825,1263,831,1300,836,1358,837,1369,850,1441,843,1485,854,
		1529,845,1598,839,1672,814,1672,941,0,941])
	piece("root", [820,800,925,774,990,770,1083,764,1150,798,1044,838,867,829], "edbd72")
	piece("root", [
		820,796,920,775,963,778,981,787,992,769,1061,769,1087,761,1103,765,1122,776,1129,785,
		1141,792,1193,825,1224,827,1201,853,1167,848,1124,858,1100,864,1044,858,992,878,936,868,
		906,876,871,865,845,872,838,836,821,832,827,819])
	piece("root", [924,775,984,771,991,797,974,799,965,788,924,786], "f5cb85")
	piece("root", [919,774,987,769,985,773,920,778], "b87639")
	piece("root", [923,778,987,773,987,776,921,780], "ffd497")
	piece("root", [1083,771,1106,766,1134,783,1107,794,1086,800,1080,791], "f6c683")
	piece("root", [1080,769,1095,763,1134,781,1134,785,1093,768,1081,773], "c37b32")



func lid(id, x, y, radius, tilt, skin):
	var eye = Node2D.new()
	bones[id].add_child(eye)
	eye.position = Vector2(x, y) - pivots[id]
	eye.rotation = tilt
	var patch = Polygon2D.new()
	var pts = PackedVector2Array()
	for i in 16:
		pts.append(Vector2.from_angle(TAU*i/16.) * Vector2(radius + 2, 10))
	patch.polygon = pts
	patch.color = Color(skin)
	patch.antialiased = true
	eye.add_child(patch)
	var lashes = Line2D.new()
	lashes.points = PackedVector2Array([Vector2(-radius, -1), Vector2(0, 2), Vector2(radius, -1)])
	lashes.width = 2.5
	lashes.antialiased = true
	lashes.default_color = Color("52202a")
	eye.add_child(lashes)
	eyes.append([eye, {"leon": .9, "bell": 2.4, "sylph": 1.6}[id]])


func tilt(id, degrees, x = 0., y = 0.):
	var bone = bones[id]
	bone.rotation = deg_to_rad(degrees)
	bone.position = rest[id] + Vector2(x, y)


func cue(t, a, b, c, d):
	return smoothstep(a, b, t) * (1. - smoothstep(c, d, t))


func advance(delta, playing):
	visible = playing
	if not playing:
		return
	clock += minf(delta, .1)
	var t = fmod(clock, 9.)
	var plan = cue(t, .25, 1.2, 2., 3.)
	var answer = cue(t, 1.9, 2.8, 3.9, 4.64)
	var laugh = cue(t, 5.25, 5.86, 6.9, 8.4)
	var rise = cue(t, 3.7, 4.86, 5.1, 5.49)
	var toss = cue(t, .85, 2., 3., 4.7)
	var air = sin(clock * 1.96)
	var breeze = sin(clock * 2.6 + .6)
	var nod = sin(clock * 3.6)
	tilt("knight", 1.15 * air, 0., -2.5 * air)
	tilt("leon", 6.5 * plan - 6.5 * laugh + 1.8 * nod)
	tilt("explain", -17. * answer + 4. * air - 9. * laugh, -3. * answer, -3. * answer)
	tilt("pauldron", -2.1 * plan, 0., -2. * answer)
	tilt("point", -6. * answer - 3. * plan + 1.1 * breeze, 0., -2. * plan)
	tilt("fox", -1.3 * breeze - 1.4 * answer, 0., 1.7 * air)
	tilt("bell", -4.2 * answer + 5.7 * laugh + 1.7 * sin(3.3 * clock))
	tilt("ears", bones.bell.rotation_degrees + 1.8 * sin(3.3 * clock - .4), 0., -3. * laugh)
	tilt("brush", 5. * sin(clock * 2.1 - .6) - 3.5 * laugh, 1., -3. * air)
	tilt("elbow", 3.4 * plan - 1.5 * answer)
	tilt("trace", 5. * plan + 2.1 * nod + 3. * laugh)
	tilt("blades", -3. * sin(clock * 2.6 - .8))
	tilt("dwarf", 1.1 * breeze, 0., 2. * nod)
	tilt("helm", 2.2 * air - laugh * (5. + 2. * sin(clock * 11.)), 0., -3.5 * laugh)
	tilt("beard", 2.5 * sin(clock * 3.3 - .75), 0., laugh * 2.5 * sin(clock * 11. - .5))
	tilt("glove", -2.1 * breeze - 2.7 * answer)
	tilt("elf", -.75 * air, 0., 1.8 * air)
	tilt("sylph", -3.4 * plan + 3.7 * answer + 1.7 * sin(clock * 2.4))
	tilt("braid", 4.8 * sin(clock * 2.4 - .8))
	tilt("quiver", 2.1 * air)
	tilt("bow", -.47 * air)
	# Both fists reach the original point of contact on the same beat.
	tilt("orc", -2.6 * rise)
	tilt("axe", -2.7 * rise + 1.7 * air)
	tilt("orc_head", 3.5 * rise - 5. * laugh + 2. * nod)
	tilt("topknot", -3.7 * sin(3.6 * clock - .72), 0., 2. * nod)
	tilt("green_arm", -6. * rise)
	tilt("green_fist", -11. * rise - 1.5 * air * air, -2. * (1. - laugh))
	tilt("drake", 2.3 * rise)
	tilt("drake_head", -3.6 * rise + 4. * laugh - 1.8 * breeze)
	tilt("blue_arm", 6. * rise)
	tilt("blue_fist", 11.5 * rise + 1.7 * air * air, 2. * (1. - laugh))
	tilt("demon", .85 * sin(clock * 1.5))
	tilt("horns", -2.5 * air + 4.5 * laugh)
	tilt("folded", 1.1 * breeze, 0., air * 3.4)
	tilt("scythe", 1.45 * sin(clock * 1.5 - .45))
	tilt("shade", 1.8 * air, 0., -7. * air)
	tilt("hood", -5.2 * toss + 2.2 * breeze)
	tilt("wand_arm", -11. * toss + 3.5 * breeze)
	tilt("staff", 2.7 * sin(clock * 1.96 - .5))
	tilt("prism", 8.5 * breeze, 0., -3. * air)
	for entry in eyes:
		var blink = cue(fmod(clock + entry[1], 4.25), .01, .062, .13, .22)
		entry[0].visible = blink > 0.
		entry[0].modulate.a = blink
	queue_redraw()
	lights.queue_redraw()


func _draw():
	draw_texture(VALLEY, Vector2.ZERO)
	draw_texture_rect(haze, Rect2(732, 20, 524, 376), false, Color(1.,.79,.35,.14 + .09 * sin(clock * 1.22)))
	draw_texture_rect(haze, Rect2(636, 411, 996, 541), false, Color("31192eef"))
	draw_texture_rect(haze, Rect2(869, 502, 459, 408), false, Color("6d422eae"))
	# A staggered flock crosses the saddle between the towers and the sun.
	for i in 5:
		var u = fposmod(clock * .054 + i * .022, 1.)
		var alpha = cue(u, 0., .17, .83, 1.) * .71
		var at = Vector2(820 + 570 * u, 216 - 108 * u + 20 * sin(i * 7.6 + clock * .52))
		var flap = sin(clock * 6.7 + i * 1.3) * 3.5
		for sign_x in [-1,1]:
			var wing = Vector2(sign_x * (6 + (i % 3)), flap)
			draw_polyline(PackedVector2Array([at, at + .54 * wing + Vector2.UP * 1.5, at + wing]), Color(Color("533947"), alpha), 1.65, true)
	for pole in [[1522,43,34],[1550,62,32],[1627,123,26],[1390,148,23],[1348,178,17],[1233,210,14],[1570,285,23],[1618,262,20]]:
		var last = Vector2(pole[0], pole[1])
		var tail = last + Vector2.DOWN * pole[2] * .32
		for k in range(1, 13):
			var u = k/12.
			var phase = clock * 4.4 - u * 6. + pole[0]
			var edge = Vector2(pole[0] + u * pole[2], pole[1] + u * pole[2] * .093 * sin(phase))
			var bottom = edge + Vector2.DOWN * pole[2] * (.32 - .1 * u)
			draw_colored_polygon(PackedVector2Array([last, edge, bottom, tail]), Color("e52429").darkened(.18 * (1. + cos(phase))))
			last = edge
			tail = bottom


func flash(p, size, color):
	if size < .8:
		return
	for j in 4:
		var dir = Vector2.from_angle(j * PI * .5)
		var flank = dir.orthogonal() * size * .23
		lights.draw_colored_polygon(PackedVector2Array([p + dir * size, p + flank, p - flank]), color)


func illuminate():
	var t = fmod(clock, 9.)
	var toss = cue(t, .91, 2.38, 2.85, 4.91)
	var p = to_local(bones.wand_arm.to_global(Vector2(38, -101))) - Vector2(0, 21 * toss + 4 * sin(clock * 3.))
	for j in range(12, 0, -1):
		lights.draw_circle(p, j * 4., Color(1., .25, .94, .065))
	for j in 6:
		var ray = Vector2.from_angle(j * TAU/6. + clock * 2.)
		flash(p + ray * (28. + 11. * toss), 2.8 + 1.6 * sin(clock*4.+j), Color("ffdbfa"))
	flash(p, 22. + 3. * sin(clock * 3.), Color("ff69f6"))
	flash(p, 17., Color.WHITE)
	map_trail(t)
	var hit = t - 5.46
	if hit > .002 and hit < .82:
		var fade = 1. - smoothstep(.18, .82, hit)
		var power = smoothstep(0., .12, hit)
		for j in [-1,0,1]:
			var v = Vector2.UP.rotated(j * .59)
			var start = Vector2(1141, 429) + v * (37. + power * 4.)
			var end = start + v * (30. - 10. * abs(j)) * power
			lights.draw_line(start, end, Color(1.,1.,.87,fade), 10., true)
			lights.draw_line(start, end, Color(1.,.61,.06,fade), 6., true)
		flash(Vector2(1141,430), 17.*fade, Color(1.,.93,.6,fade))



func map_trail(t):
	var path = PackedVector2Array([
		Vector2(953,808), Vector2(961,801), Vector2(994,803), Vector2(1000,810),
		Vector2(988,817), Vector2(997,827), Vector2(1038,833), Vector2(1070,842), Vector2(1099,835)])
	var progress = smoothstep(1., 4.4, t) * (path.size() - 1)
	var alpha = cue(t, .71, 1.4, 4.6, 5.55)
	if alpha <= 0.:
		return
	var index = mini(int(progress), path.size() - 2)
	var tip = path[index].lerp(path[index + 1], progress - index)
	for i in index + 1:
		lights.draw_line(path[i], path[i+1] if i < index else tip, Color(1.,.85,.23,.68*alpha), 2.6, true)
	lights.draw_texture_rect(haze, Rect2(tip - Vector2(23,23), Vector2(46,46)), false, Color(1.,.57,.06,alpha))
	flash(tip, 9. + sin(clock * 6.) * 2., Color(1.,1.,.79,alpha))

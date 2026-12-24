extends Node2D

# The original illustration doubles as the atlas. Each drawing is rigid and
# attached to a pivot in the original 1672 x 941 canvas, including its children.
const ART = preload("res://assets/titlepic.png")
# The middle row has a separate plate with the four map readers removed.
# Their silhouettes must never be sampled a second time behind a moving head.
const BACK = preload("res://assets/council_back.png")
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
func piece(id, outline, ink = "", sheet = ART):
	var layer = Polygon2D.new()
	var uv = PackedVector2Array()
	var vertices = PackedVector2Array()
	for i in range(0, outline.size(), 2):
		var p = Vector2(outline[i], outline[i + 1])
		uv.append(p)
		vertices.append(p - pivots[id])
	layer.polygon = vertices
	if ink.is_empty():
		layer.texture = sheet
		layer.uv = uv
	else:
		layer.color = Color(ink)
	bones[id].add_child(layer)
	if ink.is_empty():
		soft_edge(layer, vertices, uv)


# The compatibility renderer has no 2D MSAA. Extend the last painted texel
# across a one-pixel alpha fringe instead of sampling its neighbour in the atlas.
func soft_edge(layer, points, uv):
	var count = points.size()
	var side = -1. if Geometry2D.is_polygon_clockwise(points) else 1.
	var vertices = PackedVector2Array()
	var coords = PackedVector2Array()
	var colors = PackedColorArray()
	var indices = PackedInt32Array()
	for i in count:
		var next = (i + 1) % count
		var a = points[i-1].direction_to(points[i]).orthogonal() * side
		var b = points[i].direction_to(points[next]).orthogonal() * side
		var normal = (a + b).normalized()
		var offset = normal * (1.08 / maxf(.55, normal.dot(a)))
		vertices.append(points[i])
		vertices.append(points[i] + offset)
		coords.append(uv[i] / layer.texture.get_size())
		coords.append((uv[i] - normal * .47) / layer.texture.get_size())
		colors.append(Color.WHITE)
		colors.append(Color(1., 1., 1., 0.))
		indices.append_array(PackedInt32Array([2*i, 2*i+1, 2*next, 2*next, 2*i+1, 2*next+1]))
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = coords
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var fringe = MeshInstance2D.new()
	fringe.texture = layer.texture
	fringe.mesh = ArrayMesh.new()
	fringe.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	layer.add_child(fringe)


func mage():
	joint("shade", "root", 706, 648)
	piece("shade", [
		577,694,588,668,602,641,611,614,615,590,621,565,628,551,621,546,616,538,621,525,
		638,500,649,482,677,463,724,441,765,474,779,495,808,489,815,511,816,535,812,563,
		804,591,816,617,802,640,815,705,669,702,635,680,599,717,584,707], "", BACK)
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
	joint("orc", "root", 977, 582)
	piece("orc", [
		797,683,807,576,820,530,836,507,830,505,840,493,838,474,847,446,839,444,850,422,
		840,420,857,407,841,409,854,398,875,394,896,385,938,407,987,433,1022,441,1038,460,
		1036,493,1075,494,1098,509,1110,518,1104,518,1124,541,1114,538,1125,559,1122,576,
		1120,603,1110,632,1095,677,1095,706,1121,723,1129,752,1012,747,1006,718,1011,677,
		980,710,957,735,941,765,833,753], "", BACK)
	# Hide the resting cuff down to its bottom edge as the arm lifts.
	piece("orc", [882,452,965,440,1009,449,1033,458,1046,493,1036,515,1026,523,
		1001,525,957,528,921,517,889,504], "231510")
	piece("orc", [886,462,984,443,1010,470,1027,496,982,493,946,510,911,508,888,496], "4d2c1d")
	piece("orc", [922,511,993,485,1007,492,973,512,951,519], "653421")
	piece("orc", [977,524,1000,508,1032,498,1025,511,1005,519], "422518")
	piece("orc", [881,396,892,371,938,357,956,397,923,409,890,411], "321b18")
	piece("orc", [931,389,964,399,987,426,984,447,967,448,945,413], "352515")
	piece("orc", [950,408,982,430,979,440,966,434], "485307")
	# The shaft touches the tusk in the painting. Keep the contact fixed
	# as he laughs, and let the ponytail swing about the gold tie.
	joint("orc_head", "orc", 994, 439)
	joint("topknot", "orc_head", 939, 340)
	piece("topknot", [
		949,325,946,311,941,305,933,302,929,297,920,293,912,293,903,298,887,300,877,309,
		878,315,886,315,874,323,861,330,857,335,856,344,850,349,850,355,856,359,873,355,
		869,365,870,372,860,382,859,391,862,395,870,395,877,390,881,383,893,378,903,381,905,373,
		922,354,942,344])
	piece("orc_head", [
		900,382,905,360,919,339,928,327,942,322,953,324,958,333,969,332,979,335,993,320,
		1006,311,1020,306,1034,306,1047,310,1041,322,1040,329,1043,336,1054,344,1069,330,
		1085,341,1075,358,1079,362,1087,361,1091,355,1091,346,1099,355,1105,369,1106,383,
		1103,394,1098,402,1083,408,1070,418,1059,422,1057,413,
		1052,406,1043,402,1030,423,1013,458,989,459,995,439,979,436,962,423,950,408,
		932,400,917,390])
	# Fur overlaps the moving neck, with no sky or hair baked into its edge.
	piece("orc", [
		860,411,876,395,885,394,880,385,890,382,905,387,911,384,920,385,935,396,949,406,
		957,417,967,433,965,443,956,435,947,427,927,423,917,415,895,417,882,421])
	joint("green_arm", "orc", 910, 455)
	piece("green_arm", [
		876,450,890,436,905,430,923,427,938,432,954,451,978,452,989,458,1003,458,
		1010,483,1006,508,999,518,987,520,967,518,947,512,926,505,907,500,891,493,
		880,482,875,466], "", BACK)
	joint("green_fist", "green_arm", 993, 486)
	piece("green_fist", [
		1006,456,1019,448,1033,451,1064,434,1079,428,1087,416,1103,408,
		1121,407,1134,413,1139,425,1141,449,1133,458,1117,461,1100,457,
		1094,473,1065,492,1037,505,1030,518,1010,520,1002,516,999,500,999,479])
	joint("drake", "root", 1292, 599)
	piece("drake", [
		1096,708,1112,681,1127,642,1143,588,1163,529,1181,488,1193,443,1224,424,
		1282,403,1344,403,1354,398,1367,383,1378,386,1385,399,1384,435,1398,495,1401,604,
		1366,702,1346,741,1189,749,1198,721,1168,743,1116,738], "", BACK)
	piece("drake", [1185,469,1213,429,1268,435,1272,476,1231,494,1202,491,1185,483], "151423")
	piece("drake", [1199,478,1220,464,1242,462,1231,490,1217,488], "24345b")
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
		1374,471,1393,427,1406,416,1453,415,1508,412,1542,425,1569,478,1604,563,1632,655,
		1648,714,1638,739,1648,762,1580,749,1507,739,1345,743,1369,635,1384,494], "", BACK)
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
	# Continue the blue collar across the original chin. Its silhouette
	# is revealed when Leon tilts up, even though the torso barely moves.
	piece("knight", [902,565,956,547,1009,584,1007,606,1000,624,991,635,969,639,944,626], "171228")
	piece("knight", [976,635,987,609,1005,583,1011,585,1002,615,994,630,981,638], "0c1a4e")
	piece("knight", [993,624,1005,585,1009,586,1002,605], "395bb4")
	piece("knight", [969,637,982,631,998,610,991,625,980,635], "214197")
	piece("knight", [899,711,944,702,979,744,977,772,924,776,914,750], "19192b")
	piece("knight", [913,739,953,738,963,752,920,767], "181637")
	joint("explain", "knight", 1033, 673)
	piece("explain", [
		1010,660,1025,652,1046,654,1054,662,1063,647,1087,629,1094,633,1093,641,1080,655,
		1093,662,1115,660,1123,663,1124,670,1114,679,1116,684,1101,697,1077,703,1067,704,1060,711,1044,710,1025,696,1008,682])
	joint("leon", "knight", 970, 626)
	piece("leon", [
		880,584,878,570,871,562,873,552,879,551,875,541,875,535,883,531,889,531,887,526,
		888,521,897,520,902,510,914,502,923,498,935,499,943,501,950,496,957,496,970,500,
		979,506,982,514,990,514,999,519,1008,533,1016,541,1021,547,1022,553,1019,561,
		1019,566,1010,570,1002,571,1004,581,1008,590,1006,594,1002,609,997,620,
		990,632,984,633,966,628,957,639,945,634,931,621,909,609,889,599])
	lid("leon", .9, "ffc08f", [
		963,586,587, 968,583,592, 975,579,595, 982,576,595, 986,577,594, 988,581,591])
	lid("leon", .9, "ffc697", [998,572,579, 1000,571,585, 1002,576,586])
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
	piece("fox", [1175,627,1217,628,1219,649,1194,656,1184,657,1179,651], "5e3020")
	piece("fox", [1196,657,1196,646,1212,647,1203,652,1208,657,1199,655], "062b32")
	joint("bell", "fox", 1191, 651)
	# Each ear hinges inside the hairline and inherits the head transform.
	# Keep the gap open for the dragon's bracer on the layer below.
	joint("ear_far", "bell", 1206, 558)
	piece("ear_far", [
		1174,557,1176,548,1180,534,1186,521,1194,507,1197,506,1206,512,1216,523,
		1224,534,1229,546,1233,557,1227,573,1193,580])
	joint("ear_near", "bell", 1244, 590)
	piece("ear_near", [
		1221,573,1232,559,1242,553,1256,549,1254,553,1272,547,1296,543,1299,544,1299,557,
		1296,572,1290,589,1299,587,1295,595,1282,609,1265,618,1241,619])
	piece("bell", [
		1140,641,1131,639,1124,634,1122,627,1125,624,1126,617,1131,624,1139,624,1148,620,
		1152,617,1142,621,1137,618,1142,615,1149,608,1144,601,1152,598,1159,591,1152,596,
		1143,592,1139,585,1146,587,1159,586,1164,579,1152,582,1157,575,1168,565,1168,549,
		1177,554,1186,555,1196,554,1204,555,1213,554,1223,556,1233,560,1244,571,1255,580,
		1269,599,1277,609,1287,604,1298,613,1312,616,1320,609,1320,617,1310,625,1299,630,
		1282,627,1274,625,1266,629,1260,640,1247,645,1240,658,1227,654,1219,648,1206,652,
		1184,656,1179,653,1169,640,1161,637,1153,638])
	lid("bell", 2.4, "ffc592", [
		1194,609,613, 1197,606,624, 1202,605,626, 1209,607,626, 1215,610,624, 1221,612,618, 1224,615,616])
	lid("bell", 2.4, "ffb87e", [
		1170,599,602, 1172,597,612, 1175,597,618, 1179,598,618, 1182,605,612])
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
	lid("sylph", 1.6, "ffc896", [
		1385,609,612, 1386,607,623, 1391,606,627, 1398,606,626, 1404,609,623, 1409,612,617, 1413,613,614])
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
	# Trace the individual vanes. Both wings move with the helmet, while
	# the braids trail the chin independently.
	piece("helm", [
		664,642,660,632,668,632,655,627,648,618,645,610,648,608,654,608,649,603,645,595,
		644,585,656,585,665,587,685,594,685,583,687,580,697,581,712,587,719,596,729,590,
		740,586,746,585,739,573,738,566,741,565,748,568,745,561,748,553,759,557,768,563,
		777,573,781,584,782,590,789,592,792,602,799,609,800,616,796,620,797,626,799,631,
		811,634,819,641,820,659,836,669,837,678,829,689,787,714,756,703,731,679,707,664,
		697,660,684,655])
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



# Samples run across each eye as x, upper lid, lower lid in atlas pixels.
# Slide opaque lids to a shared crease. A fading sticker leaves a second pupil.
func lid(id, delay, skin, samples):
	var eye = Node2D.new()
	bones[id].add_child(eye)
	eye.position = -pivots[id]
	var top = PackedVector2Array()
	var bottom = PackedVector2Array()
	for i in range(0, samples.size(), 3):
		top.append(Vector2(samples[i], samples[i+1]))
		bottom.append(Vector2(samples[i], samples[i+2]))
	eyes.append([eye, delay])
	eye.draw.connect(draw_lids.bind(eye, top, bottom, Color(skin)))


func draw_lids(eye, top, bottom, skin):
	var upper = PackedVector2Array()
	var lower = PackedVector2Array()
	var amount = eye.get_meta("blink")
	for i in top.size():
		var u = float(i) / (top.size() - 1)
		var crease = top[i].lerp(bottom[i], .56 + .12 * sin(PI * u))
		upper.append(top[i].lerp(crease, amount))
		lower.append(bottom[i].lerp(crease, amount))
	var lash = upper.duplicate()
	for i in range(top.size() - 1, -1, -1):
		upper.append(top[i] + Vector2.UP)
		lower.append(bottom[i] + Vector2.DOWN)
	eye.draw_colored_polygon(upper, skin)
	eye.draw_colored_polygon(lower, skin.lightened(.04))
	# Smooth the lash through the inner corners of the traced samples.
	var curve = PackedVector2Array([lash[0]])
	for i in range(1, lash.size() - 1):
		curve.append(lash[i].lerp(lash[i-1], .27))
		curve.append(lash[i].lerp(lash[i+1], .27))
	curve.append(lash[-1])
	eye.draw_polyline(curve, Color("481d1e"), 2.35, true)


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
	tilt("ear_far", 1.8 * sin(3.3 * clock - .4) + 3. * laugh)
	tilt("ear_near", -2.1 * sin(3.3 * clock - .74) - 2.6 * laugh)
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
	tilt("orc_head", 2.8 * rise - 3.7 * laugh + 1.48 * nod)
	tilt("topknot", -1.9 * sin(3.6 * clock - .72), 0., .55 * nod)
	tilt("green_arm", -4.5 * rise)
	tilt("green_fist", -12.5 * rise - 1.5 * air * air, -2. * (1. - laugh))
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
		var eye = entry[0]
		eye.visible = blink > .01
		if eye.visible:
			eye.set_meta("blink", blink)
			eye.queue_redraw()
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

extends "res://src/world/voxel_parts.gd"

# Geometry shared by the hand preview and the cast. The illustrated face points
# toward +Z. Projectiles are authored along +X before their display tilt.
const Cards = preload("res://data/cards.gd")
const GOLD = "ee9c25"
const SUN = "ffdf71"
const WHITE = "fff9e0"
const NIGHT = "211833"
const STEEL = "74738b"
const SKY = "59eaff"
const ICE = "c3faff"
const BLUE = "2369e4"
const LEAF = "94f93b"
const SIDES = [-1, 1]


func _init(artist):
	model = artist


func create(k):
	var tilt = 0.
	match k:
		Cards.CRYSTAL:
			hoop(Vector3.ZERO,.36,.36,.033,[GOLD,SUN],.77)
			jewelcut(Vector3.ZERO,.37,GOLD,.68)
			jewelcut(Vector3(0,.02,.06),.31,SUN,.88)
			for i in 8:
				var a = i*PI/4.
				jewelcut(Vector3(cos(a),sin(a),0)*.42,.056,WHITE)
		15:
			bomb()
			tilt = -.41
		16:
			lance()
			tilt = .52
		21:
			sprout()
		22:
			portal()
			tilt = -.12
		23:
			horn()
		24:
			comet()
			tilt = -2.53
		41, 43:
			aegis(k == 43)
		48:
			plating()
		52:
			salvo()
		53:
			eagle()
		57:
			arrow()
			tilt = .54
		59, 64:
			scroll(k == 64)
			tilt = -.24 if k == 59 else .19
		65:
			fist()
			tilt = .28
		70:
			banner()
			tilt = -.32
		71:
			moon_fox()
		75:
			mirror()
		77:
			glacier()
		79:
			wing()
		85:
			whisper()
		88:
			requiem()
		100:
			sling()
		101:
			# A scored iron shell venting fire between separate plates.
			collar(0, .216, .33, "f04512", 0., .82)
			for i in 10:
				var start = mark()
				for s in SIDES:
					metal(.235, s*.101, 0, .118, .184, .158, "493843", s*.25)
					metal(.16, s*.228, 0, .144, .144, .152, STEEL, s*.76)
					bar(Vector3(.305, s*.04, 0), Vector3(.27, s*.175, 0), .031, .14, NIGHT)
				jewelcut(Vector3(.324,0,0), .052, SUN)
				orient(start, Vector3.ZERO, Basis(Vector3.UP,i*TAU/10.))
			for i in 8:
				var d = Vector3(cos(i*.785),sin(i*.785),.16)
				bar(d*.323, d*(.42+.082*(i%2)),.06,.07,"ff7624",-1.24,.5,.92)
				metal(d.x*.466,d.y*.466,.075,.073,.087,.062,STEEL,i*.91)
			tilt = .39
		103:
			# A ledge of snow breaks over angular slate, not an ice missile.
			for i in 12:
				var x = .39*cos(i*2.4)
				var y = .33*sin(i*2.4)
				var w = .08 + .047*(i%3)
				var p = Vector3(x,y,-.09)
				bar(p,p+Vector3(.103,.14,0),.034,.032,"aed9fa",-1.3)
				block(x,y,0,w,w*.82,w,["594e58","3b4158","827881"][i%3],i,.29)
				block(x,y+w*.41,.03,w*.84,w*.23,w,ICE,i*.23)
			for i in 3:
				var x = .134*(i-1)
				block(x,.04-i*.05,.09,.198,.203,.17,STEEL,.49*i,.32,-.5)
				block(x,.14-i*.05,.11,.211,.058,.192,ICE,-.29)
				for j in range(-2,3):
					var h = .14-i*.05-.011*j
					var a = Vector3(x+.037*j, h, .206)
					bar(a, a+Vector3(-.01,-.057-.069*absf(sin(j*2.1+i)),0), .041,.026, ICE if j%2 else "89abc9",-1.18)
					block(x+.033*j,h-.152,.183,.028,.027,.016,"494358",j*.38)
			for i in 27:
				var p = Vector3(.42*sin(i*1.57+.23),.37*cos(i*2.4),.073)
				bar(p, p+Vector3(.049,.079,0), .009,.011,ICE,-1.26,0,.47)
		119:
			for i in 3:
				var p = Vector3((i-1)*.25,.22 if i == 1 else .044,.04)
				hoop(Vector3(p.x,-.25+.041*i,0),.195,.074,.018,["369c96","abffe3"],.6)
				for j in 6:
					var t = j/6.
					var a = p + Vector3(.06*sin(t*5.),-t*.32,0)
					bar(a,p+Vector3(.06*sin((t+.177)*5.),-(t+.177)*.32,0),.134-.106*t,.1,"43dbb0",-.33,.2,.54)
				hoop(p,.095,.109,.041,["95ffe6","37bb9e"])
				block(p.x,p.y,.024,.158,.165,.088,NIGHT,.13)
				for side in SIDES:
					jewelcut(p+Vector3(side*.035,.02,.085),.034,WHITE,.71)
		131:
			for i in 3:
				collar(-.36+i*.048,.29+i*.021,.053,[NIGHT,STEEL,GOLD][i])
			collar(-.22,.297,.025,"ff3814",0.,.93)
			for i in 8:
				var p = Vector3(.25*cos(i*2.4),-.21,.14*sin(i*2.4))
				bar(p,p+Vector3(.032,.055+i%3*.047,0),.065,.034,GOLD,-1.36,0.,.94)
			dagger(Vector3(.07,.434,.02), Vector3(-.04,-.275,.07), "742922")
		144:
			for i in 5:
				var p = Vector3((i-2)*.191,-.368,0)
				bar(p,p+Vector3(.057,.46+.071*(i%2),0),.023,.023,SUN)
				metal(p.x,p.y,0,.165,.177,.119,STEEL,0,0,-.28)
				block(p.x,p.y+.052,.07,.13,.033,.022,NIGHT)
				for j in 4:
					metal(p.x, p.y + .084 + .016*j, 0, .164 - .008*j*j, .019, .132 - .007*j*j, "9da2bb")
				metal(p.x, p.y+.071, 0, .184, .02, .146, GOLD)
				metal(p.x, p.y+.051, .085, .017, .073, .019, STEEL)
				var point = p+Vector3(.057,.46+.071*(i%2),0)
				bar(point, point + Vector3(.011,.091,0), .054,.04, WHITE,-1.55,.72)
			bar(Vector3(-.23,-.354,.11),Vector3(-.23,.472,.11),.032,.042,GOLD)
			for i in 8:
				block(-.201+i*.074,.238+.042*sin(i),.122,.08,.314,.05,"304fbd" if i%3 else "152e86")
			lion(Vector3(.045, .338, .162), Vector2(.022, .02))
			for i in 8:
				metal(-.201+i*.074,.089+.042*sin(i),.154,.076,.024,.012,GOLD)
			jewelcut(Vector3(-.23,.454,.134),.064,SUN)
		154:
			hoop(Vector3(-.158,.01,0),.246,.344,.043,[STEEL,ICE],.22)
			for i in 7:
				var a = Vector3(-.245+.083*(i%3),.23-.074*i,.035)
				var b = a + Vector3(.43+.12*sin(i),.085*(3-i),.02)
				bar(a,b,.102,.045,"7047be" if i%2 else "89a6f7",-1.42,.74,.41)
				bar(a+Vector3(0,.032,.025),b,.03,.02,WHITE,-1.32,0.,.92)
			glint(Vector3(-.059,.01,.116),.128,WHITE)
			tilt=.32
		156:
			for side in SIDES:
				dagger(Vector3(.35*side,-.35,0),Vector3(-.385*side,.367,.09),"841e35")
				ribbon(Vector3(.38*side,.05,-.02),Vector3(.29*side,.432,0),Vector3(0,.42,0),"ff997a",.027)
			glint(Vector3(.012,.051,.13),.11,WHITE)
		170:
			for side in SIDES:
				var a = Vector3(-.33*side,.258*side,0)
				var b = Vector3(.33*side,.258*side,0)
				var c = Vector3(.061*side,.43*side,0)
				ribbon(a,c,b,GOLD,.056)
				bar(b-Vector3(.12*side,.036*side,0),b,.13,.083,SUN,-1.51)
				metal(a.x,-.024*side,0,.236,.29,.105,"b33034" if side==1 else "284a9b",.24,0,.41)
				jewelcut(Vector3(a.x,-.024*side,.074),.105,SUN)
			hoop(Vector3.ZERO,.114,.114,.021,[WHITE,GOLD])
		172:
			for i in 5:
				block(.017*sin(i),-.22+.08*i,0,.441,.098,.284,["b79172","ffe2bc","eee2cc"][i%3],.09*sin(i))
			hoop(Vector3(0,.17,0),.226,.123,.09,[WHITE,"dac6a5"],0.)
			hoop(Vector3(0,.17,0),.139,.068,.054,["88583d"],0.)
			ribbon(Vector3(.187,.031,0),Vector3(.52,.11,0),Vector3(.34,-.31,.031),"fff4d3",.094)
			for s in SIDES:
				block(0,-.066,.164,.082,.204,.028,"b32f27",s*PI*.25)
			tilt=-.39
		176:
			bar(Vector3(0,-.47,0),Vector3(0,.068,0),.08,.08,"905427")
			for i in 6:
				collar(-.066+i*.036,.084+.008*i,.03,STEEL if i%2 else GOLD)
				var p=Vector3(.112*sin(i),.108,.115*cos(i))
				var previous = p
				for j in range(1, 7):
					var t = j / 6.
					var next = p + Vector3(.051*sin(t*5.+i)+.061*t, (.21+i%3*.078)*t, .026*t)
					bar(previous, next, .102*(1.19-t), .096*(1.19-t),
						["ff430f","ffa11c","fff59a"][i%3], -.38,0.,.76)
					previous = next
				var grip = Vector3(.127*cos(i*PI/3),.008,.127*sin(i*PI/3))
				bar(grip,grip*1.19+Vector3.UP*.134,.038,.034,NIGHT,.39,.71)
				jewelcut(grip*1.19 + Vector3.UP*.134,.036,GOLD)
			ribbon(Vector3(0,.092,.132),Vector3(-.046,.18,.16),Vector3(.056,.26,.153),SUN,.04)
			tilt=-.28
		182:
			for side in SIDES:
				var p = Vector3(side*.17,0,0)
				metal(p.x,0,0,.264,.57,.084,GOLD,-side*.29,0,.5)
				block(p.x,0,.05,.22,.509,.042,"344a88",-side*.29,0,.5)
				for i in 4:
					jewelcut(Vector3(side*(.16+i*.089),.21-.117*i,.09),.069,STEEL)
			bar(Vector3(-.39,-.273,.11),Vector3(.43,.326,.11),.055,.063,SKY,-.65,.75,.63)
			glint(Vector3(0,.011,.157),.231,WHITE)
		186:
			hoop(Vector3.ZERO,.332,.306,.026,[SUN,WHITE])
			for s in SIDES:
				var first=mark()
				aegis(true)
				orient(first,Vector3(s*.216,0,s*.031),Basis(Vector3.BACK,s*-.2).scaled(Vector3.ONE*.57))
			glint(Vector3(0,.085,.19),.14,WHITE)
		189:
			for s in SIDES:
				var a=Vector3(s*.183,-.13,0)
				bar(Vector3(0,-.13,0),a*2.,.21,.262,"b63226")
				bar(a,a+Vector3(s*.073,0,0),.262,.314,STEEL)
				for j in 3:
					jewelcut(Vector3(a.x,j*.085-.216,.166),.04,GOLD)
				ribbon(a*2.,Vector3(s*.345,-.11,0),Vector3(s*.42,.15,0),ICE,.043)
			collar(-.048,.165,.233,"873335")
			collar(.067,.17,.057,GOLD)
			collar(.168,.042,.198,STEEL)
			var wheel=mark()
			hoop(Vector3.ZERO,.278,.278,.054,["db4038","921d23"],.0)
			for i in 6:
				bar(Vector3.ZERO,Vector3(.27*cos(i*PI/3),.27*sin(i*PI/3),0),.038,.05,"a82925")
			jewelcut(Vector3.ZERO,.091,GOLD)
			orient(wheel,Vector3(0,.267,0),Basis(Vector3.RIGHT,-.85))
		191:
			arrow()
			for i in 3:
				hoop(Vector3(.188-i*.235,0,0),.062+i*.031,.158+i*.082,.018,[WHITE,"54d7cf"],.64)
			tilt=.48
		196:
			for i in 7:
				collar(-.337+.055*i,[.26,.17,.16,.266,.31,.36,.373][i],.059,[GOLD,NIGHT,"743622"][i%3])
			for i in 9:
				var p=Vector3(.251*sin(i),-.002,.138*cos(i))
				bar(p,p+Vector3(.145*cos(i*1.3),.316-.104*absf(sin(i)),0),.103,.07,"ff5620",-1.34,.4,.79)
			for s in SIDES:
				ribbon(Vector3(0,0,.04),Vector3(.593*s,.44,0),Vector3(.078*s,.398,0),SUN,.036)
			glint(Vector3(0,.094,.08),.12,WHITE)
		198:
			for i in 6:
				collar(-.32+.063*i,.184+.028*i,.077,["744423","a76733",GOLD][i%3],.24)
			collar(.002,.29,.049,"9cba3d")
			bar(Vector3(0,-.103,0),Vector3(.31,.361,0),.086,.093,"e0cca5",.54)
			for i in 5:
				var a=Vector3(-.066,.01,.065)
				var b=Vector3(-.35+.109*i,.20+.17*sin(i*.74),.073)
				bar(a,b,.124,.051,"44903a" if i%2 else "97c632",-1.21)
				bar(a+Vector3.BACK*.036,b,.017,.018,"d5e377")
		202:
			var a=Vector3(-.344,-.314,.07)
			var b=Vector3(.38,.292,.051)
			bar(a,b,.108,.096,"242332")
			for i in 4:
				var p=a.lerp(b,.23*i)
				bar(p,p+Vector3(.04,.04,0),.122,.104,GOLD)
			dagger(Vector3(.466,.394,.06),Vector3(-.11,-.133,.06),"b32a29")
			for i in 4:
				ribbon(Vector3(-.384,.13*i-.19,0),Vector3(-.021,.24*sin(i*3.7),.202),Vector3(.431,.15*i-.24,.07),"95d8c9",.042)
		204:
			var start=mark()
			wing()
			orient(start,Vector3(-.157,.107,0),Basis.IDENTITY.scaled(Vector3.ONE*.58))
			for s in range(3):
				ribbon(Vector3(-.413,-.11*s,0),Vector3(.374,-.65+.106*s,.105),Vector3(.455,.334-.112*s,0),ICE,.046-.009*s)
			tilt=.24
		207:
			block(0,-.208,-.09,.551,.334,.168,"403e52",-.1)
			for i in 5:
				var d=Vector3(cos(i*1.25),sin(i*1.25),0)
				bar(Vector3(0,-.183,.007),Vector3(0,-.183,.007)+d*.207,.019,.026,"65ffdb",-.82,.34,.63)
			metal(0,.117,.057,.084,.622,.103,STEEL,0,0,.72)
			for i in 6:
				metal(0,.331+i*.017,.062,.128 if i<4 else .219,.023,.182,GOLD if i%2 else NIGHT)
			jewelcut(Vector3(0,-.168,.12),.093,"6affd3")
			tilt=-.49
		208:
			bar(Vector3(0,-.45,0),Vector3(0,.33,0),.041,.041,"936338")
			bar(Vector3.ZERO,Vector3(.17,-.15,0),.039,.039,GOLD)
			for i in 24:
				var p=Vector3(.44*cos(i*PI/12),.045,.44*sin(i*PI/12))
				bar(Vector3(0,.303,0),p,.061,.026,"eacba0" if i%3 else "bd8657",1.71)
				bar(Vector3(0,.326,0),p+Vector3.UP*.017,.016,.019,"714636")
			jewelcut(Vector3(0,.33,0),.078,GOLD)
			ribbon(Vector3(-.38,-.187,.117),Vector3(-.13,-.419,0),Vector3(.19,-.35,0),"61dac2",.048)
			tilt=.38
		_:
			push_error("Missing spell sculpture %s" % k)
			return null
	carve(k)
	orient(0, Vector3.ZERO, Basis(Vector3.BACK, tilt))
	var prop = model.make_device()
	prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prop.set_meta("tilt", tilt)
	return prop


# Small contrasting fittings are part of the same instanced mesh and
# move with the prop. Leave open gaps between them at gameplay zoom.
func carve(k):
	match k:
		15,101:
			for i in 16:
				var a=i*TAU/16.
				var p=Vector3(.32*cos(a),-.077,.32*sin(a))
				jewelcut(p,.037,"d79454" if k==15 else "fd6126",.23)
				if k==15:
					bar(p+Vector3.UP*.059,p*.69+Vector3.UP*.223,.019,.018,"8e776b",-.66,.67)
				else:
					var q=Vector3(.288*cos(a),.102,.288*sin(a))
					bar(q,q*.89+Vector3.UP*.082,.029,.031,"ff8224",-.85,.61,.96)
		16,77:
			for i in 11:
				var x=(i-5)*.074
				var p=Vector3(x,-.29 if k==77 else -.026,.165 if k==77 else .069)
				var d=Vector3(.044,.126+.196*absf(cos(i)),0) if k==77 else Vector3(-.17,.046*cos(i*2.4),0)
				bar(p,p+d,.028,.026,"d9ffff",-1.42,.68,.78)
				jewelcut(p+d,.023,ICE)
		21:
			for i in 5:
				var side=1 if i%2 else -1
				var p=Vector3(-.055*cos(i*1.24),-.17+i*.107,.042)
				var d=Vector3(side*(.33-.046*i),.148,0)
				for j in range(1,4):
					var pt=p+d*(j*.2)
					bar(pt,pt+d*.095+Vector3.UP*.034,.012,.011,"eaf690",-.88)
			for i in 9:
				jewelcut(Vector3(.198*cos(i*2.4),-.306+.029*sin(i),.068*sin(i*2.4)),.046,"43843c",.22)
		22,154:
			for i in 28:
				var a=i*TAU/28.
				var p=Vector3(.33*cos(a),.449*sin(a),.082)
				if k==154:
					p=Vector3(-.158+.247*cos(a),.342*sin(a),.021)
				var inward=Vector3(cos(a),sin(a),0)
				bar(p,p-inward*(.061 if i%4==0 else .034),.013,.015,WHITE,-.7,.49,.76)
				if i%4==0:jewelcut(p+inward*.019,.043,SUN if k==154 else ICE)
		23:
			ribbon(Vector3(-.262,-.067,.015),Vector3(-.038,-.253,.025),Vector3(.209,.161,.143),"8b4317",.019,18)
			for i in 9:
				var a=.18+i*.117
				jewelcut(Vector3(-.435+.753*sin(a),-.07+.635*(1.-cos(a)),.06+.155*a*a),.027,"fff6b0")
		24:
			for j in 12:
				var a=j*TAU/12.
				var p=Vector3(.207+.157*sin(a),.166*cos(a),.126)
				bar(p,Vector3(.226,.009,.183),.094,.051,"7b3b28" if j%3 else "b76824",-.98,.41)
				bar(p,p.lerp(Vector3(.217,.01,.186),.6)+Vector3.BACK*.042,.02,.019,GOLD,-1.18,.62,.68)
		41,43,186:
			if k!=186:
				for s in SIDES:
					for i in 6:
						var p=Vector3(.068+i*.042,.29-.019*i,.133)
						p.x*=s
						jewelcut(p,.029,WHITE if k==43 else GOLD,.21)
						jewelcut(Vector3(p.x,-.367+.036*i,.127),.025,SUN,.23)
				hoop(Vector3(0,.055,.133),.117,.117,.014,[GOLD,SUN],.11)
			else:
				for s in SIDES:
					ribbon(Vector3(.341*s,-.274,.017),Vector3(.175*s,-.173,.192),Vector3(.015*s,.079,.163),GOLD,.026)
		48,182:
			for s in SIDES:
				for i in 3:
					var p=Vector3((.183+.017*i)*s,-.341+.14*i,.125)
					if k==182:p=Vector3((.158+.051*i)*s,-.19+.161*i,.112)
					metal(p.x,p.y,p.z,.068,.068,.028,NIGHT,.78)
					jewelcut(p+Vector3.BACK*.021,.038,GOLD,.12)
			if k==182:
				for i in 9:
					var p=Vector3(.112*sin(i),.045*i-.148,.164)
					bar(p,Vector3(-.049*cos(i),.054*i-.176,.164),.022,.029,WHITE,-.64,.42,.68)
		52:
			for i in range(-1,2):
				var start=mark()
				for j in 7:
					var a=j*TAU/7.
					var p=Vector3(.123*cos(a),-.209,.123*sin(a))
					bar(p,p+Vector3.UP*.127,.024,.021,STEEL)
					jewelcut(p+Vector3.UP*.088,.028,SUN)
				orient(start,Vector3(-.17-.076*i,-.131+.217*i,0),Basis(Vector3.BACK,-.986)*Basis(Vector3.RIGHT,.3))
		53,75:
			for s in SIDES:
				for i in 9:
					if k==53:
						var p=Vector3(-.117,.245-.053*i,.132)
						bar(p,p+Vector3(-.192,.08-.028*i,.025),.044,.041,"9a541a" if i%2 else "f5c66d",-1.48,.21)
					else:
						var p=Vector3(.114*s,.083-.016*i,.129)
						bar(p,p+Vector3(.112*s,.052-.013*i,0),.028,.026,WHITE if i>4 else "c4501b",-1.28)
			if k==53:glint(Vector3(.102,.153,.294),.034,ICE)
		57,191:
			for i in 8:
				metal(.167+i*.018,0,0,.014,.061,.059,GOLD if i%2 else NIGHT)
			for s in SIDES:
				for j in 8:
					bar(Vector3(-.179-.034*j,0,.039),Vector3(-.309-.031*j,.093*s,.033),.018,.012,ICE if j%2 else SKY,-.93)
		59,64:
			for i in range(-2,3):
				for s in SIDES:
					jewelcut(Vector3(.217*s,.091*i,.052+.014*i*i),.032,GOLD if k==59 else LEAF)
			hoop(Vector3.BACK*.187,.094,.094,.017,["ff8047" if k==59 else "72eebd"],.32)
		65:
			for i in 4:
				var p=Vector3(-.201+i*.133,.272-.049*absf(i-1.68),.183)
				bar(p-Vector3.RIGHT*.04,p+Vector3.RIGHT*.039,.022,.018,"476517")
				block(p.x,p.y+.045,p.z,.075,.021,.012,"d2d963")
			for i in 10:
				jewelcut(Vector3(.249*sin(i*.628),-.31,.249*cos(i*.628)),.051,"eab97b",.07)
		70,144:
			for i in 9:
				var p=Vector3(.114-i*.067,.281+.068*sin(i*.71),.086)
				if k==144:p=Vector3(-.221+i*.069,.372+.042*sin(i),.169)
				jewelcut(p,.024,SUN,.23)
			if k==144:
				for i in 5:
					for j in 3:
						metal((i-2)*.191-.039+j*.039,-.387,.071,.018,.054,.025,"30283a")
			else:
				for i in 5:
					metal(.17,-.321+i*.039,0,.079,.024,.086,STEEL if i%2 else GOLD)
		71:
			for s in SIDES:
				ribbon(Vector3(-.39,.13*s,-.047),Vector3(-.264,.45*s,-.09),Vector3(.286,.365*s,-.058),ICE,.022)
			for j in 11:jewelcut(Vector3(.355*cos(j*2.43),.279*sin(j*2.43),.035),.023,"f5c7ff")
		79,85:
			for i in 8:
				var p=Vector3(-.103+i*.031,.27-i*.059,.122)
				if k==79:
					bar(Vector3(.006,.306,.062),Vector3(-.436+.021*i,.342-.073*i,.056),.019,.023,ICE,-1.29)
				else:
					var q=Vector3(.478,.249-.063*i,-.031)
					ribbon(p,Vector3(.231,.324-.086*i,.09),q,"8cfbe3",.013)
		131,196:
			for i in 14:
				var a=i*TAU/14.
				var p=Vector3(.321*sin(a),-.272 if k==131 else -.093,.321*cos(a))
				jewelcut(p,.05,"ff945a",.34)
				bar(p,p+Vector3.UP*.072,.021,.021,NIGHT)
		170,172,198:
			for s in SIDES:
				if k==170:
					for j in 6:
						jewelcut(Vector3(.33*s+.089*cos(j),-.024*s+.094*sin(j),.063),.023,GOLD)
				if k==172:
					for j in 10:
						block(.155*s,-.23+.035*j,.148,.021,.008,.01,"bc935b")
				if k==198:
					ribbon(Vector3(.073*s,-.27,.21),Vector3(.195*s,-.13,.279),Vector3(-.16*s,-.185,.302),GOLD,.013)
		176:
			for i in 12:
				var p=Vector3(.093*sin(i),.21+.129*cos(i*.83),.104*sin(2.4*i))
				bar(p,p+Vector3(.061*cos(i),.107,0),.032,.036,WHITE if i%3==0 else GOLD,-1.28,.27,.77)
				jewelcut(p+Vector3(.071,.139,0),.021,SUN)
			for i in 8:block(0,-.313+.028*i,0,.092,.024,.089,"54252b" if i%2 else "9e6435",.18)
		189:
			for i in 12:
				var a=i*TAU/12.
				metal(.281*cos(a),.267+.179*sin(a),-.211*sin(a),.032,.039,.034,"c0893e")
			hoop(Vector3(0,-.138,.17),.118,.118,.048,[GOLD,STEEL],.08)
			metal(0,-.137,.137,.157,.15,.036,WHITE)
			bar(Vector3(0,-.14,.181),Vector3(.08,-.064,.181),.023,.026,"e64629",-1.2)
		207:
			for j in 7:
				var p = Vector3(-.226+.074*j,-.079-.008*j,.011)
				var q = p + Vector3(.034*sin(j),-.071-.033*(j%2),.009)
				bar(p,q,.058,.035,"6a6575" if j%2 else "8b829e",-.94,.16)
				bar(q,Vector3(0,-.17,.052),.012,.011,"82ffcf",-1.22,.09,.55)
			for i in 14:
				metal(0,.022+.019*i,.059,.104,.014,.117,STEEL if i%3 else NIGHT,-.32)
			for s in SIDES:
				for j in 5:
					var p=Vector3((.11+.032*j)*s,-.168+.027*sin(j*2.31),.022)
					bar(p,p+Vector3(.019*s,.078*cos(j),.019),.014,.016,"60dbb4",-1.24,.23,.61)
		208:
			for i in 32:
				var p=Vector3(.43*cos(i*PI/16),.051,.43*sin(i*PI/16))
				var q=Vector3(.43*cos((i+1)*PI/16),.051,.43*sin((i+1)*PI/16))
				bar(p,q,.023,.014,"75432c")
				if i%3==0:jewelcut(p+Vector3.DOWN*.018,.026,"8df7e8")


# Curved fittings share a tapered segmented stroke. Keep the centre line
# in model space so it reads the same from either side of the board.
func ribbon(a, mid, b, ink, width, count = 12):
	var last = a
	for i in count:
		var t = (i+1.)/count
		var p = a.bezier_interpolate(mid, mid, b, t)
		bar(last, p.lerp(last,-.06), width, width*.87, ink, -.08, .26, .18)
		last = p


func dagger(a, b, leather):
	var d = b-a
	var normal = Vector3(-d.y,d.x,0).normalized()
	var base = a.lerp(b,.32)
	bar(a, base, .058,.067,leather)
	for i in 6:
		var p=a+d*(i*.041+.026)
		bar(p-normal*.034,p+normal*.034+d*.022,.011,.079,GOLD if i%5==0 else "402234")
	for s in SIDES:
		var line=base+s*normal*.117
		bar(base,line,.064,.068,GOLD,-.71,.86)
		jewelcut(line,.041,SUN)
		bar(base+normal*s*.044,b,.058,.058,STEEL if s>0 else ICE,-1.38,.76)
	bar(base+Vector3.BACK*.026,b,.028,.042,"eeeeef",-1.52,.84,.22)
	jewelcut(a,.081,GOLD)
	jewelcut(base+Vector3.BACK*.048,.061,"df4539",.21)


const STONE = Vector3(.297,.193,.036)
const LOOP = Vector3(-.356,-.267,0)
const ROCK_COUNT = 12


func sling():
	# Leading instances are the only pieces released. The leather cradle,
	# finger loop and two plaited cords stay at the thrower's wrist.
	for i in ROCK_COUNT:
		var a = i * 2.39996
		var offset = Vector3(.046*cos(a),.035*sin(a),.024*(i%3-1))
		var p = STONE+offset
		block(p.x,p.y,p.z,.148,.135,.122,
			["6f6870","a09994","4a4145","807472"][i%4],a,.23,-.37,.16)
	for s in SIDES:
		var start = LOOP + Vector3(.04,s*.032,.01)
		var tip = STONE + Vector3(-.05,s*.097,0)
		var arc = start.lerp(tip,.46)+Vector3(-.079*s,.142*s-.052,.017)
		for strand in SIDES:
			var last = start
			for i in 26:
				var t = (i+1.)/26.
				var p = start.lerp(arc,t).lerp(arc.lerp(tip,t),t)
				p += Vector3(-.006*sin(37*t),.01*sin(37*t),.009*cos(37*t))*strand
				bar(last,p.lerp(last,-.14),.022,.023,"d2995d" if strand==1 else "804624",0.,.08)
				last=p
		var edge = STONE + Vector3(.104,.039*s,.028)
		var lower = tip + Vector3(.001,-.039*s,.009)
		bar(tip,edge,.057,.085,"773918",-.39)
		bar(lower,edge,.049,.076,"4b291a",-.42)
		bar(tip+Vector3.BACK*.054,edge+Vector3.BACK*.043,.019,.013,"c79158")
		for i in 5:
			var stitch = tip.lerp(edge,(i+.5)/5.)+Vector3.BACK*.065
			bar(stitch,stitch+Vector3(.008,.016*s,0),.009,.009,"ffdf99")
		jewelcut(tip+Vector3.BACK*.055,.033,GOLD,.08)
	hoop(LOOP,.074,.093,.034,["6d3e26","a76839","ce904f"],0.,21)
	for i in 5:
		bar(LOOP+Vector3(.037+i*.011,-.024+i*.004,0),
			LOOP+Vector3(-.008+i*.011,.048+i*.004,0),.021,.058,GOLD if i%4==0 else "603423")
	for i in 3:
		bar(LOOP+Vector3(0,-.077,0),LOOP+Vector3(.087+i*.021,-.164+i*.035,0),.024,.023,"913327",-1.1)


func hoop(center, rx, ry, width, colors, light = .4, count = 20):
	for i in count:
		var a = TAU * (i + .5) / count
		var p = Vector3(rx * cos(a), ry * sin(a), 0)
		var tangent = Vector3(-rx * sin(a), ry * cos(a), 0) * tan(PI / count) * 1.06
		bar(center + p - tangent, center + p + tangent, width, width, colors[i % colors.size()], 0, .67, light)


# Stepped octagonal lathe around the local Y axis, including front and rear facets.
func collar(y, radius, height, ink, flare = 0., light = 0.):
	for j in 4:
		block(0, y, 0, radius * 1.86, height, radius * .78, ink, 0, 0, flare, .83, light)
		yaw(j * PI / 4.)


func glint(p, radius, color, rays = 4):
	for i in rays:
		var a = i * TAU / rays
		var r = radius * (.62 if i % 2 else 1.)
		bar(p, p + Vector3(cos(a), sin(a), 0) * r, radius * .18, .034, color, -1.5, .4, .86)


func bomb():
	collar(-.343, .156, .068, NIGHT, .84)
	collar(-.26, .252, .117, "353043", .44)
	collar(-.135, .309, .146, "1d1826", .11)
	collar(-.008, .316, .132, "454259", -.09)
	collar(.105, .262, .116, "363345", -.46)
	collar(.172, .16, .065, "625663", -.58)
	collar(-.078, .331, .116, "858196")
	for y in [-.14, -.016]:
		collar(y, .334, .022, "ddd3c8")
	for j in 8:
		var first = mark()
		metal(.314, -.08, 0, .026, .053, .054, NIGHT)
		metal(.329, -.076, 0, .021, .034, .038, "d6b795")
		orient(first, Vector3.ZERO, Basis(Vector3.UP, TAU * j / 8))
	collar(.217, .118, .092, NIGHT)
	collar(.259, .132, .042, "c37934")
	var cord = Vector3(0, .265, 0)
	for i in 9:
		var a = (i + 1) * .19
		var p = Vector3(.17 * (1. - cos(a)), .26 + .184 * sin(a), 0)
		bar(cord, p, .046, .053, "452018" if i % 2 else "905030")
		cord = p
	jewelcut(cord, .128, "ff3904", .92)
	glint(cord + Vector3.BACK * .079, .204, "ffbd19", 10)
	jewelcut(cord + Vector3.BACK * .084, .066, WHITE, 1.)


func spike(a, b, width, color = SKY):
	var v = (b - a).normalized()
	var across = Vector3(-v.y, v.x, 0) * width * .32
	var face = Vector3.BACK * width * .24
	bar(a, b, width, width * .84, BLUE, -1.45, .89, .43)
	bar(a + face, b + face * .2, width * .65, width * .55, color, -1.52, .94, .74)
	bar(a + face + across, b + face * .3, width * .22, width * .42, ICE, -1.52, .76, .92)


func lance():
	spike(Vector3(-.4, 0, 0), Vector3(.59, 0, 0), .143)
	for s in SIDES:
		for i in 3:
			var p = Vector3(-.36 + .178 * i, .085 * s, .035)
			spike(p + Vector3(-.13, .066 * s, 0), p + Vector3(.204, -.04 * s, 0), .066)
			jewelcut(p + Vector3(-.14, s * .134, -.066), .053 - .009 * i, ICE, .83)
	spike(Vector3(-.38, 0, .046), Vector3(-.59, 0, .046), .071)


func sprout():
	var last = Vector3(0, -.35, 0)
	for i in 17:
		var p = Vector3(-.064 * sin(i * .32), -.35 + i * .043, 0)
		if i > 0:
			bar(last, p, .045, .044, "90de22", 0, 0, .49)
		last = p
	for i in 5:
		var side = 1 if i % 2 else -1
		var p = Vector3(-.055 * cos(i * 1.24), -.17 + i * .107, 0)
		var d = Vector3(side * (.33 - .046 * i), .148, 0)
		var green = ["2bbd50", "69cc15", "69eb23", LEAF, "dfef23"][i]
		bar(p, p + d * .49, .1, .058, green, 1.47, 0, .37)
		bar(p + d * .47, p + d, .098, .056, green, -1.52, 0, .37)
		bar(p + Vector3.BACK * .04, p + d, .028, .022, "f5ff83", -1.43, 0, .75)
	hoop(Vector3(0, -.347, 0), .343, .084, .024, [LEAF, WHITE], .86)
	for s in SIDES:
		glint(Vector3(s * .295, .184 * s + .114, .072), .101, WHITE)


func portal():
	hoop(Vector3.ZERO, .327, .444, .112, ["192bb9", "353cfa", "3659f9"])
	hoop(Vector3(0, 0, .06), .315, .43, .054, [SKY, "618aff", "a3ffff"], .89, 32)
	hoop(Vector3(0, 0, .02), .25, .363, .032, ["8054fb", "7abfff"], .86)
	for i in 12:
		var t = TAU * i / 12
		var p = Vector3(.354 * cos(t), .476 * sin(t), -.01)
		bar(p, p + Vector3(-.151 * sin(t), .174 * cos(t), -.03), .063, .06, BLUE, -1.48, .72, .78)
		jewelcut(p + Vector3.BACK * .06, .043 if i % 3 else .069, ICE, .98)


func horn():
	var p = Vector3(-.435, -.07, 0)
	for i in 15:
		var a = (i + 1.) * .089
		var q = Vector3(-.435 + .753 * sin(a), -.07 + .635 * (1. - cos(a)), .072 * a * a)
		var start = mark()
		var r = .049 + .146 * pow((i + 1.) / 15., 2.4)
		collar(0, r, .08, "ba5f13" if i % 4 == 0 else GOLD, .11)
		if i in [0, 4, 9, 13, 14]:
			collar(.017, r + .021, .029, SUN)
		if i == 14:
			collar(.042, r * .79, .018, "733013")
			collar(.056, r * .53, .015, "401922")
		if i in [6, 8, 10, 12]:
			jewelcut(Vector3(0, 0, r * .96), .054, SUN)
		orient(start, (p + q) * .5, Basis(Quaternion(Vector3.UP, (q - p).normalized())))
		p = q
	for s in SIDES:
		var end = Vector3(-.374 + .045 * s, -.418, 0)
		bar(Vector3(-.364, -.094, 0), end, .049, .04, "b01131", 1.03)
	metal(-.366, -.223, 0, .092, .046, .09, SUN)
	for i in 11:
		jewelcut(Vector3(-.21 + .045 * i, -.116 - .106 * sin(.39 * i), 0), .041, "cf6a18")


func comet():
	var start = mark()
	for i in range(-3, 4):
		collar(i * .054, .206 * sqrt(1. - pow(i / 3.7, 2.)), .063, "44202a" if i % 2 else "8a3d25", -.19 * i)
	orient(start, Vector3(.204, 0, 0), Basis(Vector3.BACK, -.8))
	hoop(Vector3(.204, 0, .061), .217, .217, .046, ["ff740b", SUN], .93)
	for i in 12:
		var a = i * TAU / 12
		var p = Vector3(.18, .173 * cos(a), .173 * sin(a))
		bar(p, p + Vector3(-.54 - .12 * sin(3.2 * i), .06 * cos(a), 0), .105, .083,
			["ff4209", "ff9906", "ffdf27"][i % 3], -1.5, .4, .91)
	for i in 6:
		jewelcut(Vector3(.08 + .103 * (i % 3), .092 * sin(i * 1.49), .17), .05, "ff5c00", .87)


func aegis(holy):
	for s in SIDES:
		var start = mark()
		metal(s * .17, .092, 0, .333, .435, .116, GOLD, -.078 * s)
		metal(s * .17, .092, .052, .288, .405, .078, "ffa912" if holy else "21389c", -.078 * s)
		for j in 6:
			var h = .325 - .047 * j
			var x = (.028 + .052 * j) * s
			metal(x, -.117 - h * .5, 0, .061, h, .105, GOLD)
			metal(x, -.089 - h * .5, .045, .055, h, .083, "ffd966" if holy else "1d358a")
		bar(Vector3(0, .386, .022), Vector3(.351 * s, .258, .022), .064, .159, SUN, 0, .8)
		bar(Vector3(0, -.441, .01), Vector3(.347 * s, -.129, .01), .052, .155, SUN, 0, .8)
		bar(Vector3(0, .296, 0), Vector3(s * .31, .246, 0), .109, .107, GOLD, -.48, .76)
		orient(start, Vector3(.012 * s, 0, 0), Basis(Vector3.UP, .28 * s))
	metal(0, -.013, .078, .052, .815, .072, SUN)
	glint(Vector3(0, .059, .132), .299, WHITE if holy else SUN, 4 if holy else 8)
	jewelcut(Vector3(0, .059, .152), .089, WHITE)
	if holy:
		for i in 7:
			var a = i * PI / 6.
			bar(Vector3.ZERO, Vector3(cos(a), sin(a), -.31) * .533, .067, .043, SUN, -1.45, .8, .88)


func plating():
	for j in 3:
		var y = -.33 + .14 * j
		metal(0, y, 0, .716 - j * .035, .171, .154, "1b2547", 0, 0, -.04)
		metal(0, y + .019, .061, .706 - j * .035, .129, .082, "376bae" if j % 2 else "4884bb")
		for s in SIDES:
			jewelcut(Vector3(s * (.278 - .02 * j), y, .109), .061, "ee8327", .07)
	var start = mark()
	block(.213, 0, 0, .62, .071, .084, "823d1a")
	for i in 4:
		metal(.281 + i * .046, 0, 0, .02, .091, .093, GOLD)
	metal(0, 0, 0, .211, .34, .217, STEEL)
	for s in SIDES:
		metal(0, .157 * s, 0, .235, .068, .241, "b5c7de")
	jewelcut(Vector3(0, 0, .114), .091, SUN)
	orient(start, Vector3(-.096, .22, .071), Basis(Vector3.BACK, -.38))
	glint(Vector3(-.147, .013, .141), .152, "ffb80f", 10)


func salvo():
	for i in range(-1, 2):
		var start = mark()
		collar(-.113, .121, .328, "284366")
		for y in [-.241, -.068, .036]:
			collar(y, .133, .041, GOLD)
		collar(.086, .092, .07, NIGHT)
		collar(.11, .113, .048, SUN)
		glint(Vector3(0, .174, .007), .128, SUN, 8)
		bar(Vector3(0, .15, 0), Vector3(0, .59, 0), .066, .071, "ffca19", -1.45, .8, .94)
		bar(Vector3(0, .15, .042), Vector3(0, .593, .022), .032, .034, WHITE, -1.48, .8, 1.)
		orient(start, Vector3(-.17 - .076 * i, -.131 + .217 * i, 0),
			Basis(Vector3.BACK, -.986) * Basis(Vector3.RIGHT, .3))


func eagle():
	# Layered tawny feathers, curved bill and the green sight in the eagle's iris.
	for i in 9:
		var p = Vector3(.079, .165 - i * .052, -.045)
		var q = Vector3(-.482 + .018 * i, .416 - i * .102, 0)
		bar(p, q, .144, .195, ["a75316", "e58b24", "ffe179", "fff2be"][int(i / 3.)], -1.36, .2)
	metal(.028, .104, .018, .498, .364, .249, GOLD, -.25, .14, -.29)
	bar(Vector3(.024, -.012, .024), Vector3(.404, -.071, .03), .127, .24, "ffb11f", -.46)
	bar(Vector3(.344, -.068, .024), Vector3(.46, -.214, .023), .096, .154, "372737", -1.23)
	bar(Vector3(.038, -.04, .17), Vector3(.396, -.092, .159), .026, .036, NIGHT)
	hoop(Vector3(.069, .121, .15), .142, .14, .052, [NIGHT], .0)
	jewelcut(Vector3(.069, .121, .127), .201, "2cb419")
	jewelcut(Vector3(.069, .121, .222), .091, "113823", 0)
	for i in 4:
		var v = Vector3(cos(i * PI / 2.), sin(i * PI / 2.), 0)
		var c = Vector3(.069, .121, .285)
		bar(c + .037 * v, c + .147 * v, .016, .015, LEAF, 0., 0., 1.)
	bar(Vector3(.236, .18, .21), Vector3(-.316, .39, .19), .074, .158, SUN, -.87, .4)


func arrow():
	metal(-.05, 0, 0, .943, .044, .044, GOLD)
	block(-.05, .025, .013, .883, .017, .032, ICE, 0, 0, 0, .44, 1.)
	spike(Vector3(.297, 0, 0), Vector3(.6, 0, 0), .082)
	for s in SIDES:
		spike(Vector3(.409, s * .019, 0), Vector3(.212, s * .126, 0), .057)
		for i in 4:
			var x = -.207 - .061 * i
			spike(Vector3(x, 0, 0), Vector3(x - .162, .129 * s, 0), .052, "3888ff")
	jewelcut(Vector3(.309, 0, .054), .057, WHITE, .98)
	glint(Vector3(.501, 0, .046), .105, ICE)


func scroll(dusk):
	var base = "2c1d37" if dusk else "ffce77"
	var flame = "52ff8f" if dusk else "ff5205"
	for i in range(-3, 4):
		var y = i * .092
		block(0, y, .014 * i * i, .515, .106, .042, base, 0., 0., .022)
		block(-.031, y, .024 + .014 * i * i, .346 - .037 * (i % 3), .018, .019,
			"685243" if dusk else "ac5322")
		var root = Vector3(.251 * (-1 if i % 2 else 1), y, .014 * i * i)
		var tip = root + Vector3(.084 * sin(i * 4.2), .18, .02)
		bar(root, tip, .094, .067, flame, -1.49, .1, .87)
		bar(root + Vector3.BACK * .029, root.lerp(tip, .66), .048, .045, LEAF if dusk else SUN, -1.47, 0, .92)
	for s in SIDES:
		var start = mark()
		collar(0, .066, .601, NIGHT if dusk else "e49a33")
		for sign0 in SIDES:
			collar(sign0 * .283, .076, .059, GOLD)
			collar(sign0 * .319, .042, .021, NIGHT)
		orient(start, Vector3(0, .337 * s, .138), Basis(Vector3.BACK, PI * .5))
	if dusk:
		hoop(Vector3(0, 0, .076), .121, .119, .028, [flame], .94)
		glint(Vector3(0, 0, .075), .215, flame, 8)
	else:
		for s in SIDES:
			bar(Vector3.ZERO, Vector3(.099 * s, -.251, .091), .064, .023, "ae081b", .48)
		hoop(Vector3(0, 0, .094), .115, .115, .057, ["ad0921", "e4191a"], .04, 12)
		jewelcut(Vector3(0, 0, .063), .163, "cf1024", .05)
		glint(Vector3(0, 0, .15), .082, SUN)


func fist():
	block(0, .118, 0, .436, .369, .246, "538419", 0, .03, .25)
	for i in 4:
		var x = -.201 + i * .133
		var off = -.049 * absf(i - 1.68)
		block(x, .271 + off, 0, .137, .242, .228, "85a519", .075)
		block(x, .23 + off, .119, .12, .158, .124, "a1c62e", 0, .03, .08)
		block(x, .187 + off, .184, .082, .066, .023, "d6c691", 0, 0, .24)
	block(.111, .086, .183, .151, .281, .151, "86a521", 1.04)
	collar(-.21, .232, .316, "432639", .04)
	for y in [-.341, -.096]:
		collar(y, .272, .075, STEEL)
		collar(y + .028, .274, .021, GOLD)
	for s in SIDES:
		bar(Vector3(s * .207, -.111, 0), Vector3(.401 * s, -.003, 0), .088, .096, WHITE, -1.52)
		jewelcut(Vector3(s * .153, -.201, .165), .066, GOLD, .14)
	block(0, -.214, .219, .143, .143, .058, "dc1c19", PI / 4.)
	jewelcut(Vector3(0, -.214, .259), .061, SUN)


func banner():
	metal(.172, 0, 0, .054, .911, .057, "6e4125")
	metal(.172, .411, 0, .073, .152, .06, SUN, 0, 0, -1.45)
	for i in 10:
		var t = i / 9.
		var x = .147 - .627 * t
		var y = .131 + .068 * sin(t * TAU)
		var z = .064 * cos(t * TAU)
		block(x, y, z, .086, .402 - .094 * t, .048, "d51a22" if i in range(2, 8) else "9b0c24", 0, -.24)
		block(x, y + .178 - .047 * t, z, .084, .024, .064, "ff8332")
		if i > 6:
			bar(Vector3(x, y, z), Vector3(x - .068, y - .211 - .137 * (i % 2), z), .073, .036, "c8231c", -1.39)
	for s in SIDES:
		bar(Vector3(-.044, .014, .104), Vector3(-.061 + s * .103, .272, .104), .045, .035, SUN, -.76)
		bar(Vector3(.165, -.393, 0), Vector3(.14 + s * .274, -.128, .043), .087, .086, "a65b27", -.87)
	metal(.171, -.288, 0, .086, .078, .079, GOLD)


func moon_fox():
	# Stretched mid-stride over the reflection of its blue spirit.
	for i in 2:
		var first = mark()
		var coat = "f0edff" if i == 0 else "74bdff"
		var chest = WHITE if i == 0 else SKY
		bar(Vector3(-.221, .04, 0), Vector3(.18, .048, 0), .174, .194, coat, .16, 0, .34)
		for s in SIDES:
			var p = Vector3(s * .157, .033, s * .038)
			bar(p, p + Vector3(s * .235, -.193, 0), .075, .093, coat, -1.18)
			bar(p, p + Vector3(s * .167, -.234, -.081 * s), .065, .079, chest, -1.32)
			bar(Vector3(-.17, .044, 0), Vector3(-.43, .12 + .061 * s, 0), .093, .129, coat, .84)
			bar(Vector3(-.416, .12 + .061 * s, 0), Vector3(-.636, .143 + .119 * s, 0), .098, .124, chest, -1.5)
			bar(Vector3(.204, .081, s * .057), Vector3(.132, .275, s * .111), .074, .09, coat, -1.49)
		for j in 5:
			var x = -.192 + .062 * j
			bar(Vector3(x, .102, .091), Vector3(x - .127, .074, .107), .05, .049, ICE, -1.43, 0., .81)
		bar(Vector3(.168, .115, .056), Vector3(.138, -.068, .088), .115, .105, chest, -.73, 0., .62)
		bar(Vector3(.164, .128, .079), Vector3(.063, .212, .092), .047, .068, chest, -1.48, 0., .66)
		block(.227, .055, 0, .201, .154, .205, coat, -.25, -.16, -.26, .2, .55)
		bar(Vector3(.264, .056, 0), Vector3(.43, -.022, 0), .083, .106, chest, -1.53)
		block(.263, .076, .098, .076, .042, .029, "181547", -.56)
		jewelcut(Vector3(.281, .069, .122), .025, SKY)
		orient(first, Vector3(.059, -.083 + .289 * i, -.126 * i),
			Basis(Vector3.BACK, .045 - .127 * i).scaled_local(Vector3.ONE * (1. - i * .34)))
	hoop(Vector3(0, -.318, 0), .407, .058, .024, [SKY, ICE])


func mirror():
	for s in SIDES:
		bar(Vector3(.173 * s, .128, 0), Vector3(.251 * s, .409, 0), .108, .118, "ed7822", -1.52)
		bar(Vector3(.173 * s, .128, .052), Vector3(.237 * s, .345, .042), .064, .052, NIGHT, -1.5)
		bar(Vector3(.25 * s, .036, 0), Vector3(0, -.205, 0), .155, .145, WHITE, -.68)
		block(.097 * s, .021, .111, .119, .044, .032, NIGHT, s * .59)
		jewelcut(Vector3(.096 * s, .019, .129), .033, SKY)
	metal(0, .062, .012, .314, .317, .168, "ea6116", 0, 0, .69)
	metal(0, -.101, .077, .141, .21, .113, "cf4817", 0, 0, 1.3)
	jewelcut(Vector3(0, -.182, .137), .07, NIGHT, 0.)
	for i in 9:
		var a = i * TAU / 9.
		var p = Vector3(.381 * cos(a), .382 * sin(a), -.068)
		var v = Vector3(-sin(a + .7), cos(a + .7), 0)
		bar(p - v * .127, p + v * .129, .105, .049, SUN, -1.52, .88)
		bar(p - v * .101 + Vector3.BACK * .029, p + v * .071 + Vector3.BACK * .029,
			.081, .041, "24d8d5" if i % 2 else "148793", -1.55, .99, .41)
		glint(p + v * .131, .067, WHITE)


func glacier():
	for i in range(-3, 4):
		var p = Vector3(i * .127, -.339, -.057 * (i % 2))
		var top = p + Vector3(.125 + i * .028, .873 - .134 * abs(i) - .114 * abs(i % 2), 0)
		spike(p, top, .148, "43deed")
		spike(p + Vector3(-.032, -.053, .14), p + Vector3(.08, .227 + .096 * cos(i * 2.), .148), .099, ICE)
		jewelcut(top + Vector3(-.134, .007, .071), .039, ICE, .93)


func wing():
	# Scalloped silver flight membranes between the dragon's finger bones.
	var elbow = Vector3(.032, .328, -.03)
	var tips = [
		Vector3(-.49, .277, 0), Vector3(-.49, .078, .021), Vector3(-.39, -.098, 0),
		Vector3(-.238, -.231, .031), Vector3(-.056, -.28, 0), Vector3(.117, -.212, 0)
	]
	for j in 6:
		var tip = tips[j]
		if j > 0:
			for i in 5:
				var p = tips[j - 1].lerp(tip, (i + .5) / 5.)
				p = p.lerp(elbow, .18 * sin(i * PI / 4.))
				bar(elbow, p, .038, .041, ["839ad6", "c5d2ff", "96abe4", "8b9ed8", "6377b1"][i], 1.35, .54)
		bar(elbow, tip + Vector3.BACK * .052, .052, .054, ICE, -1.39, .73)
	bar(elbow, Vector3(-.241, .419, 0), .082, .094, "cfe0ff", -.31, .79)
	bar(Vector3(-.232, .417, 0), tips[0], .059, .073, WHITE, -1.49, .78)
	bar(elbow, Vector3(.215, -.124, 0), .076, .128, "97addd", -.27, .45)
	var last = Vector3(.081, -.295, .047)
	for j in 8:
		var p = Vector3(.294 - .218 * exp(-.57 * j), -.281 + .063 * j, .084)
		bar(last, p, .126 - .009 * j, .091, "b7cdef", -.04, .43)
		bar(p, p + Vector3(-.127, .063, -.015), .052, .047, "90aff4", -1.47, .73)
		last = p
	bar(last, last + Vector3(.201, -.031, 0), .108, .122, ICE, -.81, .68)
	bar(last + Vector3(.017, -.053, 0), last + Vector3(.174, -.122, 0), .043, .098, "8ca1ca", -.54)
	bar(last, last + Vector3(-.148, .151, 0), .051, .067, WHITE, -1.4)
	block(.343, .176, .142, .068, .031, .029, "263371", -.42)
	for i in 17:
		var a = i * .394
		var p = Vector3(.401 * cos(a), -.097 - i * .017 + .078 * sin(a), .241 * sin(a))
		var v = Vector3(-.088 * sin(a), -.01 + .019 * cos(a), .057 * cos(a))
		bar(p - v, p + v, .032, .037, ICE, -.91, .1, .78)


func whisper():
	for i in 6:
		var root = Vector3(-.086, .25 - .056 * i, -.103)
		for j in 8:
			var p = Vector3(-.056 + j * .069, .207 - .106 * i + .079 * sin(i + j * .71), -.111)
			bar(root, p, .077 - .007 * j, .065, ["147c97", "41d3dc", "7ceced"][i % 3], -.54, 0., .46)
			root = p
	var first = mark()
	collar(.253, .154, .089, "32abb6", -.83, .48)
	collar(.146, .219, .139, "3797ab", -.11, .39)
	collar(.034, .212, .103, "54bec5", .07, .44)
	collar(-.077, .165, .129, "6bdad6", .55, .39)
	orient(first, Vector3(-.092, 0, 0), Basis(Vector3.BACK, -.138))
	bar(Vector3(-.224, -.162, .051), Vector3(-.024, -.049, .064), .093, .14, "59c6c5", .44, 0, .45)
	bar(Vector3(-.258, .117, .081), Vector3(-.35, -.016, .081), .047, .07, "a3fff4", -.73, 0, .67)
	bar(Vector3(-.35, -.016, .081), Vector3(-.25, -.026, .099), .029, .048, "87ebdf")
	bar(Vector3(-.252, .081, .124), Vector3(-.121, .127, .22), .043, .039, "153956", -.99)
	bar(Vector3(-.25, .078, .142), Vector3(-.163, .106, .217), .023, .029, WHITE, -.65, .2, .96)
	bar(Vector3(-.258, .142, .131), Vector3(-.096, .178, .208), .034, .052, "218597", -1.16)
	block(-.26, -.075, .098, .091, .018, .053, "233959", -.05)
	block(-.26, -.095, .098, .061, .019, .046, "caffe9", -.07)
	for i in 4:
		var p = Vector3(-.212 + i * .045, .243 + .02 * i, .089)
		bar(p, p + Vector3(.256, .088, .093), .063, .067, "81fff2", -.57, 0, .61)
		bar(p + Vector3(.241, .086, .093), p + Vector3(.548, .075, -.023), .037, .05, "3fded6", -1.49, 0, .66)
	for i in 3:
		hoop(Vector3(-.358 - i * .068, -.112, 0), .017, .062 + i * .057, .014, [SKY], .7, 10)


func requiem():
	# Hood framing empty space, a pair of distant eyes and tattered sleeves.
	hoop(Vector3(0, .198, -.13), .235, .217, .019, ["8873c8", "d9baff"])
	for i in 9:
		var w = .135 + .185 * sin(.34 + i * .338)
		block(0, .085 + .034*i, 0, w, .041, w * .67, "3c305c")
		if i < 7:
			block(0, .094 + .032*i, .083, w * .74, .036, .079, "160e2c")
	for s in SIDES:
		for i in 9:
			var p = Vector3((.019+.138*sin(.28*i))*s, .41-.043*i, .127)
			var q = Vector3((.019+.138*sin(.28*(i+1)))*s, .367-.043*i, .127)
			bar(p, q, .039, .055, "8367af")
			bar(p + Vector3.BACK*.033, q + Vector3.BACK*.033, .012, .013, "e0c7ff", 0, .21, .39)
		bar(Vector3(.024*s,.209,.131), Vector3(.09*s,.234,.131), .029, .018, "baecff", -1.05, .4, .93)
		for i in 10:
			var p = Vector3(.117*s, .097, .01)
			var q = Vector3((.173+.031*i)*s, -.32 + .024*i + .044*cos(i*2.), -.059)
			var bend = p.lerp(q, .52) + Vector3(.065*s,.077,0)
			bar(p, bend, .094, .099, "624994" if i%2 else "9275ca")
			bar(bend, q, .09, .103, "9871ed" if i%2 else "7052b4", -1.4, .21, .16)
		ribbon(Vector3(.082*s, .087, .127), Vector3(.42*s, .124, .12),
			Vector3(.477*s, -.16, .083), "e0cbff", .019)
		for i in 4:
			var p = Vector3((.064 + .026*i)*s, .078, .09)
			bar(p, Vector3((.06+.053*i)*s,-.444+.049*i,.019), .099, .087,
				"392757" if i%2 else "6555a9", -1.43, .12, .12)
		bar(Vector3(.217*s,-.079,.133), Vector3(.045*s,-.084,.192), .063, .055, "b8b2e4")
	jewelcut(Vector3(0,.035,.159), .082, "cda7ff", .7)
	bar(Vector3(0,-.038,.185), Vector3(0,-.48,.187), .088, .049, "f8efff", -1.54, .6, .97)
	glint(Vector3(0,-.084,.209), .142, "eadaff")


# All physical fragments from one impact share a single draw call. Save the
# original transforms so a long render frame cannot stretch the scatter.
func fragments(k):
	for i in 16:
		if k == 16:
			block(0, 0, 0, .067, .191 + .046 * (i % 4), .084, [SKY, ICE, BLUE][i % 3],
				0, 0, -1.54, .86, .61)
		else:
			metal(0, 0, 0, .096 + .036 * (i % 3), .093, .075 + .018 * (i % 4),
				["392333", "a47556" if k == 24 else STEEL, "ff660c"][i % 3], 0, .3, -.41)
	return model.make_device()

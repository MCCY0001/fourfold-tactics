"""隔谷点名 — a variation on the two halves of the Oath, dotted quarter = 80.

The near lookout and the answering lookout occupy opposite banks. The
strings and wind come from the Old Road sessions. The two longer calls are
the actual players from the hall master, over the same open D/A pedal.
All offsets and lengths on the written staves count eighth notes.
"""
import numpy as np
import old_road

PLAN=("隔谷点名",80,6,8,88,"D Dorian / D minor",[
    (1,"Near bank","D5"),(5,"First call","D5 G/D Dsus2 D5"),
    (9,"The watch","Dm9 C6 G6 D5 Dm9 F6 C Am7"),
    (17,"Other bank","Dm G C Dm Em G Am7 D5"),
    (25,"Trade places","Dm C G Dm F C G Asus4"),
    (33,"Footsteps","C Dm/F Em G F/A G C D5"),
    (41,"Below the bridge","Bb Dm/A Gm Am F C/E Gm Asus4"),
    (49,"Count","D5 C/D D5"),(52,"Missing beat","D5"),
    (53,"Far horn","A/D C/D D5"),
    (57,"Climb","Dm F C G Dm Am G Asus4"),
    (65,"Both banks","Dm C F G Em G Am Dm"),
    (73,"All present","D5 G/D Dsus2 D5 A/D C/D D5"),
    (81,"Last torch","Dm C6 G Dsus2 Em7 A5 D5 D5")])
# The silent half of bar 52 must carry only decay. Do not anticipate bar 53.
LEAN=[(1,.013),(9,.008),(17,.028),(25,.003),(33,-.013),(41,.027),
      (49,.009),(52,.0),(53,.031),(57,.019),(65,-.006),(73,.008),(81,.023),(89,.013)]
ACCENT=(0,12,-7,6,15,-9)
DRUM_NOTES={"drum":{"palm":36,"rim":41,"roll":43},
            "skin":{"palm":64,"rim":62,"tip":60,"roll":63}}


def write(c):
    w=c.write
    # D-G-E in two unequal beats. A-C-D answers from the other register.
    question="0:D4:2:69 2:G4:1:76 3:E4:2.78:67|0:E4:1:59 1:D4:2:64 3:C4:1.8:58"
    reply="0:A3:2:60 2:C4:1:65 3:D4:2.9:70|0:G4:1.85:73 2:E4:1:62 3:D4:2.3:55"
    w("reply",8,"5:A3:1:53|"+question)
    w("bow",11,"0:B2:2:56 2:D3:1:60 3:G3:2.9:65|0:F3:1:60 1:E3:1.8:54 3:D3:2.4:55")
    w("reply",12,"5:A3:1:48|0:D4:1.95:68 2:G4:1:73 3:E4:2.94:66|0:F4:3:66 3:A4:1.85:69 5:G4:1:55|0:E4:2.85:61 3:C4:1.8:53 5:D4:1:58|0:E4:3.95:62")
    w("bow",16,"4:A2:1:47 5:C3:1:53|0:D3:2:66 2:G3:1:70 3:E3:2.84:65|0:D3:2.9:57 3:B2:1:59 4:A2:1.8:51")
    w("reply",19,reply)
    w("reply",21,"0:B3:1.8:58 2:E4:1:66 3:G4:2.9:71|0:B4:2.7:74 3:A4:1.95:63 5:G4:1:57|0:E4:2.9:68 3:C4:1:58 4:A3:1.7:51|0:D4:3.98:62")
    # Lower strings take up the question. The wind picks it up in the gap.
    w("bow",25,"0:D3:3:67 3:G3:1:71 4:E3:1.9:62|0:G3:2:66 2:E3:1:59 3:C3:2:58|0:B2:2:57 2:D3:1:61 3:G3:2.5:65|0:A3:1.9:62 2:F3:1:54 3:D3:2.5:55")
    w("reply",26,"4:G4:1:52 5:A4:1:59|0:B4:2.53:64 3:A4:1.9:60|0:F4:2.25:52")
    w("reply",29,"0:A4:2:71 2:C5:1:72 3:A4:2.6:67|0:G4:1:61 1:E4:2:62 3:D4:1.88:56 5:C4:1:53|0:D4:3:65 3:B3:1.9:54 5:D4:1:57|0:E4:3.7:60")
    w("bow",32,"3:A2:2:53 5:B2:1:54|0:C3:4:59 4:E3:2:60|0:F3:2:62 2:A3:1:67 3:F3:2.7:58|0:E3:4.7:62|0:D3:2:56 2:B2:1:50 3:G2:2.2:54")
    w("reply",33,"0:G4:2.95:60 3:E4:2:55|1:D4:3.4:53|2:E4:1:56 3:G4:2.9:64|0:B4:2:65 2:A4:1:58 3:G4:2.35:59")
    w("reply",37,"0:A4:2:69 2:C5:1:75 3:F4:2.94:60|0:G4:2:67 2:B4:1:71 3:D4:2.8:61|0:E4:1:61 1:G4:1.9:63 3:C4:2:52|0:D4:3.7:57")
    # Borrow Bb. With the beat withdrawn, answer in intervals of a sixth.
    w("bow",41,"0:D3:5.8:61|0:F3:2.94:60 3:A3:2.9:68|0:Bb3:2.92:63 3:G3:2:58 5:F3:1:51|0:E3:4.8:57")
    w("reply",42,"3:D4:2.93:53|0:G4:3.82:58 4:F4:2:49|0:E4:3.92:54")
    w("bow",45,"0:A3:4.97:58 5:G3:1:47|0:E3:4:55 4:C3:1.98:52|0:D3:2.86:56 3:Bb2:2.4:54|0:A2:4.6:49")
    w("reply",45,"3:F4:2.94:62|0:G4:1:61 1:E4:2:58 3:C4:1.9:50|0:D4:3.77:54|0:E4:2.75:51")
    w("bow",49,"0:D3:1.92:60 2:G3:1:65 3:E3:2.4:58|0:C3:2.89:49 3:G3:2:54|0:D3:2.23:57 3:A2:1.81:48|0:D3:2.1:54")
    # A whole dotted quarter passes. The far bank answers, then the two
    # players overlap instead of restarting a repeated ostinato.
    w("reply",56,"4:A3:1:50 5:C4:1:54|"+question.split("|")[0]+"|0:F4:2:64 2:A4:1:72 3:C5:2.62:69|0:B4:2:61 2:G4:1:57 3:E4:2.9:59|0:D4:2.9:56 3:G4:1.92:61")
    w("bow",58,"3:A2:2.71:52|0:C3:2:58 2:G3:1:64 3:E3:2.9:61|0:D3:2.8:52 3:B2:1:49 4:D3:1.7:55")
    w("bow",61,"0:F3:1.9:59 2:A3:1:62 3:D4:2.56:68|0:C4:2.9:65 3:A3:2.8:57|0:G3:1.99:61 2:B3:1:68 3:D4:2.9:67|0:E4:2.88:62 3:D4:2.5:56")
    w("reply",61,"0:A4:2.72:63 3:F4:1.95:58|0:E4:2.85:58 3:A4:2.07:65|0:B4:2:70 2:A4:1:61 3:G4:2.94:65|0:E4:1.9:60 2:G4:1:62 3:A4:2.7:70")
    w("reply",65,"0:D5:2.85:78 3:C5:1:71 4:A4:1.93:65|0:G4:2:70 2:E4:1:61 3:D4:2.45:59|0:F4:2:68 2:A4:1:74 3:C5:2.94:72|0:B4:2.85:70 3:G4:1.94:66 5:A4:1:61|0:B4:3.83:71 4:G4:1:61 5:E4:1:60|0:D4:2:69 2:G4:1:75 3:E4:2.88:66|0:A4:2:75 2:G4:1:64 3:E4:1.91:62 5:C4:1:56|0:D4:4.48:65")
    w("bow",65,"0:D3:2:68 2:G3:1:72 3:E3:2.92:61|0:C3:2.93:62 3:G3:2.75:61|0:A3:2.93:66 3:F3:1.9:60|0:D3:4.81:62|0:E3:1.95:63 2:G3:1:68 3:B3:2.7:72|0:B3:2.68:68 3:G3:2.85:58|0:E3:2.67:57 3:A2:2.87:60|0:D3:4.25:65")
    w("reply",74,"3:D4:2.95:52|0:G4:1.9:61 2:E4:3.62:58|0:D4:4.32:52")
    w("bow",77,"0:A2:5.87:51|0:C3:4.96:54 5:A2:1:46|0:D3:5.24:55")
    w("reply",81,question,-12)
    w("bow",83,"0:B2:1.99:52 2:D3:1:57 3:G3:2.82:55|0:E3:3:51 3:D3:2.36:43")
    w("reply",85,"0:B3:2.87:49 3:G4:1.87:53|0:E4:2:52 2:C4:1:47 3:A3:2.2:45|0:D4:5.56:50")
    support(c)
    lookouts(c)


def support(c):
    # Low strings under the woodwind. The bow changes direction on the
    # upbeats before the next pair of bars. A dash means an entire bar off.
    def bass(first,roots,v):
        for i,root in enumerate(roots.split()):
            if root=="-":
                continue
            note=root.rstrip(".~")
            length={"":5.82,".":3.48,"~":10.9}[root[len(note):]]
            c.write("ground",first+i,f"0:{note}:{length}:{v+(2,-3,-1,-4)[i%4]}")
    bass(1,"D2~ - A2. -",46)
    bass(9,"D2 C3 G2 D2. D2 F2 C3 A2.",50)
    bass(17,"D2 G2 C3 D2. E2 G2 A2 D2.",52)
    bass(25,"D2 C3 G2 D2 F2 C3 G2 A2.",55)
    bass(33,"C3 F2 E2 G2 A2 G2 C3 D2.",52)
    bass(41,"Bb2 A2 G2 A2 F2 E2 G2 A2.",50)
    bass(49,"D2. D2. D2. -",48)
    bass(57,"D2 F2 C3 G2 D2 A2 G2 A2",54)
    bass(65,"D2 C3 F2 G2 E2 G2 A2 D2.",60)
    bass(81,"D2 C3 G2 D2. E2 A2 D2~ -",46)
    # Pizzicato anticipations, a two-against-three build, and a final
    # descent back to the pitch of the opening drum.
    w=c.write
    w("pizz",3,"0:D3:1.8:48 3:A2:1.5:45|0:D2:3:55 5:A2:1:39")
    w("pizz",6,"3:G2:1.65:46|0:D2:2.1:54 4:A2:1.7:47|0:D3:1.8:53 3:A2:1.9:44")
    w("pizz",9,"0:D2:2.25:62 3:A2:1.45:53 5:C3:1:48|0:C3:1.8:55 4:G2:1.3:50|0:G2:2.2:56 3:D3:1.48:54|0:D2:2.8:59")
    w("pizz",13,"0:D2:2:58 3:A2:1.77:51|0:F2:2.2:56 2:C3:1:44 4:A2:1.8:56|0:C3:2:58 3:G2:1.75:49|0:A2:2.32:51 4:E3:1.4:44")
    w("pizz",19,"0:C3:2:52 3:G2:2:49|0:D2:1.75:59 4:A2:1.7:50|0:E2:2.2:57 3:B2:1.8:48 5:E3:1:41|0:G2:2.2:55 3:D3:1.4:52|0:A2:1.78:56 2:E3:1:47 3:C3:2.26:52|0:D2:2.37:59 5:A2:1:51")
    w("pizz",25,"0:D2:2.2:59 3:A2:1.7:56|0:C3:2.2:58 3:G2:2:52|0:G2:1.7:57 2:B2:1:49 4:D3:1.7:56|0:D3:2:56 3:A2:1.76:50")
    w("pizz",29,"0:F2:2:58 2:A2:1.3:46 4:C3:1.55:56|0:C3:1.7:55 3:G2:1.68:52|0:G2:2:55 3:B2:1.8:47 5:D3:1:41|0:A2:2.2:56")
    w("pizz",33,"0:C3:1.54:61 2:G2:1.64:55 4:C3:1.5:58|0:F2:1.62:60 2:A2:1.36:51 4:D3:1.63:57|0:E2:1.7:61 2:B2:1.65:52 4:E3:1.64:55|0:G2:2.5:59 3:D3:2.35:54")
    w("pizz",37,"0:A2:2.1:58 3:F2:1.9:52|0:G2:2:61 3:D3:1.51:56|0:C3:1.68:58 2:G2:1.48:51 4:C3:1.47:54|0:D2:3.6:62")
    w("pizz",49,"0:D2:1.65:53|0:C3:1.76:51|0:A2:1.6:49|0:D2:1.64:57")
    steps="0:D2:1.9:59 3:A2:1.3:55 5:D3:1:46|0:F2:1.84:57 2:A2:1.36:48 4:C3:1.34:53|0:C3:2.2:58 3:G2:1.89:51|0:G2:2.4:58 3:B2:1.32:52 5:A2:1:48"
    w("pizz",57,steps,-2)
    w("pizz",61,"0:D2:1.7:59 2:A2:1.61:53 4:D3:1.65:58|0:A2:1.69:61 2:C3:1.68:53 4:E3:1.54:56|0:G2:1.7:62 2:B2:1.6:59 4:D3:1.55:60|0:A2:1.76:63 3:E3:1.8:59 5:A2:1:53")
    w("pizz",65,"0:D2:2.13:65 3:A2:1.9:57|0:C3:2:64 3:G2:2:59|0:F2:2.21:62 3:C3:1.62:57 5:F2:1:54|0:G2:2:65 3:D3:2:58|0:E2:2.24:61 3:B2:1.65:58|0:G2:2:65 3:D3:1.66:58|0:A2:1.68:64 2:E3:1.62:59 4:C3:1.62:60|0:D2:3.1:62")
    w("pizz",81,"0:D2:1.77:52 3:A2:2.01:48|0:C3:2.17:49|0:G2:2:47 3:D3:1.7:45|0:D2:3.2:49")
    w("pizz",86,"0:A2:2.3:46 3:E3:1.7:40|0:D3:2.1:43 3:A2:1.7:42|0:D2:2.9:48")
    # The harp fills the wind's rests instead of shadowing its rhythm.
    w("harp",2,"3:A3:2.38:45 5:D4:1.73:41|3:G4:2.3:47|0:E4:2.97:49 3:D4:2.36:45")
    w("harp",10,"3:C4:2.55:51 4.5:E4:2.15:44|0:G4:2.81:54 4:D4:1.86:48|0:A3:2.6:50 2:D4:2.35:49")
    w("harp",16,"3:A3:2.38:47 5:C4:1.2:51|0:D4:2.93:58 3:A4:1.7:48|1:G4:2.48:51 3:D4:1.94:46 5:B3:1:43")
    w("harp",22,"3:B3:1.8:47 5:D4:1:41|0:E4:2.55:51 3:A3:1.67:47|0:D4:2.37:55 2:G4:1.68:54 4:E4:1.7:49")
    w("harp",25,"0:A3:2.91:54 1:D4:2.56:52 3:F4:2.93:54|1:G4:2.5:51 3:E4:2:47|0:B3:2:48 3:D4:2.68:44|0:A3:2.55:48 2:D4:2.83:49 4:F4:2:54")
    w("harp",31,"3:D4:1.87:47 5:B3:1:40|0:A3:2.48:51 2:D4:1.3:49 4:E4:1.89:53")
    w("harp",40,"2:A3:2.21:48 4:D4:1.85:51|0:F4:3.94:53 3:D4:2.6:46 5:Bb3:1.72:44|1:A3:2.28:46 3:D4:2.8:47|0:G3:2.8:48 3:Bb3:2.8:46|0:A3:2.36:44 3:E4:1.9:46 5:C4:1:42")
    w("harp",45,"0:F3:3:49 3:C4:2.6:47|0:G3:2.65:43 3:C4:2.1:45|0:Bb3:2.2:50 2:D4:1.9:46 4:G4:1.72:48|0:E4:2.63:46 3:A3:2.23:42")
    w("harp",55,"3:A3:2.46:43 5:C4:1.55:44|0:D4:3.4:52")
    w("harp",58,"3:A3:2.76:50 5:C4:1.8:46|0:E4:2.7:48 3:G4:2.4:55|0:D4:2.5:47 3:B3:1.96:43")
    w("harp",63,"0:B3:1.98:51 2:D4:2:54 4:G4:1.97:55|0:A3:2.3:56 2:D4:1.83:54 4:E4:2:58")
    w("harp",65,"0:D4:2.82:56 1:A4:2.33:54 3:F4:2.9:52|0:C4:2.84:52 2:G4:2:56 4:E4:1.81:54|0:F4:2.23:51 3:A4:2.36:54|0:G4:3.6:58 3:D4:2.32:50")
    w("harp",69,"0:B3:1.8:52 2:E4:1.89:54 4:G4:1.66:57|0:G3:2.77:50 3:B3:2.34:53|0:A3:2.7:56 2:C4:2:55 4:E4:1.93:57|0:D4:2.9:58 3:A3:2.49:44")
    w("harp",82,"2:C4:2.5:44 4:E4:2:47|1:D4:2.84:45 3:B3:2.6:43|0:A3:2:42 2:C4:1.4:43 3:D4:2.5:50")
    w("harp",87,"0:D4:4.17:46 3:A3:2.85:40|0:D3:4.87:44")


def lookouts(c):
    # Each cell spans a bar. Left/right players use different skins; a
    # short rim, a brushed roll and a palm stroke never share one attack.
    low={
        "-":"", "D":"0:palm:2.8:74", "d":"0:palm:2.4:63",
        "a":"0:palm:2.7:70 2:rim:.65:51", "b":"3:palm:2.48:68",
        "c":"0:palm:2.6:71 4:palm:1.52:57", "e":"3:palm:2.23:67 5:rim:.72:53",
        "f":"0:palm:2.94:72 3:palm:2.2:63 5:rim:.81:52",
        "g":"0:palm:1.95:71 2:rim:1.2:56 4:palm:1.8:64",
        "h":"0:palm:2.6:74 3:rim:1.15:57 4.5:rim:.9:47",
        "r":"0:palm:2.7:67 3:roll:2.8:54",
        "u":"5:rim:.72:46", "j":"0:palm:1.92:65",
    }
    high={
        "-":"", "H":"0:palm:2.4:65", "h":"3:palm:2.42:67",
        "a":"3:palm:1.95:67 5:tip:.75:49",
        "b":"1:tip:.83:48 2:rim:.84:57 3:palm:2.7:62",
        "c":"0:palm:2.3:66 2:tip:.75:51 4:rim:.8:54 5:tip:.73:46",
        "d":"2:tip:.79:51 3:rim:.72:57 5:rim:.76:49",
        "e":"0:rim:1:56 1.5:tip:.72:44 2:tip:.61:50",
        "f":"1:tip:.83:51 2:rim:.91:55 3:palm:1.85:66 5:rim:.73:52",
        "g":"0:palm:1.65:67 2:rim:1.04:58 4:rim:.93:54",
        "r":"3:roll:2.83:59", "s":"3:palm:1.94:61 4.5:tip:.72:46 5:rim:.67:54",
        "t":"5:tip:.76:47", "v":"0:palm:1.8:62 2:rim:.89:51",
    }
    # Dynamics follow the entire question, not just the repeated attacks.
    form=[
        ("a - c - D - d u", "- h - s - h - r", -2),
        ("a - d e D b a -", "h c a H t e h b", -3),
        ("D b d - a b c d", "s v - b a e h r", -2),
        ("- b c - D e a b", "c H b s d H a v", -1),
        ("g - g b c e g D", "t g - e b H g -", 0),
        ("- - - - - - - u", "- - - - - - - -", -7),
        ("d d d j - - d u", "h h h - H - - r", -4),
        ("a b c b f g f r", "a c s e d b h t", 0),
        ("f c a h g a f D", "d b f c g s a -", 3),
        ("d - b - a - d u", "- h H - h b - t", -4),
        ("a - d - d - - -", "h v - a - h - t", -7),
    ]
    for i,(near,far,level) in enumerate(form):
        for part,cells,patterns in (("drum",near,low),("skin",far,high)):
            assert len(cells.split())==8
            c.write(part,1+8*i,"|".join(patterns[j] for j in cells.split()),level)


def calls(p,c,n):
    """Two four-bar phrases from 八方盟约. Keep the D/A resonance under both."""
    y=np.zeros((n,2),dtype="float32")
    x=p.load("hall")
    # Keep the original portamento. Shorten only the end of a held pitch.
    def call(start,stop,hold,trim):
        a=x[round(start*p.HZ):round(stop*p.HZ)]
        i=round((hold-start)*p.HZ)
        cut=round(trim*p.HZ)
        blend=round(.118*p.HZ)
        t=np.linspace(0,1,blend,dtype="float32")[:,None]
        joined=np.concatenate((a[:i],a[i:i+blend]*(1-t)+a[i+cut:i+cut+blend]*t,a[i+cut+blend:]))
        return p.soften(p.eq(joined,58,11300),.18,.45)
    # Trims are multiples of the sustained G3 or C4 period.
    ask=call(0.,6.39,3.074,45/196)
    answer=call(14.36,20.94,17.13,65/261.63)
    for bar,clip,delay,gain in ((5,ask,-.45,-1.1),(53,answer,.04,0.),
                                (73,ask,-.45,.3),(77,answer,-.06,-.3)):
        p.put(y,clip,(bar-1)*c.width*c.eighth+delay,gain)
    return y*p.amp(-24.9-p.METER.integrated_loudness(y))


def drums(p,c,part,n):
    # Original near drum is pitched around D3, far hand drum around A3.
    near=part=="drum"
    speed=.786 if near else 1.176
    pan=-.49 if near else .57
    mono=np.zeros(n,dtype="float32")
    takes={}
    strikes={}
    for e in c.notes:
        if e.part!=part:
            continue
        kind=e.note
        options=old_road.PERC[kind]
        i=strikes.get(kind,0)
        strikes[kind]=i+1
        start,stop=options[i%len(options)]
        if start not in takes:
            raw=p.sample("pulse",start,stop,40 if near else 73,6700,.0004,.027)
            clip=p.varispeed(raw,speed)
            if kind=="palm":
                # A second resonance a fourth below the hand drum, an
                # octave below the low drum. Retain the skin's struck edge.
                body=p.varispeed(raw,.394 if near else .787)
                body=p.eq(body,43,1170)
                tail=np.zeros(len(body),dtype="float32")
                tail[:len(clip)]=clip
                tail+=body*(.89 if near else .55)
                edge=p.sample("pulse",11.984,12.205,430,4700,.0004,.057)
                tail[:len(edge)]+=edge*(.11 if near else .21)
                clip=tail
            takes[start]=clip
        clip=takes[start]
        gate=min(e.seconds+(.23 if kind=="palm" else .05),len(clip)/p.HZ)
        clip=p.soften(clip[:round(gate*p.HZ)],.0006,min(.16,gate*.34))
        gain=(-26.7 if near else -28.4)+.248*(e.velocity-64)
        gain-={"palm":0.,"rim":5.2,"roll":3.9,"tip":5.45}[kind]
        level=p.amp(gain)
        scale=min(level/old_road.reference(clip),level*4.2/max(abs(clip)))
        offset=round((e.time-.017/speed)*p.HZ)
        if kind=="palm":
            clip=.48*np.tanh(clip*scale/.48)
            scale=1.
        np.add.at(mono,(offset+np.arange(len(clip)))%n,clip*scale)
    stereo=(mono[:,None]*np.sqrt([1-pan,1+pan])).astype("float32")
    # Stone wall reflections cross to the opposite speaker. Tails wrap.
    send=p.eq(mono,91,3100)
    for side in range(2):
        for lag,gain in ((.043,.13),(.117,-.105),(.231,.078),(.349,.044),(.581,.027)):
            t=lag*(.93 if side else 1.04)
            stereo[:,side]+=np.roll(send,round(t*p.HZ))*gain*(1.22 if side==int(near) else .75)
    return stereo


def sustain(p,raw,duration,freq,slur,previous,note):
    """Phrase-specific changes of bow and breath on the Old Road takes."""
    wind=note.part=="reply"
    low=note.part=="ground"
    tied=previous and previous.note!=note.note and abs(note.time-previous.time-previous.seconds)<.12
    attack=.046 if wind and tied else .077 if wind else .132 if tied else .183
    release=.083 if wind and slur else .15 if wind else .177 if slur else .27
    attack=min(attack,duration*.33)
    release=min(release,duration*.51)
    lead=attack*(.72 if tied else .48)
    tail=release*(.76 if slur else .18)
    n=round((duration+lead+tail)*p.HZ)
    # A continuing phrase draws on the steady, middle portion of a take.
    # A new phrase has the player's attack and allows a longer release.
    portion=.44 if tied else .055
    if note.bar>=73:
        portion=.71 if tied else .28
    start=int(max(0,len(raw)-n-.04*p.HZ)*portion)
    clip=old_road.extend(raw[start:],n,freq)
    if wind:
        # Reduce only the amplitude of the recorded tremolo. The breath
        # colour, original pitch movement and phrased dynamics survive.
        hop=240
        levels=np.add.reduceat(clip*clip,np.arange(0,n,hop))/hop
        env=np.sqrt(p.gaussian_filter1d(levels,3.6)+1e-9)
        adjust=np.clip((np.median(env)/env)**.57,.81,1.24)
        clip=clip*np.interp(np.arange(n),np.arange(len(env))*hop+hop/2,adjust).astype("float32")
    clip=p.soften(clip,attack,release)
    crest=.62 if low or 57<=note.bar<=65 else .39
    clip*=np.interp(np.linspace(0,1,n),[0,crest,.88,1],[.91 if tied else .68,1.09,.98 if slur else .73,.61])
    return clip,lead


def space(p,x,part):
    """Asymmetric early canyon reflections and a diffuse, circular tail."""
    from scipy.signal import oaconvolve
    send=p.eq(x.mean(1),132,5100)
    level={"drum":.29,"skin":.39,"reply":.32,"bow":.31,"ground":.18,
           "pizz":.23,"harp":.31,"hall":.19}[part]
    for channel,delays in enumerate(((.049,.077,.103,.167),(.038,.062,.114,.153))):
        ir=np.zeros(p.HZ*2,dtype="float32")
        for j,t in enumerate(delays):
            for i in range(1,11):
                ir[round((.021+i*t)*p.HZ)]+=(-1 if j==1 else 1)*(-.73 if j%2 else .69)**i
        for lag in ((617,997,1559,2011,3557) if channel else (431,1061,1373,2351,3203)):
            diffuser=np.zeros(1+lag*10,dtype="float32")
            diffuser[0]=-.57
            diffuser[lag::lag]=(1-.57**2)*np.power(.57,np.arange(10))
            ir=oaconvolve(ir,diffuser)[:p.HZ*2]
        ir*=level/np.linalg.norm(ir)
        wet=oaconvolve(send,ir)
        wet[:len(ir)-1]+=wet[len(x):]
        x[:,channel]+=wet[:len(x)]
    return x

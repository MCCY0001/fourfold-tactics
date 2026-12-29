"""The Old Road · Water's Reply. 4/4, quarter = 72, 42 bars.
All positions are eighth notes within the bar (0...7). Each event has a
notated start and duration, velocity, and optional expressive offset in ms.
The guide describes the leading line as heard. It is not another synth layer.
"""
from dataclasses import dataclass
import mido

BPM = 72
EIGHTH = 30 / BPM
BARS = 42
DURATION = BARS * 8 * EIGHTH
TPQ = 960
FORM = {
    1:"Water | opening", 3:"Question | air", 7:"Reply | countermelody",
    11:"Old steps | variation", 17:"Across the weir | development",
    25:"Crossing | ascent", 31:"Homeward | augmentation", 39:"Wet stones | coda",
}
# Chord symbol at beat one; an optional second symbol at beat three.
# The parallel major at the weir returns through a suspended dominant.
HARMONY = """
D5 Am/E | D5 A5 |
Dm C/E | F Am | G7 G | Dm Asus4 |
Dm C/E | F Am7 | G7 G | Dm Asus4 |
Dm G/D | C6 C | Bm7b5 | Am7 | D5 A5 | D5 |
Gadd9 | Bm/F# | Em7 | Am/E | D/F# | G | Asus4 | Asus4 A |
D5 Dm | Fadd9 | C/E | Dm | G7 | Dm D5 |
D5 | C/E | Am7 | Dm Asus4 |
D5 | C/E | D5 | D5 |
Dm | Dm C | Am7 D5 | D5
"""
CHORDS = [s.strip().split() for s in HARMONY.split('|')]
assert len(CHORDS)==BARS
# Small common departures from the grid follow the harp attacks of the take.
# There is no jitter, randomized pitch, or separate clock in the drum part.
LEAN = (
    46,47, 61,60,64,71, 78,74,68,80,
    35,41,39,24,13,0, 17,29,16,32,32,25,17,4,
    12,30,6,4,12,10, 11,18,32,18,21,15,6,8,
    20,29,38,22, 46,
)
assert len(LEAN)==BARS+1
PROGRAM = {"theme":73,"reply":73,"bow":42,"harp":46,"pizz":45,"steps":45,"skin":None}
PART_NAME = {"theme":"Flute | thematic guide", "reply":"Low wooden flute",
             "bow":"Solo cello | arco", "pizz":"Cello | pizzicato",
             "harp":"Gut harp", "steps":"Pizzicato | battle only","skin":"Frame drum | battle only"}
NOTES = ("C","C#","D","Eb","E","F","F#","G","Ab","A","Bb","B")


def midi(note):
    return 12*(int(note[-1])+1)+NOTES.index(note[:-1])


@dataclass(frozen=True)
class Note:
    part: str
    bar: int
    slot: float
    duration: float
    note: str
    velocity: int
    late: int

    @property
    def position(self):
        return 8*(self.bar-1)+self.slot

    @property
    def time(self):
        j=self.bar-1
        ms=LEAN[j]+(LEAN[j+1]-LEAN[j])*self.slot/8
        return self.position*EIGHTH+(ms+self.late)/1000

    @property
    def number(self):
        return {"palm":36, "rim":37, "tip":39, "roll":38}.get(self.note) if self.part=="skin" else midi(self.note)


def compose():
    result=[]
    def line(part, bar, phrase):
        # start : pitch : length : dynamic : optional delay
        for p in phrase.split():
            i,n,d,v,*delay=p.split(':')
            event=Note(part,bar,float(i),float(d),n,int(v),int(delay[0]) if delay else 0)
            assert 0<=event.slot<8 and event.duration>0
            assert event.position+event.duration<=8*BARS and 0<event.velocity<128
            result.append(event)

    def score(part, first, data):
        for j, bar in enumerate(data.strip().split('|')):
            line(part,first+j,bar)

    # Two related four-bar sentences, with different pick-ups, note lengths
    # and lower replies. The second keeps moving under the high held E.
    score("theme",2,"""
        7:A4:1:55 |
        0:D5:3:76 3:G5:1:85 4:E5:4:78 |
        0:F5:3:76 3:A5:1:71 4:E5:2:74 6:D5:1:68 7:C5:1:77 |
        0:D5:5:69 7:C5:1:66 |
        0:D5:5:68 7:A4:1:57 |
        0:D5:3:80 3:G5:1:87 4:E5:4:79 |
        0:F5:3:76 3:A5:1:66 4:E5:2:76 6:D5:1:69 7:C5:1:68 |
        0:D5:4:68 7:C5:1.5:67 |
        .5:D5:4.5:68
    """)
    score("theme",11,"""
        4.5:F5:1.5:52 6:G5:2:64 |
        4:E5:2.5:73 6.5:F5:1.5:65 |
        0:D5:2:65 2.5:B4:1:54 4:D5:4:62 |
        0:E5:3.5:58 4:A4:2:56 6:C5:2:72 |
        0:D5:4:65 |
    """)
    score("theme",17,"""
        0:B4:1:54 1:D5:2:51 3:E5:1:52 4:B4:1:54 5:G5:3:62 |
        0:F#5:1:52 4:F#5:4:64 |
        0:G5:2:65 6:G5:2:67 |
        0:A5:1.5:63 6:E5:2:57 |
        0:F#5:1:58 6:F#5:2:61 |
        0:G4:3.5:50 6:D5:2:61 |
        0:E5:10.5:72 |
        4:C#5:1:53 6:E5:2:64
    """)
    score("theme",25,"""
        4:D5:2:71 6:F5:2:75 |
        0:G5:1:75 1:A5:1:77 2:G5:1:74 3:F5:1:84 4:A5:4:86 |
        4:E5:2.5:65 6.5:F5:1.5:70 |
        4:F5:2:80 6:A5:2:89 |
        0:B5:2:94 2:G5:3:79 5:F5:1:71 6:E5:2:72 |
        0:D5:4:74
    """)
    score("theme",31,"""
        0:D5:6:70 6:G5:2:68 |
        0:E5:8:65 |
        0:D5:2:64 2:A4:4:59 6:C5:2:61 |
        0:D5:6:62
    """)
    score("theme",39,"0:A4:3:45 3:D5:4.5:54")
    # The low woodwind first lets the soloist finish. At the far bank its
    # answer is inverted, and is finally allowed to finish in the last phrase.
    score("reply",5,"5:B3:1:53:23 6:A3:1:49:15 | 4:A3:1:53 5:C4:1:56 6:D4:1:48")
    score("reply",9,"4:D4:1:58:18 5:B3:1:51:13 6:A3:1:50 | 4:A3:1:52 5:C4:1:56 6:D4:1.5:45:11")
    score("reply",15,"4:E4:1.6:53:18 6:C4:2:48 | 0:D4:3:48:17")
    score("reply",20,"2:E4:1:52 3:G4:1:54 4:A4:2:48 | 0:F#4:3:54:15 3:E4:1:49 4:D4:1.75:48")
    score("reply",30,"4:A4:1:55 5:G4:1:52 6:E4:1.9:54")
    score("reply",35,"""
        0:D4:3:64 3:G4:1:66 4:E4:3:58 7:D4:1:52 |
        0:C4:2:57 2:G4:1:57 3:E4:1:50 4:G4:2:55 6:E4:1.8:47 |
        0:D4:3:52:16 4:A3:1:47:15 5:C4:1:45 6:D4:3:44:15
    """)
    # Fewer changes under the melody. The cello is foreground in bars 17-24.
    score("bow",1,"0:D2:3.85:46 4:A2:3.55:40:13 | 0:D3:5.3:44:15")
    score("bow",3,"""
        0:D3:3.8:46:-18 4:E3:3.8:48:-11 |
        0:F3:3.45:51:-12 4:E3:3.8:44 |
        0:G2:4:50:-13 4:B2:2:54 6:D3:2:50 |
        0:A2:3.5:48:-5 4:E3:1.7:43 6:A2:1.5:39 |
        0:A2:2.85:52:-12 3:D3:1:55 4:C3:2.8:49 7:E3:1:51 |
        0:F3:3.2:54:-18 4:C3:2.7:48 7:A2:1:44 |
        0:B2:2.85:53 3:D3:1:59 4:G3:2:61 6:E3:1.83:52 |
        0:D3:3.55:53 4:A2:3.5:42:21
    """)
    score("bow",11,"""
        0:D3:3.2:42 4:B2:3.5:49 |
        0:C3:5.6:48 6:E3:1.65:45 |
        0:B2:3:50 3:D3:1:51 4:F3:2.8:54 7:E3:1:47 |
        0:C3:3.8:50 4:A2:3.9:48 |
        0:D3:3.6:42 4:A2:2.6:40 |
        0:D2:3.8:38:25
    """)
    score("bow",17,"""
        0:G3:2:69:-24 2:D4:1.9:73:-19 4:B3:3.85:65:-17 |
        0:A3:1:59 1:B3:2.9:64 4:F#3:3.45:61:-17 |
        0:E3:3:62:-20 3:G3:1:63 4:B3:1.85:67 6:G3:2:65 |
        0:A3:3.4:65:-18 4:C4:1.7:65 6:B3:1:59 7:A3:1:54 |
        0:F#3:3:64:-16 3:E3:1:56 4:D3:3.6:57 |
        0:G3:2.9:68:-20 3:A3:1:64 4:B3:2.9:70 7:D4:1:70 |
        0:A3:3.7:65:-21 4:D4:3.93:66:-17 |
        0:D4:2.95:61:-17 3:C#4:2.6:73 6:A3:1.82:74:-12
    """)
    score("bow",25,"""
        0:D3:3.7:65:-20 4:A2:2:66 6:D3:1.95:67 |
        0:F3:3.8:72:-22 4:C3:2.8:66 7:F3:1:64 |
        0:E3:3.86:63:-13 4:G3:2.9:65 7:E3:1:63 |
        0:D3:2.95:68:-17 3:F3:1:73 4:A3:3.7:75 |
        0:G3:2.8:75:-16 3:D3:1:66 4:B2:1.94:62 6:C3:1.8:60 |
        0:D3:4.5:59:-15 5:A2:2:45
    """)
    score("bow",31,"""
        0:D3:4.65:54 5:A2:2.7:45 |
        0:C3:3.72:54 4:G2:2.8:46 7:E3:1:49 |
        0:A2:3.82:51:-11 4:C3:3.67:50 |
        0:D3:3.88:49 4:A2:3.3:43 |
        0:A3:3.6:45:-17 4:D3:3.6:47 |
        0:C3:3.5:46 4:E3:1.9:44 6:G3:1.75:47 |
        0:A3:3.6:43 4:A2:3.85:38 |
        0:D3:3:42:18
    """)
    score("bow",39,"3:D3:4.9:41:-18 | 0:F3:2.75:44 3:E3:3.8:42 | 0:A2:4.76:43 5:D3:4.6:44 | 2:A2:4.3:36")
    add_harp(score)
    add_steps(score)
    add_skin(score)
    return sorted(result,key=lambda e:(e.position,e.part,e.number))


def add_harp(score):
    # The lower notes are often already present in the performance. The right
    # hand adds a few bright pickups, leaving the last beat free for a breath.
    score("harp",1,"""
        2:D4:4:49:19 5:A4:2.8:41:22 7:E4:2:39:14 |
        0:A3:3.8:45:11 2:D4:2.6:51:12 3:F4:2.6:47 4:A4:3:43:22 |
        1:A3:2.7:51:25 3:F4:2.1:43:17 5:G4:2.2:45:22 7:C5:1:42:10 |
        0:A3:3.6:50:12 2:C4:3:51:14 5:E4:2.75:46:14 |
        0:G3:4:49:17 2:D4:2.8:52:15 3:F4:1.9:53:11 5:G4:2:47:24 |
        0:F4:3.2:52:15 2:A4:2:49:24 3:D5:1.3:40:18 5:E4:2:38:8 |
        1:A3:2:55:11 2:F4:2.1:45 4:E4:3.3:53:19 7:G4:1.7:42:-15 |
        1:C4:2.7:50:20 3:A3:1.5:41:18 4:G4:2.7:51:22 6:E4:2:42:6 |
        0:G3:3.3:50:22 1:B3:2.2:47:18 3:F4:1.5:51 4:G4:2:57:9 6:B4:1.9:48:19 |
        0:A3:2.7:49:15 1:D4:2.8:52:18 3:F4:1:45:17 4:E4:3:48:14 7:A3:1.6:44:-7
    """)
    score("harp",11,"""
        1:F4:1.8:60:12 2:E4:1.6:46:11 3:D4:1.6:57:5 5:B3:2.1:50:15 6:G3:2:47:11 |
        0:C4:2.55:61:9 2:G4:2.4:53:11 3:A4:1.7:61:16 6:E4:2:49:11 7:G4:1.5:46:4 |
        0:B3:2.7:57:17 2:D4:2:55:7 3:F4:2:59:17 5:B4:2:49:13 6:A4:1.6:44:9 |
        0:A3:3:54:14 2:C4:2:45:16 3:E4:2:48:13 4:G4:2.9:58:11 7:C4:1.4:46:8 |
        0:D4:3:60:8 2:A4:2:54:12 4:A3:2:51:21 6:E4:1.7:42:7 |
        0:D4:3:46:6 2:A3:2:38:9
    """)
    score("harp",17,"""
        0:G3:3:47:16 3:D4:2:48:9 6:G4:2:40:21 |
        2:B3:2.7:44:26 3:D4:2.35:49:17 5:F#4:2:50:13 |
        0:E4:2.2:49:17 2:G4:1.75:47:18 3:D5:1.7:44:15 6:B3:2:44 |
        1:A3:3.2:45:20 3:C4:2.7:49:13 6:E4:2.2:41:18 |
        0:D4:3.5:50:11 3:A3:2:47:18 4:F#4:2.7:53:17 6:E4:1:41 7:D4:1.6:45:-9 |
        0:B3:2.6:49:16 2:D4:1.8:58:16 3:G4:1.75:54:17 5:A4:1.62:61:13 6:B4:2.3:52:18 |
        0:A3:3:55:15 2:D4:2.6:53:19 3:E4:2:60:9 5:A4:2.55:54:16 7:D5:2:53:9 |
        0:A3:3:56:18 1:D4:2.2:55:17 2:E4:2.2:51:12 3:A4:1.9:57:9 4:C#5:2.6:64:16 6:E5:1.4:53:4
    """)
    score("harp",25,"""
        0:D4:2.66:65:16 1:A4:1.7:59:12 3:D5:2.1:61:5 5:A4:2.4:50:14 7:E4:1:42 |
        0:F4:3:58:9 3:C4:1.95:53:13 4:A4:2.5:59:18 6:C5:2.1:55:11 |
        0:C4:3.1:52:4 2:G4:1.8:55:18 3:E5:1.8:50:12 5:C5:2.45:52:17 7:G4:1.6:49:3 |
        0:D4:2.4:64:18 2:F4:2:58:14 3:A4:1.9:63:6 5:D5:2:58:9 6:E5:1:52:17 7:F5:1.6:55:9 |
        0:G3:3.2:64:5 0:D4:2.8:63:23 0:B4:3:62:37 3:D5:2.4:52:12 6:G4:2:49:15 |
        0:D4:3.95:56:15 0:F4:3.1:51:28 0:A4:3:53:48 5:A3:2:44:19
    """)
    score("harp",31,"""
        0:D4:2.55:54:15 3:A3:2:51:24 4:E4:2.7:51:21 7:A4:1.55:44:9 |
        0:C4:3:52:16 2:G4:2.3:47:13 4:E4:2:50:17 6:C4:2:43:26 |
        0:A3:3:52:18 2:C4:2.75:51:16 3:E4:2.84:46:12 6:G4:2:46:5 |
        0:F4:2.75:49:27 3:A4:2:46:7 5:E4:2:39:15 7:A3:1.7:42:9 |
        1:F4:1.9:41:13 3:A4:2:45:21 6:D5:2:40:19 |
        0:C4:3:45:15 2:E4:1.85:42:14 5:G4:2.1:43:16 7:E4:1.9:38:6 |
        0:D4:2.8:49:22 2:A3:2.4:44:24 5:D4:2:44:12 |
        0:A3:3.3:39:16 2:D4:2:36:26 |
        3:F4:3:43:19 5:A4:2.8:41:17 |
        0:A3:2.5:44:25 4:G3:3:40:24 6:E4:2:36:11 |
        2:C4:2.6:41:11 4:A3:2.1:35:16 5:D4:2.68:43:29 |
        0:A3:3.1:40:16 2:D4:3.5:38:23
    """)


def add_steps(score):
    # Bass lines are written out. Leave the pickup to the woodwind, anticipate
    # only the more animated changes. The bridge gradually breaks into motion.
    score("pizz",2,"""
        0:D3:2.8:43 4:A2:2:36 |
        0:D2:3:60:-8 3:A2:1:36 4:E2:3:54:3 |
        0:F2:2.6:58:-4 3:C3:1.1:37 4:A2:2.5:47:3 |
        0:G2:2.45:56:-6 4:D3:1.8:42:5 |
        0:D2:3:56:-7 4:A2:2:41:7 |
        0:D2:2:61:-6 2:A2:1.1:40 4:E2:2.4:54 7:G2:1:41:-8 |
        0:F2:2.8:57:-9 3:C3:1.28:46 4:A2:2.4:54 6:E3:1.2:38 |
        0:G2:2.35:61:-8 3:D3:1:44 4:B2:1.75:54 6:G2:1.55:46 |
        0:D2:2.98:56:-7 4:A2:2.3:47:6 7:A3:1:34:-8
    """)
    score("pizz",11,"""
        0:D3:1.72:61:-4 3:A2:1:46:-3 4:G2:1.65:58:8 6:B2:1.1:49 7:D3:1:40:-7 |
        0:C3:2.4:61:-5 3:G2:1:47 4:E3:1.8:52:7 7:C3:1.1:41:-8 |
        0:B2:2.2:60:-7 2:F3:1.15:39 4:D3:2.5:52:5 7:B2:1:44:-8 |
        0:A2:2.5:59:-7 3:E3:1:46 4:C3:1.5:51:7 6:A2:1.7:46 |
        0:D3:2.3:56:-8 3:A2:1:41 4:E3:1.6:47:7 |
        0:D2:3:45 |
        0:G2:3:51:-6 4:D3:2.4:38 |
        0:F#2:2.65:49:-7 4:B2:1.55:40:13 7:F#3:1:34 |
        0:E2:2.9:53:-9 4:B2:1.74:47:6 6:G2:1.33:43 |
        0:A2:2.9:56:-10 3:E3:1.2:44 4:C3:1.94:47:4 7:A2:1:39:-7 |
        0:F#2:2.45:58:-10 3:A2:1:42 4:D3:1.7:52:4 6:A2:1.25:44 |
        0:G2:2.32:60:-8 2:D3:1:45 3:B2:1:48 4:G2:1.6:57:4 6:D3:1.35:47 |
        0:A2:2.1:61:-8 3:E3:1:51 4:A2:1.7:56:2 6:D3:1.66:51 |
        0:A2:1.7:65:-6 2:E3:1:51 3:A2:1:51 4:C#3:2:59:4 6:A2:1.5:51:-9
    """)
    score("pizz",25,"""
        0:D2:2.4:68:-7 3:A2:1:51 4:D3:1.64:63:5 6:E3:1.75:51 |
        0:F2:2.3:67:-8 3:C3:1:55 4:F3:1.44:60:6 6:C3:1.7:50 |
        0:E2:2.99:61:-6 3:G2:1:49 4:C3:1.78:60:6 6:G2:1.55:47 |
        0:D2:2.35:66:-5 2:A2:1:49 3:D3:1:55 4:F3:1.68:63:5 7:A2:1:46:-6 |
        0:G2:2.97:68:-7 3:D3:1:49 4:B2:2:56:5 6:G2:1.68:46 |
        0:D2:3.8:62:-5 4:A2:2:41 |
        0:D3:3.1:51:-5 4:A2:2.47:44 |
        0:C3:2.58:52:-7 3:G2:1:40 4:E3:2.2:43 |
        0:A2:2.45:51:-5 4:C3:1.9:45 6:E3:1.3:37 |
        0:D3:2.83:52:-5 4:A2:1.74:39:7 |
        0:D2:2.85:49:-4 4:A2:2.1:36 |
        0:C3:2.65:44:-3 4:E3:1.8:36:9 |
        0:D3:2.86:45:-8
    """)
    score("steps",7,"2:D3:1:49 6:G3:1.2:45 | 2:F3:1:44 5:C3:1:52 7:E3:1:46 | 2:G3:1:48 5:D3:1:44 | 2:A2:1.2:45")
    score("steps",11,"1:A3:1:43 5:D3:1:48 | 2:E3:1:45 5:G3:1:49 | 3:D3:1:52 6:B2:1.1:48 | 1:E3:1:41 5:A3:1.1:44")
    score("steps",21,"2:D3:1:46 5:F#3:1.3:52 | 1:B2:1:43 5:B2:1:48 7:G3:1:43 | 2:A3:1:53 5:E3:1:55 7:A3:1:46 | 1:A3:1:41 5:E3:1:49")
    score("steps",25,"2:D3:1:57 5:A3:1:54 7:A2:1:49 | 2:F3:1.2:56 5:A3:1:53 7:F3:1:51 | 2:E3:1.24:55 5:G3:1:54 7:E3:1:47 | 1:D3:1:53 5:A3:1:55 6:F3:1:49 | 2:G3:1:63 5:D3:1:48 | 2:D3:1:47")
    score("steps",31,"3:D3:1:42 6:A3:1:37 | 2:E3:1:44 6:C3:1:40 | 3:A2:1:45 5:E3:1:40 | 2:D3:1.2:43")


def add_skin(score):
    # Two half-bar groups, changes of weight and hand. Air at 6, 16, 24 and 30.
    shapes={
        3:"D...p...|d..t....|d...r.t.|d.......",
        7:"D..tP.r.|d.r.P..t|D..r..p.|d..t....",
        11:"D.t.r..t|d..rP.t.|D..tp..r|d.r.p.t.|D...r...|........",
        17:"d.......|....r...|d...p...|D..r..t.",
        21:"d..tP..r|D.r.d.t.|D..rP.tp|D..r....",
        25:"D..rP.tr|D.rtd..t|d..rp.t.|D.trP..t|D..rd.t.|D.......",
        31:"d...r...|D..t..r.|d...p..t|d.......",
        35:"d.....t.|....r...|d.......",
    }
    weight={"D":("palm",78),"P":("palm",58),"d":("palm",66),
            "t":("tip",40),"r":("rim",52),"p":("tip",49)}
    for bar,pattern in shapes.items():
        for j,row in enumerate(pattern.split('|')):
            assert len(row)==8
            for i,key in enumerate(row):
                if key=='.':
                    continue
                n,v=weight[key]
                if bar+j in (11,23,26,28,29):v+=5
                if bar+j>=31:v-=9
                drag=(0,12,4,-5,7,13,6,-7)[i]
                score("skin",bar+j,f"{i}:{n}:1:{v}:{drag}")
    for bar in (10,24):
        score("skin",bar,"6:roll:1.65:57:-16")


def save_midi(path, events):
    seq=mido.MidiFile(type=1,ticks_per_beat=TPQ)
    track=seq.add_track("Water's Reply | D Dorian")
    track.append(mido.MetaMessage("time_signature", numerator=4,denominator=4))
    track.append(mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(BPM)))
    last=0
    for b,changes in enumerate(CHORDS,1):
        when=(b-1)*4*TPQ
        if b in FORM:
            track.append(mido.MetaMessage("marker",text=FORM[b],time=when-last))
            last=when
        for beat,name in enumerate(changes):
            t=when+beat*2*TPQ
            track.append(mido.MetaMessage("text",text=name,time=t-last))
            last=t
    track.append(mido.MetaMessage("end_of_track",time=BARS*4*TPQ-last))
    for j,(part,program) in enumerate(PROGRAM.items()):
        tr=seq.add_track(PART_NAME[part])
        ch=9 if part=="skin" else j
        if program is not None:
            tr.append(mido.Message("program_change",channel=ch,program=program))
        notes=[]
        for e in events:
            if e.part!=part:
                continue
            # Keep the thematic reduction on the grid for legible notation.
            t=e.position*EIGHTH if part=="theme" else e.time
            for sec,v in ((t,e.velocity),(t+e.duration*EIGHTH,0)):
                notes.append((min(BARS*4*TPQ,round(sec*BPM*TPQ/60)),v,e.number))
        # A late finger tap can be followed by an early tap of the same
        # pitch. End the previous MIDI key one tick before rearticulation.
        end_by_note={}
        clean=[]
        for on,off in zip(notes[::2],notes[1::2]):
            pos,_,key=on
            if key in end_by_note:
                i=end_by_note[key]
                clean[i]=(min(clean[i][0],pos-1),0,key)
            clean.extend((on,off))
            end_by_note[key]=len(clean)-1
        last=0
        for pos,v,n in sorted(clean):
            tr.append(mido.Message('note_on' if v else 'note_off',note=n,velocity=v,channel=ch,time=pos-last))
            last=pos
        tr.append(mido.MetaMessage("end_of_track",time=BARS*4*TPQ-last))
    seq.save(path)

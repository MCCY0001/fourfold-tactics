"""Written accompanying parts for the hall and seven regional performances.

Pitch and phrase plans are independent of simulation. Harmony, meters and
accents refer to the edited arrangements, not the prompts of the studio takes.
Write MIDI and the session JSON from the very same events used for the audio.
"""
from dataclasses import dataclass,asdict
import json
import numpy as np
import mido
import soundfile as sf
from scipy import signal
import old_road
import canyon
from old_road_score import midi

# position and duration in notated eighth notes, velocity, part, deviation in ms
@dataclass
class Phrase:
    bar: int
    slot: float
    note: str
    length: float
    velocity: int
    part: str
    ms: int
    at: float
    seconds: float

    @property
    def time(self):
        return self.at+self.ms/1000.

    @property
    def duration(self):
        return self.seconds/old_road.score.EIGHTH


# In 6/8 the pulse is a dotted quarter. In other meters, a quarter.
# Start bars explicitly mark entry, response, cadence and transition.
PLANS={
    "hall":("八方盟约 · 过桥",68,6,8,70,"D Dorian",[
        (1,"The names","D5 G6/D Dm(add9) Am"),(9,"Calm reply","Am7 C Dm D5"),
        (15,"Gates open","Dm C/D G/D Dm"),(23,"The list","G Em/D Am7 Dm"),
        (31,"Answer","D5 G/D C/E Dm"),(39,"Missing beat","Dm Am7 G Em7"),
        (49,"Oath","Dm G6 C Am7"),(57,"Together","D5 G6 F C/E"),
        (65,"Quiet bridge","Am D5 Dm(add9) D5")]),
    "fjord":("冰下的灯",60,4,4,35,"D Aeolian",[
        (1,"Beneath","D5 Am/D Dm D5"),(7,"Flute","Dm Gm Em7b5 A5"),
        (10,"Strings","F C/E Gm Asus4"),(13,"Nearer","Am Dm C A5"),
        (18,"Ice moves","D5 Dm/E Em7b5 Asus4"),(23,"Beacon","Dm Bb(add9) C Dm"),
        (28,"Return","D5 C/E Am7 D5"),(33,"Afterglow","C Am D5")]),
    "altar":("解开最后一环",72,5,4,32,"D minor",[
        (1,"Threshold","D5 Gm E5 A5"),(6,"Oath","Dm Gm Dm/E A5"),
        (11,"Debt","Gm Dm/A Am D5"),(15,"Weight","Dm F Gm A5"),
        (20,"Resistance","D5 Gm C Am"),(24,"Undoing","Bb F C/E Asus4"),
        (27,"Open gate","Dm G6 Am7 D5"),(31,"Ash","D5 A5")]),
    "ferry":("留白 · 渡船",68,3,4,54,"D minor / F major",[
        (1,"Banks","Dm C/E Dm A5"),(9,"Rope","Dm F/A Dm A5"),
        (13,"Depart","Dm Am/C Bb A5"),(21,"Open water","Dm F/A C/E F"),
        (25,"Memory","F Bb C/E Am"),(33,"Wind in wheat","F Bb Gm A5"),
        (41,"Bell","D5 D Gm C/E"),(45,"Home","Dm F C/E A5"),
        (51,"Blank page","Am7 Dm D5 D5")]),
    "capital":("最后一辆车",80,4,4,47,"D major / D Mixolydian",[
        (1,"Stone","D5 A5 G A5"),(5,"Gate","D A/D G/D D"),
        (9,"Hands","D Asus4 C/D A5"),(13,"Carriage","Dm C G A5"),
        (21,"Flag","D5 G C F"),(25,"Promise","D G Asus4 D"),
        (29,"Watch","G A D A5"),(37,"Last carriage","A5 G A D"),
        (43,"Relief","D5 D A7sus4 D5")]),
    "foundry":("山腹的轮轴",84,4,4,50,"D Dorian",[
        (1,"Three rivets","D5 Em7/D A7sus4 D5"),(9,"Drive","Dm C/D G/D Dm"),
        (15,"Catch","G/D Dm7 A7sus4 D5"),(22,"Brass","Dm A7 Dm C"),
        (29,"Two crews","Dm G C/D Dm"),(36,"Joining","D5 G/D Am7 Dm"),
        (43,"Return","Dm C/D G/D D5"),(49,"Brake","A5 D5")]),
    "canyon":canyon.PLAN,
    "mirror":("镜中另一岸",80,4,4,46,"D minor pentatonic",[
        (1,"A reflection","D5 Gsus2 C6 A5"),(5,"Second face","D5 A5 C6 Gsus2"),
        (9,"Ripple","Dm Dm9 C6 Am"),(17,"Echo","D5 C6 Gsus2 D5"),
        (21,"Canon","Dm C6 Gm A5"),(29,"Moon high","D5 Gsus2 C6 Am7"),
        (35,"Vanishing","D5 C6 Dm A5"),(39,"Still water","D5 C6 Gsus2 A5"),
        (45,"Both faces","A5 D5")])
}
PROGRAM={"harp":46,"bow":42,"pizz":45,"reply":73,"skin":None}
ACCENT={
 "canyon":canyon.ACCENT,
 "hall":(8,18,-4,11,17,-9), "fjord":(-8,9,16,13,10,-6,21,6),
 "altar":(-9,15,11,16,0,24,-7,16,3,-13), "ferry":(9,24,16,9,21,-6),
 "capital":(-7,15,8,-15,5,18,11,-7), "foundry":(-3,6,0,8,3,9,-1,4),
 "mirror":(6,14,8,-6,13,10,2,-12)
}
# Match the conductor to performed landmarks. Units are seconds of pickup
# relative to the nominal beat, not a time-stretch of the ensemble recording.
RUBATO={
 "canyon":canyon.LEAN,
 "hall":[(1,.017),(14,.309),(15,.33),(30,.23),(33,.02),(49,.06),(56,-.015),(64,.09),(71,.017)],
 "fjord":[(1,.012),(10,.035),(16,.019),(20,.03),(27,.0),(30,.021),(36,.012)],
 "altar":[(1,-.02),(7,-.02),(18,-.03),(27,-.012),(33,-.02)],
 "ferry":[(1,.194),(5,.193),(9,.184),(15,.142),(21,.138),(34,.186),(41,.064),(45,-.02),(51,.20),(55,.194)],
 "capital":[(1,.005),(4,.013),(13,.0),(20,-.021),(25,-.04),(33,.028),(43,.012),(48,.005)],
 "foundry":[(1,-.006),(9,.018),(16,.013),(26,-.01),(36,.002),(51,-.006)],
 "mirror":[(1,.094),(8,.101),(18,.076),(25,.056),(33,.061),(41,.142),(47,.094)]
}


class Chart:
    def __init__(self,key):
        self.key=key
        self.title,self.bpm,self.beats,self.unit,self.bars,self.mode,self.form=PLANS[key]
        self.width=self.beats*8//self.unit
        self.eighth=60/self.bpm/(3 if self.unit==8 else 2)
        self.length=self.eighth*self.width*self.bars
        self.notes=[]
        self.markers=dict((b,n) for b,n,_ in self.form)
        self.shapes=[]

    def write(self,part,bar,phrase,gain=0):
        # Note onsets belong to a numbered staff. A rest is an empty bar.
        self.shapes.append((part,bar,phrase,gain))
        lean=RUBATO[self.key]
        for j,row in enumerate(phrase.split('|')):
            number=bar+j
            if row.strip() and number>self.bars:
                raise ValueError((self.key,number,row))
            for token in row.split():
                t,n,d,v,*extra=token.split(':')
                slot=float(t)
                velocity=round(float(v)+gain)
                assert 0<=slot<self.width and 0<velocity<128
                offset=ACCENT[self.key][int(slot)]
                offset+=(-24 if part=="bow" else 9 if part=="reply" else 0)
                offset+=int(extra[0]) if extra else 0
                pickup=np.interp(number+slot/self.width,[a for a,b in lean],[b for a,b in lean])
                at=((number-1)*self.width+slot)*self.eighth
                assert at+float(d)*self.eighth<=self.length+.0001,(n,number,t,d)
                self.notes.append(Phrase(number,slot,n,float(d),velocity,part,offset+round(1000*pickup),
                                         round(at,6),round(float(d)*self.eighth,6)))

    def pedal(self,first,roots,vel,space=0):
        for j,root in enumerate(roots.split()):
            if root=='-':
                continue
            # Compositional pedal, one bow per marked root. Spacer and changes
            # of weight deliberately expose the performer's pickups.
            beat=first+j
            length=min(7.9,self.width-space-.27)
            if len(root)>2 and root[-1] in "+~":
                length-=1.35
                v=vel+(5 if root.endswith('+') else -5)
                root=root[:-1]
            else:
                v=vel
            self.write("bow",beat,f"{space}:{root}:{length}:{v}")

    def call(self,part,b,kind,level=0):
        phrases={
            "wood":"0:D4:2.9:63 3:G4:1:69 4:E4:3.78:59|0:F4:2:55 2:E4:1:50 3:D4:2:55 6:C4:1.7:46|0:D4:4:53",
            "bright":"0:D4:2:62 2:G4:1:68 3:E4:2.5:53 6:A4:2:52|1:C5:1:57 2:D5:3.4:61 7:A4:1:43|0:G4:2.8:51 3:E4:1.4:48 5:D4:2:46",
            "mirror":"0:A4:2:57 3:E4:1:53 4:G4:2:59 7:D4:1:46|0:C4:2.6:51 3:D4:2:49 6:A3:2:40",
            "horn":"0:D3:3:64 3:G3:1:70 4:E3:3.8:62 |0:A2:2.8:58 3:C3:1:58 4:D3:3.1:65",
            "gate":"0:D3:3:60 3:G3:1:67 4:E3:2:54 |0:A2:1.8:54 2:C3:1:56 3:D3:2.7:65",
            "waltz":"0:A4:2.6:53 3:G4:1:59 4:E4:2:51|0:F4:2.9:56 3:E4:1:45 4:D4:2:47|0:C4:3.8:50 4:A3:1.6:42|0:D4:4:47",
        }
        self.write(part,b,phrases[kind],level)

    def midi(self,path):
        seq=mido.MidiFile(type=1,ticks_per_beat=960)
        direct=seq.add_track(self.key+" | "+self.mode)
        direct.append(mido.MetaMessage("time_signature",numerator=self.beats,denominator=self.unit))
        direct.append(mido.MetaMessage("set_tempo",tempo=round(self.eighth*2000000)))
        total=self.bars*self.width*480
        tick=0
        for b,label,chord in self.form:
            pos=(b-1)*self.width*480
            direct.append(mido.MetaMessage("marker",text=label,time=pos-tick))
            direct.append(mido.MetaMessage("text",text=chord))
            tick=pos
        direct.append(mido.MetaMessage("end_of_track",time=total-tick))
        programs=PROGRAM if self.key!="canyon" else dict(PROGRAM,ground=43,drum=None)
        for idx,(part,program) in enumerate(programs.items()):
            notes=sorted([e for e in self.notes if e.part==part],key=lambda e:e.time)
            if not notes:
                continue
            tr=seq.add_track(part)
            ch=9 if program is None else idx
            if program is not None:
                tr.append(mido.Message("program_change",channel=ch,program=program))
            events=[]
            previous={}
            for n in notes:
                if program is None:
                    kit=canyon.DRUM_NOTES[part] if self.key=="canyon" else {"palm":36,"rim":37,"roll":38,"tip":39}
                    pitch=kit[n.note]
                else:
                    pitch=midi(n.note)
                start=max(0,round(n.time*480/self.eighth))
                stop=min(total,start+round(n.length*480))
                assert start<stop,(self.key,n)
                if pitch in previous:
                    prev=events[previous[pitch]]
                    assert prev[0]!=start and start>0
                    prev[0]=min(prev[0],start-1)
                events+=[[start,n.velocity,pitch],[stop,0,pitch]]
                previous[pitch]=len(events)-1
            tick=0
            for pos,vel,k in sorted(events):
                tr.append(mido.Message("note_on" if vel else "note_off",channel=ch,note=k,velocity=vel,time=pos-tick))
                tick=pos
            tr.append(mido.MetaMessage("end_of_track",time=total-tick))
        seq.save(path)


def hall(c):
    c.write("harp",1,"0:D3:3:57 2:A3:2.6:45 5:D4:1.7:41|1:A3:3:45 3:G3:2.6:52 5:A3:1:44|0:E4:3:53 3:A3:2.6:44|2:D4:2:47 4:A4:1.6:39")
    c.pedal(5,"D3 A2 C3 D3 D2 - G2~ A2 D3 -",42)
    c.write("reply",8,"3:A3:2.75:42|0:C4:1.8:45 2:D4:3.2:54|3:E4:1.55:48 5:G4:1:47|0:E4:2.7:51 3:D4:2.4:44")
    c.write("harp",12,"0:D4:3:45 1:A3:2.2:41 3:F4:2:45|1:G4:1.8:49 3:E4:2.5:50|0:C4:1.7:42 2:A3:2.5:47 5:D4:1:48")
    c.pedal(15,"D2~ A2 D3 E3 G2 A2 B2+ D3 G2 - B2 E3 A2 C3 D3~ -",47)
    c.write("pizz",15,"0:D3:1.9:54 3:A2:1.4:47|0:C3:2.2:51 4:E3:1.5:44|0:D3:2:54 3:B2:1.6:49|0:G2:2.3:52 5:A2:1:38")
    c.write("reply",18,"0:D4:2:55 2:G4:1:62 3:E4:2.8:52|0:D4:1.8:48 2:B3:1.1:43 3:A3:2:45|3:D4:1.9:47 5:E4:1:53|0:G4:3:57 3:F4:1:44 4:E4:1.75:47|0:D4:3.4:49")
    c.write("pizz",22,"0:D3:2:49 4:A2:1.2:45|0:G2:2.6:57 3:D3:1.9:52 5:B2:1:39|0:E3:2.1:51 3:G3:1.33:49|0:D3:2.3:52 3:A2:1.6:41")
    c.write("harp",25,"0:A3:2.1:50 3:D4:2.2:54|0:E4:2:58 3:A4:2.3:51 4:G4:1.7:43|0:D4:2.5:60 3:A3:2:45|0:C4:2.65:43 2:E4:2.8:54 4:B3:1:39|0:D4:2.8:56 3:A4:2.5:51|2:G4:1.4:46 3:E4:2.6:42")
    c.write("bow",31,"0:D2:4:48 4:A2:2:42|0:D3:4:52|0:G2:3:56 3:B2:2.7:51|0:E3:4.8:49|0:C3:3:51 3:D3:2.75:42|0:A2:4.3:43")
    c.call("bow",37,"gate",-8)
    c.write("harp",34,"1:G4:2:42 3:E4:2.3:48|0:D4:3.1:54 3:A3:2:42|0:E4:2:45 3:C4:1.4:50 5:A3:1:43|0:D4:3.5:48")
    c.write("reply",39,"0:D4:3:46 3:G4:1.3:53 5:E4:3:47|3:A4:1.6:52 5:G4:1:47|0:E4:3:49 3:C4:2.56:42|0:D4:3.6:46")
    c.pedal(42,"D3~ A2~ E3 G2 A2 - D3+ G3 E3 C3 D3 A2 D2 G2+ E3 A2 B2 D3+ F3 E3 A2 D3 -",49)
    c.write("harp",45,"0:A3:2.5:42 3:D4:1.75:45 5:E4:1:43|0:F4:2:48 3:G4:2:51|1:E4:2:46 3:C4:2.3:48|0:A3:2.8:54 3:E4:2:51 5:A4:1:44")
    c.write("skin",48,"3:roll:2.8:44|0:palm:2:63 3:tip:1:43|0:palm:2:54|0:palm:2:61 5:rim:1:41|0:palm:2:49")
    c.write("pizz",49,"0:D2:2.7:63 3:A2:1.8:51|0:G2:2.3:55 4:B2:1.5:51|0:C3:2.8:56 3:G2:1.9:48|0:A2:2.8:56|0:D3:2.9:59 3:A2:1.8:52|0:G2:2.2:54 4:D3:1:46|0:E3:2.4:53 3:A2:1.9:51")
    c.write("reply",52,"0:A4:3.4:58 4:D4:1.8:49|0:G4:2.7:61 3:E4:2.1:56|0:D4:2.9:53 4:C4:1.6:47|0:A3:3:43")
    c.write("harp",55,"0:D3:3:59 2:A3:2:52 3:F4:2.1:53 5:A4:1:54|0:G4:2.2:62 3:E4:2.1:57|0:D4:3:58 3:A4:2.4:55|0:G4:1.6:60 2:B4:1.9:61 3:E4:2.7:55|0:D5:2.6:65 3:A4:2:48|1:G4:2:49 3:E4:2.1:52 5:D4:1:48|0:A3:3.2:53 3:C4:1.6:46|0:D4:3.5:45")
    c.pedal(66,"A2 E3 D3 A2 D2~",41)
    c.write("harp",67,"1:D4:2:44 3:G4:2:48|0:E4:2.4:46 3:C4:2:43|0:A3:2.8:39 4:E4:1.4:41|0:D4:3.25:45 3:A3:2:34")


def fjord(c):
    c.pedal(1,"D2 - A2 D3~ E3 D2",41)
    c.write("harp",1,"4:D4:3:44|2:G4:3.4:41 6:E4:2:46|0:A3:2.8:41 5:D4:3.2:43|4:A4:2.9:40|0:F4:3.8:50 4:E4:3.2:40|1:D4:3.3:46 6:A3:2:35")
    c.write("bow",7,"0:D3:3.75:50 4:G2:3.8:51|0:E2:4.7:51 6:A2:2:42|0:D3:4:41|0:F3:3:52 3:E3:1:45 4:D3:3.9:52|0:C3:2.8:47 4:E3:3:49|0:A2:5:43|0:A2:3.6:50 4:D3:3.8:54|0:C3:3.7:50 4:G2:3:44|0:A2:4:42")
    c.write("harp",8,"2:Bb3:2.75:41 6:A3:2:38|0:D4:4.3:53 5:A4:2:43|4:C4:2:43 6:D4:1.7:46|0:F4:2.6:44 5:G4:2:43|0:E4:3.5:48|4:C4:3:38|0:D4:4.8:42|2:E4:2:44 5:A3:2:41")
    c.pedal(16,"D2~ A2 D3 E3 A2 D3+ E3 G2 Bb2 A2+ C3 E3 A2 D3 C3 A2 G2 D3~ C3 D2",46)
    c.write("reply",17,"4:A3:2.8:45 7:C4:1:44|0:D4:3.6:52 4:E4:3.78:53|0:G4:3:60 3:F4:1:49 4:E4:3.4:56|0:D4:2.94:49 5:A3:2.7:44")
    c.write("pizz",19,"0:D3:1.75:49 4:A2:1.6:43|0:E2:2.8:57 5:A2:1.9:44|0:D3:2.5:51 3:A2:1.85:49|0:E3:1.75:51 4:A2:1.9:44 7:D3:1:41|0:G2:3:56 4:D3:1.7:42|0:Bb2:2.8:53 4:A2:1.8:44|0:A2:2.7:55 3:E3:1.9:48 6:C3:2:50|0:D3:3:53")
    c.write("harp",19,"2:E4:2:48 4:A4:2.6:45|0:G4:2.6:48 5:E4:2:46|0:D4:3.1:49 4:A3:3:44|2:C4:2:45 4:E4:3:53|0:G4:2.75:54 3:D4:2.1:45 6:A4:1.8:53|0:F4:2.8:56 4:D4:2.9:51 6:Bb3:2:45|0:A3:2:48 2:E4:2:54 4:A4:3:55|0:G4:2.75:53 3:E4:2.5:49 6:D4:1.8:50")
    c.write("reply",23,"0:D4:3:61 3:G4:3:68 6:E4:3.8:62|2:F4:2.87:59 5:A4:2.8:63|0:G4:2:60 2:E4:2:53 4:C4:2.9:49|0:D4:4.9:52")
    c.write("harp",28,"0:D4:3.2:44 5:A3:2:42|1:C4:2.7:46 5:E4:2.7:43|0:A3:4:39|3:D4:3:47|0:A3:3.5:44 5:D4:2:37|2:G4:2.8:43 6:E4:2:37|2:C4:2.6:41 4:A3:2:36|0:D4:4.2:42")


def altar(c):
    c.write("harp",1,"0:D3:3:45 6:A3:2:39|0:E4:3:40 6:A3:3:37|4:F3:3:49 8:D4:2:45|0:G3:4.5:47 6:E4:2.2:46|0:C4:3.6:48 6:A3:2:42")
    c.pedal(2,"A2 D2 G2 A2 D2 G2 E2 A2 F2 G2 A2 D2 A2",45,1)
    c.write("skin",2,"0:palm:1:57 6:rim:1:40|0:palm:1.2:54|0:palm:1.3:60 5:tip:1:45 6:palm:1:50|0:palm:1.3:58 4:rim:1:43")
    c.write("pizz",6,"6:D3:1.9:51 8:A2:1:42|0:G2:2:54 6:E3:2:48|0:D2:2.6:58 4:A2:1.6:51 6:D3:1.6:54|0:A2:2.4:50 6:E3:1.68:46|2:C3:1:38 4:F3:2:49 6:A2:1.6:48")
    c.write("reply",9,"2:A3:2.75:52 5:C4:1:47 6:D4:3.4:53|0:F4:3.7:55 4:E4:1.83:51 6:D4:2.8:44|2:G4:3:58 5:F4:1:51 6:E4:3:53|0:A3:3:47 4:C4:2.1:52 7:D4:2.5:49")
    c.write("bow",15,"0:D3:4.8:61 5:G3:1:62 6:E3:3.7:56|0:F3:4:63 4:A3:1.7:65 6:G3:3.4:57|0:D3:3.7:65 4:Bb2:1.9:54 6:G2:3:58|0:A2:4:54 4:E3:1.9:59 6:C#3:2.7:61|0:D3:4:60 6:A2:3:51|0:D2:3:66 3:G2:2.5:62 6:E2:3.6:58|0:G2:3.8:64 4:D3:2:64 6:Bb2:3.7:57|0:C3:3.6:65 4:G3:1.9:66 6:E3:2.9:62|0:A2:6.4:57")
    c.write("harp",14,"4:C4:2.4:44 6:A3:2.9:46|0:D4:3.1:55 6:E4:2.2:47|0:F4:3:53 6:C4:3:45|0:Bb3:2.6:53 3:D4:2.3:51 6:G4:2:55|2:E4:2:51 4:C#4:2:49 6:A3:3:45|0:D4:4:48")
    c.write("skin",15,"0:palm:2:65 6:rim:1:43|0:palm:2:57 4:tip:1:40 6:palm:1:54|0:palm:1:65 5:tip:1:42 6:rim:1:54|0:palm:1:62 6:palm:2:55|0:palm:1.4:60")
    c.write("pizz",20,"0:D2:2.5:61 3:A2:1.5:48 6:E3:2:56|0:G2:2.75:65 3:D3:1.2:47 6:G2:1.8:61 9:A2:1:45|0:C3:2.3:61 4:E3:2:52 6:A2:2.4:56|0:A2:3.6:56")
    c.write("skin",20,"0:palm:2:65 3:tip:1:43 6:palm:1:56 8:rim:1:44|0:palm:1:69 4:tip:1:48 6:palm:1:59|0:palm:2:65 2:tip:1:46 6:palm:2:53 9:tip:1:45|0:palm:1:64|6:roll:2:52|0:palm:1:70 6:palm:1:60|0:palm:1:64 3:tip:1:46 6:rim:1:53|0:palm:1:56")
    c.write("bow",24,"0:Bb2:4.8:61 5:D3:1:56 6:F3:3.78:67|0:A3:3.7:69 4:G3:1.93:60 6:F3:3:62|0:E3:3.8:68 4:G3:1.95:65 6:A3:3.6:71|0:D3:5.6:61 6:G3:1.94:61 8:E3:1.95:57|0:D3:4:52 6:B2:3.5:45|0:A2:3:48 4:C3:1.75:51 6:D3:3.4:48|0:A2:7:43")
    c.write("harp",26,"0:A3:3:53 6:E4:3:46|0:D4:3.42:52 5:G4:1:56 6:E4:3.6:47|0:D4:3.2:49 6:G3:2.7:42|0:C4:3.1:44 5:A3:3.27:42|0:D4:4:50|4:D4:2.8:39 7:A3:2.3:38|0:A3:3.2:41 6:D3:2.7:40")
    c.pedal(31,"D2 A2~",43)


def ferry(c):
    # The missing third beat is where the oar lifts from the water.
    c.pedal(1,"D3 E3 A2 D3 D2 E3 A2 D3 A2 C3 D3~ -",42)
    c.write("harp",1,"4:A3:1.75:44|2:C4:2.2:47 4:E4:2:40|0:F4:3:48 3:E4:1:43 4:D4:2:44|0:A3:2.7:38|2:F4:1.85:41|0:E4:2.5:47 3:C4:1.8:42|2:A3:1.8:46 4:E4:1.8:39|0:D4:3.75:44")
    c.write("reply",8,"4:A3:1.8:45|0:C4:2.8:49 3:D4:2.9:56|0:E4:2.7:51 3:G4:1:57 4:F4:2:48|0:E4:2.2:56 3:D4:2.6:48|0:A3:3.4:42")
    c.write("pizz",9,"0:D2:2.5:48|0:A2:2:49 4:C3:1.3:43|0:D3:2.4:45|0:A2:1.94:46")
    c.pedal(13,"D2 C3 Bb2 A2 D3 C3 E3~ A2 D3 F3 A2 C3",45)
    c.write("harp",13,"0:D4:2.3:52 2:F4:2.6:44 4:A4:1.6:45|2:E4:1.9:47 4:A3:1.5:43|0:Bb3:1.95:47 3:F4:1.75:50|2:E4:1.6:43 4:C4:2:44|0:D4:2.9:51 3:F4:1.64:42 5:A4:1:36|0:G4:2:53 2:E4:2:48 5:C4:1:38|0:G3:2.8:49 3:D4:1.9:46|0:A3:2:42")
    c.write("reply",19,"2:A3:1.9:44 4:C4:2:53|0:D4:3.6:59|0:F4:2.8:57 3:E4:1:49 4:D4:1.98:51|0:C4:2.8:47 4:A3:1.9:42|0:D4:2.5:49")
    c.write("harp",21,"2:A3:2.3:49 4:F4:1.6:47|0:F3:2.8:53 2:C4:1.75:46 4:A4:1.75:51|0:G3:2.4:52 2:D4:2:47|0:C4:1.75:49 2:E4:1.74:54 4:G4:1.65:46")
    c.write("pizz",24,"4:C3:1:44|0:F2:2.58:57 4:C3:1.4:42|0:Bb2:2.3:54|0:F2:2.29:51 4:A2:1.45:46|0:E2:2.35:57 3:G2:1.6:52|0:C3:2:52|0:A2:2.54:55 4:E3:1.4:46|0:G2:2.38:56|0:D3:2:51 3:F3:1.75:50")
    c.write("bow",25,"0:F3:3:53 3:A3:1:56 4:C4:2:56|0:Bb3:3.6:59 4:F3:1.8:53|0:A3:2.6:61 3:G3:1:57 4:F3:2:54|0:E3:4.4:50|0:C3:2:51 2:D3:2:49 4:E3:1.84:54|0:A2:3.45:47 4:C3:2:49|0:G2:3:53 3:A2:1:49 4:C3:2:51|0:D3:4.3:55")
    c.write("harp",25,"2:C4:2:48 4:A4:1.68:51|1:D4:2:50 3:F4:2:56 5:Bb4:1.3:47|2:F4:1.9:49|0:E4:2.7:51 4:G4:1.88:47|2:G4:2:49 4:D4:1.6:48|0:A3:2:52 2:C4:2.1:49 4:E4:2.25:46|2:Bb3:2:49 4:D4:2:47|0:F4:3:55 3:E4:1:53 4:D4:2:46")
    c.write("bow",33,"0:F3:2.62:62 3:G3:1:53 4:A3:2:61|0:Bb3:4.1:63 4:F3:1.9:55|0:D3:2.8:58 3:F3:1:55 4:A3:1.9:62|0:G3:3.7:65 4:E3:2:60|0:C3:3:57 3:D3:1:63 4:E3:2:58|0:A2:4:53|0:D3:2.7:54 3:E3:1:46 4:F3:2:48|0:A2:4:44")
    c.write("harp",33,"0:F3:2:53 2:A3:1.9:57 4:C4:2:47|0:Bb3:2.1:52 2:D4:2.5:54 4:F4:1.7:53|2:G4:1.7:59 4:D4:1.9:52|0:C4:2:54 2:E4:2.4:53 4:G4:2:47|0:E4:2.8:60 3:G4:1:61 4:A4:2:64|0:C5:3:56 3:A4:2.4:44|0:G4:3:47 4:E4:1.5:42|0:D4:2.6:46")
    c.pedal(41,"D3 A2 D3 - G2 E3 C3 A2 D3 F3 A2 C3 D3 D2~",42)
    c.call("reply",43,"waltz",-6)
    c.write("harp",47,"0:A3:2:43 2:D4:2:46|0:G4:2:50 3:E4:1.8:44|2:F4:2.15:44 4:D4:1.8:42|0:C4:3:47|0:A3:2.63:43 4:C4:2:46|0:D4:4:44|2:F4:1.8:41 4:E4:2:39|0:D4:3:44 3:A3:1.87:36")


def capital(c):
    # Dotted processional bass. Let the original brass hold notes over it.
    c.pedal(1,"D2 A2 D3~ E3 D3 A2 G2~ D3",48)
    c.write("harp",1,"0:D4:3:52 3:A3:1.8:47 4:D4:2.9:48|0:F#4:3.2:53 3:E4:1:42 4:A3:2.85:43|2:D4:3:45 6:G4:2:49|0:E4:3:47 5:A3:2.7:41")
    c.write("pizz",3,"0:D2:2.8:55 4:A2:2:49|0:A2:2.7:50 6:E3:1:42|0:D3:2.91:53 3:A2:1:41 4:D3:2:46|0:A2:2:49|0:G2:2.9:53 4:D3:2:45|0:D3:3:51")
    c.write("reply",5,"4:A3:2.9:44 7:C4:1:51|0:D4:2.9:55 3:G4:1:61 4:E4:3:50|0:F#4:3:54 3:G4:1.19:51 5:E4:2.2:50|0:D4:4.3:49")
    c.pedal(9,"D2 A2 D2 A2 D3 C3 G2 A2 D3 G2 A2 D3",45)
    c.write("harp",9,"2:A3:2:42 4:D4:3:49|0:E4:2.75:51 4:A4:2:49|2:C4:2:46 4:G4:2.8:49 7:E4:1.6:40|0:D4:2.8:43|0:A3:2.8:49 4:F4:2:51|0:G4:2.78:51 3:E4:1:44 4:C4:2:42")
    c.write("pizz",13,"0:D3:2.6:56 3:A2:1.4:44 4:D3:2.2:48|0:C3:3:58 4:G2:2.4:50|0:G2:2.8:55 3:D3:1:42 4:G2:1.8:48 7:B2:1:39|0:A2:2.5:52")
    c.write("bow",21,"0:D3:3.75:53 4:A2:2.95:46|0:G2:3.85:57 4:B2:2.95:50|0:C3:2.9:55 3:D3:1:51 4:E3:2.9:54|0:F3:3.6:59 4:C3:2.9:48|0:D3:2.95:62 3:G3:1:65 4:E3:3.8:59|0:G2:3.85:58 4:D3:3:57|0:A2:3:61 3:C3:1:58 4:E3:3:61|0:D3:6.3:52")
    c.write("skin",21,"0:palm:1.7:54 6:tip:1:38|0:palm:2:57 4:rim:1:42|0:palm:2:57 3:tip:1:40 4:palm:1:49|0:palm:2:59 6:roll:2:45|0:palm:1:68 3:tip:1:42 4:palm:2:57|0:palm:1:61 4:rim:1:48|0:palm:2:63 6:tip:1:40|0:palm:2:56")
    c.write("pizz",24,"0:F2:2.7:55 3:C3:1:44 4:F3:1.9:52 7:E3:1:47|0:D2:2.8:65 3:A2:1:46 4:D3:1.82:53|0:G2:3:59 3:D3:1:52 4:B2:2.6:54|0:A2:2.8:64 3:E3:1:49 4:A2:2.8:58|0:D3:4:53")
    c.write("harp",25,"0:D4:3:51 3:A4:1:53 5:G4:2:50|0:D4:2.9:56 4:B3:2.6:51|0:E4:3:57 3:G4:1:51 4:A4:3:53|0:D5:3:57 4:A4:2:50")
    c.pedal(29,"G2 A2 D3 F#3 E3 A2 C3 D3 A2 G2 D3 A2 D2",51)
    c.write("reply",31,"4:A3:2:46 6:D4:2:51|0:E4:3:54 3:G4:1:58 4:F#4:3.8:56|0:E4:3:53 3:D4:1:46 4:C4:2.95:55|0:A3:4:47")
    c.write("pizz",29,"0:G2:2.8:60 3:D3:1:48 4:G3:2.2:58|0:A2:3:62 4:E3:2.3:54|0:D3:2.7:63 3:F#3:1:50 4:A3:2.4:59|0:F#2:3:55 3:A2:1:47 4:D3:2.4:57|0:E2:3:53 4:A2:2.1:50|0:A2:2.8:51 4:E3:2:44|0:C3:2.5:53 4:A2:2:43|0:D3:3:49")
    c.call("bow",42,"horn",-12)
    c.write("harp",38,"0:G3:3:46 4:D4:2.4:51 7:E4:1:45|0:F#4:3:52 4:A4:2:50|2:E4:2.8:49 6:C4:2:41|0:D4:4.6:47")
    c.pedal(44,"D3 A2 G2 D2~",43)
    c.write("harp",44,"0:D4:2.9:49 3:G4:1:57 4:E4:3.77:47|2:A3:2.5:44 5:C4:2:48|0:D4:3.4:49 4:A3:2.2:42|0:D3:3.7:41 5:A3:1.9:34")


def foundry(c):
    c.pedal(1,"D2 G2 E3 A2 D3 B2 C3 D3~",43)
    c.write("pizz",1,"0:D2:1.85:49 4:A2:1.5:43|2:E3:1.4:47 6:G2:1.6:40|0:A2:2.58:50 3:E3:1:48 6:C3:1.4:45|0:D3:2:52|0:D3:1.95:51 3:A2:1:43 4:G2:1.9:46|0:E3:2.8:54 5:B2:1:40|0:C3:2.3:54 3:G2:1:41 4:A2:2:49|0:D2:3.2:45")
    c.write("harp",2,"4:E4:2:52 7:G4:1.92:49|2:A4:1.5:52 5:C5:2:50|0:D5:2.1:52 4:A4:1.5:41||2:D4:2.4:48 5:E4:1:46 6:G4:2:52|2:E4:1.93:53 4:C4:2.5:48|0:D4:2.8:44")
    tooth="0:D2:1.8:57 3:A2:1:46 4:D3:1.9:53 7:A2:1:43|0:C3:1.84:60 2:G2:1:49 5:E3:1.58:54|0:G2:2.2:64 3:D3:1:51 4:B2:1.76:54 6:A2:1.6:43|0:D3:2.7:59 4:A2:1.72:46"
    c.write("pizz",9,tooth,-3)
    c.write("pizz",13,tooth,2)
    c.write("pizz",17,"0:D3:1.65:56 2:A2:1:42 3:F3:1:49 6:D3:1.54:46|0:G2:1.91:58 3:D3:1.1:51 5:B2:1.46:54|0:A2:1.8:58 3:E3:1:47 4:C3:2.4:54|0:D3:2.4:56 6:A2:1.4:42")
    c.write("harp",9,"1:A3:1.7:53 5:D4:1.4:57|0:G4:1.8:56 3:E4:1.54:52 6:C4:1.72:51|2:B3:1.92:47 5:D4:1.72:51|2:F4:1.7:54 5:E4:1.54:49 7:D4:1.65:46")
    c.call("reply",13,"bright",-3)
    c.write("bow",16,"0:D3:3.1:59 3:F3:1:61 4:E3:3.68:55|0:D3:3:62 4:C3:2.75:51|0:B2:4:58 4:G2:2.9:48|0:A2:4:54 5:C3:1.91:49|0:D3:4:52")
    c.write("harp",18,"1:A3:1.75:52 3:D4:2.57:59 6:G4:1.62:54|1:E4:2.82:56 4:C4:1.6:52 6:A3:1.55:48|0:D4:3.6:45")
    c.pedal(22,"D2 A2 D3 G2 D3+ E3 A2 D3 F3 E3 D3 C3 D3~ -",48)
    c.write("skin",22,"0:palm:1:61 3:tip:1:46 6:rim:1:42|0:palm:1:57 4:palm:1:52|0:palm:1:64 2:tip:1:43 5:rim:1:45 7:tip:1:41|0:palm:1:55 6:rim:1:43")
    c.write("harp",23,"2:F4:1.8:49 4:E4:1.5:54 7:C#4:1:43|0:D4:1.8:52 3:F4:1.8:50 6:A4:1.57:47|0:G4:2.6:58 4:E4:2:47|2:D4:1.8:49 5:G4:2:53 7:E4:1.95:45|1:C4:2:47 5:A3:1.6:46")
    c.call("reply",27,"wood",-6)
    c.write("pizz",29,tooth,1)
    c.write("bow",36,"0:D3:2.9:65 3:G3:1:71 4:E3:3.53:62|0:F#3:3:65 3:G3:1:55 4:A3:2.9:64|0:G3:2.5:62 3:E3:1:59 4:C3:2.9:52|0:D3:5:56")
    c.write("harp",33,"0:D4:2.9:56 3:G4:1:62 4:E4:3:51|1:A4:2:56 3:G4:1.6:54 5:E4:1:52 7:C4:1.3:47|0:D4:2.65:57 3:A3:1.37:46 6:F4:1.3:50|0:D4:2.8:53 3:F#4:1:51 4:G4:2:55 6:A4:2:57")
    c.write("skin",35,"6:roll:1.96:49|0:palm:2:68 3:tip:1:51 4:rim:1:53 6:tip:1:47|0:palm:2:64 3:rim:1:49 5:tip:1:45|0:palm:1:61 4:palm:2:54|0:palm:1:56")
    c.write("pizz",38,tooth,-1)
    c.call("reply",42,"wood",-4)
    c.pedal(42,"A2 D3 E3 G2 D3 C3 A2 D3 D2~",44)
    c.write("harp",42,"2:A3:2.8:43 5:C4:2:45|2:D4:2:55 5:A4:1.89:48|1:G4:2:56 4:E4:2.6:47|2:D4:2.4:49 6:B3:1.55:42|0:A3:2.9:43 3:D4:2:51 7:G4:1:45|0:E4:3.3:49 4:C4:2:42|2:D4:2.1:47 6:A3:1.7:41|0:D3:3.4:44")


def mirror(c):
    c.pedal(1,"D3 G2 C3 A2 D3 E3 C3 A2",38)
    c.write("harp",1,"3:A3:2:44 6:D4:2.82:45|3:G4:2.3:49 6:E4:1.9:46|1:C4:2.85:47 4:A3:2:44 7:D4:1.65:41|2:A4:2:44 5:E4:2:42")
    c.call("reply",5,"mirror",-8)
    c.write("harp",6,"4:G4:1.75:52 6:A4:1.4:47|0:C5:1.8:55 3:A4:1.9:47 6:G4:1.8:48|0:E4:2.6:51 3:D4:2.85:45")
    c.pedal(9,"D3 F3 A2 E3 D3 C3 G2 A2 D2~ C3 D3 A2",43)
    c.write("pizz",9,"0:D3:1.8:52 3:A2:1.4:45 6:D3:1.37:44|0:F2:2.4:52 4:C3:1.9:46|0:A2:2.8:48 5:E3:1.28:43|0:D3:2.8:47")
    c.write("harp",11,"3:A3:2:48 6:D4:2.7:51|3:F4:2.8:55 6:E4:2.1:49|0:D4:3.5:52 4:A3:2.5:44")
    c.call("reply",15,"mirror",-6)
    c.write("pizz",17,"0:D2:1.6:51 3:A2:1:47 6:D3:1.49:47|0:C3:1.81:54 3:G2:1.32:49 6:A2:1.45:45|0:G2:2.64:55 3:D3:1.3:49 6:A2:1.75:41|0:D3:3:53")
    c.write("bow",21,"0:D3:3:53 3:G3:1:62 4:E3:3:58|0:C3:3:53 3:E3:1.7:59 5:A3:2.55:55|0:G3:3.8:57 4:F3:1.6:51 6:D3:2:47|0:A2:4.5:44")
    c.call("harp",22,"bright",-5)
    c.call("reply",24,"mirror",-5)
    c.pedal(25,"D2 G2 A2 C3 D3 G2 C3 E3 D3~ A2 C3 D3",43)
    c.write("pizz",26,"0:G2:1.74:51 3:D3:1.7:52 6:G3:1.45:48|0:A2:1.75:56 3:E3:1.45:51 6:C3:1.43:46|0:D3:2.4:52 4:G2:1.35:47 6:A2:1.75:44|0:D2:2.8:55")
    c.write("harp",27,"0:C4:2:50 3:E4:2.3:56 6:A4:2:53|0:G4:2.4:59 3:E4:2:54 6:C4:2:48|0:D4:3:59 3:G4:1:62 4:E4:3.6:58|0:D4:2.5:57 3:A3:2:51 6:D4:2:53|0:C4:2.8:59 3:G4:1.82:55 6:A4:1.75:58|0:C5:2.51:62 3:A4:2:58 6:E4:2:52|0:D4:3.7:47")
    c.call("reply",31,"wood",-5)
    c.write("bow",37,"0:A3:2.6:51 3:E3:1.7:48 5:G3:2.2:47|0:D3:3:51 3:C3:1:48 4:A2:2.8:45|0:D3:4.8:44")
    c.write("harp",38,"4:A3:2:43 7:D4:1.7:40|2:G4:1.75:51 5:E4:2:42|0:C4:2.75:46 3:D4:1.55:44 6:A3:2:43|0:D4:2.8:50 3:E4:1.67:52 6:G4:1.8:49|0:A4:2.7:48 4:E4:1.87:42|0:D4:3.6:45 5:A3:2.5:39")
    c.pedal(40,"A2 G2 C3 D2 A2 G2 D3~",39)
    c.write("reply",43,"3:D4:2:41 5:G4:1.95:47|0:E4:3:44 4:C4:2:39|0:D4:3.6:42")


# Gain contours are phrase-scale not beat-scale. They leave space for written
# answers and prevent isolated high notes covering quieter sections.
CONTOURS={
    "hall":[(0,0.),(18,-.7),(28,-1.8),(42,-1.5),(58,.4),(73,-.2),(86,.1),(96,.8),(103,.7),(111,-.3),(118,.4),(125,-.7)],
    "fjord":[(0,2.),(11,.6),(24,-3.4),(42,-2.6),(54,-2.),(61,.5),(70,2.9),(91,3.2),(108,1.7),(117,1.),(128,.7),(141,.1)],
    "altar":[(0,-2.),(17,-1.),(27,0.),(38,.1),(41,-2.5),(46,-2.),(51,.4),(69,.9),(91,.1),(102,.4),(111,1.7),(121,.3),(136,.2)],
    "ferry":[(0,-1.),(13,0.),(24,.5),(35,.1),(44,-1.),(59,-.7),(66,-1.4),(78,-.3),(88,0.),(96,1.),(110,.8),(123,.7),(145,-.4)],
    "capital":[(0,.5),(7,.3),(24,.4),(29,-1.3),(40,.6),(54,.1),(62,-.7),(80,1.1),(93,.5),(109,.7),(122,1.),(135,1.5),(143,0.)],
    "foundry":[(0,1.9),(23,.6),(39,-.4),(57,-.7),(62,-2.),(75,-.5),(95,.4),(109,-.1),(122,.75),(133,.7),(146,-1.)],
    "mirror":[(0,.5),(17,1.1),(23,.2),(26,-3.6),(51,-2.95),(58,-.9),(65,1.3),(83,.9),(102,1.4),(112,-.2),(126,1.6),(141,0.)]
}
DEPTH={
  "canyon":(-.7,3.25,-1.8,4.6,0.),
  "hall":(-1.25,-.5,-2.,-1.6,-2.9),
  "fjord":(-1.,-1.1,-1.5,-1.8,-3.),
  "altar":(-1.25,-.15,-1.4,-2.,-2.5),
  "ferry":(-2.,-2.,-1.,-2.,-5.),
  "capital":(-.3,-.7,-.5,-.6,-1.5),
  "foundry":(-.4,-.5,-1.,-1.,-1.7),
  "mirror":(-1.,-2.2,-1.55,-1.,-5.)
}
HZ=48000


def read_chart(k):
    chart=Chart(k)
    parts={"hall":hall,"fjord":fjord,"altar":altar,"ferry":ferry,
           "capital":capital,"foundry":foundry,"canyon":canyon.write,"mirror":mirror}
    parts[k](chart)
    chart.notes.sort(key=lambda e:(e.time,e.part))
    return chart


def recorded(p,c,n):
    """Keep the original ensemble, breathe under the returning harp attack."""
    if c.key=="canyon":
        return canyon.calls(p,c,n)
    source=c.key if c.key=="hall" else c.key+"_score"
    x=p.load(source)
    x=p.eq(x,39,15300)
    assert len(x)>n+HZ
    if c.key=="mirror":
        x-=.23*p.eq(x,900,3000)
    x=p.ride(x,5.7)
    x*=p.amp(old_road.envelope(CONTOURS[c.key],len(x)))[:,None]
    # Start/end lie on the same open harmony. Preserve the downbeat while
    # wrapping the room release back over it. Slope is checked after decode.
    decay=min(len(x)-n-8,round(c.eighth*c.width*HZ*.88))
    t=np.linspace(0.,1.,decay,dtype="float32")[:,None]
    x[:decay]=x[:decay]*np.sin(np.minimum(1.,t*14)*np.pi/2)+x[n:n+decay]*np.cos(t*np.pi/2)
    x=x[:n]
    return (x*p.amp(-29.5-p.METER.integrated_loudness(x))).astype("float32")


def perform(p,c,part,n):
    """Articulation follows duration and neighbouring score events."""
    events=[v for v in c.notes if v.part==part]
    if c.key=="canyon" and part in canyon.DRUM_NOTES:
        return canyon.drums(p,c,part,n)
    ground=part=="ground"
    if ground:
        part="bow"
    mono=np.zeros(n,dtype='float32')
    sources={}
    used={}
    levels=dict(zip(PROGRAM,DEPTH[c.key]))
    if ground:
        levels["bow"]=2.1
    for i,e in enumerate(events):
        d=e.seconds
        at=e.time
        bow=(part=="bow")
        airy=(part=="reply")
        seen=used.get(e.note,0)
        used[e.note]=seen+1
        gain=old_road.LEVEL[part]+levels[part]+.245*(e.velocity-64)
        if part=="skin":
            choices=old_road.PERC[e.note]
            first,last=choices[seen%len(choices)]
            clip=p.sample("pulse",first,last,50,6100 if e.note=="palm" else 3000,.0006,.028)
            gain-=3.1 if e.note=="palm" else 4.7
            at-=.017
        else:
            freq=440*2**((midi(e.note)-69)/12)
            choices=sorted(old_road.STRINGS[part],key=lambda q:abs(np.log2(q[2]/freq)))
            choices=[q for q in choices if abs(np.log2(freq/q[2]))<abs(np.log2(freq/choices[0][2]))+.031]
            a,b,hz=choices[seen%len(choices)]
            if c.key=="canyon" and airy and e.note=="E4" and (e.bar in (9,17,35,38,57,81) or e.length>3):
                # Less vibrato on the held E and the first of a pair of calls.
                a,b,hz=8.31,10.58,366.
            speed=round(freq/hz,3)
            if (a,speed) not in sources:
                x=p.sample(old_road.NAMES[part],a,b,45 if part in ("bow","pizz") else 122,14100,.0005,.023)
                sources[a,speed]=p.varispeed(x,speed)
            raw=sources[a,speed]
            if bow or airy:
                connected=(i+1<len(events) and -.15<events[i+1].time-at-d<.155 and events[i+1].note!=e.note)
                if connected:
                    d=events[i+1].time-at
                if c.key=="canyon":
                    clip,lead=canyon.sustain(p,raw,d,freq,connected,events[i-1] if i else None,e)
                    at-=lead
                else:
                    pre=.09 if airy else .142
                    rel=.095 if connected else .24
                    if not bow:
                        rel*=.72
                    pre=min(d*.26,pre)
                    rel=min(d*.43,rel)
                    n0=round((d+pre*.56+rel*(.58 if connected else .19))*HZ)
                    offset=int(min(max(0.,len(raw)/HZ-d-.38),.175)*HZ*(seen%3)/2)
                    clip=p.soften(old_road.extend(raw[offset:],n0,freq),pre,rel)
                    clip*=np.interp(np.linspace(0,1,n0),[0,.3,.58,1],[.78,1.,1.09,.93 if connected else .56])
                    at-=pre*.63
                if bow and midi(e.note)>=57:
                    gain-=1.65
            else:
                gate=min(len(raw)/HZ,d+(.14 if part=="harp" else .01))
                clip=p.soften(raw[:round(gate*HZ)],.001,min(.19,gate*.32))
                at-=(.013 if part=="harp" else .02)/speed
        gain=p.amp(gain)
        g=min(gain/old_road.reference(clip),gain*4.8/max(abs(clip).max(),.0001))
        j=round(at*HZ)
        # Anacrusis belongs at the end of the ring.
        start=j%n
        end=min(len(clip),n-start)
        mono[start:start+end]+=g*clip[:end]
        if end<len(clip):
            mono[:len(clip)-end]+=g*clip[end:]
    pan=-.08 if ground else old_road.PAN[part]
    dry=(mono[:,None]*np.sqrt([1-pan,1+pan])).astype('float32')
    # Early wall reflections in the acoustic room. Circular sends retain tails.
    send=p.eq(mono,140,5100)
    strength=.079 if c.key in ("ferry","fjord","mirror") else .062
    for side,delays in enumerate(((.021,.046,.065,.089),(.031,.039,.056,.078))):
        for j,t in enumerate(delays):
            for k in (1,2,3,4,5,6,7):
                dry[:,side]+=np.roll(send,round(k*t*HZ))*strength*((-.6 if j in (1,2) else .6)**(k-1))
    return dry


def render(p,key,folder):
    c=read_chart(key)
    n=round(c.length*HZ)
    y=recorded(p,c,n)
    if key=="canyon":
        y=canyon.space(p,y,"hall")
    overlay=np.zeros_like(y)
    # Two simultaneous instruments can peak at a note onset. Apply the same
    # slow limiter envelope to the two printable stems to retain nullability.
    voices={}
    for part in dict.fromkeys(e.part for e in c.notes):
        voices[part]=perform(p,c,part,n)
        if key=="canyon":
            canyon.space(p,voices[part],part)
        overlay+=voices[part]
    mixed=y+overlay
    gain=p.amp(-18.97-p.METER.integrated_loudness(mixed))
    from scipy.ndimage import maximum_filter1d,gaussian_filter1d
    envelope=np.maximum(abs(mixed).max(1),abs(y).max(1))*gain
    block=480
    peaks=np.maximum.reduceat(envelope,np.arange(0,n,block))
    drive=np.minimum(1.,.66/np.maximum(.001,maximum_filter1d(peaks,23,mode="wrap")))
    ride=gaussian_filter1d(drive,3.5,mode="wrap")
    f=np.interp(np.arange(n),np.arange(len(ride))*block,ride,period=n).astype("float32")*gain
    y*=f[:,None]
    overlay*=f[:,None]
    mixed=y+overlay
    assert np.isfinite(mixed).all() and abs(mixed).max()<.83
    name="covenant" if key=="hall" else key+"_score"
    for suffix,sound in (("ensemble",y),("counter",overlay)):
        sf.write(p.MASTERS/(name+'_'+suffix+'.wav'),sound,HZ,subtype='PCM_24')
    # Print the written parts separately with the same gain automation.
    # Summing these tracks at unity reconstructs the counter track.
    for part,sound in voices.items():
        sound*=f[:,None]
        assert abs(sound).max()<1.,(key,part)
        sf.write(p.MASTERS/(name+'_part_'+part+'.wav'),sound,HZ,subtype='PCM_24')
    names=dict(old_road.NAMES,ground="brook_bow",skin="pulse",drum="pulse")
    instruments=sorted({names[i.part] for i in c.notes})
    source="hall" if key in ("hall","canyon") else key+"_score"
    p.print_track(name,mixed," ".join([source]+instruments),p.GROVE if key=="hall" else folder,quality=.55)
    if key=="hall":
        sf.write(p.MASTERS/"theme.wav",p.soften(mixed[:24*HZ],.004,.79),HZ,subtype="PCM_24")
    c.midi(p.HERE/'scores'/(key+'.mid'))
    return dict(title=c.title,bpm=c.bpm,beats=c.beats,unit=c.unit,
        pulse="dotted quarter" if c.unit==8 else "quarter",tonality=c.mode,bars=c.bars,
        attack_ms=ACCENT[key],local_offsets=RUBATO[key],frames=n,sr=HZ,stems=["ensemble","counter"],
        counter_parts=list(voices),
        section_start_bar_name_harmony=c.form,added_part_count=len(c.notes),
        eighth_note_parts=c.shapes,source=source,inputs=instruments,mix=name)


def export(p,folder):
    (p.HERE/'scores').mkdir(exist_ok=True)
    scores={k:render(p,k,folder) for k in PLANS}
    (p.HERE/"scores.json").write_text(json.dumps(scores,ensure_ascii=False,indent=2)+'\n')

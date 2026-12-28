"""Acoustic session for Water's Reply. Uses recorded playing and an explicit score.

For a forest-only rerender:
    python tools/audio/old_road.py originals outside-project-masters
The released stems are old_road (complete chamber arrangement) and undertow
(additional articulated strings and hand percussion). All files start at 1.1.1.
"""
import argparse
from dataclasses import asdict
from functools import lru_cache
import json
from pathlib import Path
import numpy as np
from scipy import signal
from scipy.special import expit
import soundfile as sf
import old_road_score as score


# Recorded attack, end of usable decay, measured fundamental in Hz.
# Repeated letters are different takes, not pitch-randomized copies.
STRINGS = {
    "harp":[
        (.023,1.97,293.),(2.972,5.21,328.1),(6.055,8.75,347.5),
        (8.931,10.62,390.9),(12.053,14.47,438.7),(15.097,16.99,390.8),
        (18.116,20.94,348.1),(22.601,25.46,347.9),(25.605,27.87,328.1),
        (28.546,31.32,292.9),(31.478,34.31,260.8),(34.448,37.22,219.7),
        (37.352,40.26,200.7),(40.391,41.96,174.8)],
    "pizz":[
        (.540,1.79,73.3),(2.618,3.94,82.4),(4.570,5.85,86.7),
        (6.486,8.19,98.1),(8.425,9.94,108.6),(10.437,11.85,121.8),
        (12.398,14.99,145.7),(19.447,20.66,219.7),(20.972,24.2,98.1),
        (26.539,27.71,107.8),(30.632,32.76,145.3)],
    "bow":[
        (.255,1.77,73.),(2.043,3.58,92.5),(3.92,6.78,110.),
        (7.34,9.41,124.),(9.59,10.55,139.1),(10.81,12.1,145.9),
        (12.41,14.65,166.2),(14.91,16.52,194.9),(16.84,18.57,219.7),
        (18.89,21.07,245.5),(21.79,25.28,293.)],
    "reply":[
        (.53,2.61,291.6),(3.71,6.57,325.7),(8.12,10.73,365.8),
        (11.83,14.69,389.),(15.9,18.85,437.6),(19.44,22.98,437.4),
        (25.3,26.03,460.5),(26.35,28.09,438.6),(28.47,29.7,390.5),
        (31.56,34.74,290.)],
}
PERC = {
    "palm":[(1.979,2.85),(3.979,4.9),(5.983,6.96)],
    "tip":[(8.735,8.961),(9.236,9.466),(9.735,9.955)],
    "rim":[(9.984,10.27),(11.984,12.27),(13.984,14.27)],
    "roll":[(16.254,16.947),(17.062,17.757)]
}
PAN={"harp":-.36,"reply":.26,"bow":.16,"pizz":-.12,"steps":.30,"skin":-.17}
LEVEL={"harp":-29.1,"reply":-32.1,"bow":-31.5,"pizz":-29.6,"steps":-32.5,"skin":-29.0}
# Fader targets refer to the loudest 95 ms of the unmastered instrument.
NAMES={"bow":"brook_bow","pizz":"brook_pizz","harp":"brook_harp","reply":"brook_wind"}
HZ=48000
N=round(score.DURATION*HZ)


def envelope(points,n=N):
    return np.interp(np.arange(n),[x*HZ for x,y in points],[y for x,y in points]).astype("float32")


def reference(x):
    hop=HZ//200
    power=np.mean(x[:len(x)//hop*hop].reshape(-1,hop)**2,axis=1)
    return max(float(np.max(np.convolve(power,np.ones(19)/19,'same'))**.5),1.e-6)


def extend(s,desired,hz):
    if len(s)>=desired:
        return s[:desired]
    # A long note may outlast a single bow stroke. Locate a phase-coherent
    # second bow on the sustained core, and change bows during its swell.
    a=int(len(s)*.19)
    b=int(len(s)*.82)
    per=round(HZ/hz)
    n=min(round(HZ*.092),int(len(s)*.18))
    target=s[b-n:b]
    choices=np.lib.stride_tricks.sliding_window_view(s[a:a+2*per+n],n)
    best=a+int(np.argmin(np.mean((choices-target)**2,axis=1)))
    mix=np.linspace(0,1,n,dtype='float32')
    clip=s[:b].copy()
    while len(clip)<desired:
        blend=clip[-n:]*(1-mix)+s[best:best+n]*mix
        clip=np.concatenate((clip[:-n],blend,s[best+n:b]))
    return clip[:desired]


def instrument(p,events,part):
    y=np.zeros(N,dtype="float32")
    source="pizz" if part=="steps" else part
    count={}
    @lru_cache(maxsize=80)
    def take(start,stop,speed):
        key=NAMES[source] if source!="skin" else "pulse"
        low={"harp":110,"reply":136,"bow":48,"pizz":46,"skin":47}[source]
        clip=p.sample(key,start,stop,low,14200,head=.0005,tail=.025)
        return p.varispeed(clip,speed) if speed!=1 else clip

    line=[e for e in events if e.part==part]
    for idx,e in enumerate(line):
        use=count.get(e.note,0)
        count[e.note]=use+1
        d=e.duration*score.EIGHTH
        gain=LEVEL[part]+.26*(e.velocity-64)
        at=e.time
        if source=="skin":
            cuts=PERC[e.note]
            start,stop=cuts[use%len(cuts)]
            x=take(start,stop,1.)
            gain+={"palm":-4.0,"tip":-3.8,"rim":-5.5,"roll":-5.0}[e.note]
            if e.note!="palm":
                x=p.eq(x,120,3200)

            at-=.015
        else:
            hz=440.*2**((e.number-69)/12)
            options=sorted(STRINGS[source],key=lambda t:abs(np.log2(hz/t[2])))
            choices=[t for t in options if abs(np.log2(hz/t[2]))-abs(np.log2(hz/options[0][2]))<.037]
            start,stop,freq=choices[use%len(choices)]
            speed=round(hz/freq,3)
            raw=take(start,stop,speed)
            if source in ("bow","reply"):
                # Treat an uninterrupted phrase as successive bow strokes.
                # Neighbouring notes share their release; a written gap, a
                # repeated attack or a breath still ends the current gesture.
                nxt=line[idx+1] if idx+1<len(line) else None
                prev=line[idx-1] if idx else None
                join=.47 if source=="bow" else .23
                slur=bool(nxt and nxt.note!=e.note and nxt.position-e.position-e.duration<join)
                tied=bool(prev and prev.note!=e.note and e.position-prev.position-prev.duration<join)
                if source=="bow":
                    attack=.112 if tied else .139
                    release=.136 if slur else .20
                    gain-=np.interp(e.number,[36,50,55,57,59,62],[-.4,-.1,.2,2.4,1.65,2.05])
                else:
                    attack=.046 if tied else .078
                    release=.072 if slur else .121
                    gain-=max(0,e.number-62)*.115
                if slur:
                    d=nxt.time-e.time
                attack=min(attack,d*.37)
                release=min(release,d*.49)
                lead=attack*(.64 if tied else .55)
                tail=release*(.64 if slur else .22)
                length=round((d+lead+tail)*HZ)
                offset=round(min(.21,max(0,len(raw)/HZ-d-.35))*(use%3)*HZ*.41)
                x=extend(raw[offset:],length,hz)
                if source=="bow" and tied and abs(prev.number-e.number)<=5:
                    # Only a few cents of approach to the target string.
                    direction=np.sign(prev.number-e.number)
                    glide=np.linspace(1.,0.,min(length,round(.127*HZ)))**2
                    read=np.arange(length,dtype=float)
                    read[:len(glide)]+=direction*.008*np.cumsum(glide)
                    read[len(glide):]+=direction*.008*glide.sum()
                    x=np.interp(read,np.arange(length),x).astype("float32")
                x=p.soften(x,attack,release)
                u=np.linspace(0,1,len(x),dtype='float32')
                crest=.58 if 17<=e.bar<=28 else .42
                x*=np.interp(u,[0.,crest,.94,1.],[.91 if tied else .73,1.05,.95 if slur else .64,.65])
                at-=lead
            elif source=="pizz":
                gate=min(len(raw)/HZ,d*(.8 if part=="steps" else .92)+.045)
                x=p.soften(raw[:round(HZ*gate)],.001,min(.14,gate*.28))
                at-=.019/speed
            else:
                gate=min(len(raw)/HZ,d+.24)
                x=p.soften(raw[:round(HZ*gate)],.0006,min(.25,gate*.32))
                at-=.011/speed
                if e.number>=71:
                    gain-=1.9
        # Quiet finger articulations should not be louder at the transient
        # than the palm. Limit the crest of the whole individual note.
        mult=min(p.amp(gain)/reference(x),p.amp(gain+(13 if source=="skin" else 15))/max(float(abs(x).max()),1.e-7))
        clip=x*mult
        i=round(at*HZ)
        if i<0:
            clip=clip[-i:]
            i=0
        length=min(len(clip),N-i)
        y[i:i+length]+=clip[:length]
    return room(p,y,PAN[part],part)


def room(p,y,pan,part):
    # The recorded hall already supplies a late field. Match the spot mics with
    # a sparse, asymmetric set of early reflections and short diffuse decays.
    dry=(y[:,None]*np.sqrt([1-pan,1+pan])).astype('float32')
    send=p.eq(y,115,5700)
    wet=np.zeros_like(dry)
    for side,delays in enumerate(((.0193,.0357,.0521,.0719),(.0247,.0311,.0617,.0791))):
        for k,t in enumerate(delays):
            lag=round(t*HZ)
            feedback=.69-.054*k
            # Four delay lines, attenuated per round trip. Use convolution to
            # avoid applying a long direct-form IIR to a full stereo movement.
            ir=np.zeros(lag*13,'float32')
            ir[lag::lag]=(-1 if k in (1,3) else 1)*np.power(feedback,np.arange(12))
            wet[:,side]+=signal.oaconvolve(send,ir)[:N]
    if part in ("bow","reply","harp"):
        # Wide, dark wooden room. Scattering at unequal delay lengths keeps
        # releases behind the next attack without duplicating it.
        for side,delay in enumerate((2837,3163)):
            for lag in (419,1237,delay,1733,2141):
                g=.57 if lag<1500 else .48
                src=wet[:,side].copy()
                ir=np.zeros(lag*10+1,'float32')
                ir[0]=-g
                ir[lag::lag]=(1-g*g)*np.power(g,np.arange(10))
                wet[:,side]=signal.oaconvolve(src,ir)[:N]
    dry+=wet*(.055 if part in ("skin","steps","pizz") else .113)
    return p.soften(dry,.015,.24)


def performance(p):
    x=p.load('brook_live').copy()
    assert x.shape[1]==2 and len(x)>=N+2*HZ
    # A repeated low thump in the latter half masks the shifting bass. Leave
    # the bow fundamentals and suppress the sub-bass beneath the crossing.
    x=p.eq(x[:N+round(2.15*HZ)],37,16800)
    low=signal.sosfiltfilt(signal.butter(5,108,fs=HZ,output='sos'),x,axis=0).astype('float32')
    x-=low*envelope([(0,0),(77,0),(79.85,.83),(97,.84),(99.8,.96),(126,.96),(127,0)],len(x))[:,None]
    # Leave the flute's breaths intact; soften bright sustained peaks as an
    # ensemble, instead of compressing or quantizing individual melody notes.
    x=p.ride(x,3.45)
    x*=p.amp(envelope([(0,1.),(5,1.),(6.6,-.5),(13,-.85),(17,-.3),(20,-.8),
                       (29,-.6),(33,.15),(40,.4),(50,.05),(55,.9),(62,0.),
                       (70,.5),(75,-.1),(80,.3),(90,.85),(93.4,.65),(97,.25),
                       (102,1.1),(111,.6),(117,.3),(124,-.6),(128,1.05),
                       (135,1.1),(140,.65),(142.15,.65)],len(x)))[:,None]
    # The held open fifth continues across bar 42. Keep the new downbeat by
    # bringing the opening attack in quickly underneath the preceding release.
    t=np.linspace(0,1,len(x)-N,dtype="float32")
    x[:len(t)]*=np.sin(np.minimum(t*8,1)*np.pi/2)[:,None]
    x[:len(t)]+=x[N:]*np.cos(t*np.pi/2)[:,None]
    return x[:N]


# Separate the opening air for A/B audition only. The frequency windows
# track the woodwind as performed, including its pickups and releases.
AIR=[
(6.26,6.77,'A4'),(6.7,7.93,'D5'),(7.88,8.46,'G5'),(8.36,10.1,'E5'),
(10.04,11.37,'F5'),(11.32,11.81,'A5'),(11.73,12.64,'E5'),(12.58,12.99,'D5'),(12.94,13.54,'C5'),
(13.39,15.86,'D5'),(16.29,16.95,'C5'),(16.77,19.32,'D5'),
(19.43,20.21,'A4'),(20.03,21.33,'D5'),(21.27,21.86,'G5'),(21.71,23.49,'E5'),
(23.35,24.8,'F5'),(24.64,25.15,'A5'),(25,26.,'E5'),(25.91,26.33,'D5'),(26.24,26.93,'C5'),
(26.8,28.98,'D5'),(29.58,30.25,'C5'),(30.14,32.18,'D5')]


def flute_mask(x):
    f,t,z=signal.stft(x,HZ,nperseg=4096,noverlap=3616)
    t+=5
    mask=np.zeros_like(z,dtype='float32')
    for a,stop,key in AIR:
        freq=440*2**((score.midi(key)-69)/12)
        active=((t>=a-.15)&(t<=stop+.38))
        envelope=expit((t[active]-a+.021)*66)*expit((stop-t[active]+.055)*26)
        partials=np.zeros_like(f)
        for j in range(1,18):
            if j*freq>12000:break
            half_width=9.+j*freq*.023
            partials+=np.exp(-.5*((f-j*freq)/half_width)**2)
        breath=.085*np.clip((f-1400)/3900,0,1)
        mask[:,active]=np.maximum(mask[:,active],np.minimum(1,(partials+breath))[:,None]*envelope)
    y=signal.istft(z*mask,HZ,nperseg=4096,noverlap=3616)[1]
    return y[:len(x)]


def audition(p,session,mix):
    # A subtractive pair: the wind plus the complement sums to precisely the
    # same 29-second excerpt. No separation is applied in the actual game.
    section=slice(5*HZ,34*HZ)
    stem=np.column_stack([flute_mask(x) for x in session[section].T])
    both=p.soften(mix[section],.23,.56)
    stem=p.soften(stem,.23,.56)
    for name,data in [("melody",stem),("answer",both-stem),("phrase",both)]:
        sf.write(p.MASTERS/(name+".wav"),data,HZ,subtype="PCM_24")


def export(p):
    assert HZ==p.HZ
    events=score.compose()
    score.save_midi(p.HERE/'OldRoad.mid',events)
    session=performance(p)
    print('ensemble',round(p.METER.integrated_loudness(session),2),flush=True)
    parts={key:instrument(p,events,key) for key in PAN}
    for k,x in parts.items():
        print(k,round(p.METER.integrated_loudness(x),2),flush=True)
    foundation=parts['bow']+parts['reply']+parts['harp']+parts['pizz']
    main=session+foundation
    driving=parts['steps']+parts['skin']
    # All isolated files share the same gain and time base as the listening
    # master. No nonlinear processing is applied after summation.
    base=p.amp(-18.93-p.METER.integrated_loudness(main))
    # The melody peaks on bar 29. Reserve space for its accompaniment even
    # if the game requests both layers at unity for the entire piece.
    boost=min(p.amp(-27.1-p.METER.integrated_loudness(driving)),
              p.amp(-6.1)/max(abs(driving).max(),1e-6))
    main*=base
    driving*=boost
    for label,signal_ in (("body",main),("extra",driving),("all",main+driving)):
        print(label,p.db(abs(signal_).max()),abs(signal_).argmax()/(2*HZ))
    mix=main+driving*.63
    print('pass',round(p.METER.integrated_loudness(mix),2),round(p.db(abs(mix).max()),2))
    assert max(abs(main).max(),abs(driving).max(),abs(main+driving).max())<.89
    p.print_track("old_road",main,"brook_live brook_harp brook_pizz brook_bow brook_wind",quality=.64)
    p.print_track("undertow",driving,"brook_pizz pulse",quality=.50)
    for k,x in {"pass":mix, "chamber":session*base, "arco":parts["bow"]*base,
                "woodwind":parts["reply"]*base, "harp":parts["harp"]*base,
                "pizz":parts["pizz"]*base,"accompaniment":foundation*base+driving*.63,
                "hand":parts["skin"]*(boost*.63), "steps":parts["steps"]*(boost*.63)}.items():
        sf.write(p.MASTERS/(k+'.wav'),x,HZ,subtype='PCM_24')
    audition(p,session*base,mix)
    take=dict(title="旧驿道 · 水声之后",tempo=score.BPM,time_signature=[4,4],
              bars=score.BARS,quarter_ticks=score.TPQ,frames=N,rate=HZ,
              section_first_bar=score.FORM,harmony=score.CHORDS,lean_ms=score.LEAN,
              listening_drums=.63,parts=score.PART_NAME,
              note_unit="eighth",event_count=len(events),
              fields=list(asdict(events[0])),
              credits={k:p.CREDITS[k] for k in ('brook_live','brook_pizz','brook_harp','brook_bow','brook_wind','pulse')})
    head=json.dumps(take,ensure_ascii=False,indent=2).rstrip()[:-2]
    rows=[json.dumps(list(asdict(v).values())) for v in events]
    text=head+',\n  "score": [\n    '+',\n    '.join(rows)+'\n  ]\n}\n'
    assert len(json.loads(text)["score"])==len(events)
    (p.HERE/'old_road.json').write_text(text)


if __name__=="__main__":
    import produce
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('originals',type=Path)
    parser.add_argument('masters',type=Path)
    args=parser.parse_args()
    produce.SOURCE,produce.MASTERS=args.originals,args.masters
    produce.MASTERS.mkdir(parents=True,exist_ok=True)
    export(produce)

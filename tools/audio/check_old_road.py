"""Check the written score, shipped loops and optionally a live Godot take.

Run from project root. --masters checks the offline session against the encodes.
--recording accepts the untrimmed WAV from tests/audio_capture.gd forest_loop.
"""
from pathlib import Path
import argparse
import json
import numpy as np
import soundfile as sf
import mido
from scipy import signal
import old_road_score as score
import produce as p


def read(path,frames):
    x,hz=sf.read(path,dtype="float32",always_2d=True)
    assert hz==48000 and x.shape==(frames,2) and np.isfinite(x).all(),path
    return x


def grid():
    recipe=json.loads((p.HERE/'old_road.json').read_text())
    song=mido.MidiFile(p.HERE/'OldRoad.mid')
    events=score.compose()
    assert len(song.tracks)==1+len(score.PROGRAM) and abs(song.length-140)<.0001
    assert recipe["bars"]==42 and len(score.CHORDS)==42 and recipe["time_signature"]==[4,4]
    assert recipe["frames"]==6720000 and recipe["tempo"]==score.BPM==72
    assert recipe["harmony"]==score.CHORDS and recipe["lean_ms"]==list(score.LEAN)
    assert len(events)==recipe['event_count']==len(recipe["score"])
    assert [dict(zip(recipe["fields"],v)) for v in recipe["score"]]==[vars(e) for e in events]
    assert [m.text for m in song.tracks[0] if m.type=="marker"]==list(score.FORM.values())
    for part,tr in zip(score.PROGRAM,song.tracks[1:]):
        expected=[e for e in events if e.part==part]
        assert tr.name==score.PART_NAME[part] and expected
        on=[]
        tick=0
        active=set()
        for m in tr:
            tick+=m.time
            if m.type=="note_on" and m.velocity:
                assert m.note not in active, (part,tick,m.note)
                active.add(m.note)
                on.append((tick,m.note,m.velocity))
            elif m.type in ("note_off","note_on"):
                active.remove(m.note)
        assert not active and tick==42*4*song.ticks_per_beat
        wanted=[]
        for e in expected:
            at=e.position*score.EIGHTH if part=="theme" else e.time
            wanted.append((round(at*score.BPM*song.ticks_per_beat/60),e.number,e.velocity))
        assert sorted(on)==sorted(wanted),part
    for bar,scale in ((3,1),(7,1),(31,2)):
        phrase=[e for e in events if e.part=="theme" and e.bar>=bar][:3]
        assert [(e.note,e.duration) for e in phrase]==[("D5",3*scale),("G5",scale),("E5",4*scale)]
    assert not any(e.bar in (16,38,39,40,41,42) and e.part in ("skin","steps") for e in events)
    print("SCORE_OK",len(events),"events",len(song.tracks)-1,"parts",round(song.length,6),"seconds")


def stems(masters):
    pair=[]
    for name in ("old_road","undertow"):
        path=p.GROVE/(name+'.ogg')
        x=read(path,6720000)
        row=p.OUTPUTS[name]
        assert row["hz"]==48000 and row["frames"]==len(x)
        # Inspect the decoded transition relative to adjacent waveform slope.
        edge=np.max(abs(x[0]-x[-1]))
        slope=np.max(abs(np.diff(np.vstack([x[-4800:],x[:4800]]),axis=0)))
        assert edge<.025 and slope<.15,(name,edge,slope)
        assert abs(x).max()<.89 and np.mean(x*x)>1.e-6
        print("STEM_OK",name,"edge",round(p.db(edge),2),"dBFS",round(p.db(slope),2),"max slope dBFS")
        if masters:
            dry=read(masters/(name+'.wav'),len(x))
            assert np.corrcoef(dry.ravel()[::17],x.ravel()[::17])[0,1]>.99
        pair.append(x)
    for gain in (0.,.23,.56,.63,.92,1.):
        out=pair[0]+pair[1]*gain
        assert abs(out).max()<.89
        print("COMBINED",gain,round(p.db(abs(out).max()),2),"dBFS")
    if masters:
        def take(key,n=6720000):
            return read(masters/(key+'.wav'),n)
        concert=take("pass")
        residual=concert-take("old_road")-.63*take("undertow")
        assert abs(residual).max()<8.e-7
        residual=concert-take("chamber")-take("accompaniment")
        assert abs(residual).max()<8.e-7
        residual=concert.copy()
        for part in ("chamber","arco","woodwind","harp","pizz","hand","steps"):
            residual-=take(part)
        assert abs(residual).max()<1.3e-6
        phrase=29*48000
        assert abs(take("melody",phrase)+take("answer",phrase)-take("phrase",phrase)).max()<5.e-7
        print("NULL_OK",round(p.db(abs(residual).max()),2),"dBFS")
    return pair


def alignment(song, take, hint, pos, window=4, radius=.45):
    sr=48000
    start=round(pos*sr)
    n=window*sr
    ref=song[np.arange(start,start+n)%len(song)]
    lo=round((hint+pos-radius)*sr)
    listen=take[lo:lo+n+round(2*radius*sr)]
    assert len(listen)>=len(ref) and lo>=0
    # Normalized cross-correlation ignores the changing in-game loudness.
    c=signal.correlate(listen,ref,mode="valid",method="fft")
    energy=np.cumsum(np.r_[0.,listen.astype('float64')**2])
    den=np.sqrt(np.maximum(energy[n:]-energy[:-n],1.e-12)*np.dot(ref,ref))
    j=int(np.argmax(c/den))
    return lo+j-start,float(c[j]/den[j])


def live(path,pair):
    x,sr=sf.read(path,dtype='float32',always_2d=True)
    assert sr==48000 and x.shape[1]==2 and len(x)>292*sr
    audio=x.mean(1)
    song=(pair[0]+pair[1]*.23).mean(1)
    origins=[]
    for pos in (6,21,56,81,110,136,140,146,161,196,221,250,276,280,286):
        i,c=alignment(song,audio,2.1,pos,radius=1.45)
        print("LIVE_MATCH",pos,i,round(c,4))
        assert c>.58, (pos,c)
        origins.append(i)
    assert max(origins)-min(origins)<sr*.01,origins
    origin=int(np.median(origins))
    for k in (1,2):
        seam=origin+k*len(song)
        part=x[seam-sr:seam+sr]
        step=abs(part[sr]-part[sr-1]).max()
        rms=p.db(np.sqrt(np.mean(part.reshape(-1,480,2)**2,axis=(1,2))))
        print("LIVE_SEAM",k,seam,seam/sr,round(p.db(step),2),"dBFS",round(min(rms),2),"quietest 10ms dBFS")
        assert step<.02 and min(rms)>-68
    print("RECORDING_OK",len(x),"frames. Origin at frame",origin)


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--masters",type=Path)
    parser.add_argument("--recording",type=Path)
    args=parser.parse_args()
    p.OUTPUTS.update(json.loads((p.HERE/'sources.json').read_text())["outputs"])
    grid()
    pair=stems(args.masters)
    if args.recording:
        live(args.recording,pair)

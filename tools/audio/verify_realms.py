"""Verify source provenance, rendered parts, game imports and uninterrupted loops.

Run at project root. Optionally specify --masters and --originals. For real
captures use --captures DIR --tag live (live-region0.wav ... live-region7.wav,
live-hall_loop.wav; live-forest_loop.wav is accepted instead of region0).
Keep the untouched stereo capture and the log with the same stem together or
supply --logs. Never use a synthetic mix or a headless run as an audition.
"""
from pathlib import Path
import argparse
import csv
import json
import hashlib
import numpy as np
import soundfile as sf
import mido
import re
from scipy.signal import resample_poly
import check_old_road
import ensemble
import produce as p
import realms
import cues

REPORT=Path("docs/audio")


def table(key):
    with (REPORT/(key+".csv")).open(encoding="utf-8-sig") as reader:
        return list(csv.DictReader(reader))


def unpack(name,markers):
    song=mido.MidiFile(p.HERE/"scores"/(name+".mid"))
    assert len(song.tracks)>=3 and {m.text for m in song.tracks[0] if m.type=="marker"}==set(markers)
    n=0
    for tr in song.tracks[1:]:
        active=set()
        for m in tr:
            if m.type=="note_on" and m.velocity:
                assert m.note not in active,(name,tr.name,m.note,m.time)
                active.add(m.note)
                n+=1
            elif m.type in ("note_on","note_off"):
                active.remove(m.note)
        assert not active
    return n,song.length


def canyon_score(c,row):
    """The second dotted quarter of bar 52 is an unanswered call."""
    song=mido.MidiFile(p.HERE/"scores"/"canyon.mid")
    meter=next(m for m in song.tracks[0] if m.type=="time_signature")
    assert (meter.numerator,meter.denominator,c.bpm,c.bars)==(6,8,80,88)
    assert c.length==132 and abs(song.length-c.length)<.0005
    assert {t.name for t in song.tracks[1:]}=={"drum","skin","ground","bow","reply","pizz","harp"}
    eighth=song.ticks_per_beat//2
    end=c.width*c.bars*eighth
    for track in song.tracks[1:]:
        kit=ensemble.canyon.DRUM_NOTES.get(track.name)
        tick=0
        events=[]
        for msg in track:
            tick+=msg.time
            if msg.type in ("note_on","note_off"):
                if kit:
                    assert msg.channel==9
                events.append((tick,msg.note,msg.velocity if msg.type=="note_on" else 0))
        assert tick==end,track.name
        # On repeated pitches the earlier gate closes one tick before
        # the next attack, even when two adjacent notes share a slur.
        next_on={}
        expected=[]
        for n in reversed(c.notes):
            if n.part!=track.name:
                continue
            pitch=kit[n.note] if kit else ensemble.midi(n.note)
            start=max(0,round(n.time*eighth/c.eighth))
            stop=min(start+round(n.length*eighth),next_on.get(pitch,end+1)-1,end)
            expected.extend(((start,pitch,n.velocity),(stop,pitch,0)))
            next_on[pitch]=start
        assert sorted(events)==sorted(expected),track.name
    gap=(51*c.width+3)*c.eighth
    assert not any(e.time<gap+.75 and e.time+e.seconds>gap for e in c.notes)
    x=check_old_road.read(row["file"],row["frames"])
    start=round(gap*p.HZ)
    span=round(.75*p.HZ)
    rms=lambda y: np.sqrt(np.mean(y**2))
    side=min(rms(x[start-span:start]),rms(x[start+span:start+2*span]))
    assert rms(x[start:start+span])<side*.25
    print("CANYON_OK",round(song.length,2),"seconds, rest",gap,"to",gap+.75)


def assets(originals=None,masters=None):
    manifest=json.loads((p.HERE/"sources.json").read_text())
    scores=json.loads((p.HERE/"scores.json").read_text())
    assert scores.keys()==ensemble.PLANS.keys()==(set(realms.NAMES[1:])|{"hall"})
    n=0
    for name,row in manifest["inputs"].items():
        path=Path(row["source"])
        if row["source"]=="Sound / original":
            if originals is None: continue
            path=originals/name/(name+".wav")
            info=sf.info(path)
            assert info.frames==row["frames"] and info.samplerate==row["hz"]
        assert path.is_file() and p.sha(path)==row["sha256"],path
        n+=1
    print("SOURCE_HASH_OK",n,"of",len(manifest["inputs"]))
    files=table("inventory")
    lookup={row["path"] for row in files}
    paths={str(f.relative_to(p.AUDIO)) for f in p.AUDIO.rglob("*") if f.suffix in (".ogg",".wav")}
    assert lookup==paths
    for row in files:
        asset=p.AUDIO/row["path"]
        assert p.sha(asset)==row["sha256"] and Path(str(asset)+".import").is_file(),asset
        info=sf.info(asset)
        assert info.frames==int(row["frames"]) and info.samplerate==int(row["hz"]),asset
    for key,row in manifest["outputs"].items():
        path=Path(row["file"])
        info=sf.info(path)
        assert info.frames==row["frames"] and info.samplerate==row["hz"],key
        for name in row.get("sources",[]):
            assert name in manifest["inputs"],(name,key)
    slices=table("banks")
    assert len(slices)==len({row["sha256"] for row in slices})==1070
    details={row["action"] for row in slices if row["path"]=="grove/gestures.wav"}
    events=table("events")
    assert details=={r["slice"] for r in events} and len(events)==len(details)==294
    assert set(int(r["id"]) for r in table("identities"))==set(cues.ids("ARMY")+cues.ids("BUILDINGS"))
    voices=table("voices")
    assert len(voices)==158
    missing={(int(r["id"]),r["line"]) for r in voices if not r["source"]}
    assert missing=={(k,t) for k in (137,139,149) for t in ("in","out")}
    for row in voices:
        expected=p.AUDIO/"troops"/(row["id"]+"_"+row["line"]+".ogg")
        assert bool(row["source"])==expected.is_file()
    sentry=manifest["outputs"]["89_out"]
    assert sentry["sources"]==["troop89","pair89"] and sentry["hz"]==24000
    assert sf.info(sentry["file"]).channels==1 and -20<sentry["lufs"]<-16
    print("INVENTORY_OK",len(files),"files",len(slices),"slices",len(voices)-len(missing),"lines")
    for key,s in scores.items():
        chart=ensemble.read_chart(key)
        assert s["section_start_bar_name_harmony"]==[list(v) for v in chart.form]
        assert s["eighth_note_parts"]==[list(v) for v in chart.shapes]
        count,secs=unpack(key,chart.markers.values())
        assert count==len(chart.notes)==s["added_part_count"],key
        assert s["counter_parts"]==list(dict.fromkeys(e.part for e in chart.notes)),key
        assert abs(secs-chart.length)<.0005 and s["frames"]==round(chart.length*48000)
        row=manifest["outputs"][s["mix"]]
        assert -20<=row["lufs"]<=-16 and row["frames"]==s["frames"]
        if key=="canyon":
            assert row["file"]==str(p.AUDIO/"realms"/"canyon_score.ogg")
            canyon_score(chart,row)
        if masters:
            def read(name):
                return check_old_road.read(masters/(s["mix"]+name+".wav"),s["frames"])
            x=read("")
            counter=read("_counter")
            err=abs(x-read("_ensemble")-counter).max()
            assert err<9.e-7,(key,err)
            for part in s["counter_parts"]:
                voice=read("_part_"+part)
                assert abs(voice).max()>.001,(key,part)
                counter-=voice
            assert abs(counter).max()<1.e-6,(key,"counter sum")
            y=check_old_road.read(row["file"],s["frames"])
            assert np.corrcoef(x[::60].ravel(),y[::60].ravel())[0,1]>.99
        print("PARTS_OK",key,s["frames"],count,s["beats"],s["unit"],s["bpm"])
    for row in files:
        name=row["path"]
        if not (name.startswith("realms/") or name in ("duel.ogg","grove/covenant.ogg","grove/old_road.ogg","grove/undertow.ogg","grove/weir.ogg","grove/canopy.ogg")):
            continue
        path=p.AUDIO/name
        x,sr=sf.read(path,dtype="float32",always_2d=True)
        edge=abs(x[0]-x[-1]).max()
        around=np.r_[x[-sr//2:],x[:sr//2]]
        worst=abs(np.diff(around,axis=0)).max()
        rms=np.sqrt((around.reshape(100,-1)**2).mean(1))
        print("SEAM",name,round(float(p.db(edge)),2),round(float(p.db(worst)),2),round(float(p.db(rms.min())),1))
        assert edge<.049 and (rms.max()>.0002 or "undertow" in name),name
    check_old_road.grid()
    p.OUTPUTS.update(manifest["outputs"])
    check_old_road.stems(masters)


def actual(folder,logs,tag,names):
    for key in names:
        if key=="hall":
            label="hall_loop"
            src=p.GROVE/"covenant.ogg"
        else:
            label="region"+str(realms.NAMES.index(key))
            src=p.AUDIO/"realms"/(key+"_score.ogg")
            if key=="forest":
                src=p.GROVE/"old_road.ogg"
                if (folder/(tag+"-forest_loop.wav")).exists():label="forest_loop"
        log=(logs/(tag+"-"+label+".log")).read_text()
        err=logs/(tag+"-"+label+".err")
        if err.exists():
            assert not re.search(r'SCRIPT ERROR|^ERROR:|TIMEOUT',err.read_text(),re.M),err
        assert "HARDWARE " in log and "Dummy" not in log and "headless" not in log
        assert re.search(r'^(TRACK|FOREST)_END ',log,re.M) and "MOVE " not in log
        total=int(re.search(r'TAP (\d+) frames, lost=0 ',log)[1])
        raw=check_old_road.read(folder/(tag+"-"+label+".wav"),total)
        out=raw.mean(1)
        x,sr=sf.read(src,dtype="float32")
        if key=="forest":
            x+=sf.read(p.GROVE/"undertow.ogg",dtype="float32")[0]*.23
        song=x.mean(1)
        assert sr==48000 and len(out)>=len(song)+12*sr
        hint=float(re.search(r'(?:TRACK|FOREST)_BEGIN (\S+)',log)[1])
        length=len(song)/sr
        windows=(5,10,19.,.32*length,.53*length,.76*length,length-7,length-2,length+3,length+7)
        repeats=2 if label in ("forest_loop","region6") else 1
        offsets=[]
        for cycle in range(1,repeats+1):
            # Sample the actual cycle. The reference wraps, the capture does
            # not. Accumulate offsets so a slip between cycles also fails.
            matches=[]
            for pos in windows:
                absolute=pos+(cycle-1)*length
                i,r=check_old_road.alignment(song,out,hint,absolute,window=4,radius=1.42)
                if r>.56:
                    matches.append((pos,int(i),r))
            assert len(matches)>=5 and any(pos>length for pos,i,r in matches),(key,cycle,matches)
            assert any(pos<length-4 for pos,i,r in matches),(key,cycle,matches)
            offsets.extend(i for pos,i,r in matches)
            drift=max(offsets)-min(offsets)
            assert drift<sr*.006,(key,cycle,drift,offsets)
            start=int(np.median(offsets))
            seam=start+cycle*len(song)
            near=raw[seam-sr:seam+sr]
            slope=abs(near[sr]-near[sr-1]).max()
            quiet=np.min(np.sqrt((near.reshape(200,-1)**2).mean(1)))
            assert slope<.04 and quiet>1.e-5,(key,slope,quiet)
            print("LIVE_OK",key,cycle,"frames",total,"origin",start,"seam",round(seam/sr,6),
                  "drift",drift,"matches",len(matches),"quietest_dBFS",round(float(p.db(quiet)),2))


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    for k in ("masters","originals","captures","logs"):
        parser.add_argument("--"+k,type=Path)
    parser.add_argument("--tag",default="live")
    parser.add_argument("--tracks",nargs="+",default=["hall"]+realms.NAMES)
    parser.add_argument("--live-only",action="store_true")
    args=parser.parse_args()
    if not args.live_only:
        assets(args.originals,args.masters)
    if args.captures:
        actual(args.captures,args.logs or args.captures,args.tag,args.tracks)
    else:
        assert not args.live_only,"--live-only requires --captures"

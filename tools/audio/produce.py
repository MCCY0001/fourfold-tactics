"""Offline master session, 48 kHz. Run from the checkout; no network or generator at runtime.

python tools/audio/produce.py /path/to/originals /outside/project/masters
Originals are <name>/<name>.wav. Only the small runtime encodes belong in the export.
"""
import argparse
import subprocess
import imageio_ffmpeg
from pathlib import Path
from functools import lru_cache
from math import gcd
import hashlib
import json

import parselmouth as pm
from parselmouth.praat import call
import mido
import numpy as np
import pyloudnorm
from scipy import signal
from scipy.ndimage import gaussian_filter, gaussian_filter1d
import soundfile as sf

HZ = 48000
BANK = 32000
AUDIO = Path("assets/audio")
GROVE = AUDIO / "grove"
HERE = Path(__file__).resolve().parent
METER = pyloudnorm.Meter(HZ)
TAKES = {}
CREDITS = {}
OUTPUTS = {}
RACK = [0, 1, 2, 3, 17, 18, 19, 20, 33, 34, 35, 36, 37, 38, 39, 40, 99, 104, 116, 122, 147, 159, 162, 164]
FRAMES = [16758, 7056, 12127, 14332, 14112, 21609]


def amp(db):
    return 10 ** (db / 20.)


def db(a):
    return 20 * np.log10(np.maximum(a, 1e-8))


def peak(x, level=0.):
    return x * (amp(level) / max(np.max(np.abs(x)), 1e-7))


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def convert(x, src, dst):
    if src == dst:
        return x
    g = gcd(src, dst)
    return signal.resample_poly(x, dst // g, src // g, axis=0)


def eq(x, low=0, high=0):
    if low:
        x = signal.sosfilt(signal.butter(2, low, "highpass", fs=HZ, output='sos'), x, axis=0)
    if high:
        x = signal.sosfilt(signal.butter(2, high, "lowpass", fs=HZ, output='sos'), x, axis=0)
    return x.astype('float32')


def soften(x, head=.002, tail=.025):
    x = x.copy()
    for a, d in [(x, head), (x[::-1], tail)]:
        n = min(round(HZ * d), len(x))
        if n:
            a[:n] *= np.sin(np.linspace(0, np.pi / 2, n)).reshape((n,) + (1,) * (a.ndim - 1)) ** 2
    return x


def varispeed(x, speed):
    return convert(x, round(speed * 1000), 1000)


def loop(x, overlap):
    # Wrap the tail over the downbeat. The seam itself joins consecutive samples.
    n = round(overlap * HZ)
    a = np.linspace(0., np.pi / 2, n).reshape((n,) + (1,) * (x.ndim - 1))
    body = x[:-n].copy()
    body[:n] = x[:n] * np.sin(a) + x[-n:] * np.cos(a)
    return body


def ride(x, depth=4.):
    # Smooth, bounded gain rides. Retain the rests rather than raising the room floor.
    hop = HZ // 10
    v = np.mean(x[:len(x)//hop*hop].reshape(len(x)//hop, -1) ** 2, axis=1)
    power = db(np.sqrt(gaussian_filter1d(v, 10.)))
    gain = np.clip((np.percentile(power, 63) - power) * .55, -depth, depth)
    envelope = np.interp(np.arange(len(x)), (np.arange(len(gain))+.5)*hop,
                         gaussian_filter1d(gain, 7.)).astype('float32')
    return x * amp(envelope[:, None] if x.ndim > 1 else envelope)


def master(x, lufs, ceiling=-2.2):
    x = x * amp(lufs - METER.integrated_loudness(x))
    # Only bend the last transients. No hard clip, no upward normalization of gaps.
    limit = amp(ceiling)
    start = limit * .67
    mask = abs(x) > start
    x[mask] = np.sign(x[mask]) * (start + (limit-start)*np.tanh((abs(x[mask])-start)/(limit-start)))
    return x


@lru_cache(maxsize=16)
def load(name):
    original = SOURCE / name / (name + '.wav')
    path = original if original.is_file() else AUDIO / (name + '.ogg')
    x, rate = sf.read(path, dtype='float32')
    if path == original:
        CREDITS[name] = dict(sha256=sha(path), hz=rate, frames=len(x), source="Sound / original")
    else:
        CREDITS[name] = dict(sha256=sha(path), source=str(path))
    return convert(x, rate, HZ)


def sample(name, a=0., b=None, low=48, high=14500, head=.002, tail=.025):
    x = load(name)[round(a*HZ):None if b is None else round(b*HZ)]
    if x.ndim == 2:
        x = x.mean(axis=1)
    return peak(soften(eq(x, low, high), head, tail))


def old(name, offset, size):
    path = AUDIO / (name + '.wav')
    x, rate = sf.read(path, start=offset, frames=size, dtype='float32')
    assert rate == 22050 and len(x) == size and x.ndim == 1
    CREDITS[name] = dict(sha256=sha(path), source=str(path))
    return peak(soften(convert(x, rate, HZ)))


def unit(k, slot):
    return old('units/'+str(k), sum(FRAMES[:slot]), FRAMES[slot])


def weapon(k, stage):
    return old('weapon_phases', 11025*(4*RACK.index(k)+stage), 11025)


def put(mix, part, at, gain=0, pan=0):
    start = round(at * HZ)
    end = min(len(mix), start + len(part))
    if end <= start:
        return
    src = part[:end-start] * amp(gain)
    if mix.ndim == 2 and src.ndim == 1:
        src = src[:, None] * np.sqrt([1-pan, 1+pan])
    mix[start:end] += src


def stack(*layers):
    # One layer = time in seconds, normalized take, level in dB, optional varispeed.
    items = [(at, varispeed(x, ratio[0]) if ratio else x, vol) for at, x, vol, *ratio in layers]
    y = np.zeros(max(round(at * HZ) + len(x) for at,x,_ in items), 'float32')
    for at, sound, gain in items:
        put(y, sound, at, gain)
    return y


def print_track(key, x, sources, dest=GROVE, quality=.55, rate=HZ):
    # Align the 48 kHz speech tail to the 24 kHz export grid.
    x = x[:len(x) - len(x) % (HZ // gcd(rate, HZ))]
    sf.write(MASTERS / (key + '.wav'), x, HZ, subtype="PCM_24")
    out = dest / (key + '.ogg')
    # Vorbis encoding is streamed in blocks. Some libsndfile builds crash
    # on a single multi-minute Vorbis write. Check before replacing the asset.
    temp = MASTERS / (key + ".ogg")
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-v", "error", "-y", "-i",
                    str(MASTERS / (key + ".wav")), "-ar", str(rate), "-codec:a", "libvorbis",
                    "-q:a", str(round(quality * 10, 1)), "-bitexact", str(temp)], check=True)
    assert sf.info(temp).frames == round(len(x) * rate / HZ)
    out.write_bytes(temp.read_bytes())
    z, sr = sf.read(out, dtype='float32')
    assert abs(len(x)/HZ - len(z)/sr) < .0001
    value = round(float(pyloudnorm.Meter(sr).integrated_loudness(z)), 2)
    OUTPUTS[key] = dict(file=str(out), sources=sources.split(), frames=len(z), hz=sr, lufs=value)
    print(key, round(len(z)/sr,3), "seconds", value, "LUFS", round(db(abs(z).max()),2), "dBFS")


def write_score():
    """Short score, not a MIDI transcription of the recorded players' rubato."""
    song = mido.MidiFile(type=1, ticks_per_beat=480)
    time = song.add_track("A beat for the missing | 6/8")
    time.append(mido.MetaMessage("time_signature", numerator=6, denominator=8))
    time.append(mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(114)))
    # Positions and note lengths are eighth notes, bar length is six.
    for chan, (name, program, part) in enumerate([
        ("Bridge | cello", 42, [(0,50,2),(2,55,3),(5,52,5),(12,57,2),(14,60,2),(16,62,7)]),
        ("Hollow pass | flute", 73, [(24,62,2),(26,67,2),(28,64,4),(32,62,8),
                                   (42,62,2),(44,67,2),(46,65,2),(48,64,2),(50,60,4),(54,62,6)]),
        ("Homecoming | harp", 46, [(60,62,2),(62,67,2),(64,64,2),(68,69,2),(70,72,2),(72,74,6)]),
        ("Blank leaf | cello", 42, [(84,50,3),(87,55,3),(90,52,6),(99,48,3),(102,45,9)]),
    ]):
        tr=song.add_track(name)
        tr.append(mido.Message('program_change', channel=chan, program=program))
        last=0
        for i,(t,n,duration) in enumerate(part):
            tr.append(mido.Message('note_on', channel=chan,note=n,velocity=[64,76,58,56][i%4],time=(t-last)*240))
            tr.append(mido.Message('note_off', channel=chan,note=n,velocity=0,time=duration*240))
            last=t+duration
    song.save(HERE/'Oath.mid')


def score():
    # Across the river: D-G-E, a breath, then the response. Keep the original
    # players' breaths. Bring the plucked interlude closer to the strings.
    hall = ride(eq(load('hall')[:127*HZ], 32, 16500), 4.)
    grove = ride(eq(load('grove')[:153*HZ], 36, 16500), 4.8)
    pulse = np.zeros_like(grove)
    hands = [sample('pulse', a, a+.89, 47, 7500, .0004) for a in [1.978,3.984,5.985]]
    fingers = [sample('pulse', a,a+.24,155,7700,.001) for a in [8.735,9.235,9.73,11.98,13.984]]
    skin = sample('pulse', 16.03,18.90, 50,7800, .055,.24)
    strings = sample('grove',23.975,24.25,65,5000,.004,.085)
    # Fragile passages use a single soft reply. The old road settles into
    # 6/8 at 76 dotted quarters. 23.99 and 82.40 are measured attack anchors.
    for t,i in [(4.23,1),(6.44,0),(14.29,2),(17.35,0),(120.1,0),(124.9,1),(130.51,2),(136.84,1)]:
        put(pulse,hands[i],t,-11,.12)
    for start, bars in [(23.99,36),(82.4,22)]:
        for bar in range(bars):
            t=start+bar*6*60/228.
            if bar%8==7:
                # The missing beat. Let the flute answer without percussion.
                if bar not in (15,31):
                    put(pulse, fingers[3], t+1.044, -15, .20)
                continue
            shape = bar % 4
            put(pulse,hands[shape%3],t, [-5,-8,-6,-7][shape], -.07)
            if bar%8 in (0,4):
                put(pulse,strings,t+.012,-13,.22)
            if shape in (1,2):
                put(pulse,fingers[bar%5],t+.513,-18,.18)
            if shape!=3:
                put(pulse,hands[(shape+1)%3],t+.796,-11,.08)
            if shape in (0,2,3):
                put(pulse,fingers[(bar+1)%5],t+1.057,-14,.23)
            if shape==2:
                put(pulse,fingers[0],t+1.321,-17,-.18)
    for t in [21.98,80.38,113.54]:
        put(pulse,skin,t,-12,.05)
    # The two exported stems must have exactly the same number of decoded frames.
    forest = master(loop(grove,2.),-18.8)
    beats = master(loop(pulse,2.),-24.,-4.)
    assert len(beats)==len(forest)
    print_track("covenant",master(loop(hall,.72),-18.9),"hall")
    print_track("old_road",forest,"grove")
    print_track("undertow",beats,"pulse grove",quality=.46)
    sf.write(MASTERS/'theme.wav',soften(master(hall[:24*HZ],-18.9),.06,.7),HZ,subtype='PCM_24')
    sf.write(MASTERS/'pass.wav',master(forest+beats*.63,-18.8),HZ,subtype='PCM_24')
    # Resolve the call with a higher, brighter D after a rest. The other ending
    # holds the original cello question over an A and leaves its return open.
    harplet=sample('glass',14.995,17.95,65,9000,.0003,.28)
    chime=sample('glass',3.,4.7,1180,8200,.004,.15)
    bloom=sample('glass',12.083,14.98,120,8000,.008,.28)
    victory=np.zeros((round(6.9*HZ),2),'float32')
    put(victory,soften(hall[round(84.55*HZ):round(91.25*HZ)],.04,1.6),0,6)
    put(victory,hands[0],.1,-9)
    for i,(at,note,level) in enumerate([(.14,0,-14),(.63,5,-15),(1.15,2,-16),(2.20,7,-15),(2.73,10,-17),(3.25,12,-12),(3.26,0,-13)]):
        put(victory,varispeed(harplet,2**(note/12)),at,level,(-1)**i*.19)
    put(victory,chime,3.24,-19,.23)
    put(victory,bloom,3.13,-21,-.15)
    print_track("return",master(soften(victory,.006,1.15),-17.8),"hall pulse glass")
    lost=np.zeros((round(7.1*HZ),2),'float32')
    put(lost,soften(hall[round(54.27*HZ):round(61.33*HZ)],.12,1.5),0,7)
    put(lost,varispeed(harplet,.5),.05,-21,-.21)
    put(lost,varispeed(harplet,.749),4.08,-22,.16)
    print_track("farewell",master(soften(lost,.02,1.2),-19.6),"hall glass")
    write_score()


def ambience():
    # Leave independent bird calls for the sparse detail player. Bridge the cuts
    # with the same air from elsewhere in this take, including the stereo image.
    air = load('canopy').copy()
    for a,b,src in [(16.86,19.04,40.),(21.96,24.33,44.),(30.,32.64,47.)]:
        n=round((b-a)*HZ)
        mask=soften(np.ones((n,1)),.36,.39)
        chunk=air[round(a*HZ):round(a*HZ)+n]
        chunk+=mask*(air[round(src*HZ):round(src*HZ)+n]-chunk)
    air=eq(air[HZ:-HZ],96,10800)
    # Deliberate slow changes in wind strength, without a single periodic LFO.
    t=np.array([0,4,9,13,21,28,37,41,49,57,62,67.5])
    envelope=np.interp(np.arange(len(air))/HZ,t,[0,1.5,-2,-.7,2.1,-1.8,.4,-.6,2.0,-1.5,-.6,0])
    print_track("canopy",master(loop(air*amp(envelope[:,None]),3.5),-24.8,-5.),"canopy",quality=.44)
    water=eq(load('weir')[3*HZ:-HZ].mean(axis=1),150,9700)
    water=water+.38*eq(water,260,1450)
    print_track("weir",master(loop(water,2.2),-23.8,-4.5),"weir",quality=.47)


def adjust(v,key):
    """Edit only the Mandarin tonal inflections of the recorded syllables."""
    snd=pm.Sound(v.astype(float),48000)
    man=call(snd,"To Manipulation",.008,66 if key.startswith('93') else 128,190 if key.startswith('93') else 425)
    curve=call(man,"Extract pitch tier")
    replacements={
      '55_out':[(.125,.47,[230,211,220,255,292,315])],
      '93_out':[(.084,.36,[98,91,93,110,127]),(.488,.605,[126,111,102]),(.618,.74,[118,104,88]),(.78,.952,[93,76,81,96])],
      '93_in':[(.11,.258,[111,113,114]),(.283,.462,[97,94,109,122])]}
    for start,end,tones in replacements[key]:
        call(curve,"Remove points between",start,end)
        for time,val in zip(np.linspace(start,end,len(tones)),tones):
            call(curve,"Add point",float(time),float(val))
    call([curve,man],"Replace pitch tier")
    result=call(man,"Get resynthesis (overlap-add)").values[0,:len(v)]
    return result.astype('float32')


def dialogue():
    # Separate clauses, remove long studio gaps and the direction heard in an
    # unused take. No syllable rearrangement or generated missing words.
    for key,source,parts in [
        ("55_in","pair55",[(.185,.884),(1.364,2.23)]),
        ("55_out","pair55",[(2.93,3.443),(3.956,4.87)]),
        ("93_in","scout93",[(.218,.775),(1.337,2.23)]),
        ("93_out","pair93",[(3.25,3.678),(4.138,4.90)]),
    ]:
        x=load(source).mean(axis=1)
        v=np.concatenate([soften(x[round(a*HZ):round(b*HZ)],.008,.042) for a,b in parts])
        v=eq(v,88,10600)
        if key == "93_out":
            # Match the male lines' resonance across the two booth passes.
            v=varispeed(v,1.062)
        if key.startswith("55"):
            v=varispeed(v,1.032)
        v+=eq(v,2100,5200)*.13
        # Smooth de-essing, soft knee and a faint pair of early reflections.
        hiss=eq(v,5400)
        sibilance=np.sqrt(np.maximum(0,signal.fftconvolve(hiss**2,np.ones(576)/576,mode='same')))
        v-=hiss*.46*np.clip((sibilance-.012)/.048,0,1)
        v=.58*np.tanh(peak(v,1.7)/.86)
        v=stack((0,v,0),(.026,v,-25),(.053,v,-29))
        if key in ("55_out","93_in","93_out"):
            v=adjust(v,key)
        print_track(key,master(soften(v,.004,.04),-17.7,-3.2),source,AUDIO/'troops',rate=24000)


def add(key, *parts, level=-6., cap=1.55):
    x = stack(*parts)[:round(cap*HZ)]
    above = np.flatnonzero(abs(x)>np.max(abs(x))*.011)
    assert len(above), key
    x = x[max(0,above[0]-240):above[-1]+round(.06*HZ)]
    x = soften(eq(x,39,13700),.0012,min(.05,len(x)/HZ*.16))
    assert key not in TAKES
    TAKES[key] = peak(x,level)


def birds(a, b):
    # Subtract the steady forest from the two clear whistles. Preserve the soft
    # third rustle as a canopy detail, not an isolated, recognisable bird.
    x=sample('canopy',a,b,1450,5200,.12,.16)
    f,t,z=signal.stft(x,HZ,nperseg=1280,noverlap=1120)
    floor=np.maximum(np.median(np.abs(z),axis=1,keepdims=True),.00008)
    keep=gaussian_filter(np.clip((np.abs(z)/floor-4.)/6.,0,1),(.95,1.2))
    y=signal.istft(z*keep,HZ,nperseg=1280,noverlap=1120)[1]
    return peak(soften(y,.06,.16))


def gestures():
    # These layers come from individual recorded attacks. Keep the short
    # prerolls, especially for the paper, so the leading edge survives cuts.
    clicks=[sample('table',a,a+.16,160,9000,.001) for a in (.09,2.032,4.097)]
    cards=[sample('table',a,a+.28,115,12400) for a in (8.023,10.025,12.015)]
    deal=sample("deal",.026,.352)
    paper=sample("card",.022,.3)
    soft=sample("table",7.46,7.96,180,11000,.015,.04)
    knock=sample("table",15.94,16.79,80,6500,.002,.18)
    pin=sample("bow",.853,1.40,270,13200)
    wood=sample("bow",2.67,3.95,170,13200)
    snap=sample("bow",12.75,13.09,175,13200)
    trap=sample("bow",22.49,22.82,145,13000)
    blade=sample("bow",20.01,20.69,390,12500)
    swish=sample("swing",0,.51,124,7700)
    string=sample("bow",4.985,5.76,56,8100,.0005)
    body=sample("bow",14.975,15.84,51,6100,.001)
    slam=sample("bow",17.428,18.84,46,7600,.007,.15)
    air=sample("leaves",.14,.91,520,8800)
    water=sample("weir",21.31,21.9,410,9300,.013)
    chip=sample("glass",9.03,10.33,1170,12000)
    ring=sample("glass",5.996,6.91,500,12800,.001)
    echo=sample("glass",21,23.67,88,7200,.003,.35)
    bloom=sample("glass",12.08,13.88,84,10900,.009,.25)
    token=stack((0,sample("hall",25.038,25.65,93,7600,.002,.21),-2),
                (.004,sample("glass",14.99,16.10,74,8400,.001,.32),-19),
                (.015,sample("grove",143.633,144.34,150,7900,.003,.33),-11,1.34))
    drum=sample("pulse",1.98,2.74,50,5900,.001)
    sweep=sample("pulse",16.89,18.53,50,7400,.009,.14)
    for i in range(3):
        add(f'tap{i}',(0,clicks[i],0),(.004,cards[(i+1)%3],-13,.85),level=-10,cap=.164)
        add(f'draw{i}',(0,[deal,paper,soft][i],-6),(.022,cards[i],-2),(.11,clicks[i],-8),level=-8,cap=.34)
        add(f'play{i}',(0,cards[i],-5),(.032,[paper,deal,soft][i],-9),(.068,knock,-3,1.02+.08*i),level=-6,cap=.44)
    add('lift',(0,soft,-5,1.7),(.012,paper,-3,.96),(.035,cards[0],-6,1.13),level=-9,cap=.29)
    add('cancel',(0,soft[::-1],-4,1.95),(.061,clicks[1],-10,.81),level=-11,cap=.28)
    add('refuse',(0,clicks[2],-3,.78),(.058,clicks[1],-4,.67),(.06,knock,-9,1.13),level=-10,cap=.21)
    add('charge',(0,water,-7,1.55),(.012,token,-9,1.5),(.092,token,-10,2.),(.045,chip,-14,1.3),level=-11,cap=.63)
    for i in range(2):
        add(f'turn{i}',(0,[drum,knock][i],-7),(.02,token,-6,[1.,.75][i]),
            (.22,token,-7,[1.335,1.][i]),(.018,cards[i],-11),level=-10,cap=.88)
    add("face",(0,drum,-4),(.11,echo,-12,.89),(.048,blade,-12),level=-6,cap=1.18)
    add('forecast',(0,water,-7),(.009,token,-7,1.),(.172,token,-8,1.335),(.104,air,-13,.91),level=-7,cap=1.03)
    add('overgrow',(0,air,-10,.82),(.011,drum,-6,1.32),(.087,bloom,-9),
        (.21,token,-11,1.12),(.362,water,-14),level=-6,cap=1.34)
    add('grass',(0,air,-4,1.46),(.035,soft,-7,1.19),level=-11,cap=.39)
    # Positional, non-gameplay details. A band-limited bird, a canopy answer,
    # a distant bridge axle from the cart bank and water behind the arch.
    for i,(a,b) in enumerate([(17.42,18.71),(22.68,23.97),(30.7,32.1)]):
        x=birds(a,b) if i<2 else sample('canopy',a,b,560,5600,.35,.46)
        add('bird'+str(i),(0,x,-7),(.14,x,-19),level=-9)
    add('cart',(0,eq(unit(91,2),96,2450),-3,.86),(.47,eq(wood,90,2800),-11,1.5),
        (.65,eq(unit(91,2),96,2100),-7,.97),level=-11)
    add("drip",(0,water,0,.96),(.122,water,-10,.96),(.301,water,-17,.96),level=-10)
    add('sign',(0,eq(wood,112,3900),0,1.08),(.28,eq(pin,144,4200),-14,.76),level=-10)
    # Wood and leather are shared, the original four identity slices remain
    # distinct, both in the source bank and the rendered composite.
    for k,ratio in [(35,.93),(147,1.13)]:
        add(f'w{k}_equip',(0,weapon(k,0),-6),(.024,wood,-13,1.59),(.087,pin,-5,ratio),cap=.56)
        add(f'w{k}_wind',(0,weapon(k,1),-17),(.009,wood,-4,2.21*ratio),(.022,blade,-9,1.8),cap=.33)
        add(f'w{k}_release',(0,string,-4,ratio),(.003,weapon(k,2),-14),
            (.029,swish,-9,1.93),(.081,air,-19,2.),(.009,snap,-9,ratio),cap=.57)
        add(f'w{k}_contact',(0,body,-5,ratio),(.005,weapon(k,3),-5),(.065,clicks[2],-11),cap=.53)
    for i,k in enumerate([55,93,56,44]):
        base=[wood,blade,echo,ring][i]
        add(f'u{k}_deploy',(0,unit(k,0),-7),(.021,base,-10,.94),(.02,knock,-5,1.-i*.068),cap=.88)
        if i<2:
            add(f'u{k}_move',(0,unit(k,2),-8),(.018,[air,soft][i],-12,1.28),(.096,wood,-10,1.88),level=-8,cap=.55)
            add(f'u{k}_attack',(0,unit(k,3),-6),(.013,[string,swish][i],-3,1.22),(.063,blade,-12,1.7),cap=.62)
            add(f'u{k}_loss',(0,unit(k,5),-7),(.041,body,-4,.92),(.11,[air,pin][i],-11),cap=.83)
        else:
            add(f'u{k}_work',(0,unit(k,2),-9),(.016,[swish,bloom][i-2],-7),(.044,water,-14),cap=.75)
    for i,hit in enumerate([body,knock,string]):
        add(f'impact{i}',(0,hit,-2),(.005,[snap,trap,cards[1]][i],-8),(.031,swish,-15,1.86),level=-5,cap=.4)
    add('heavy',(0,body,-4,.87),(.01,drum,-6,.79),(.014,slam,-3,1.16),(.045,blade,-10),level=-4,cap=.88)
    add('armour',(0,snap,-4),(.005,body,-8,1.3),(.025,blade,-9,1.48),(.015,ring,-12,.62),level=-6,cap=.44)
    add('ward',(0,water,-7),(.017,bloom,-6,1.1),(.14,ring,-14,.91),level=-8,cap=.84)
    add('shatter',(0,string,-6,.86),(.001,ring,-9,.82),(.038,chip,-4,.94),(.081,echo,-11),level=-5,cap=.88)
    add('heal',(0,water,-9),(.022,bloom,-6),(.073,token,-8,1.34),(.187,token,-10,1.5),level=-7,cap=.97)
    add('trap',(0,trap,-4),(.016,snap,-6,.74),(.07,string,-8,1.68),level=-5,cap=.41)
    add('mark',(0,swish,-9,1.44),(.073,ring,-10,.72),(.09,token,-5,1.5),(.161,water,-7),level=-7,cap=.66)
    add('pierce',(0,body,-6,1.27),(.003,sample('combat/cast57'),-9),(.061,echo,-10,1.3),
        (.088,ring,-13,.58),level=-5,cap=.87)
    add('finale',(0,slam,-5,.83),(.003,sample('final'),-5),(.022,drum,-4,.82),(.036,echo,-10,.67),level=-4,cap=1.45)
    add('honour',(0,sweep,-9,1.44),(.45,bloom,-7),(.63,token,-9,1.5),level=-8,cap=1.42)


def pack():
    frames = []
    start = 0
    mapping = ["extends RefCounted", "## Generated by tools/audio/produce.py. Mono PCM offsets and lengths are in frames.",
               "const RATE = "+str(BANK),"const INDEX = {"]
    for key, raw in TAKES.items():
        take = soften(convert(raw,HZ,BANK), .0006,.003)
        frames.append(take)
        mapping.append(f'\t"{key}": [{start}, {len(take)}],')
        start += len(take)
    mapping += ["}",f"const TOTAL = {start}",""]
    Path('src/app/audio/takes.gd').write_text('\n'.join(mapping))
    sf.write(GROVE/'gestures.wav',np.concatenate(frames),BANK,subtype='PCM_16')
    OUTPUTS['gestures']=dict(file=str(GROVE/'gestures.wav'), hz=BANK, frames=start, count=len(TAKES),
                             mapping="src/app/audio/takes.gd", layers="tools/audio/produce.py#gestures")
    print('gesture slots', len(TAKES), 'frames', start)


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('originals',type=Path)
    parser.add_argument('masters',type=Path)
    args=parser.parse_args()
    SOURCE,MASTERS = args.originals,args.masters
    GROVE.mkdir(exist_ok=True,parents=True)
    MASTERS.mkdir(exist_ok=True,parents=True)
    score()
    ambience()
    dialogue()
    gestures()
    pack()
    manifest = dict(version=1,session="Forest / original chamber music, location sound design and Mandarin voice",
                    date="2026-12-28", rate=HZ,inputs=CREDITS, outputs=OUTPUTS)
    (HERE/'sources.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')

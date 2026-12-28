"""Inspect the Godot source assets including every bank slot. Run at project root."""
import soundfile as sf, numpy as np, pyloudnorm as pyln, csv, ast, re, hashlib, sys
from pathlib import Path
from collections import Counter
from scipy.signal import resample_poly
root=Path('assets/audio')
grove=Path('src/app/audio/takes.gd')
takes={}
if grove.exists():
    takes={k:(int(a),int(b)) for k,a,b in re.findall(r'"(\w+)": \[(\d+), (\d+)\]',grove.read_text())}
    assert len(takes)==294
    cursor=0
    for offset,n in takes.values():
        assert offset==cursor and n>0
        cursor+=n
    assert str(cursor)==re.search(r'const TOTAL = (\d+)',grove.read_text())[1]
out=Path(sys.argv[1])
out.mkdir(exist_ok=True,parents=True)
data=Path('data/cards.gd').read_text()
cards=ast.literal_eval(data.split('const CARDS = ')[1].split('\n]\n')[0]+']')
def ids(key):
    return ast.literal_eval(re.search('const '+key+r' = (\[.*\])',data)[1])
actions=['deploy','select','move/work','attack','idle','loss']
lengths=[16758,7056,12127,14332,14112,21609]
phases=['equip','wind','release','contact']
def zones(p):
    if p.name=='gestures.wav':
        for name,(offset,n) in takes.items():
            yield name,offset,n
    elif p.name=='weapon_phases.wav':
        for i,id in enumerate(ids('WEAPONS')):
            for j,name in enumerate(phases):
                yield cards[id]['n']+'.'+name,(i*4+j)*11025,11025
    elif p.parent.stem=='units':
        if p.stem=='realms':
            for i in range(8): yield 'realm.'+str(i),i*19845,19845
        else:
            assert int(p.stem) in ids('BUILDINGS')+ids('ARMY')
            for i,k in enumerate(actions): yield cards[int(p.stem)]['n']+'.'+k,sum(lengths[:i]),lengths[i]
def db(x):return round(20*np.log10(max(x,1e-10)),2)
def stats(x,sr,full=True):
    peak=abs(x).max()
    rms=np.sqrt((x*x).mean())
    active=np.where(np.max(abs(x).reshape(len(x),-1),axis=1)>peak*.02)[0]
    assert active.size
    # EBU-style integrated values for sustained sounds. dBFS metrics for short foley.
    lufs=round(pyln.Meter(sr).integrated_loudness(x),2) if full and len(x)>.4*sr else ''
    tp=db(abs(resample_poly(x,4,1,axis=0)).max()) if full else ''
    return [db(rms),db(peak),tp,lufs,round(active[0]/sr*1000,1),round((len(x)-1-active[-1])/sr*1000,1),db(abs(x[[0,-1]]).max())]
def usage(p):
    if p.parent.stem=="realms":
        return "regional."+p.stem
    if p.name=="duel.ogg":return "canyon / fallback"
    if p.parent.stem=='grove':
        return 'sample.'+p.stem
    if p.parent.stem=='combat':
        return 'combat.'+p.stem if p.stem.startswith(('end','hurt','cast')) else 'legacy'
    if p.parent.stem=='units' or p.stem=='weapon_phases': return 'bank'
    if p.parent.stem=='troops': return 'troop.'+p.stem
    if p.stem.startswith('emptyHand'):return 'legacy'
    return p.stem
files=[]
slots=[]
for p in sorted(root.rglob('*')):
    if p.suffix not in ('.ogg','.wav'):continue
    x,sr=sf.read(p,always_2d=True,dtype='float32')
    assert np.all(np.isfinite(x)) and Path(str(p)+'.import').exists()
    content=p.read_bytes()
    files.append([p.relative_to(root),usage(p),len(content),sf.info(p).subtype,sr,x.shape[1],len(x),round(len(x)/sr,4),*stats(x,sr),hashlib.sha256(content).hexdigest()])
    q=list(zones(p))
    if not q:continue
    assert q[-1][1]+q[-1][2]==len(x) and sr==(32000 if p.name=="gestures.wav" else 22050) and x.shape[1]==1 and sf.info(p).subtype=='PCM_16'
    for label,offset,n in q:
        frag=x[offset:offset+n]
        slots.append([p.relative_to(root),label,offset,n,*stats(frag,sr,False),hashlib.sha256(frag.tobytes()).hexdigest()])
metrics=['rms_dbfs','peak_dbfs','4x_peak_db','lufs_i_over_400ms','onset_ms_at_2pct','tail_ms_at_2pct','edge_dbfs','sha256']
if takes:
    assert len(slots)==776+len(takes)
    assert len({r[-1] for r in slots})==len(slots)
    assert max(r[-2] for r in slots)<-70
for name,cols,rows in [('inventory',['path','usage','bytes','format','hz','channels','frames','seconds'],files),('banks',['path','action','offset_frames','length_frames'],slots)]:
    with (out/(name+'.csv')).open('w',encoding='utf-8-sig') as f:
        w=csv.writer(f,lineterminator="\n");w.writerow(cols+metrics);w.writerows(rows)
print('audio',len(files),'bytes',sum(row[2] for row in files),'banks',len(slots),'unique slices',len(set(r[-1] for r in slots)))
print('formats',Counter((r[3],r[4],r[5]) for r in files))
print('missing', [k for k in ids('ARMY') if any(not (root/('troops/%d_%s.ogg'%(k,tag))).exists() for tag in ('in','out'))])
print('legacy',len([r for r in files if r[1]=='legacy']),'max edge',max(r[-2] for r in slots),'4x >0',sum(r[10]>0 for r in files))
for r in files:
    if r[1] in ('hall','duel','intro2','skill2','tap','victory','defeat','smash','hit','turn','card','deal','place'):print(*r[:-1])

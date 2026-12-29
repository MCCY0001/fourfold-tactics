"""Select a reproducible first payoff and a counterexample for every route."""
import json
import os
from pathlib import Path
import subprocess
import sys
from league_report import ROUTES, ROOT, read, names

folder=Path(sys.argv[1]).resolve()
data=read(folder,"newA")
sample={}
expect={}
for k in ROUTES:
    for result in (1,0):
        cases=[(key,v) for key,v in data[k].items() if v[0]==result and v[1][4]>0]
        key,v=min(cases,key=lambda e:(e[1][1][4]>6,abs(e[1][1][4]-4),abs(e[1][1][0]-12),e[1][2]))
        sample.setdefault(k,[]).append([v[2],key[2]])
        expect[v[2]]=(key,v)

output=folder/"examples"
output.mkdir(exist_ok=True)
env=dict(os.environ,FOURFOLD_TACTICS_LEAGUE_DIR=str(output),FOURFOLD_TACTICS_TEST="1")
subprocess.run([env["GODOT"],"--headless","-s","tests/expansion_league.gd","--","0","1","43129","--job=new","--stats",
                "--replay="+",".join(map(str,sorted(expect)))],env=env,cwd=ROOT,check=True)
for number,(key,v) in expect.items():
    t=json.loads((output/f"trace-{number:02d}.json").read_text())
    assert t["key"][1+key[2]]=="~"+key[0]
    assert t["outcome"][0]==(key[2] if v[0] else 1-key[2])
    assert t["route_metrics"][key[2]]==v[1],(number,key,v[1],t["route_metrics"][key[2]])
    assert t["key"][3]==v[3] and len(t["frames"])==len(t["commands"])+1
    assert all(cmd[0]==cmd[2]["chosen"] for cmd in t["commands"])
(output/"index.json").write_text(json.dumps(sample,indent=2))
print(f"EXAMPLES_OK {len(names)} routes, {len(expect)} unique recordings")

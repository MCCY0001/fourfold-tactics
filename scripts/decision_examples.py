"""Find the first different public outcome in paired AI wins/losses."""
import json
import os
from pathlib import Path
import subprocess
import sys
from league_report import ROUTES, ROOT, read, names, cards, table

folder=Path(sys.argv[1]).resolve()
old=read(folder,"phase1")
new=read(folder,"swapAI")
samples=[]
for name in ROUTES:
    for result in [1,0]:
        keys=sorted(k for k, v in new[name].items() if v[0]==result and old[name][k][0]!=result)
        if keys:
            key=keys[len(keys)//2]
            samples.append((key,result,old[name][key][2],new[name][key][2]))


def reproduce(kind,numbers,job):
    path=folder/"ai-examples"/kind
    path.mkdir(exist_ok=True,parents=True)
    env=dict(os.environ,FOURFOLD_TACTICS_TEST="1",FOURFOLD_TACTICS_LEAGUE_DIR=str(path))
    subprocess.run([env["GODOT"],"--headless","-s","tests/expansion_league.gd","--","0","1","43129",
                    *job,"--stats","--replay="+",".join(map(str,sorted(set(numbers))))],check=True,cwd=ROOT,env=env)
    return path


def desc(frame,s,cmd):
    kind,a,z=cmd[:3]
    def coord(n):
        return chr(65+n%9)+str(n//9+1) if n>=0 else ""
    def piece(n):
        u=next((u for u in frame[0] if u[0]==n),None)
        return (("幻魂" if u[6] else cards[u[2]]["n"]) if u else "")+coord(n)
    if kind=="card":
        k=frame[5+s][a]
        label="幸运水晶" if k==169 else cards[k]["n"]
        picks=cmd[4] if len(cmd)>4 else []
        if isinstance(picks,int):picks=[] if picks<0 else [picks]
        return "打出"+label+" · "+piece(z)+" "+" ".join(piece(p) for p in picks)+(" 支付生命" if len(cmd)>3 and cmd[3] else "")
    if kind=="end": return "结束回合"
    if kind=="skill":return "技能 · "+piece(z)
    verb={"hit":"攻击","step":"额外行动","return":"返回","walk":"移动"}[kind]
    extra=" 发动可选效果" if len(cmd)>3 and cmd[3] else ""
    if len(cmd)>4 and cmd[4]!=-1:extra+=" 支付"+coord(cmd[4])
    return piece(a)+verb+piece(z)+extra


old_path=reproduce("old",[a for _,_,a,_ in samples],["--job=original","--legacy"])
new_path=reproduce("one",[b for _,_,_,b in samples],["--job=swap-ai"])
summary=[]
for key,result,a,b in samples:
    game=json.loads((old_path/f"trace-{a:02d}.json").read_text())
    alt=json.loads((new_path/f"trace-{b:02d}.json").read_text())
    me,them,s,starter,layout,terrain=key
    assert game["key"][1:]==alt["key"][1:] and game["opening"]==alt["opening"]
    assert game["outcome"][0]!=alt["outcome"][0] and (alt["outcome"][0]==s)==result
    number=next(i for i,(x,y) in enumerate(zip(game["frames"],alt["frames"])) if x!=y)
    node=alt["commands"][number-1][2]
    assert node.get("active")==s
    frame=game["frames"][number-1]
    summary.append([me,names[me],names[them],"救回" if result else "反输",a,b,alt["key"][3],layout,terrain,
                    number,node["round"],desc(frame,s,game["commands"][number-1][0]),desc(frame,s,node["chosen"])])
table(folder/"report"/"决策分歧.csv","编号 流派 对手 胜负变化 旧局号 单侧升级局号 种子 棋盘 地形 首处分歧 己方回合 原动作 新动作",summary)
print("PAIRED_EXAMPLES_OK",len(summary))

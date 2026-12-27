"""Audit paired rows and export route-level evidence. Uses Python standard library only."""
import argparse
from collections import Counter, defaultdict
import csv
import json
from pathlib import Path
import statistics as stats
from compare_routes import EXPERIMENTS, IDS, OPTIONS, ROOT, identify, rows

RACES = dict(zip(IDS, ["人族","矮人族","精灵族","恶魔族","兽人族","灵狐族","龙裔族","幽魂族"]))
ROUTES = [u+lane for u in IDS for lane in "ABC"]
src=(ROOT/"data/cards.gd").read_text()
deck_ids=json.loads(src.split("const ROUTES = ")[1].splitlines()[0])
decks=json.JSONDecoder().raw_decode(src.split("const DECK_SLOTS = ")[1])[0]
cards=json.JSONDecoder().raw_decode(src.split("const CARDS = ")[1])[0]
names={k:decks[deck_ids[n//3][n%3]]["name"] for n,k in enumerate(ROUTES)}
groups={
    "phase1":19008,"phase2fix":19008,"pilot-a":96,
    "wave1b":1728,"wave2":1728,"wave3":1728,"wave4":1728,
    **{"old"+c:19008 for c in "ABCX"}, "swapAI":24192,"swapA":24192,"swapX":24192,
    "newA":19008,"newX":19008,"deep":12096,"extra":1152,
    **{"ctrl"+str(i):5376 for i in range(5)}
}
assert sum(groups.values())==271776
PAYOFFS = [
    "执旗卫、扈从、长枪手或狮心剑结阵命中","带盾出手、获得圣盾或带盾治疗","人类首次行动得甲或重骑得盾",
    "工兵贴建筑命中、要塞相邻部署或修复建筑","实际发动超载","护工给其他机械护甲、破城花甲、维修或转甲",
    "攻击、技能或逐星箭用掉标记","完成一次游射","触发陷阱、狼王借陷阱强化或山猫拆夹",
    "用卡牌或技能支付生命","首次汲取实际回血","哨卫、门廊造成伤害或主动献祭",
    "斧手伤建筑、攻城单位命中建筑或击败后进占","带狂怒命中","奔卒远击士兵、突骑远击或号手给甲",
    "返回残影或飞刃消耗残影","实际夹击命中或合月围猎强化","英雄第二击或触发追迹者加成",
    "地面敌人踏入霜地或冰弓强化命中","成功击退或重锤撞墙命中","回合末龙裔获得护甲、圣盾或伤害敌人",
    "余魂强化攻击或拾骨侍者治疗","施加新的怨咒或长镰加伤","幻魂攻击命中或延期"
]
def table(path,header,data):
    with path.open("w",encoding="utf-8-sig",newline="") as stream:
        writer=csv.writer(stream)
        writer.writerow(header.split())
        writer.writerows(data)


def avg(vals):
    items=list(vals)
    return round(100*stats.mean(items),2) if items else ""


def audit(folder, dest, sizes):
    perf=[]
    usage={}
    for job,expected in sizes.items():
        path=folder/job
        workers=len(list(path.glob("*.ndjson")))
        files=list(path.glob("*.ndjson"))
        seen=set()
        timings=[]
        used=Counter()
        assert workers>0 and workers==len(list(path.glob("*.log"))),(job,len(files))
        for f in files:
            shard=int(f.stem.split("-")[-1])
            log=(path/f"{shard}.log").read_text()
            assert not any(needle in log for needle in ("ERROR:", "FAIL", "SCRIPT ERROR")),job
            if job!="phase1": assert "LEAGUE_OK" in log,job
            for line in log.splitlines():
                if line.startswith("TIMING "): timings.append(json.loads(line[7:]))
                if line.startswith("PLAYED "): used.update(json.loads(line[7:]))
            with f.open() as lines:
                for line in lines:
                    r=json.loads(line)
                    assert r[0]%workers==shard and r[0] not in seen and r[7] in (0,1) and 0<r[9]<=600,(f,r[:10])
                    seen.add(r[0])
        assert seen==set(range(expected)),(job,len(seen),expected)
        if timings:
            perf.append([job,len(seen),sum(t[0] for t in timings),stats.median(t[1] for t in timings),
                         max(t[2] for t in timings),max(t[3] for t in timings),
                         round(len(seen)*1e6/max(t[4] for t in timings),2)])
        if job in ["newA","newX","extra","oldA"]:
            usage[job]=used
    table(dest/"运行耗时.csv","组别 对局 决策 分片中位耗时的中位数μs 最大分片P95μs 最慢决策μs 每秒局数",perf)
    if "extra" in usage:
        idx=[i for i in range(169) if i!=12]
        table(dest/"出牌覆盖.csv","编号 卡牌 "+" ".join(usage),
              [[i,cards[i]["n"],*(counter[str(i)] for counter in usage.values())] for i in idx])
        missing=[i for i in idx if not any(u[str(i)] for u in usage.values())]
        print("Coverage",len(idx)-len(missing),"missing",missing)
    print("Validated",sum(sizes.values()),"games",len(sizes),"batches")


def read(folder,job,control=False):
    sides=defaultdict(dict)
    for r in rows(folder/job):
        labels=[label.lstrip("~") for label in r[1:3]]
        if not control and (not all(x in ROUTES for x in labels) or labels[0][0]==labels[1][0]):
            continue
        for s,label in enumerate(labels):
            enemy=labels[1-s]
            if job=="swapAI":
                first=ROUTES.index(label)<ROUTES.index(enemy)
                if first != ((r[0]//48)%2==0):continue
            if job in ["swapA","swapX"] and not r[1+s].startswith("~"):continue
            key=(label,enemy,s,r[6],r[4],r[5])
            owner=label[0] if control else label
            assert key not in sides[owner],(job,key)
            sides[owner][key]=(int(r[7]==s),r[10][s] if len(r)>10 else [],r[0],r[3])
    return sides


def rate(data):
    return avg(v[0] for v in data.values())


def pct(data,field,limit,alive=False):
    return avg(0<v[1][field]<=limit for v in data.values() if not alive or v[1][0]>=limit)


def paired(base,alt):
    assert base.keys()==alt.keys() and all(base[k][3]==alt[k][3] for k in base)
    cluster=defaultdict(list)
    counts=Counter()
    for k in base:
        delta=alt[k][0]-base[k][0]
        cluster[k[-2:]].append(delta)
        counts[delta]+=1
    margins=[stats.mean(group)*100 for group in cluster.values()]
    return [len(base),rate(base),rate(alt),avg(alt[k][0]-base[k][0] for k in base),counts[1],counts[-1],counts[0],
            len(cluster),round(min(margins),2),round(max(margins),2),sum(v>0 for v in margins),sum(v<0 for v in margins)]


def controls(folder,dest):
    checks=[read(folder,"ctrl"+str(i),True) for i in range(5)]
    results=[]
    for u in IDS:
        a,b,c,d,e=(x[u] for x in checks)
        selfonly={}
        other={}
        for k in a:
            first=IDS.index(u)<IDS.index(k[1][0])
            selfonly[k]=b[k] if first else c[k]
            other[k]=c[k] if first else b[k]
        assert len(a)==1344 and rate(a)==50
        results.append([RACES[u],rate(a),rate(selfonly),rate(other),rate(d),rate(e),
                        paired(a,selfonly)[3],paired(other,d)[3],*paired(a,selfonly)[4:7]])
    table(dest/"技能对照.csv","职业 全关 仅己开 仅对手开 全开 全开深推 对手关时增量 对手开时增量 救回 反输 不变",results)
    return checks[3]


def routes(folder,dest,job):
    new=read(folder,job)
    summary=[]
    for i,k in enumerate(ROUTES):
        d=new[k]
        assert len(d)==1008
        first=[v[1][4] for v in d.values() if v[1][4]]
        summary.append([k,names[k],len(d),rate(d),
            *(avg(v[0] for key,v in d.items() if (key[2]==key[3])==f) for f in (True,False)),
            *(pct(d,x,3) for x in [1,2,3]),pct(d,4,6),
            sum(v[1][0]<3 for v in d.values()),pct(d,3,3,True),sum(v[1][0]<6 for v in d.values()),pct(d,4,6,True),
            sum(not v[1][1] for v in d.values()),sum(not v[1][4] for v in d.values()),
            stats.median(first) if first else "",round(stats.mean(v[1][5] for v in d.values()),2),
            round(stats.mean(v[1][6] for v in d.values()),2),PAYOFFS[i]])
    table(dest/f"机制-{job}.csv",
          "编号 流派 局数 胜率 先手 后手 第3回合前见到 第3回合前可用 第3回合前使用 第6回合前收益 未到第3回合 存续局使用 未到第6回合 存续局收益 全局未抽到 全局未见收益 首次收益中位回合 场均事件 场均技能 记录的收益",summary)
    return new


HEADER="编号 名称 组别 样本 基准胜率 试验胜率 增量百分点 救回 反输 不变 布局组数 最低组差 最高组差 提升组 下降组"


def comparison(folder,dest,by):
    trials=[("phase1","oldA"),("phase1","swapAI"),("oldA","swapA"),("oldX","swapX"),
            ("oldA","newA"),("oldX","newX"),("newA","deep"),("legacyNew","newA")]
    result=[]
    for a,b in trials:
        if a not in by or b not in by: continue
        for k in ROUTES:
            result.append([k,names[k],a+"→"+b,*paired(by[a][k],by[b][k])])
    table(dest/"单侧与双侧对照.csv",HEADER,result)
    labels=["phase1","swapAI","oldA","oldB","oldC","oldX","swapA","swapX","newA","newX","deep","legacyNew"]
    labels=[t for t in labels if t in by]
    table(dest/"流派胜率.csv","编号 名称 "+" ".join(labels),
          [[k,names[k],*(rate(by[t][k]) for t in labels)] for k in ROUTES])
    table(dest/"职业胜率.csv","职业 "+" ".join(labels),
          [[RACES[u],*(avg(v[0] for k in ROUTES if k[0]==u for v in by[t][k].values()) for t in labels)] for u in IDS])
    table(dest/"对手分布.csv","组别 编号 名称 对手 局数 胜率",
          [[t,k,names[k],RACES[u],len(d),rate(d)] for t in labels for k in ROUTES for u in IDS if u!=k[0]
           for d in [{key:v for key,v in by[t][k].items() if key[1][0]==u}]])
    if all(t in by for t in ("oldA","newA","oldX","newX")):
        table(dest/"洗牌核对.csv","种子 编号 名称 对照数 保护标记不同 换牌位不同 保护后手牌不同 换牌后手牌不同 后续六个牌位不同",
              [[s,k,names[k],len(a),*(sum(fn(a[x][1])!=fn(b[x][1]) for x in a)
                for fn in (lambda r:r[7],lambda r:r[8],lambda r:r[9],lambda r:r[10][0],lambda r:r[10][1]))]
               for s in "AX" for k in ROUTES for a,b in [(by["old"+s][k],by["new"+s][k])]])
        table(dest/"混搭与对照.csv","种子 配方 局数 对旧纯流派胜率 对新纯流派胜率",
              [[seed,k,len(x[k]),avg(x[k]),avg(y[k])] for seed in "AX"
               for x,y in [(mixed(folder,"old"+seed),mixed(folder,"new"+seed))] for k in sorted(x)])


def mixed(folder,job):
    d=defaultdict(list)
    for row in rows(folder/job):
        for s,k in enumerate(row[1:3]):
            if k.lstrip("~") not in ROUTES:
                d[k].append(int(row[7]==s))
    assert len(d)==40 and all(len(v)==144 for v in d.values())
    return d


def variants(folder,dest,by,neutral,checked):
    out=[]
    for name,(race,_,_) in EXPERIMENTS.items():
        if name+"Ctrl" in checked:
            ctrl=read(folder,name+"Ctrl",True)
            out.append([race,RACES[race],name+"Ctrl",*paired(neutral[race],ctrl[race])])
        for s in "AX":
            if name+s not in checked:continue
            alt=read(folder,name+s)
            for k in ROUTES:
                if k[0]==race: out.append([k,names[k],name+s,*paired(by["new"+s][k],alt[k])])
    table(dest/"技能参数与决策.csv",HEADER,out)
    changed=[]
    for k in identify(folder):
        old,new,price_id,cost=OPTIONS[k]
        for action in ("list","cost"):
            note=(cards[old]["n"]+"→"+cards[new]["n"] if action=="list" else
                  f"{cards[price_id]['n']} {cards[price_id]['c']}→{cost}费")
            for s in "AV":
                name=action+k+s
                if name not in checked:continue
                base=by["newA" if s=="A" else "baselineV"][k]
                alt=read(folder,name)[k]
                changed.append([k,names[k],name,*paired(base,alt),note,pct(base,4,6),pct(alt,4,6),
                                *(sum(fn(base[x][1])!=fn(alt[x][1]) for x in base)
                                  for fn in (lambda r:r[7],lambda r:r[8],lambda r:r[10]))])
    table(dest/"换牌与费用.csv",HEADER+" 改动 第6回合基准收益 第6回合试验收益 保护差 换牌差 手牌及牌序差",changed)


def live_fields(folder,dest):
    data=read(folder,"fields8")
    code=(ROOT/"src/core/battle.gd").read_text()
    themes=json.loads(code.split("const THEMES = ")[1].splitlines()[0])
    out=[]
    for k in ROUTES:
        d=data[k]
        assert len(d)==2016 and all(len([x for x in d if x[-1]==j])==252 for j in range(8))
        out.append([k,names[k],len(d),rate(d),pct(d,3,3),pct(d,4,6),
                    *(avg(v[0] for key,v in d.items() if key[-1]==j) for j in range(8))])
    table(dest/"八境实战.csv","编号 流派 场次 胜率 第3回合准备 第6回合收益 "+" ".join(themes),out)


def replay_page(folder,dest):
    archive=folder/"examples"
    if not (archive/"index.json").exists():
        return
    index=json.loads((archive/"index.json").read_text())
    records={}
    for samples in index.values():
        for n,_ in samples:
            game=json.loads((archive/f"trace-{n:02d}.json").read_text())
            records[n]={field:game[field] for field in ("frames","commands","key","obstacles")}
    roster=json.loads((ROOT/"data/route_decks.gd").read_text().split("const LISTS = ")[1])
    guide={d["id"]:dict(d,name=names[d["id"]],race=RACES[d["id"][0]]) for d in roster}
    heroes=json.JSONDecoder().raw_decode((ROOT/"data/heroes.gd").read_text().split("const ALL = ")[1])[0]
    metrics=defaultdict(list)
    for job in ("newA","newX"):
        with (dest/f"机制-{job}.csv").open(encoding="utf-8-sig") as stream:
            for row in list(csv.reader(stream))[1:]:
                metrics[row[0]].append([float(row[i]) for i in (3,8,9)])
    payload=dict(decks=guide,names=[[c["n"],c.get("desc","").replace("**","")] for c in cards],
                 records=records,index=index,metrics=metrics,labels=dict(zip(ROUTES,PAYOFFS)),
                 skills={h["race"]:h["skill"] for h in heroes})
    template=(ROOT/"docs/流派复盘模板.html").read_text()
    (dest/"流派复盘.html").write_text(template.replace("__DATA__",json.dumps(payload,ensure_ascii=False).replace("</","<\\/")))


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("folder",type=Path)
    parser.add_argument("--partial",action="store_true")
    args=parser.parse_args()
    folder=args.folder.resolve()
    dest=folder/"report"
    dest.mkdir(exist_ok=True)
    checked=dict(groups)
    checked.update(livefields=384,baselineV=12096,legacyNew=12096)
    if (folder/"fields8").exists(): checked["fields8"]=24192
    for name in EXPERIMENTS:
        for s in ("Ctrl","A","X"):checked[name+s]=1344 if s=="Ctrl" else 3024
    for k in identify(folder):
        for action in ("list","cost"):
            for s in "AV": checked[action+k+s]=1008
    if args.partial:
        checked={k:v for k,v in checked.items() if k=="phase1" or
                 ((folder/k/"0.log").exists() and all("LEAGUE_OK" in p.read_text() for p in (folder/k).glob("*.log")))}
    audit(folder,dest,checked)
    if "fields8" in checked: live_fields(folder,dest)
    neutral=controls(folder,dest)
    by={}
    for t in ("newA","newX","oldA","oldX","baselineV","phase1","swapAI","swapA","swapX","oldB","oldC","deep","legacyNew"):
        if t not in checked: continue
        by[t]=routes(folder,dest,t) if t in ["newA","newX","oldA","oldX"] else read(folder,t)
    comparison(folder,dest,by)
    variants(folder,dest,by,neutral,checked)
    replay_page(folder,dest)
    print("Tables:",dest)


if __name__=="__main__":
    main()

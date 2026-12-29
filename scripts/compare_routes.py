"""Paired trials using a disposable, headless Godot project. No balance edits in game."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
IDS = "HDEMOFLS"
# One same-price support swap, independently one cost change on a unique card.
# Each row is (remove, add, card to reprice, new cost).
OPTIONS = {
    "HA": (16, 4, 138, 6), "HB": (16, 21, 140, 6), "HC": (15, 26, 143, 6),
    "EA": (90, 14, 145, 3), "EB": (96, 4, 148, 4), "EC": (96, 4, 151, 3),
    "MA": (16, 21, 122, 5), "MB": (16, 21, 124, 7), "MC": (24, 4, 127, 4),
    "FA": (16, 4, 154, 3), "FB": (16, 4, 156, 4), "FC": (16, 4, 159, 5),
    "LA": (16, 4, 162, 4), "LB": (16, 4, 164, 4), "LC": (100, 11, 166, 4),
    "SA": (16, 21, 114, 4), "SB": (16, 21, 116, 4), "SC": (26, 15, 119, 4),
}
EXPERIMENTS = {
    "heal3": ("H", "battle.gd", [
        ("heal(units[z], 4)", "heal(units[z], 3)"),
        ("maxhp(units[z]) - units[z].hp, 4)", "maxhp(units[z]) - units[z].hp, 3)")]),
    "blink1": ("F", "battle.gd", [
        ("energy < H.COST:", "energy < (1 if hero.race==5 else H.COST):"),
        ("p.energy -= H.COST", "p.energy -= 1 if r==5 else H.COST"),
        ('option[0] == "skill" and H.COST > p.energy',
         'option[0] == "skill" and (1 if me.race==5 else H.COST) > p.energy')]),
    "safe": ("F", "ai_actions.gd", [
        ("if rank>0: should_search = true", """if rank>0:
					if g.damage_after_defence(foe,g.power(hero,foe))<foe.hp and danger(z)>danger(hero.z):
						rank=0
					else: should_search=true""")]),
    "wall1": ("D", "battle.gd", [
        ("energy < H.COST:", "energy < (1 if hero.race==1 else H.COST):"),
        ("p.energy -= H.COST", "p.energy -= 1 if r==1 else H.COST"),
        ('option[0] == "skill" and H.COST > p.energy',
         'option[0] == "skill" and (1 if me.race==1 else H.COST) > p.energy')]),
}


def rows(directory):
    for filename in sorted(directory.glob("*.ndjson")):
        with filename.open() as stream:
            for line in stream:
                yield json.loads(line)


def identify(folder):
    rates = []
    for key in ("newA", "newX"):
        scores = {x+y: [] for x in IDS for y in "ABC"}
        for row in rows(folder/key):
            a, b = row[1][1:], row[2][1:]
            if not all(x.startswith("~") for x in row[1:3]) or a[0] == b[0]:
                continue
            for seat, label in enumerate((a,b)):
                scores[label].append(int(row[7]==seat))
        assert all(len(l)==1008 for l in scores.values())
        rates.append({k:sum(v)/len(v) for k,v in scores.items()})
    return [k for k in rates[0] if max(x[k] for x in rates)<.4 or min(x[k] for x in rates)>.6
            or any(k[0]==j[0] and (min(x[k]-x[j] for x in rates)>=.15
                   or min(x[j]-x[k] for x in rates)>=.15) for j in rates[0])]


def snapshot(target):
    shutil.copy2(ROOT/"project.godot",target)
    for tree in ("data","src","tests"):
        shutil.copytree(ROOT/tree,target/tree,ignore=shutil.ignore_patterns("*.uid","__pycache__"))


def check_options(candidates, cards):
    for row in candidates:
        if row["id"] not in OPTIONS:
            continue
        outgoing, incoming, k, cost = OPTIONS[row["id"]]
        deck = row["opening"] + row["payoff"] + row["support"] + row["response"]
        assert outgoing in row["support"]+row["response"] and deck.count(incoming)<2, row
        assert cards[outgoing]["c"]==cards[incoming]["c"] and cards[incoming]["race"]==-1
        assert abs(cost-cards[k]["c"])==1 and k in deck, row
        assert sum(k in x["payoff"]+x["support"]+x["response"]+x["opening"] for x in candidates)==1


def run(root, folder, workers, name, expected, seed, params):
    out = folder / name
    out.mkdir(exist_ok=True)
    args = [str(workers),str(seed),*params.split()]
    env = dict(os.environ, FOURFOLD_TACTICS_TEST="1", FOURFOLD_TACTICS_LEAGUE_DIR=str(out))
    print(datetime.now().strftime("%T"),"START",name,expected,seed,params,flush=True)
    def shard(i):
        data = out/f"league-{i}.ndjson"
        log = out/f"{i}.log"
        def ready():
            if not data.exists() or not log.exists():
                return False
            text = log.read_text()
            return ("LEAGUE_OK" in text and not any(x in text for x in ["FAIL","ERROR:"])
                    and len(data.read_bytes().splitlines())==len(range(i,expected,workers)))
        if ready():
            return
        with log.open("wb") as stream:
            subprocess.run([env.get("GODOT","godot"),"--headless","-s","tests/expansion_league.gd",
                            "--",str(i),*args], env=env,cwd=root,stdout=stream,stderr=subprocess.STDOUT,check=True)
        if not ready():
            raise ValueError(log)
    with ThreadPoolExecutor(max_workers=workers) as pool:
        list(pool.map(shard, range(workers)))
    print(datetime.now().strftime("%T"),"DONE",name,flush=True)


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("folder",type=Path)
    parser.add_argument("--workers",type=int,default=8)
    parser.add_argument("--only",choices=["skills","routes","check","legacy"])
    options=parser.parse_args()
    folder=options.folder.resolve()
    candidates=json.loads((ROOT/"data/route_decks.gd").read_text().split("const LISTS = ")[1])
    encoded=(ROOT/"data/cards.gd").read_text()
    before, rest=encoded.split("const CARDS = ")
    cards,end=json.JSONDecoder().raw_decode(rest)
    check_options(candidates,cards)
    selected=identify(folder)
    print("Selected",selected,flush=True)
    if options.only=="check":
        return
    with tempfile.TemporaryDirectory(prefix="trial-",dir=folder) as temporary:
        root=Path(temporary)
        snapshot(root)
        def trial(*args):
            run(root,folder,options.workers,*args)
        if options.only in (None,"skills"):
            for name,(race,filename,changes) in EXPERIMENTS.items():
                src=root/"src/core"/filename
                original=src.read_text()
                altered=original
                for old,new in changes:
                    assert altered.count(old)==1,old
                    altered=altered.replace(old,new)
                src.write_text(altered)
                trial(name+"Ctrl",1344,162211,f"--job=control --mask=3 --focus={race}")
                for suffix,seed in (("A",43129),("X",207733)):
                    trial(name+suffix,3024,seed,f"--job=cross --focus={race} --stats")
                src.write_text(original)
        if options.only in (None,"routes"):
            trial("baselineV",12096,392107,"--job=cross --stats")
            for route in selected:
                old,new,k,price=OPTIONS[route]
                flags=f"--job=cross --focus={route} --stats"
                for suffix,seed in (("A",43129),("V",392107)):
                    trial("list"+route+suffix,1008,seed,flags+f" --replace={old},{new}")
                current=cards[k]["c"]
                cards[k]["c"]=price
                src=root/"data/cards.gd"
                src.write_text(before+"const CARDS = "+json.dumps(cards,ensure_ascii=False)+rest[end:])
                for suffix,seed in (("A",43129),("V",392107)):
                    trial("cost"+route+suffix,1008,seed,flags)
                cards[k]["c"]=current
                src.write_text(encoded)
        if options.only=="legacy":
            trial("legacyNew",12096,43129,"--job=cross --legacy")


if __name__=="__main__":
    main()

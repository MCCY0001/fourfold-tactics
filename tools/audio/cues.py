"""Layered Foley. Each source cut is in seconds on its own 48 kHz take."""
import ast
import csv
from functools import lru_cache
from pathlib import Path
import re
import json
import numpy as np
import realms

DB=Path('data/cards.gd').read_text()
CARDS=ast.literal_eval(DB.split('const CARDS = ')[1].split('\n]\n')[0]+']')
def ids(key):
    return ast.literal_eval(re.search('const '+key+r' = (\[.*\])',DB)[1])


CUTS={
    "steel":("kit_steel",[(8.018,8.75),(11.926,12.62),(14.65,15.36),(17.814,18.52)]),
    "leather":("kit_steel",[(.409,.821),(3.385,3.83),(20.64,21.26)]),
    "catch":("kit_gear",[(1.915,2.22),(2.88,3.07),(3.37,3.84),(5.55,5.98)]),
    "gear":("kit_gear",[(7.32,7.77),(9.089,9.613),(10.741,11.1),(12.413,12.94),(17.59,17.96)]),
    "wood":("kit_hammer",[(2.24,2.81),(3.815,4.44),(5.439,5.942),(7.08,7.6)]),
    "iron":("kit_hammer",[(8.574,9.1),(11.794,12.32),(13.675,14.21),(15.28,15.97)]),
    "boot":("kit_cloth",[(.59,1.09),(1.58,2.14),(2.68,3.29),(3.49,4.24)]),
    "cloth":("kit_cloth",[(4.83,5.5),(6.36,7.04),(10.355,10.87),(14.02,14.59)]),
    "plate":("kit_cloth",[(7.69,8.23),(11.385,11.925),(13.18,13.79),(15.136,15.68),(17.,17.5)]),
    "stone":("kit_rubble",[(.541,1.14),(1.275,1.72),(2.597,3.36),(5.39,6.49)]),
    "grit":("kit_rubble",[(8.164,8.997),(10.481,11.31),(13.435,14.13),(18.3,19.17)]),
    "wing":("kit_feather",[(.522,1.32),(3.684,4.33),(4.995,5.88),(7.78,8.47)]),
    "gust":("kit_feather",[(9.423,9.98),(12.34,12.88),(14.53,15.13),(17.59,18.12)]),
    "fire":("kit_embers",[(3.036,3.63),(4.98,5.64),(6.49,7.13),(8.137,8.89)]),
    "ember":("kit_embers",[(9.644,10.323),(10.328,10.983),(14.165,14.66),(16.135,16.58)]),
    "frost":("kit_frost",[(1.51,2.47),(4.20,4.85),(7.5,8.226),(12.34,13.18)]),
    "crack":("kit_frost",[(9.291,10.08),(17.34,17.907),(19.39,20.35),(20.42,21.19)]),
    "moan":("kit_shade",[(.64,1.63),(2.504,3.58),(5.771,6.759),(14.366,15.589)]),
    "shade":("kit_shade",[(3.852,4.51),(6.602,7.301),(7.642,8.799),(16.18,17.682)]),
    "water":("kit_herbs",[(.55,1.255),(2.942,3.852),(6.19,7.1),(9.19,9.92)]),
    "vial":("kit_herbs",[(1.903,2.28),(6.039,6.27),(8.04,8.661),(15.391,15.924)]),
    "chain":("altar_spot",[(.271,1.15),(7.518,8.476),(14.202,14.904),(17.694,18.691)]),
    "glass":("mirror_spot",[(.686,1.318),(3.21,3.797),(12.512,13.125),(15.43,16.141)]),
    "ring":("glass",[(5.983,7.01),(3.018,3.89),(14.988,15.92),(9.012,9.894)]),
    "bloom":("glass",[(12.027,13.225),(14.993,16.673),(20.995,22.56)]),
    "bend":("bow",[(.834,1.423),(2.613,3.489),(20.02,20.79)]),
    "string":("bow",[(4.986,5.886),(12.735,13.222),(22.482,22.917)]),
    "thud":("bow",[(14.96,15.747),(17.424,18.554),(22.483,23.101)]),
    "drum":("pulse",[(1.974,2.841),(3.977,4.883),(5.979,6.907)]),
    "clothflag":("capital_spot",[(.988,1.84),(3.224,4.37),(12.301,13.725)]),
    "ice":("fjord_spot",[(5.528,6.61),(7.482,8.32),(8.843,9.843)]),
    "engine":("foundry_spot",[(.761,1.551),(1.745,2.771),(9.236,10.135),(18.287,19.582)]),
    "bank":("ferry_spot",[(.498,1.351),(6.49,7.365),(12.371,13.155)]),
    "hide":("canyon_spot",[(.34,1.285),(16.329,17.427),(19.224,20.054),(22.73,23.668)]),
}

# Equipment contact identities. The original 96 actions remain available as a
# direct fallback. The two forest bows were orchestrated in the first session.
EQUIPMENT={
    0:("sword","leather","steel"),1:("bow","wood","string"),2:("twin","catch","steel"),
    3:("axe","iron","wood"),17:("lance","wood","gust"),18:("scythe","chain","moan"),
    19:("hammer","steel","drum"),20:("crossbow","gear","catch"),33:("sword","plate","ring"),
    34:("hammer","gear","ember"),35:("bow","wing","string"),36:("scythe","fire","ember"),
    37:("axe","grit","stone"),38:("twin","glass","bloom"),39:("lance","frost","crack"),
    40:("cast","bloom","shade"),99:("hammer","wood","leather"),104:("lance","steel","ring"),
    116:("scythe","moan","chain"),122:("crossbow","gear","fire"),
    147:("bow","bend","gust"),159:("twin","ring","glass"),162:("bow","frost","ice"),164:("hammer","stone","iron")
}
WEIGHT={
    "sword":("catch","cloth","gust","steel"),
    "bow":("bend","bend","string","wood"),
    "twin":("leather","catch","wing","steel"),
    "axe":("leather","plate","gust","thud"),
    "lance":("catch","leather","gust","iron"),
    "scythe":("chain","cloth","wing","iron"),
    "hammer":("iron","cloth","gust","stone"),
    "crossbow":("gear","catch","string","iron"),
    "cast":("ring","moan","bloom","shade"),
}
SPELL={
    13:("catch","gear"),14:("bend","boot"),15:("ember","fire"),16:("ice","frost"),
    21:("vial","bloom"),22:("glass","gust"),23:("drum","plate"),24:("iron","grit"),
    41:("plate","steel"),43:("water","ring"),48:("gear","iron"),52:("engine","catch"),
    53:("wing","ring"),57:("string","glass"),59:("fire","moan"),64:("chain","ember"),
    65:("wood","drum"),70:("drum","gust"),71:("wing","glass"),75:("ring","shade"),
    77:("frost","crack"),79:("gust","wing"),85:("shade","moan"),88:("bloom","shade"),
    100:("gust","stone"),101:("engine","grit"),103:("stone","grit"),119:("water","moan"),
    131:("steel","drum"),144:("clothflag","plate"),154:("glass","steel"),156:("chain","glass")
}
ORIGINAL={100:57,101:15,103:24,119:88,131:64,144:41,154:75,156:79}
MATERIAL={
    "metal":[4,30,31,42,46,47,60,66,67,73,76,92,125,127,128,129,132,136,137,138,140,155,163],
    "hide":[6,90,95,96,123,135,143,148,149,151,152],
    "cloth":[5,8,55,58,84,87,89,93,94,113,120,121,133,134,139,141,145,146,150,153,157,158,160],
    "wing":[7,61,82,97,124,167,168],
    "mechanism":[32,50,91,107,109,111,112,26,49,51,102,105,108,110],
    "crystal":[78,161,165,28,29,72,80,81],
    "timber":[9,10,45,54,68,69,74,83,118,142],
    "stone":[11,25,27,44,56,62,63,86,106,126,166],
    "spirit":[98,114,115,117,130],
}
# The second index gives the response to a hit. Three independent recordings
# per movement and wound, rather than a randomized pitch over the same sound.
RESPONSE={
    "metal":("plate","iron","steel"),"hide":("boot","hide","thud"),
    "cloth":("cloth","leather","boot"),"wing":("wing","gust","hide"),
    "mechanism":("gear","engine","iron"),"crystal":("frost","ice","crack"),
    "timber":("bend","wood","leather"),"stone":("grit","stone","wood"),
    "spirit":("moan","shade","ring"),
}
TAGS={
    "protection":("gear","iron"),"chill":("frost","ice"),"curse":("moan","shade"),
    "repel":("gust","boot"),"land":("thud","cloth"),"afterimage":("glass","shade"),
    "armour_crack":("catch","grit"),"fracture":("crack","steel"),
    "fatigue":("moan","drum"),"guard":("iron","hide"),"unlock":("vial","bloom"),
    "banner":("clothflag","ring"),"challenge":("drum","clothflag")
}


def make(p):
    @lru_cache(None)
    def sample(name,choice=0):
        group,cuts=CUTS[name]
        a,b=cuts[choice%len(cuts)]
        high=7600 if name in ('steel','gear','glass','chain','frost','crack') else 12500
        head=.015 if name in ('shade','moan','cloth','fire','wing') else .0015
        clip=p.sample(group,a,b,53,high,head,.064)
        idx=np.flatnonzero(abs(clip)>abs(clip).max()*.15)
        return p.soften(clip[max(0,idx[0]-480):],.001,.005)

    for k,(style,grip,finish) in EQUIPMENT.items():
        if k in [35,147]:
            continue
        for j,phase in enumerate(("equip","wind","release","contact")):
            base=p.weapon(k,j)
            gesture=WEIGHT[style][j]
            accent=(grip,grip,finish,finish)[j]
            layers=[(0,base,-4.5 if j!=1 else -7),
                    (.003,sample(gesture,k+j),-5 if j in (2,3) else -8),
                    ((.068,.022,.041,.057)[j],sample(accent,k//3+1),-10)]
            if style=="twin" and j in (2,3):
                layers.append((.087,sample("steel" if j==3 else "gust",k+2),-8,1.1))
            if j==3 and style in ("hammer","axe"):
                layers.append((.019,sample("drum",k),-10,.83))
            if j==2 and style in ("bow","crossbow"):
                layers.append((.062,sample("gust",k),-7,1.47))
            if j==1 and style=="cast":
                layers.append((0,sample("bloom")[::-1],-11,2.65))
            p.add(f"w{k}_{phase}",*layers,level=(-7.,-9.,-6.,-5.7)[j],cap=(.55,.34,.55,.61)[j])

    for k,(a,b) in SPELL.items():
        if k in (53,57):
            continue
        source=ORIGINAL.get(k,k)
        clip=p.sample("combat/cast"+str(source),0,1.15)
        # Eight expansion cards previously had only transposed originals.
        base=-13 if k in ORIGINAL else -5
        if k==71:
            clip=p.eq(clip,112,2600)
            base=-20
        layers=[(0,clip,base),(.002,sample(a,k//7),-5),(.064 if k in (15,16,77,100,101,103) else .112,sample(b,k),-8)]
        if k in (103,119,144):
            layers.extend([(.196,sample(b,k+1),-10),(.322,sample(a,k+2),-13)])
        if k==71:
            layers.append((.068,sample("bloom",2),-6,1.38))
        if k in (71,75,154):
            layers.append((.024,sample("glass",k+1)[::-1],-14,1.8))
        p.add("cast"+str(k),*layers,level=-6.8,cap=.98 if k not in (88,103,119) else 1.17)
    for i,(material,(step,hit,detail)) in enumerate(RESPONSE.items()):
        for j in range(3):
            p.add(f"step_{material}{j}",(0,sample(step,j),-5),(.034+.018*j,sample(detail,j+1),-14),
                  level=-10.5,cap=(.34,.36,.4)[j])
            p.add(f"hurt_{material}{j}",(0,sample(hit,j),-6),(.012,sample(detail,j+2),-9),
                  (.071,sample(step,j+1),-16),level=-8.,cap=.4)
    for i,(key,(a,b)) in enumerate(TAGS.items()):
        delay=.142 if key in ("unlock","banner","challenge") else .049
        cap=.47 if key in ("land","guard","repel") else .78
        extra=[]
        if key=="unlock":
            extra=[(.245,sample("ring",2),-8,1.5)]
            cap=1.31
        if key in ("banner","challenge"):
            extra=[(.19,sample("bloom",1),-10)]
            cap=1.36
        if key=="fatigue":
            extra=[(0,p.sample("fatigue"),-5)]
        p.add(key,(0,sample(a,i),-4),(delay,sample(b,i+1),-7),*extra,level=-7.1,cap=cap)

    # Realm events share a two-note public preview grammar, then each realm
    # has its own material signature for the banner and for the actual rule.
    for i,(texture,strike,echo) in enumerate([
        ("ice","crack","frost"),("chain","fire","ember"),("vial","water","bloom"),
        ("clothflag","iron","plate"),("gear","engine","catch"),
        ("hide","drum","thud"),("glass","shade","ring")
    ],1):
        zone=p.old("units/realms",19845*i,19845)
        p.add(f"preview{i}",(0,sample(texture,0),-5),(.239,sample(texture,1),-8),
              (.015,sample("ring",1),-14,.912),(.25,sample("ring",2),-13,1.275),level=-8.6,cap=.86)
        p.add(f"rise{i}",(0,zone,-5),(.037,sample(texture,2),-7),
              (.232,sample(echo,1),-10),(.459,sample("bloom",2),-15),level=-7.4,cap=1.12)
        parts=[(0,sample(strike,1),-4),(.015,sample(texture,2),-8),(.076,sample(echo,0),-7)]
        if i==3:
            parts.append((.155,sample("ring",2),-9,1.5))
        if i==5:
            parts.extend([(.109,sample("gear",3),-9),(.195,sample("gear",4),-13)])
        if i==7:
            parts.append((.077,sample("glass",2)[::-1],-9,1.73))
        p.add(f"effect{i}",*parts,level=-6.15,cap=.84)
    p.add("arrival7",(0,sample("glass",1),-3),(.04,sample("bloom",2),-8),level=-8.6,cap=.72)
    p.add("arrival5",(0,sample("catch",3),-3),(.023,sample("iron",1),-6),level=-7.9,cap=.39)
    roster=ids("ARMY")+ids("BUILDINGS")
    assert set(roster)=={k for group in MATERIAL.values() for k in group}
    assert len(roster)==sum(map(len,MATERIAL.values()))
    assert ids("WEAPONS")==list(EQUIPMENT) and ids("SPELLS")==list(SPELL)
    return {k:mat for mat,group in MATERIAL.items() for k in group}


def describe(roster,p):
    folder=Path("docs/audio")
    def table(name,header,rows):
        with (folder/name).open("w",encoding="utf-8-sig") as f:
            out=csv.writer(f,lineterminator="\n")
            out.writerow(header)
            out.writerows(rows)
    records=[]
    profiles={}
    for k,kind in sorted(roster.items()):
        card=CARDS[k]
        race=card.get("race",-1)
        mass=("light" if k in [5,55,58,61,90,94,96,123,145,146,149,151,153,165] else
              "heavy" if k in [32,42,50,66,78,82,97,111,112,128,130,136,143,152,167,168] or k in ids("BUILDINGS") else "middle")
        reach=card.get("r",0)
        motion=("work" if k in ids("BUILDINGS") else "move")
        attack="projectile" if reach>1 else "melee" if reach else "utility"
        records.append([k,card['n'],race,kind,mass,attack,reach,motion,"units/%s.wav"%k,
                        "/".join(RESPONSE[kind])," ".join(x for x in p.TAKES if x.startswith(f"u{k}_"))])
        profiles[k]=[kind,{"light":-1.6,"middle":0.,"heavy":.4}[mass]]
    table("identities.csv",["id","unit","civilization","material","size","attack","range","motion","bank","layers","custom"],records)
    data=["extends RefCounted","## Generated by tools/audio/cues.py. Material and movement trim in dB.",
          "const PROFILES = {"]
    for k,v in profiles.items():
        data.append(f"\t{k}: {json.dumps(v)},")
    data.extend(["}","const MATERIALS = "+json.dumps(list(MATERIAL)),""])
    Path("src/app/audio/identities.gd").write_text("\n".join(data))
    lines=ast.literal_eval(Path("data/troop_voices.gd").read_text().split('const LINES = ')[1].split('}')[0]+'}')
    records=[]
    for k in ids("ARMY"):
        for j,direction in enumerate(("in","out")):
            key=f"{k}_{direction}"
            path=p.AUDIO/"troops"/(key+".ogg")
            has=path.exists()
            state="edited take" if has and key in p.OUTPUTS else ("existing" if has else ("unclear" if k==89 else "voice unavailable"))
            records.append([k,CARDS[k]["n"],direction,lines[k][j],path if has else "",state,
                            " ".join(p.OUTPUTS[key]["sources"]) if key in p.OUTPUTS else ""])
    table("voices.csv",["id","unit","line","text","source","state","recordings"],records)
    events=[]
    for k,(family,grip,contact) in EQUIPMENT.items():
        for i,stage in enumerate(("equip","wind","release","contact")):
            materials="bow/wood" if k in (35,147) else WEIGHT[family][i]+"/"+(grip if i<2 else contact)
            events.append([f"weapon_{k}_{stage}",CARDS[k]['n'],f"w{k}_{stage}","Weapons",stage,materials,
                           "exposed actual strike" if i==3 else "visible motion"])
    for k,parts in SPELL.items():
        take={53:"mark",57:"pierce"}.get(k,"cast"+str(k))
        events.append(["cast"+str(k),CARDS[k]["n"],take,"Spells","cast","/".join(parts) if k not in (53,57) else "grove/hand cut","visible landing"])
    for i,key in enumerate(realms.NAMES):
        for phase,label,trigger,stage in (("preview","forecast","public forecast","forecast"),
                                           ("rise","overgrow","published ribbon","overgrow"),
                                           ("effect","grass","rule applies","realm")):
            take=phase+str(i) if i else label
            if take=="grass":
                stage="grass"
            events.append([take,key,take,"Combat",stage,key,trigger])
        if i in (5,7):
            events.append(["arrival"+str(i),key,"arrival"+str(i),"Combat","arrival",key,"public destination"])
    for command,components in TAGS.items():
        bus="Weapons" if command=="fracture" else "Stinger" if command in ("unlock","banner","challenge") else "Combat"
        events.append([command,"",command,bus,
                       command,"/".join(components),"public change"])
    mentioned={e[2] for e in events}
    for key in p.TAKES.keys()-mentioned:
        unit=key.startswith(("step_","hurt_")) or re.match(r'^u\d',key)
        spot=key.startswith(("spot","bird")) or key in ("cart","drip","sign")
        ui=re.match(r"^(tap|draw|lift|turn|charge|cancel|refuse|play)",key)
        bus=("Units" if unit else "Ambience" if spot else "UI" if ui else
             "Stinger" if key in ["honour","face"] else "Spells" if key in ("heal","trap","shatter","ward") else "Combat")
        family=("detail" if spot else "step" if key.startswith("step_") else "hurt_unit" if key.startswith("hurt_") else
                re.sub(r'\d+$','',key) if key.startswith(("tap","draw","play","impact")) else key)
        if key.startswith("u") and key[1].isdigit():
            family=key.split("_")[-1]
        event={"tap":"tap","impact":"hit","draw":"deal","play":"card"}.get(family,key)
        if key in ("turn0","turn1"):
            event=family="turn"
        if key.startswith("u") and key[1].isdigit():
            event=family+key[1:].split("_")[0]
        if key=="finale":
            event=family="final"
        events.append([event,"",key,bus,family,"grove/gestures.wav","landscape" if spot else "visible action"])
    assert {row[2] for row in events}==set(p.TAKES)
    table("events.csv",["event","name","slice","bus","family","layers","gate"],sorted(events))

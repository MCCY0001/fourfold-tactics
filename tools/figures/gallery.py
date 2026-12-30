"""Build a local, offline review from Godot renders. No image processing."""
import csv
import json
from pathlib import Path
from sys import argv


def read(path):
    with path.open(encoding="utf-8-sig", newline="") as stream:
        return list(csv.DictReader(stream))


def validate(root, records):
    """Fail on stale pairings and missing evidence before writing the offline gallery."""
    shots = {"battle.mp4", "field.mp4", "169.png", "phantom.png", "heroes.png", "back.png"}
    shots.update(f"lineup-H{i}.png" for i in (0, 1, 2, 5))
    shots.update(f"realm{r}-size{s}{mode}.png" for r in range(8)
                 for s in range(3) for mode in ("", "-open"))
    shots.update(f"units-{j:02}.png" for j in range(1, 30))
    expected = {}
    for row in records:
        k = row["索引"]
        if ":" in k:
            shots.update((row["mix"], k.split(":")[0] + "-items.png"))
        elif k.startswith("H"):
            shots.add(f"hall{k[1]}.png")
            shots.update(f"{k}-{name}.png" for name in ("art", "front", "quarter", "side", "back"))
        elif k.isdigit() and int(k) <= 168:
            if row['类型'].startswith('士兵'):
                shots.update(f'{k}-{name}.png' for name in ('front','quarter','side','back','art'))
                shots.update(f'{k}-action{j}.png' for j in range(9))
            for kind in ("art", "old", "new"):
                path = root / "compare" / f"{k}-{kind}.png"
                if not path.stat().st_size:
                    raise ValueError(path)
        if row.get("take") is not None:
            expected[row["take"]] = k
    if len(expected) != 113:
        raise ValueError("Missing combat IDs")
    for phase in ("before", "after"):
        base = root / phase
        for name in shots:
            if not (base / name).stat().st_size:
                raise ValueError(base / name)
        rows = read(base / "units.csv")
        if len(rows) != 2 * len(expected):
            raise ValueError(f"{phase} incomplete event log")
        for j, row in enumerate(rows):
            key = "幻魂" if row["单位"] == "幻魂" else row["卡号"]
            if (expected[j // 2] != key or row["阵营"] != ("我方", "对方")[j % 2]
                    or row["检查"] != "OK"):
                raise ValueError(f"{phase} invalid take {j // 2} for {key}")


def build(root):
    records = read(Path(__file__).resolve().parents[2] / "docs/角色精修审查.csv")
    assert len({r["索引"] for r in records}) == len(records) == 466
    units = read(root / "after/units.csv")[::2]
    takes = {("幻魂" if r["单位"] == "幻魂" else r["卡号"]): i for i, r in enumerate(units)}
    assert len(takes) == 113
    for row in records:
        key = row["索引"]
        if ":" in key:
            hero, slot, item = key.split(":")
            row["mix"] = f'{hero}-fit{(int(item)-[0,4,1,2,3,5][int(slot)])%6}.png'
            continue
        row["take"] = takes.get(key)
        row["views"] = [p.name for p in sorted((root / "after").glob(f"{key}-*.png"))
                        if "mini" not in p.name and (root / "before" / p.name).exists()]
    validate(root, records)
    # A gallery keeps its card IDs even when the order of the plates changes.
    featured = ["96", "158", "155", "157", "134", "146", "167", "168", "165", "82", "97", "161"]
    records.sort(key=lambda r: featured.index(r["索引"]) if r["索引"] in featured
                 else len(featured) + int(not r["复拍结论"].startswith("本轮复拍")))
    blob = json.dumps(records, ensure_ascii=False).replace("<", r"\u003c")
    (root / "index.html").write_text(PAGE.replace("__ROWS__", blob).replace('__DETAIL__', '' if (root / 'detail.mp4').is_file() else 'hidden'), encoding="utf-8")


PAGE = """<!doctype html><html lang="zh-CN"><meta charset="UTF-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>方境战纪 · 角色工坊</title>
<style>
*{box-sizing:border-box}body{margin:0 auto;max-width:1420px;background:#0b1422;color:#dfebf8;font:15px/1.65 "Microsoft YaHei",sans-serif;padding:22px}
h1,h2,b{color:#f8d493}h1{margin:0;font-size:30px}h2{margin:0;font-size:20px}h3{margin:4px 0}
a{color:#99dfea;text-decoration:none}a:hover{text-decoration:underline}
p{margin:8px 0}nav,header,section,article{margin-bottom:16px}nav{position:sticky;top:0;z-index:3;background:#0b1422eF;padding:12px 0}
input,button,select{background:#172a40;color:white;padding:10px 14px;border:1px solid #3b5267;border-radius:6px;cursor:pointer;margin:2px;font:inherit}
button:hover,button.active{border-color:#efcb83;color:#efcb83}section,article{background:#132237;border:1px solid #32465c;border-radius:10px;padding:15px}
.cards,.pair,.pics,.stats{display:grid;gap:12px}.cards,.pair{grid-template-columns:repeat(2,minmax(0,1fr))}.pics{grid-template-columns:repeat(3,minmax(0,1fr));gap:3px}
.stats{grid-template-columns:repeat(3,1fr);font-size:13px;gap:4px;color:#b7c7d9}.stats span{background:#0c1929;padding:3px 7px}
img,video{width:100%;display:block}.pics img{aspect-ratio:1;object-fit:contain;background:#0f1a2c}
aside{color:#abc3de}.warn{color:#ffb79b}.good{color:#8ee2c9}summary{cursor:pointer;color:#baddf4}
figure{margin:0;text-align:center;font-size:13px;color:#b6c8dc}small{font-size:13px;color:#b6c8dc}
.crop{aspect-ratio:1;overflow:hidden;position:relative}.crop img{width:600%;position:absolute}
#modal{width:min(94vw,1500px);color:white;background:#111f34;border:1px solid #4f7089}#modal::backdrop{background:#030914ea}
#modal button{float:right}#views{margin:12px 0}#count{margin-left:15px}
@media(max-width:880px){.cards{grid-template-columns:1fr}body{padding:9px}.stats{grid-template-columns:repeat(2,1fr)}nav{position:static}button{padding:6px}}
</style>
<header><h1>方境战纪　<span style="color:#99dfea">角色工坊</span></h1>
<aside>兵种复核 · 八方盟约　 /　8 位英雄　79 个部队单位　33 座建筑　24 件武器　32 张法术　2 个生成对象　288 件装扮</aside>
<p>每组从左至右为卡面、修改前、修改后。点图看大图，点卡片底部看四面、动作和对应实战。未改动项保留历史审查记录。</p>
<p __DETAIL__><a href="detail.mp4">32 个兵种 · 常速近景同步对照</a>　每位 3 秒，先看正面再看侧面。左为修改前，右为修改后。游戏音效见下方实战录像。</p>
<details><summary>检查范围、色标与证据说明</summary>
<p>A 保留　 B 局部瑕疵　 C 结构缺陷　 D 缺失或身份偏差。原画检查以能在棋盘识别的主特征为准。工程项指生产件加载和契约测试。单帧无法证明动作连续性、音画同步或设备性能。</p>
<p>角色的多视角与动作按实拍文件列出。法术展示预览实体，触发条件和存续时间以游戏规则为准。装扮先看独立件，再检查同一组混穿。两段录像均为游戏固定步长 30 fps 录制，保留动作声。部队片每项 2 秒，按士兵、建筑、幻魂顺序。</p>
</details></header>
<section><details><summary>八族全景、棋盘和录像</summary>
<p><a href="after/heroes.png">正面合照</a>　<a href="after/back.png">背面合照</a>　<a href="before/units.csv">原动作事件</a>　<a href="after/units.csv">新动作事件</a>　<a href="compare/">全量对照原图</a></p>
<div id="boards"></div><div class="pair"><figure>修改前<video controls preload="none" src="before/battle.mp4"></video></figure><figure>修改后<video controls preload="none" src="after/battle.mp4"></video></figure></div>
<p><a href="before/field.mp4">全兵种与建筑 · 旧</a>　<a href="after/field.mp4">全兵种与建筑 · 新</a>　每张部队卡可跳到对应片段。</p></details></section>
<nav id="nav"><input id="query" placeholder="按编号、名字、部件搜索" size="19"><select id="rank"><option value="">全部初审等级</option><option>A</option><option>B</option><option>C</option><option>D</option></select>
<label><input type="checkbox" id="pending">仍待修复</label>　<span id="count"></span><br></nav>
<div id="list" class="cards"></div><dialog id="modal"><button onclick="this.parentNode.close()">关闭</button><h2 id="heading"></h2><div id="views"></div><div class="pair" id="show"></div></dialog>
<script>
const rows=__ROWS__, el=id=>document.getElementById(id);
const dims=Object.keys(rows[0]).slice(8,17);
const phases=['before','after'], caption=['修改前','修改后'];
function image(path,label,style=''){
 return '<figure><a target="_blank" href="'+path+'"><img loading="lazy" src="'+path+'" '+style+'></a>'+label+'</figure>'
}
function tile(id,slot,item,i){
 let path=phases[i]+'/'+id+'-items.png';
 return '<figure><a href="'+path+'" target="_blank"><div class="crop"><img loading="lazy" style="left:-'+item*100+'%;top:-'+slot*100+'%" src="'+path+'"></div></a>'+caption[i]+'</figure>'
}
function button(text,fn){
 let b=document.createElement('button');b.textContent=text;b.onclick=fn;return b
}
function pair(file){el('show').innerHTML=phases.map((p,i)=>image(p+'/'+file,caption[i])).join('')}
function openView(name,files,at){
 el('heading').textContent=name;el('views').replaceChildren();
 const angles={art:'卡面',front:'正面',quarter:'斜侧',side:'侧面',back:'背面'};
 const steps=['起手','准备','抬手','蓄力','发力','接近','释放前','释放后','跟随'];
 for(let file of files){
  let s=file.replace('.png','').split('-').pop();
  let label=angles[s]||(s.startsWith('action')?steps[Number(s.slice(6))]:file.replace('.png',''));
  el('views').append(button(label,()=>pair(file)))
 }
 if(at!=null)el('views').append(button('常速实战',()=>{
  el('show').innerHTML=phases.map((p,i)=>'<figure><video controls preload="metadata" src="'+p+'/field.mp4#t='+at+','+(at+2)+'"></video>'+caption[i]+'</figure>').join('')
 }));
 pair(files[0]);el('modal').showModal()
}
el('modal').onclose=()=>el('show').replaceChildren();
for(let i=0;i<8;i++){
 let a=[];for(let n of [1,2,0])for(let end of ['-open',''])a.push('realm'+i+'-size'+n+end+'.png');
 el('boards').append(button('方境 '+i,()=>openView('尺寸 1 为 7×7，2 为 7×5，0 为 9×9',a)))
}
for(let i of [0,1,2,5])el('boards').append(button('H'+i+' 全家福',()=>openView('同尺度阵列',['lineup-H'+i+'.png'])));
let kind='';
function render(){
 let q=el('query').value.trim().toLowerCase(),rank=el('rank').value;
 const accepted=rows.filter(r=>(!kind||r.类型.startsWith(kind)||(kind==='本轮复拍'&&r.复拍结论.startsWith(kind))||(kind==='原清单'&&r.复拍结论.endsWith(kind)))&&(!rank||r.初审==rank)&&(!el('pending').checked||r.仍见差距!='—')&&
 (!q||(/^\\d+$/.test(q)?r.索引===q:[r.索引,r.类型,r.名称,r.问题位置与处理,r.仍见差距].join(' ').toLowerCase().includes(q))));
 el('count').textContent=accepted.length+' 项';el('list').replaceChildren();
 for(let r of accepted){
  let k=r.索引,title=k+'　'+r.名称,files=[...(r.views||[])],pics='',cols=3;
  if(r.类型.startsWith('士兵'))files=['quarter','front','side','back',...Array.from({length:9},(_,i)=>'action'+i)].map(s=>k+'-'+s+'.png');
  if(r.mix){
   let [h,s,j]=k.split(':');pics=tile(h,s,j,0)+tile(h,s,j,1);cols=2;files=[r.mix,h+'-items.png','hall'+h[1]+'.png']
  }else if(k.startsWith('H')){
   pics=image('after/'+k+'-art.png','原画')+phases.map((p,i)=>image(p+'/'+k+'-front.png',caption[i])).join('');
   files=[k+'-front.png','hall'+k[1]+'.png',...files.filter(f=>!f.endsWith('-front.png'))]
  }else if(k==='幻魂'||k==='169'){
   let path=(k==='幻魂'?'phantom':k)+'.png';cols=2;files=[path];pics=phases.map((p,i)=>image(p+'/'+path,caption[i])).join('')
  }else pics=['art','old','new'].map((t,i)=>image('compare/'+k+'-'+t+'.png',['卡面',...caption][i])).join('');
  if(r.take!=null)files.push('units-'+String(1+Math.floor(r.take/4)).padStart(2,'0')+'.png');
  let node=document.createElement('article');
  node.innerHTML='<h2>'+title+'</h2><small>'+r.类型+'　初审 '+r.初审+'　'+r.优先级+'　'+r.复拍结论+'</small><div class="'+(cols===2?'pair':'pics')+'">'+pics+'</div><p>'+r.问题位置与处理+'</p>'+
    (r.仍见差距==='—'?'':'<p class="warn">仍需检查　'+r.仍见差距+'</p>')+
    '<div class="stats">'+dims.map(d=>'<span>'+d+'　<em style="font-style:normal" class="'+(r[d]=='待修复'?'warn':r[d]=='达标'?'good':'')+'">'+r[d]+'</em></span>').join('')+'</div><small>'+r.自动化依据+'</small><br>';
  if(files.length)node.append(button(r.mix?'混搭与单件':r.take!=null?'双阵营关键帧与实战':'转面、动作与殿堂',()=>openView(title,files,r.take==null?null:r.take*2)));
  el('list').append(node)
 }
}
for(let type of ['','本轮复拍','原清单','英雄','士兵','建筑','武器','法术','召唤物','装扮']){
 let b=button(type||'全部',()=>{kind=type;document.querySelectorAll('nav button').forEach(x=>x.classList.toggle('active',x===b));render()});
 if(!type)b.className='active';el('nav').append(b)
}
el('query').oninput=render;el('rank').onchange=render;el('pending').onchange=render;render()
</script></html>"""

if __name__ == "__main__":
    build(Path(argv[1]))

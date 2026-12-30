# 方境战纪角色模型

游戏和动作预览使用同一个模型工厂。正式游戏从英雄殿堂试穿套装，在战场按本局的装备显示武器。预览器使用临时状态，关闭时不写入玩家档案。

## 开发与预览

在仓库根目录用 PowerShell 运行。初次安装 Godot 和 Windows 导出模板可以运行 `powershell -ExecutionPolicy Bypass -File scripts/windows.ps1 Verify`。本地工作目录中的 `assets/sculpts/*.res` 可以直接加载，平时开发无需烘焙。

```powershell
$engine = ".\build\tools\godot-4.5.1\Godot_v4.5.1-stable_win64_console.exe"
& $engine --path . -- --figures
```

左右键切换角色，鼠标拖动旋转，滚轮缩放。英雄可切换待机、行走、攻击、受伤、眨眼、后撤、部署、施法和面部特写。选择空手后，切换英雄会保留空手模式。也可用 `-- --figures --bare` 直接进入空手预览。拖动进度条暂停到指定姿势，空格继续。使用 Esc 退出。导出后使用同样的参数 `FourfoldTactics.exe -- --figures`。

## 六个样板

运行 `FourfoldTactics.exe -- --figures --study` 或 `godot --path . -- --figures --study`。预览器把莱昂、希芙、铜锤、铃、盾兵和投石车排在同一列选择区，旁边显示原画。右上角可以一键转到正面、侧面和背面。按逗号或句号暂停并步进一个预览帧，进度条上的小刻线标出落脚、接住、释放或接触。场内动作仍以正式时间线为准。英雄右侧的“单件混搭”可以循环试穿每个槽位的六件装扮。暂停后换装仍停留在同一动作帧。选“整套换装”可回到套装列表。检查页不读写玩家拥有的装扮。

`atelier.mjs` 按资源名选择六个样板，武器只处理 33、34、35、38。修改握点时，同步检查 `character_motion.gd`、`sculpt.gd` 和 `models.gd` 的负载朝向。更新服饰后复核同一英雄的六个槽位和混搭。盾兵与投石车用同一份几何源导出两档，第二次生成的 `@` 组写入资源的 `board` 子库。棋盘在创建单位时选档，预览器始终读完整模型。盾兵的 `@body.planted` 合并六段腿靴的原始数组，动作期间显示独立网格。`drape()` 依据 `mount()` 使用的同一轴线，给箭囊和剑鞘下面的布料写入活动权重。

以下命令只更新七个样板资源。中间目录中其他兵种的旧数据不会混入。使用 Godot 4.5.1 和 Node.js，无需第三方包。生成器的 `--quick` 跳过遮蔽烘焙，只适合本地检查轮廓。

```sh
node tools/figures/roster.mjs --study
godot --headless -s tools/figures/pack.gd -- study
godot --headless -s tools/figures/catalog.gd
godot --headless -s tools/figures/catalog.gd -- --check
godot --headless -s tests/figure_study.gd -- --clearance
```

[美术与动画规范](../../docs/角色美术与动画设计规范.md)解释坐标、握点、动作和性能预算。[棋子资产清单](../../docs/棋子资产清单.csv)与[装扮资产清单](../../docs/装扮资产清单.csv)由运行时工厂生成。人工观察保留在 `audit.txt`，每行依次写稳定编号、评估档和具体依据。同一编号只能出现一次。

替换背饰从 `atelier.mjs` 的 `alternateBack()` 进入。它只服务四位样板英雄。本色仍使用 `baseSet()`。背饰按永久 ID 选择，第六槽的网格前缀为 `5` 加上实际形状编号。`carry` 跟随躯干，`cape` 用于带垂感的衣片，`tail` 用于尾部。背架坐标以观察者从背面看为准，建模出口绕 Y 轴转回工程的 +Z 朝前。铃的尾巴直接使用工程坐标。

换装时先固定同一个动作时刻，只切换背饰，检查肩胛、腰后、握把与发梢的空隙。`back_items()` 检查近景和棋盘共 40 次装配，改动挂架时也要检查旗杆、翼根与披风是否仍有承托。保持原先的永久编号、部位和布色表。

常规回归用 `alternate_equipment()` 检查 24 件武器在近景与棋盘中的 48 个换握姿势，包括反手领击的双刃。调整弩机横臂时，同时核对 `Character.CROSSBOW_SUPPORT`、`Character.catch_height()`、`Sculpt.set_hands()` 与预览接装。如果新卡借用已有动作，应同时验证牌面 ID 对应的实际武器网格和借用的握持位置。

`--clearance` 会额外抽查默认装备的头部与武器和手部网格相交。单独运行常规回归时省略该参数。改动近景或棋盘网格，需要重新跑一次带此参数的检查。

### 复拍与验收

旧版和新版均使用同一份 `study.gd`。`lineup` 在原始分辨率下取六个棋子的默认实战画面，`seams` 为每个样板拍摄胸腰或承重框架、背负连接和握持点。`fitting`、`responses`、`details` 和 `traps` 仅在含样板的新版本运行。对照时复制脚本到独立目录后，通过绝对路径指定脚本，分别从两个版本的工程根目录执行。以下命令需要真实图形设备。录像需要可写的输出目录。复拍时使用独立测试档案，战斗示例设置固定手牌、能量、地形与初始站位，出牌、移动、攻击和结算通过实际战斗指令。预览动作减速展示，实战按正常速度播放。

```sh
mkdir -p build/study
godot --resolution 1600x900 --fixed-fps 30 -s tools/figures/study.gd -- build/study plates boards lineup
godot --resolution 1600x900 --fixed-fps 30 --write-movie build/study/actions.avi -s tools/figures/study.gd -- build/study actions
godot --resolution 1600x900 --fixed-fps 30 --write-movie build/study/battle.avi -s tools/figures/study.gd -- build/study battle
godot --resolution 1600x900 --fixed-fps 30 --write-movie build/study/finales.avi -s tools/figures/study.gd -- build/study finales
godot --resolution 1600x900 --fixed-fps 30 --write-movie build/study/turntable.avi -s tools/figures/study.gd -- build/study turntable
godot --resolution 1600x900 --fixed-fps 30 --write-movie build/study/fitting.avi -s tools/figures/study.gd -- build/study fitting
godot --resolution 1600x900 --fixed-fps 30 --write-movie build/study/responses.avi -s tools/figures/study.gd -- build/study responses
godot --resolution 1600x900 --fixed-fps 30 -s tools/figures/study.gd -- build/study/seams seams
godot --resolution 1600x900 --fixed-fps 30 --write-movie build/study/details.avi -s tools/figures/study.gd -- build/study details
godot --resolution 1600x900 --fixed-fps 30 --write-movie build/study/traps.avi -s tools/figures/study.gd -- build/study traps
godot --resolution 1600x900 -s tools/figures/sheet.gd -- audit
godot --headless -s tools/figures/study.gd -- build/study/cards catalogue ../before/build build
```

用 `details` 慢看正式战斗命令的五段特写。每段 120 帧，前两段采样 0.74 秒的部署，后三段各采样 1.97 秒。依次检查盾兵屈膝、投臂回弹、圣盾破裂与击退、弓手和投石车从草丛出手。`traps` 另录两段后格带捕兽夹的重锤击退。分别保留存活与阵亡全程。特写关闭界面与声音，镜头更靠近单位。常速、战斗提示和原音效以 `battle` 为准。

最后一条命令要求两个版本各有一套 `audit00.png` 至 `audit20.png`。它按士兵、建筑、武器、法术的图册顺序从实拍图取出原画、旧模型和当前模型，每三列为一组，另存各格供逐张查阅。上例假设旧工程位于 `../before`。命令中的目录也可换为绝对路径。

## 第二轮局部烘焙和逐项证据

按资源名选择时，生成器和打包器使用相同列表。扩展兵种复用母版几何，改动共用函数时还要重烘受影响的派生件。例子只生成两位英雄、一名射手和两组武器。选取范围不改变战斗用资源的路径。

```powershell
node tools/figures/roster.mjs --only=h2,h5,v148,weapons,rack
godot --headless -s tools/figures/pack.gd -- h2 h5 v148 weapons rack
godot --headless -s tools/figures/catalog.gd
godot --headless -s tools/figures/catalog.gd -- --check
godot --headless -s tests/figure_study.gd -- --clearance
```

第二轮原始审查起点为 71058dd，后续兵种复核从 1b7886c 开始。用选定的起点和工作树分别运行。把下文的目录替换成同一绝对路径根下的 before 与 after。两版必须共用此次的 sheet.gd、study.gd 和 inspection.gd 副本，确保同一画幅完整收进高塔和翼尖。inspection.gd 的路径以工程根目录为准，它继承工程内 study.gd 的公共取景方法。实战录像末尾使用当前战役的残局回归解法，两版战役数据和解法必须相符。每版还要用上文的 audit、plates、boards、lineup、seams、battle 命令，把 audit*.png 和录像放到对应的取证目录。

```powershell
godot --resolution 1600x900 --fixed-fps 30 --audio-driver Dummy -s tools/figures/inspection.gd -- build/review/after
godot --resolution 1600x900 --fixed-fps 30 --write-movie build/review/after/field.avi -s tools/figures/inspection.gd -- reel
godot --resolution 1600x900 --fixed-fps 30 --audio-driver Dummy -s tests/readability.gd -- build/review/after
godot --resolution 1600x900 --fixed-fps 30 --audio-driver Dummy -s tools/figures/inspection.gd -- build/review/after army
godot --resolution 1600x900 --fixed-fps 30 --write-movie build/review/after/detail.avi -s tools/figures/inspection.gd -- detail_reel 修改后
godot --resolution 1600x900 --disable-vsync -s tests/frame_probe.gd -- build/review/after/probe.json
```

两版都先运行普通检查，再运行 `army`，以免部分编号的动作图被旧画幅覆盖。按卡号输出四向模型、九帧动作和卡面。动作时刻相对接触或释放分别为 0、18%、25%、32%、48%、72%、99.9%、105.5%、125%。最后一帧仅观察跟随，完整收势看录像。旧版近景片末尾的“修改后”换成“修改前”。近景按正式动作时长逐帧取样，双角度各 45 帧，静音，战斗声效另见 `field.mp4`。

以下命令在两版都拍完后从新版工程根目录运行。FFmpeg 只做等速转码。Python 3 仅负责将人工审查记录和文件链接写入本地网页。打开 index.html 时保留同级 before、after、compare 三个子目录。

```powershell
foreach ($phase in 'before','after') {
  foreach ($reel in 'battle','field') {
    ffmpeg -i "build/review/$phase/$reel.avi" -c:v libx264 -crf 17 -pix_fmt yuv420p -c:a aac -movflags +faststart "build/review/$phase/$reel.mp4"
  }
}
godot --headless -s tools/figures/study.gd -- build/review/compare catalogue build/review/before build/review/after
ffmpeg -i build/review/before/detail.avi -i build/review/after/detail.avi -filter_complex "[0:v]crop=800:900[a];[1:v]crop=800:900[b];[a][b]hstack" -an -c:v libx264 -crf 16 -pix_fmt yuv420p build/review/detail.mp4
python tools/figures/gallery.py build/review
```

## 修改模型

- `tools/leon_preview/sculpt.mjs` 提供几何基元、狮心剑、部分人族护甲以及环境遮蔽计算。旧的独立莱昂样机保留初稿，仅供对照。
- `tools/figures/roster.mjs` 负责八族造型、六部位各六件装扮、兵种与武器。局部坐标为 +Y 朝上、+Z 朝前。双手武器共用一根轴，握持点为武器局部原点，柄沿 Y 轴。
- `tools/figures/field.mjs` 负责 18 个步兵角色的服装、头部和专属道具。骑士、狮鹫、赤铜机甲、蝠群和额外召唤的幻魂由 `roster.mjs` 的 `special` 生成。盾兵和投石车的样板细节由 `atelier.mjs` 生成。卡面优先使用 `Cards.TALE_ART`，其余以 `Cards.FOLIO` 中的实际位置为准，`sheet.gd -- compare` 会按图鉴顺序每页输出八组原画与战场模型对照图。
- `foxes.mjs` 配合 `expansion.mjs` 装配信使、灯使、镰钩、爪套和竹管。`troop_motion.gd` 定义持握、双手支撑、步行与攻击。`drakes.mjs` 生成六种龙形，调整颈根或吻部时同步修改 `sculpt.gd` 的 `DRAGONS` 和 `dragon_socket`，再用 `tests/readability.gd` 检查双侧发射与下颌铰点。
- `roster.mjs` 的 `windShape` 生成布料、辫梢、兽尾和其他可动部件的两端形态。运行时 `sculpt.gd` 的 `flow` 按步幅混合，`run_grip` 根据武器调整手腕姿势。修改专属武器时同步检查 `TROOPS`、`bind_pose` 和 `weapon_motion.gd` 的攻击动作。
- `catalog.gd -- --check` 同时遍历棋子近景和棋盘两档网格，检查每个三角面的三个材质编号相同、遮蔽量落在 0 到 1 之间。入场光球使用独立着色器。面部检查要在开启多重采样时放大看脸颊、眉心与下巴。
- 换材质时在分界处拆开顶点。`sculpt.gdshader` 在顶点阶段从 `UV2.y` 拆出材质编号。三个相同编号插值后，片元用 `floor(material_id + 0.5)` 还原。若直接从插值后的遮蔽通道取整，面部边缘可能出现异色。Android 模拟器的密集场景中，`flat` 插值限定符有明显的帧时间开销。改动这段时要在同一批棋子上交替测试，并核对脸颊、金属镶边和阵营颜色。
- `tools/figures/portrait.mjs` 按头部截面投影眼睑、虹膜、眉线和面纹。龙裔和幽魂的眼窝在 roster 中单独定义。肤色和五官使用独立的明暗控制，见 `shaders/sculpt.gdshader`。
- `tools/figures/expressions.mjs` 生成六个面部形态键。每个英雄单独控制眨眼、蓄力、攻击、受伤和左右视线。放松的手掌另有收指、指向和张掌三个形态键。表情权重写入具体实例，共享网格保持不变。
- `roster.mjs` 的 `proportions` 调整各族腰线，双脚和头顶保持原位。修改时同步核对 `sculpt.gd` 的 `HIP_LIFT`、`ARM_DROP` 和 `ARM_SPREAD`，调整落手高度和掌心到身体的距离。注意 `leg1` 与 `palm-1` 在同一侧。
- `src/world/sculpt.gd` 用刚性关节及双骨骼反向运动学驱动网格。改身体比例时，同时核对生成器的 specs 与运行时 FRAME。先校准关节与空手姿势，再调 bind_pose 的手掌与武器握点，最后用 action 检查蓄力、命中和收招。保留原 MultiMesh 的关节数据兼容原有移动、战斗、命中轨迹与测试，角色方块的绘制实例数设为零。
- `src/world/locomotion.gd` 的 `prepare` 与 `sample` 用同一条时间线处理起步、行走、落脚和回身。沿途转弯不停步。陷阱按到达时刻 `arrival` 触发，常速落脚停留 72 毫秒。推拉和闪现采用独立的强制位移动画。
- `src/world/weapon_motion.gd` 中的 `signal_order` 控制转向。成功部署和施法时，`sculpt.gd` 的 `cast` 根据持械状态控制手势和武器，双手武器的两个握点保持绑定。
- `src/world/structures.gd` 中的 `deployment_yaw` 统一预览和落地朝向。建筑正面沿 +Z，弩和炮管沿 +X。调试时运行 `tests/roster.gd` 和 `tests/board_models.gd` 检查双方朝向、移动与手势。
- `src/ui/figure_review.gd` 仅用于检查模型和动作。预览器放慢了动作，便于逐帧检查。

全量重建会更新 91 个资源文件，建议在独立工作树里操作。下列 PowerShell 命令沿用上方的引擎路径。

```powershell
node tools/figures/roster.mjs
& $engine --headless --path . -s tools/figures/pack.gd
& $engine --headless --path . -s tests/sculpts.gd
& $engine --path . --audio-driver Dummy -s tools/figures/sheet.gd -- compare portraits portrait-front portrait-focus portrait-attack portrait-hit portrait-blink heroes army bare bare-front bare-side bare-punch wind swing
```

中间数据保存在 `build/sculpts`，预览图保存在 `build`。最后运行 `scripts/windows.ps1 Verify` 完成完整回归和 Windows 导出。默认导出位置为 `build/Windows`。


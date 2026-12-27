# 方境战纪角色模型

游戏和动作预览使用同一个模型工厂。正式游戏从英雄殿堂试穿套装，在战场按本局的装备显示武器。预览器使用临时状态，关闭时不写入玩家档案。

## 开发与预览

在仓库根目录用 PowerShell 运行。初次安装 Godot 和 Windows 导出模板可以运行 `powershell -ExecutionPolicy Bypass -File scripts/windows.ps1 Verify`。本地工作目录中的 `assets/sculpts/*.res` 可以直接加载，平时开发无需烘焙。

```powershell
$engine = ".\build\tools\godot-4.5.1\Godot_v4.5.1-stable_win64_console.exe"
& $engine --path . -- --figures
```

左右键切换角色，鼠标拖动旋转，滚轮缩放。英雄可切换待机、行走、攻击、受伤、眨眼、后撤、部署、施法和面部特写。选择空手后，切换英雄会保留空手模式。也可用 `-- --figures --bare` 直接进入空手预览。拖动进度条暂停到指定姿势，空格继续。使用 Esc 退出。导出后使用同样的参数 `Fangjing.exe -- --figures`。

## 修改模型

- `tools/leon_preview/sculpt.mjs` 提供几何基元、狮心剑、部分人族护甲以及环境遮蔽计算。旧的独立莱昂样机保留初稿，仅供对照。
- `tools/figures/roster.mjs` 负责八族造型、六部位各六件装扮、兵种与武器。局部坐标为 +Y 朝上、+Z 朝前。双手武器共用一根轴，握持点为武器局部原点，柄沿 Y 轴。
- `tools/figures/field.mjs` 负责 18 个步兵角色的服装、头部和专属道具。骑士、狮鹫、投石车、赤铜机甲、蝠群、霜暴巨龙和额外召唤的幻魂由 `roster.mjs` 的 `special` 生成。卡面优先使用 `Cards.TALE_ART`，其余以 `Cards.FOLIO` 中的实际位置为准，`sheet.gd -- compare` 会按图鉴顺序输出三页原画与战场模型对照图。
- `roster.mjs` 的 `windShape` 生成布料、辫梢、兽尾和其他可动部件的两端形态。运行时 `sculpt.gd` 的 `flow` 按步幅混合，`run_grip` 根据武器调整手腕姿势。修改专属武器时同步检查 `TROOPS`、`bind_pose` 和 `weapon_motion.gd` 的攻击动作。
- `tools/figures/portrait.mjs` 按头部截面投影眼睑、虹膜、眉线和面纹。龙裔和幽魂的眼窝在 roster 中单独定义。肤色和五官使用独立的明暗控制，见 `shaders/sculpt.gdshader`。
- `tools/figures/expressions.mjs` 生成六个面部形态键。每个英雄单独控制眨眼、蓄力、攻击、受伤和左右视线。放松的手掌另有收指、指向和张掌三个形态键。表情权重写入具体实例，共享网格保持不变。
- `roster.mjs` 的 `proportions` 调整各族腰线，双脚和头顶保持原位。修改时同步核对 `sculpt.gd` 的 `HIP_LIFT`、`ARM_DROP` 和 `ARM_SPREAD`，调整落手高度和掌心到身体的距离。注意 `leg1` 与 `palm-1` 在同一侧。
- `src/world/sculpt.gd` 用刚性关节及双骨骼反向运动学驱动网格。改身体比例时，同时核对生成器的 specs 与运行时 FRAME。先校准关节与空手姿势，再调 bind_pose 的手掌与武器握点，最后用 action 检查蓄力、命中和收招。保留原 MultiMesh 的关节数据兼容原有移动、战斗、命中轨迹与测试，角色方块的绘制实例数设为零。
- `src/world/locomotion.gd` 的 `prepare` 与 `sample` 用同一条时间线处理起步、行走、落脚和回身。沿途转弯不停步。陷阱按到达时刻 `arrival` 触发，常速落脚停留 72 毫秒。推拉和闪现采用独立的强制位移动画。
- `src/world/weapon_motion.gd` 中的 `signal_order` 控制转向。成功部署和施法时，`sculpt.gd` 的 `cast` 根据持械状态控制手势和武器，双手武器的两个握点保持绑定。
- `src/world/structures.gd` 中的 `deployment_yaw` 统一预览和落地朝向。建筑正面沿 +Z，弩和炮管沿 +X。调试时运行 `tests/roster.gd` 和 `tests/board_models.gd` 检查双方朝向、移动与手势。
- `src/ui/figure_review.gd` 仅用于检查模型和动作。预览器放慢了动作，便于逐帧检查。

修改建模代码或颜色后再运行以下命令。需要 Node.js，本次使用 v24，无需安装 npm 包。烘焙会更新 34 个资源文件，请在游戏不占用该项目时执行。

```powershell
node tools/figures/roster.mjs
& $engine --headless --path . -s tools/figures/pack.gd
& $engine --headless --path . -s tests/sculpts.gd
& $engine --path . --audio-driver Dummy -s tools/figures/sheet.gd -- compare portraits portrait-front portrait-focus portrait-attack portrait-hit portrait-blink heroes army bare bare-front bare-side bare-punch wind swing
```

中间数据保存在 `build/sculpts`，预览图保存在 `build`。最后运行 `scripts/windows.ps1 Verify` 完成完整回归和 Windows 导出。默认导出位置为 `build/Windows`。


# 方境战纪角色模型

游戏和动作预览使用同一个模型工厂。正式游戏从英雄殿堂试穿套装，在战场按本局的装备显示武器。预览器使用临时状态，关闭时不写入玩家档案。

## 开发与预览

在仓库根目录用 PowerShell 运行。初次安装 Godot 和 Windows 导出模板可以运行 `powershell -ExecutionPolicy Bypass -File scripts/windows.ps1 Verify`。本地工作目录中的 `assets/sculpts/*.res` 可以直接加载，平时开发无需烘焙。

```powershell
$engine = ".\build\tools\godot-4.5.1\Godot_v4.5.1-stable_win64_console.exe"
& $engine --path . -- --figures
```

左右键切换角色，鼠标拖动旋转，滚轮缩放。可切换待机、行走、攻击、空手、职业武器和其他装备。拖动进度条暂停到指定姿势，空格继续。使用 Esc 退出。导出后使用同样的参数 `Fangjing.exe -- --figures`。

## 修改模型

- `tools/leon_preview/sculpt.mjs` 提供几何基元、狮心剑、部分人族护甲以及环境遮蔽计算。旧的独立莱昂样机保留初稿，仅供对照。
- `tools/figures/roster.mjs` 负责八族造型、六部位各六件装扮、兵种与武器。局部坐标为 +Y 朝上、+Z 朝前。双手武器共用一根轴，握持点为武器局部原点，柄沿 Y 轴。
- `tools/figures/portrait.mjs` 按头部截面投影眼睑、虹膜、眉线和面纹。龙裔和幽魂的眼窝在 roster 中单独定义。肤色和五官使用独立的明暗控制，见 `shaders/sculpt.gdshader`。
- `src/world/sculpt.gd` 用刚性关节及双骨骼反向运动学驱动网格。改身体比例时，同时核对生成器的 specs 与运行时 FRAME。先校准关节与空手姿势，再调 bind_pose 的手掌与武器握点，最后用 action 检查蓄力、命中和收招。保留原 MultiMesh 的关节数据兼容原有移动、战斗、命中轨迹与测试，角色方块的绘制实例数设为零。
- `src/ui/figure_review.gd` 仅用于检查模型和动作。角色预览比例及出招播放时长适合逐帧观察，战场使用原有节拍。

修改建模代码或颜色后再运行以下命令。需要 Node.js，本次使用 v24，无需安装 npm 包。烘焙会更新 34 个资源文件，请在游戏不占用该项目时执行。

```powershell
node tools/figures/roster.mjs
& $engine --headless --path . -s tools/figures/pack.gd
& $engine --headless --path . -s tests/sculpts.gd
& $engine --path . --audio-driver Dummy -s tools/figures/sheet.gd -- portraits portrait-front faces heroes army bare wind swing
```

中间数据保存在 `build/sculpts`，预览图保存在 `build`。最后运行 `scripts/windows.ps1 Verify` 完成完整回归和 Windows 导出。对话交付的独立构建在 `build/Windows-3D`，后续默认导出在 `build/Windows`。


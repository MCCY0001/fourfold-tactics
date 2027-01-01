<img src="docs/screenshots/fourfold-tactics.png" width="100%" alt="方境战纪 · Fourfold Tactics — 八位英雄在山谷中围着行军图商量路线">

<p align="center">
  离线单人卡牌战棋 · 8 位英雄 · 168 张牌<br>
  <a href="https://github.com/MCCY0001/fourfold-tactics/releases/latest">下载 v1.3.9</a> · <a href="https://github.com/MCCY0001/fourfold-tactics/releases/download/v1.3.9/FourfoldTactics-Windows-x64-1.3.9.zip"><b>Windows</b></a> · <a href="https://github.com/MCCY0001/fourfold-tactics/releases/download/v1.3.9/FourfoldTactics-macOS-1.3.9.zip"><b>macOS</b></a> · <a href="https://github.com/MCCY0001/fourfold-tactics/releases/download/v1.3.9/FourfoldTactics-Android-1.3.9.apk"><b>Android</b></a>
</p>

**自由切磋**　只剩 1 点血？把敌将撞上冰面！

<img src="docs/screenshots/duel-comeback.webp" width="100%" alt="霜翼铺冰，一口吐息解围。巨龙撞出 4 点伤害，冰面补上最后 2 点。">

## 方境大典

10 张牌起步，凑齐三件宝物。一次折返，打出三连击。

**选宝物**　带上「镜海余光」，折返后隔空出剑。

<img src="docs/screenshots/festival-relic.webp" width="100%" alt="选宝物、走岔路。镜湖行者上前再折返，从刚才的位置隔空刺中盾兵。">

**赢牌**　打赢开箱，三组挑一组，三张全拿。

<img src="docs/screenshots/festival-reward.webp" width="100%" alt="领取镜湖行者、回影步和碎镜飞刃，牌组从 10 张增加到 13 张。">

**营地附魔**　选「神圣」，登场就能挡下一箭。

<img src="docs/screenshots/festival-enchant.webp" width="100%" alt="篝火旁给镜湖行者附魔。上场后圣盾被射破，行者仍有 3 点生命。">

**夺冠**　折返、追击、飞刃。**11 → 9 → 5 → 0**

<img src="docs/screenshots/festival-strike.webp" width="100%" alt="镜海余光让行者隔空出剑，两翼齐鸣触发追击，碎镜飞刃消耗双生镜界留下的残影，击败格隆夺冠。">

## 换个赢法

**双旗闪击**　3 比 3，吹走守军抢下最后一旗。

<img src="docs/screenshots/flag-capture.webp" width="100%" alt="霜翼用龙翼风暴清出旗点，守住后蓝旗飞入计分栏，比分变成 4 比 3。">

**战纪远征**　一人一影，各占一镜，再换位。

<img src="docs/screenshots/campaign-mirrors.webp" width="100%" alt="铃连用两次回影步，在月镜水庭解开双镜同明。">

**残局研习**　一次行动，破守卫、闪身、连斩。

<img src="docs/screenshots/puzzle-guard.webp" width="100%" alt="绕背狐卫击破守卫，铃踏影贴身，装备追月短刀，击败还剩 9 点生命的霜翼。">

**新人引导**　并肩结阵，短剑也能打到两格外。

<img src="docs/screenshots/tutorial-formation.webp" width="100%" alt="跟着箭头部署执盾扈从，结阵后隔一格出剑。">

## 英雄之路

风暴把敌人推进兽夹，发现「逆风」。下局换枪兵复现。掌握八招，成为宗师。

<img src="docs/screenshots/hero-mastery.webp" width="100%" alt="霜翼用龙翼风暴击退盾兵，再用风峡枪兵复现。图鉴点亮逆风，掌握八招获得冰川宗师。">

<p align="center">
  <a href="https://github.com/MCCY0001/fourfold-tactics/releases/latest">下载 v1.3.9</a> · <a href="https://github.com/MCCY0001/fourfold-tactics/releases/download/v1.3.9/FourfoldTactics-Windows-x64-1.3.9.zip"><b>Windows</b></a> · <a href="https://github.com/MCCY0001/fourfold-tactics/releases/download/v1.3.9/FourfoldTactics-macOS-1.3.9.zip"><b>macOS</b></a> · <a href="https://github.com/MCCY0001/fourfold-tactics/releases/download/v1.3.9/FourfoldTactics-Android-1.3.9.apk"><b>Android</b></a>
</p>

[新手手册](docs/试玩说明.md) · [卡牌图鉴](docs/全卡牌一览.md) · [八方盟约](docs/八方盟约.md)

<details>
<summary>从源码运行与开发</summary>

使用 Godot 4.5.1 标准版导入 `project.godot`，按 F5 运行。

```bash
git clone https://github.com/MCCY0001/fourfold-tactics.git
cd fourfold-tactics
godot --headless --import
bash scripts/test.sh
```

Windows 可用 `.\scripts\windows.ps1 Editor` 打开项目，用 `.\scripts\windows.ps1 Verify` 测试和导出。详见[开发指南](docs/开发指南.md)与[平台验收记录](docs/平台验收记录.md)。

</details>

<details>
<summary>资源与授权</summary>

项目使用 Godot 4.5.1。参见 [Godot 许可](assets/GODOT.txt)、[第三方组件声明](docs/Godot-COPYRIGHT.txt)和字体许可（[Noto Sans SC](assets/OFL.txt)、[旧版标题 Noto Serif SC](assets/FourfoldSerif.txt)、[Cinzel](assets/FourfoldRoman.txt)）。游戏插画与场景纹理由生成工具辅助制作。仓库尚未为游戏代码和美术指定开源许可。

</details>

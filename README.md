<p align="center">
  <img src="docs/screenshots/council.jpg" width="100%" alt="方境战纪 · 八族英雄围坐在同一张行军图前">
</p>

<h1 align="center">方境战纪 · Fourfold Tactics</h1>

<p align="center"><strong>一位英雄，二十张牌。有时候，赢一局只差一格。</strong></p>
<p align="center">离线单人战棋 · 8 位英雄 · 168 张卡牌</p>
<p align="center">
  <a href="https://github.com/MCCY0001/fourfold-tactics/releases/latest">下载 v1.3.9</a>　·　<a href="https://github.com/MCCY0001/fourfold-tactics/releases/download/v1.3.9/FourfoldTactics-Windows-x64-1.3.9.zip"><b>Windows</b></a>　·　<a href="https://github.com/MCCY0001/fourfold-tactics/releases/download/v1.3.9/FourfoldTactics-macOS-1.3.9.zip"><b>macOS</b></a>　·　<a href="https://github.com/MCCY0001/fourfold-tactics/releases/download/v1.3.9/FourfoldTactics-Android-1.3.9.apk"><b>Android</b></a>
</p>

**自由切磋**　先在盾兵身后放个捕兽夹，再用一阵风把他推进去。

![霜翼打出捕兽夹和龙翼风暴，盾兵被击退一格，生命从 7 降到 2](docs/screenshots/duel-trap.webp)

## 方境大典

带 10 张牌出发，选 3 战、5 战或 8 战。到最后一战，你的牌组会变成什么样？

**出击**　让镜湖行者上前打伤盾兵，再回到残影留下的地方。

![镜湖行者留下残影，打掉盾兵 2 点生命，再折返到安全的位置](docs/screenshots/festival-strike.webp)

**宝物**　有了「镜海余光」，试试先退回来，再从刚才那一格出手。

![选中镜海余光，镜湖行者折返后选择攻击起点，隔着一格击中盾兵](docs/screenshots/festival-relic.webp)

**战利品**　首战告捷，开箱三选一。拿左边这组，镜湖行者和两张法术一起入手。

![战后开启宝箱，选中左边的三张牌，牌组从 10 张增至 13 张](docs/screenshots/festival-reward.webp)

**营地附魔**　给刚拿到的镜湖行者附上「神圣」。下一战，登场就有圣盾。

![在篝火营地选牌附魔，第二战打出同一张镜湖行者，金色圣盾亮起](docs/screenshots/festival-enchant.webp)

## 换个赢法

| 双旗闪击 · 守住两轮，旗印到手 | 战纪远征 · 一人一影，各占一镜 |
| :---: | :---: |
| ![铃连续两次守住旗点，蓝旗飞入计分栏](docs/screenshots/flag-capture.webp) | ![月镜水庭中用回影步占住两面镜子，下一次行动要让两者换位](docs/screenshots/campaign-mirrors.webp) |
| **残局研习 · 一次行动，先破守卫再斩将** | **新人引导 · 两人并肩，打到两格外** |
| ![隔冰的两刃，铃施放镜中伏击，绕背狐卫击败冰川守卫，接下来轮到霜翼](docs/screenshots/puzzle-guard.webp) | ![按金色箭头部署执盾扈从，让两名扈从并肩结阵，隔一格出剑](docs/screenshots/tutorial-formation.webp) |

## 英雄之路

用风暴击退敌人，发现「逆风」。下一局，换枪兵再试一次，这招就算掌握了。

![霜翼用龙翼风暴发现逆风，另一战用风峡枪兵复现，战术图鉴亮起对勾](docs/screenshots/hero-mastery.webp)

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

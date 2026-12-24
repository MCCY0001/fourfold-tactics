# 方境战纪 · Fangjing Tactics

一款可以离线游玩的回合制卡牌战棋。你指挥左侧蓝方，电脑指挥右侧红方。**击败对方英雄即可获胜**，不必清空整座战场。

[最新版本](https://github.com/MCCY0001/fangjing-tactics/releases/latest) · [安卓 APK](https://github.com/MCCY0001/fangjing-tactics/releases/download/v1.3.1/Fangjing-Android-1.3.1.apk) · [完整玩法](docs/试玩说明.md) · [88 张牌一览](docs/全卡牌一览.md) · [开发指南](docs/开发指南.md)

**在 Windows 接着开发**请克隆 `main`。在项目根目录用 PowerShell 运行 `.\scripts\windows.ps1 Editor`，首次启动自动准备 Godot 4.5.1。资源导入后按 F5 运行。已有标准版编辑器也可以直接导入 [project.godot](project.godot)。[Windows 开发与打包步骤](docs/开发指南.md#windows-x64)

![森林遗迹上的对战、英雄武器和八张手牌](docs/screenshots/battle.png)

## 下载和安装

从 [v1.3.1 发布页](https://github.com/MCCY0001/fangjing-tactics/releases/tag/v1.3.1) 的 **Assets** 下载对应文件。仓库为私有时，请先登录有权限的 GitHub 账号。安装包包含引擎和资源，游玩无需另装 Godot。GitHub 自动生成的 Source code 用于开发。

| 平台 | 下载 | 打开方式 |
| --- | --- | --- |
| Android | [通用 APK](https://github.com/MCCY0001/fangjing-tactics/releases/download/v1.3.1/Fangjing-Android-1.3.1.apk) | 在手机的下载目录点开，按系统提示安装，横屏游玩 |
| macOS | [通用 ZIP](https://github.com/MCCY0001/fangjing-tactics/releases/download/v1.3.1/Fangjing-macOS-1.3.1.zip) | 解压后打开「方境战纪.app」，支持 Apple Silicon 和 Intel |
| Windows x64 | [Windows ZIP](https://github.com/MCCY0001/fangjing-tactics/releases/download/v1.3.1/Fangjing-Windows-x64-1.3.1.zip) | 完整解压，保留同目录下的 Fangjing.pck，运行 Fangjing.exe |

安卓包面向 Android 7.0 及以上、支持 OpenGL ES 3.0 的设备，含 arm64-v8a、armeabi-v7a 和 x86_64。文件约 124 MiB。若浏览器没有下载权限，可先在电脑下载再传到手机。系统要求授权时，只为本次使用的文件管理器或浏览器开启安装权限，安装完成后可关闭。

安卓包已签名并校验。Mac 版为本地临时签名，未经 Apple 公证。Windows 版未签名。桌面系统可能提示来源未验证。测试范围见[验收记录](docs/平台验收记录.md)。

## 第一局怎么玩

1. 在「英雄殿堂」选龙裔霜翼，从「开始游戏」进入经典对战，选择「冰川防线」和 7×7 棋盘。
2. **能量用来出牌**。可给英雄装备武器、施放法术，在英雄附近建造建筑或召唤军队。英雄开局空手，专属武器也需要入组并抽到。
3. **行动点用来移动和攻击**。点己方单位，再点蓝格移动、红框目标攻击。每个单位独立行动。普通新兵下个己方回合才可操作。
4. 试着把捕兽夹放在敌人身后，再用「龙翼风暴」将它推入陷阱。目标与英雄要在同一行或列，落点必须空着。点「结束回合」交给电脑。

| 操作 | Android | 桌面 |
| --- | --- | --- |
| 看牌 / 出牌 | 长按手牌放大，点牌再点目标，或拖放 | 悬停手牌放大，点击或拖放，数字键 1–8 选牌 |
| 查看棋子（源码试玩版） | 长按棋子看详情，松开收起 | 悬停半秒查看，右键固定，点击或 Esc 收起 |
| 取消 | 再点同一张手牌、点取消或使用系统返回键 | 右键空地或 Esc |
| 英雄技能 | 点左侧技能，再点金框目标 | Q 或点击技能 |
| 强化 / 回影 | 点左侧对应按钮 | E / R |
| 局内图鉴 / 结束回合（源码试玩版） | 设置 → 卡牌图鉴 / 点结束回合 | 设置 → 卡牌图鉴 / C |
| 查看武器（源码试玩版） | 长按头像下方的武器栏 | 悬停查看，右键固定 |
| 战场视角（源码试玩版） | 默认全景 | 滚轮缩放，按住中键拖动，双击中键复位 |
| 英雄移动后攻击 | 选中英雄，轻点红框目标 | 选中英雄，悬停预览路线，单击红框目标 |

![横屏触控布局的离屏预览，长按卡牌可查看数值与效果](docs/screenshots/android-preview.png)

## 卡牌与模式

- 八个种族各有英雄技能、职业牌和两套特色牌组。加上四套基础预设，共 20 套。
- 16 种武器、24 种法术、24 种建筑和 24 种军队。每套牌 15 张。传奇、荣耀同名限 1 张，其余同名限 2 张。
- 经典对战可选择 7×7、7×5 或 9×9。闪击战采用 7×5。三关远征要求连续击败三个对手。四个战场有各自的障碍与天气。
- 设置、英雄装扮和自定义牌组保存在本机。没有云同步和局中续玩。卸载前请留意存档。

![酒红锦缎上的荣耀牌图鉴](docs/screenshots/library.png)

## 源码试玩版的新内容

以下功能可以在当前 `main` 源码中体验。上方 v1.3.1 的下载链接仍指向旧版。

- **59 款棋盘模型**。殿堂可拖动旋转、俯仰，滚轮或双指缩放，双击复位。8 位英雄、24 个兵种和幻魂按各自节奏移动。速度只影响动画。建筑与陷阱在部署、触发和受击时有对应动作。
- **立体沙盘**。四座沙盘的边缘随棋盘尺寸变化。己方回合空手操作时，可以点森林棋盘左侧的小铜铃，看看会惊起什么。
- **英雄换装**。在「英雄殿堂」单独更换头饰、上身、肩甲、下身、足部和背饰。每族每个部位各有六款，四套可拆分的整装加两件独立单品。全衣柜共 288 件，从第一局起就可自由搭配。保存后同步到战场棋子和棋子详情。
- **受击反馈**。己方英雄剩余生命不超过四分之一时，屏幕边缘会缓慢泛红。双方英雄和军队单次受击经防护抵扣后还有至少 5 点伤害时，会出现短暂停顿和轻微震屏。在游戏设置里可分别调低或关闭红光与震屏。
- **武器动作**。剑、斧、长枪、弓和弩等各有起手与收势。长弓拉弦后放箭，弩射出短矢再上弦。
- **88 张新插画**。品质由边框和徽记区分。点图鉴右侧大卡可看完整原画，点一下返回原来的筛选结果。
- **按费用找牌**。图鉴和组牌页的 1–6 费按钮支持多选。例如选 2 费和 3 费，切换到法术，搜索「击退」，就能找到龙翼风暴。
- **回合提示**。蓝色「你的回合」和红色「对方回合」交替出现。新牌从牌库翻入手中，能量和行动点按格亮灭。选好牌后，白框标出将花掉的能量。

## 从源码继续开发

安装 Godot **4.5.1 标准版**，将可执行文件配置为 `godot`。用 Git 克隆后，在项目管理器中导入根目录的 `project.godot`，按 F5 运行。无需 .NET、数据库或在线服务。

```bash
git clone https://github.com/MCCY0001/fangjing-tactics.git
cd fangjing-tactics
godot --headless --import
bash scripts/test.sh
```

如果本机命令名不同，可用 `GODOT=/path/to/Godot bash scripts/test.sh`。在 Windows 上可用 `.\scripts\windows.ps1 Verify` 完成测试、导出和启动验证。运行桌面窗口时执行 `godot --path .`。

| 想修改的内容 | 从这里开始 |
| --- | --- |
| 回合规则、目标判定与电脑决策 | [src/core/battle.gd](src/core/battle.gd) |
| 卡牌、预设、英雄与技能 | [data/cards.gd](data/cards.gd)、[data/heroes.gd](data/heroes.gd) |
| 场景流程、动画、触控与存档 | [src/app](src/app) |
| 手牌、图鉴、组牌和主菜单 | [src/ui](src/ui) |
| 棋子、地形、材质 | [src/world](src/world)、[shaders](shaders) |
| 回归用例与打包 | [tests](tests)、[scripts](scripts)、[导出预设](export_presets.cfg) |

详见[开发指南](docs/开发指南.md)，包括修改一张卡、更新离线图鉴、运行测试、生成签名 APK 和导出桌面版。

## 资源与授权

项目使用 Godot 4.5.1 和 Noto Sans SC。参见 [Godot 许可](assets/GODOT.txt)、[第三方组件声明](docs/Godot-COPYRIGHT.txt)和[字体许可](assets/OFL.txt)。游戏插画与场景纹理由生成工具辅助制作。仓库尚未为游戏代码和美术指定开源许可。

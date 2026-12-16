# P07 · 战前脱身和偷取池状态

2026-12-16 · 主线独立定向 · [接入决定](../../collaboration/推进/acceptance.md#pool-empty)

在 [#1656](https://github.com/oZlUche/packsoudc/pull/1656) 之后只查正式战前入口和新变更的选物状态。按提交分别导出 `project.godot assets data ui core tools tests`。Linux、Godot `4.7.1.stable.official.a13da4feb`，每个命令隔离 HOME 和 XDG。图形用 Xvfb 1920×1200×24、OpenGL 3、Mesa llvmpipe、Dummy 音频。三份项目 `--headless --editor --import` 均退出 0。第三份沿用了第二份的导入缓存并重新导入。共享目录未挂载，日志、结果及截图留在本环境 `/workspace/scratch/p07-known-empty-0359/<短 SHA>/`。

## 一线 · [#1655](https://github.com/oZlUche/packsoudc/pull/1655) A1

[13ddbb775](https://github.com/oZlUche/packsoudc/commit/13ddbb7754ce02ae8c3b87f39e0aeea5acdaaff6) 在 `04d5ae813` 引入二线选择和次数账后，接上战前、地图、次数、存读和普通选牌。核对实际入口与套件构造如下。

- 图形 `tests/run_tests.gd -- /test_p07_encounter_actions`，2 套 138 项、跳过 0、退出 0。图形 `tools/p07/p07_encounter_actions_shot.gd -- OUT LANG` 中英文大号各 6 帧，均退出 0。
- 逐张核过中英画面。候选开启，种子 38、出生点 7，沿图走到战点 26。安德烈乌斯逃跑 100%，次数 3/3。返回 stay，未掷数。人留原点、敌人仍在，先处理路上已开的普通升级再按「再次挑战」。回战前仍为 3/3。偷袭后角色牌收起，展开「留一手」显示 2/3 → 3/4，选择后实读 3/4。下一张预览 3/4 → 4/5，未再点选。工具将生命调高、自动处理战后流程并加经验，不代表自然升级节奏。
- 定向套件另有传送到点、修改逃跑率和 JSON 往返。核原点停留不计步、不发钱，重复按键与再次接敌旧确认、离点再入、零余量免费逃跑。布鲁图斯 0% 失败开战一次，95% 样例成功。检查精英入口、搜索与核心排除、关闭候选保留退回。
- 共享次数随偷袭消耗，休息补 1，满额不累存。旧余量 1/3 不重置，首次实付前已开的升级不补角色牌。另构造 1/3 连选三次到 4/6，旧页不能再次取牌、跳过后下次仍可选，质变不插入。
- [回执与保存](../../collaboration/qa/未解决区/QA-Action-Ledger.md#escape-13dd)为静读交检验线。[取帧叠层](../../collaboration/qa/未解决区/QA-Earth-Facts.md#escape-pick)见英文首帧中文出生提示与中英升级页左下物品图像，未判定实际操作受阻。[退出残留](../../collaboration/qa/未解决区/QA-Earth-Preview.md#escape-exit)单列，退出码不能说明无错误。
- 未独立跑完整信仰组合、无合法战斗配置、猎手打断、200 生命的伤害数值、真实存退和三档手动交互。六张闪避相关角色牌及行动菜单属于 A2。

## 二线 · [#1653](https://github.com/oZlUche/packsoudc/pull/1653) A2 增量

[0359238c6](https://github.com/oZlUche/packsoudc/commit/0359238c646acea43041b8da0083a44d999f2cc4) 在[上轮](2026-12-16-p07-loot-receipt-and-theft-pool.md)基础上增加已知无货记录。[7e16563f1](https://github.com/oZlUche/packsoudc/commit/7e16563f19a8af5d67d277ce1af2860649aad323) 再加身份不明时暂停批次。两次均核核心、界面与演练表，按版本分别列出，断言有重叠。

| 入口 | 0359238c6 | 7e16563f1 |
|---|---|---|
| 无头 `tests/run_tests.gd -- /run/test_p07_theft_pool` | 2 套 91 项，退出 0 | 2 套 102 项，退出 0 |
| 图形 `tests/run_tests.gd -- /ui/test_p07_theft_pool` | 1 套 1196 项，退出 0 | 1 套 1196 项，退出 0 |
| 无头 `tools/p07/p07_theft_pool.gd -- --a2` | 退出 0 | 退出 0，正常批次表与前版逐字相同 |
| 图形 `tools/p07/p07_theft_pool.gd -- --replay --shot=OUT --lang=LANG` | 中英各 40 步、39 帧、0 不符，均退出 0 | 未重复取帧 |

- 仅有禁物的池，未请求时未知。规则层用余量 0 直接请求，返回空、付费 0，版本 0 → 1，手序仍 0，无候选，读回保留已知状态。再次请求池状态不变。有物但余量 0 则次数不足，原池不变。直接调用不表示零次时界面可按。
- 中英文大号各抽看第 32、35、39 帧。E2 第五件拿完出现已空提示，余量 3，再试不扣。付 1 离开换 E3，行动区不沿用已空提示。暗记无结果，首次查空才出现提示，余量仍为 2。演练右侧仍显示排除项，只供对照，正式页不得据此展示物品信息。回放末核编号、全局随机流与空的 user:// 目录未变。界面套件含中英三档布局检查。
- 新版逐一构造无敌人编号、无批次号、混入另一批物品。三组都暂停，拒绝时未扣次、未写状态，不记已知无货，暗记不透露物品，读回仍暂停。正常对照三件可用。样例只证明这三种输入的规则处理，不代表实际所有权或胜利发物已接通。

## 范围与复跑

在对应代码根目录用 `godot --path .`，无头加 `--headless`，图形加 `--rendering-driver opengl3 --audio-driver Dummy`，再接 `--script res://` 和表列脚本及参数。取帧使用 `PACKSDC_TEXT_SIZE=large`，OUT 取独立目录，LANG 分别为 zh、en。图形环境提示无法切换 V-Sync。

本轮未测两线合流、正式偷取与掉落结算、写盘失败、完整回归、真人或实机。后两项体验验证留待统一进行。既有同号换手事项仍归[检验线](../../collaboration/qa/未解决区/QA-Action-Ledger.md#theft-hand)，不据本轮断言判断修复。P05-7 仅核交接版本，未执行修后复测。

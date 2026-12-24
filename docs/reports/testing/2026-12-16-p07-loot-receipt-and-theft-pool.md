# P07 战后余额与眼力选物 · 2026-12-16

主线独立定向。战后收入与钱包余额能分开显示，眼力选物可恢复同一组候选，未选物仍能再抽。两条线可接续开发。结论限下列候选和样例，未放行完整阶段。见[设计答复与接入边界](../../collaboration/推进/acceptance.md#pool-a1)。

## 代码与执行

- [L1-15 #1648](https://github.com/oZlUche/packsoudc/pull/1648) 按[下一卡交接](https://github.com/oZlUche/packsoudc/blob/eb761929dc3093c454d931a529c3690497b50007/docs/collaboration/推进/工作中/claude-1/P07-L1-16.md)取 [36ba07fd2](https://github.com/oZlUche/packsoudc/commit/36ba07fd2feacd620e4897c09764a5f28b334491)。对照 [A1](2026-12-16-p07-encounter-ledger-board.md)，本轮核展示行、按页面选账、搜刮和战果接入及取帧。后续截图提交未作为被测代码。
- [L2-15 #1653](https://github.com/oZlUche/packsoudc/pull/1653) 取 [86cb8df16](https://github.com/oZlUche/packsoudc/commit/86cb8df16394b83f772b5a334b67190639da6bef)，含 [A1 提问](https://github.com/oZlUche/packsoudc/blob/86cb8df16394b83f772b5a334b67190639da6bef/docs/collaboration/推进/工作中/claude-2/P07-L2-15.md)所述原池。对照 `d86c49015` 核新增按手判定、练习状态、窗口与翻译。只在包含 A1 的 A2 上运行。重出原池表与随卡 A1 表相比仅一处占格提示文案变化。
- Godot `4.7.1.stable.official.a13da4feb`，分别导出上述版本项目、资源、代码、测试和工具。每次执行隔离 HOME 与 XDG。两次 `--headless --editor --import` 均退出 0。图形用 Xvfb 1920×1200×24、OpenGL 3 兼容模式、Mesa llvmpipe、Dummy 音频。自动回放设 `PACKSDC_TEXT_SIZE=large`，中英各一进程。
- 在项目根使用 `godot --path .` 加 `--headless` 或图形参数 `--rendering-driver opengl3 --audio-driver Dummy`，再加 `--script res://` 后接下表各行。OUT 取独立输出目录，LANG 分别取 zh 和 en。

| 入口和参数 | 模式 | 实测 | 退出码 |
|---|---|---|---|
| `tests/run_tests.gd -- /test_p07_battle_receipt` | 图形 | 2 套 78 项 | 0 |
| `tools/p07/p07_battle_receipt_shot.gd -- OUT LANG` | 图形 | 每种语言 6 帧，1600×900 | 0、0 |
| `tests/run_tests.gd -- /run/test_p07_theft_pool` | 无头 | 2 套 87 项 | 0 |
| `tools/p07/p07_theft_pool.gd -- --table`、同入口换 `--a2` | 无头 | 原池及按手表 | 0、0 |
| `tests/run_tests.gd -- /ui/test_p07_theft_pool` | 图形 | 1 套 1192 项 | 0 |
| `tools/p07/p07_theft_pool.gd -- --replay --shot=OUT --lang=LANG` | 图形 | 每种语言 40 步、0 不符、39 帧 | 0、0 |

三个筛选测试均报跳过 0。此处为选中套件内的结果。共享截图目录未挂载，日志、结果及图像保留在本次环境 `/workspace/scratch/p07-1655-core/{36ba07fd2,86cb8df16}/`，未上传图片。

## L1-15 · 战果与搜刮

1. 种子 38，从出生点 7 沿图走到普通战点 26。工具加高生命确保胜利，设余额 88。支付记录实收 27、余额 115。有搜刮队列时战果不叠加收入行，进入搜刮后显示 115、本战 +27、已入账。
2. 工具直接支出 10。中英第 2 帧顶部与收入行均为 105，本战仍为 +27。构造 9×10 与 7×6 两种容器并重设展示状态，均能看到同一笔实收。离开再开只显示 105。另起一场移除搜刮队列，战果页显示 115 和 +27。逐张核过上述中英画面。构造样例只说明版面与展示选择。
3. [取帧与支付待核](../../collaboration/qa/未解决区/QA-Battle-Receipt.md#receipt-a2)。`STEP spent` 两次均在等待刷新前打印 115，后两帧截图正确。未据此认定少扣。页面绑定不能证明跨场晚到支付正确，本次未重跑检验线的乱序用例。
4. [退出日志](../../collaboration/qa/未解决区/QA-Earth-Preview.md#receipt-a2)有对象、资源和纹理残留，定向还报 RenderingServer 空值。退出码 0 仍留检验线处理。虚拟屏不支持切换垂直同步。

[一线 A2 简报](https://github.com/oZlUche/packsoudc/blob/946767ff8b9695a0c57b49cbc1f16b810b88e855/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-15-row.md)另报三档截图和全量 67140 项、484 套，整条命令退出 **1**，开发归因于 5 条独占窗错误及 3 条静态警告。属开发自测，主线未核归因，不作为全量通过证据。第 6 帧顶部可见出生点提示，已补到[原检验单](../../collaboration/qa/未解决区/QA-Earth-Facts.md#receipt-spawn)，未确认常规操作下是否残留。

## L2-15 · 原批次与眼力

- 筛选和抽取以实例为单位。5 个一摞的结晶为一件、重 5、占 1 格。种子 0～9999，含两件同名物的三件样本首选次数为 3374、3361、3265，五件为 2028、2008、2002、2016、1946。仅作频数观察。
- 取样 0～99。第二手无牌 69 成、70 败。三份踩点无洞察 84 成、85 败，有洞察 94 成、95 败。第五手 9 成、10 败。
- E1 种子 20261222。暗记提示单格，第一手显示伤药 13 和短剑 11。保存待选，选 11，读回仍为原两件，再选 11 后拒绝改选。第二手取样 8 命中，候选仍含伤药 13，另有同名短剑 12。选 13 再丢弃，原始格数仍为 4。付最后一次离开，重入不再预告，零次拒绝。样例补至 9 次，第三手 77 未过 40%，转强制迎战并拒绝再偷，模拟战胜剩 12。
- E2 种子 20261627，五手按 100%、95%、40%、10%、10% 取空，再点不扣次。E3 仅禁物，空池和隐藏同提示。中英抽看预告、二选一和失手帧，回放末尾核对编号、全局随机流和空的 user:// 目录未变。
- [同号换手及基石覆盖](../../collaboration/qa/未解决区/QA-Action-Ledger.md#theft-hand)由检验线核对。通过的重复请求断言不能证明改变手序后会被拒绝。没有据此判定重复发物或扣次。

## 未验证

未跑合流版本、全量回归、真实敌人扣除已取物、正式存档恢复、跨场晚到、特殊遭遇、八列、手动拖动和全部拾取、窄窗口、其他字号或完整焦点导航。演练读回只覆盖演练状态。真人体验与实机另留统一验证。后续一线接战前行动，再按 [L1-17](../../collaboration/推进/发布/P07-L1-17.md) 对照完整掉落批次。二线交齐三档图形证据后接 L2-16，沿用本场已取原始格数。

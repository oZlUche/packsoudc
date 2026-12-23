# 紫档修复复测与大魔导杖连续读档

[开发 #1354](https://github.com/oZlUche/packsoudc/pull/1354) · [上轮失败](2026-12-14-qa-purple-batch.md) · [主线金档准备](2026-12-15-p05-gold-prep-core.md) · [证据](evidence/2026-12-15-qa-purple-retest/)

按 main `4c7d3e30c` 核对。隔离导出 `d8e1695f8`，与 `88a15598e` 仅文档不同。Godot 4.7.1 stable a13da4feb，独立 HOME、存档和日志目录。正式金档关闭。复用主线图形和上一轮八组实账，未做真人、实机或正式开档验收。

## 修复对照

`godot --headless --script res://tests/run_tests.gd -- test_runner_health test_p05_purple_batch test_p05_catalog test_p05_gold_prep` [定向](evidence/2026-12-15-qa-purple-retest/focus.txt) 5 套件 408 项，退出 0，无跳过或缺口。以下四组单独使用 `godot --headless -s <临时探针>`，正式采集均退出 0。探针未改项目文件。

- [QA-Catalog-Reason](../../collaboration/qa/已复测/QA-Catalog-Reason.md) 通过。`2161e2b96` 对照上轮同一钟摆刃，将 426 件物品资源注册进 ContentImporter.Context。每次独立覆盖规则副本后运行 validate_economy。[正式值](evidence/2026-12-15-qa-purple-retest/import.txt)零错，空串、三空格、制表换行、数值 42、null、删键各一条带 ID 的 craft_rules 错误，未知门槛也拒绝。恢复原规则。
- [专属误列](evidence/2026-12-15-qa-purple-retest/forge.txt)逐张重放上轮 15 个对照。test_p05_gold_prep._proposal 仅列大魔导杖时全部专属排除，无错。逐次复制后误加任一专属配方，目录行仍反映副本中的 listed，但审计均已明确报错。正式配置读回关闭、空名单。
- [QA-Purple-B10](../../collaboration/qa/未解决区/QA-Purple-B10.md) 退回。`d9319fb57` 消除了静态审计报错，但 [520–521 行](https://github.com/oZlUche/packsoudc/blob/d8e1695f8/tests/run/test_p05_purple_batch.gd#L507-L545) 先用实际 up 为空选路，再要求同一数组为空。无任何输入能让这行执行且失败。第 507 行总账和第 545 行至少一项减少仍有效。未据此认定发生游戏套利。
- [隔离账差](evidence/2026-12-15-qa-purple-retest/branch.txt)在临时函数原样执行上述 507–545 行。以魔导杖混料卖出手账为独立预期，金 −88、尘 −210、棱晶 −2。正常 3 项全过。整体零变动触发总账和至少一项减少，漏扣棱晶只触发总账。凭空多一件或金尘同时转正均绕开第 521 行，由总账及另一分支拒绝。故意触发的断言失败仅用于验证辨错能力，未计入正式套件。

## 掉落、入库、出售和结算重放

[逐步实录](evidence/2026-12-15-qa-purple-retest/staff.txt)中局内数组依次为待拾取、暂存、棋盘、仓库。局外为带回棋盘、仓库。沿用标准套装、自由模式、生命 10000 和种子 86。使用 flow_support 走到点 41 打赢大魔导师，拾取用 test_p05_purple 的 _take、_put，未改掉率。UID 以本次进程为准。

1. 掉落后不拿，连续两次 save_meta、save_and_quit 和新 GameFlow.continue_run。拿到棋盘后重复两次。每次 UID 130 仅一件，来源 loot、三条词条、局内钱包 203 与局外 250 均不变，没有提前认证。
2. 走到点 34 撤离，局内钱包到点时 236。结算后局外 436 金，资格已记，原局存档不再可继续。重载后棋盘仅一件，按规则重编号 27。向 MetaState.absorb 重交同一结果得到 duplicate。局外再读后 store_all 两次，中间重载，分别搬 25、0 件。UID 27 只在仓库，room 2、flat 1、pct 5 不变。
3. 价值 600，比例 0.5，sell_item 实收 300。两次各用新局外实例重读、重卖、重交结算再保存。各返回 −1、duplicate，仓库 0 件、736 金、已结算 1 局，认证仍在。重复结算警告为预期负例。未复现复制、丢失、重复结算或权益回退。

首轮临时探针只查局外仓库，漏查带回棋盘，输出后异常退出 134，原因未确认。补齐容器检查和退出前 BattleTraceWriter.flush 后两次独立运行退出 0，以上采用含卖出步骤的最后一轮。旧退出资源日志沿用 [QA-Blue-Exit](../../collaboration/qa/未解决区/QA-Blue-Exit.md) 分类。

## 独立全量

`WARN_PORT=6169 bash tools/test.sh --full` [退出 0](evidence/2026-12-15-qa-purple-retest/full.txt)。457 套件、2141 方法、62474 项，失败、跳过、未覆盖均 0。内容 38 类一致，脚本错误、非预期 ERROR、静态警告均 0。空池和地图生成耗尽等预期负例未计作游戏问题。

对照上轮 `2ddaf548d` 的两份套件统计，按路径和方法名比较，[全部差异](evidence/2026-12-15-qa-purple-retest/delta.tsv)为新增 4 个金档准备方法共 50 项、目录负例加 2 项。无方法删除或计数下降。B10 断言计数未变，静态审计未发现上文的条件重复。保留退回结论，整档放行交主会话。

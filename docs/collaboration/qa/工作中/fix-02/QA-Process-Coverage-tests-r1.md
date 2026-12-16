# QA-Process-Coverage-tests · r1 · fix-02 认领

- 任务：[QA-Process-Coverage](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Process-Coverage.md) 的 P05 补测，按 main 32eea9fa9 未解决区 README#repair-lanes 派单
- 线程：fix-02（修复验收返修(二)）· 会话 5a1bdf23 · 认领 2026-12-16T12:34Z
- 基线：#1388 4f5caab9f → 唯一分支 fix/QA-Process-Coverage-tests-r1 → 草稿 PR 目标 collab/p05-6-transfer
- 写入范围：只新增 tests/run/test_p05_7_*.gd、tests/ui/test_p05_7_*.gd 及 .uid、本目录与专属证据；共享测试入口和业务问题交 fix-01
- 当前：已认领，先核 B8～B11 证据差集，优先补 B10 缺失实账
- 下一交接点：差集对照表 + 首批 B10 实账用例的可取用测试 SHA，交 fix-01

## B8～B11 证据差集（12-16，按 4f5caab9f 已提交用例对照检验线报告）

「检验探针」= 检验线临时探针，未进仓库，重跑不到；「常驻」= 仓库里的测试方法。

| 项 | 检验线已有证据 | 4f5caab9f 常驻用例 | 缺口与本线处理 |
|---|---|---|---|
| B8 配对 | qa-joined 6117448fd 全库 421 定义、126×126 资格表；batch4 a60b4a2d9 cmp 同表；三件同名 | test_p05_transfer run_shields / run_reject / run_kinds / run_owner / run_target_data：样本配对与拒绝 | 全库配对差集只在探针里 → 待补常驻 `test_p05_7_pairs`（独立表手算资格，双向差集） |
| B9 中断 | qa-joined 五个中断点 −9 杀进程；atomic 写失败 | refresh run_b9、fill / transfer run_save_fail、run_session、run_slot_switch：写失败回滚与重交 | 杀进程类无法在单进程用例里复现，常驻只能覆盖「每一步后存读再交」→ 待评估，交 fix-01 决定是否取 |
| B10 实账 | refresh 同件出售炼化；batch4 money.txt 仅 magic_staff 四路；joined 双盾转移 | refresh run_b10；economy / spread 全局价差与闭环；ledger 买造卖 | **已补** `test_p05_7_b10`：开着的 12 张配方逐张尘制两件 → 补槽 → 转移，出售 / 炼化混已消耗与重复编号，手算账、重读、对照组差额、反例。仍缺：真料补购来源（买料 → 真料制作 → 转移） |
| B11 路线 | joined real.txt / trip.txt / dust2.txt 两条实战路线（探针） | 无 P05 加工的常驻实战路线 | 待补常驻 `test_p05_7_routes`（尘制 → 带入战斗 → 撤离 → 入库；自然掉落 → 刷新留旧 → 转移 → 重读 → 再战） |

### 第一批 · test_p05_7_b10

- 命令：`HOME=<隔离> godot --headless -s res://tests/run_tests.gd -- /test_p05_7_b10`，退出 0，408 项；`bash tools/warnings.sh` 共 0 条。日志 `docs/reports/testing/evidence/2026-12-16-fix02-p05-7-tests/b10.log`
- 走通 11 张（绿 7、蓝 3：bloodletter / longbow / plate_cuirass、紫 1：festering_blade；smith_shortsword 白档不能词条加工，按原因跳过）。金档（大魔导杖）在本基线仍关着，未覆盖
- **一增一减，交检验线核**：smith_festering_blade 尘制两件补槽后炼化，对照组资金 −460、尘 +16。单件尘制实付 150 金 102 尘，炼化得 150 尘（封顶 150），出售得 150 金。即花 150 金换 48 尘的单向兑换；反向（尘制后出售）金归零、尘净亏，未见闭环。按 P05.md §4 不判只增不减，列此待实际反向兑换复核
- 只新增 `tests/run/test_p05_7_b10.gd` 及 .uid，未改共享入口

### 第二批 · 真料补购（同文件 run_rebuy_real_source）

- 来源不从尘制取得，改为固定摊现买全部真料（材料格取能买到的最便宜合格件）→ 全真料制作（带一条初始词条）→ 转进补过槽的尘制目标 → 出售 / 炼化，单里混真料来源编号和重复编号。11 张可加工配方 × 两种回收全部走通，未走项为空
- 手算：起始 − 尘制实付 − 补槽费 − 买料实付 − 工钱 − 转移费 + 目标加工前实测回收；重读同账；均不是只增不减
- 全文件 563 项，退出 0；warnings 共 0 条。变异（改完即还原）：转移不移走来源 166 项失败、转移少扣 1 金 67 项失败、补槽不扣尘 66 项失败
- B10 仍缺：金档（本基线关）、限量 / 散货摊来源（随机货架，不在固定摊），交检验线判断是否需要

### 第三批 · B11 两条常驻路线 test_p05_7_routes

- 路线 1：空仓、staffcraft 1、未首制，尘制魔法杖 → 补一槽 → 种子 1005 带入战斗（胜 2）→ 免费撤离 → 入库 → 读档。只一把、词条逐字段相同、无临时层、不记真料首制、出征不动尘
- 路线 2：P04 自然路线（种子 5，普通搜索翻出 kite_shield [flat 1, room 2]）→ 撤离入库 → 刷新第一条有别的结果可换的（第 2 条）付费留旧 → 锁位 → 另放一面同定义掉落盾（注入，同检验线做法）同位转入 edge 1 → 重读（来源不在、词条与锁位相同）→ 种子 1005 带它上场再战 → 撤离入库：一件、锁位保持、无临时层、来源没回来
- 两文件同跑 `-- /test_p05_7_` 623 项退出 0；warnings 0。变异：转移不移走来源 → 路线文件 3 项失败
- 未覆盖：条件词条「生效 / 休眠」只核上场格挡 ≥ 本体，未按摆位逐格对照（检验线 trip.txt 的 room 放满降回那组仍以探针为准）；中英三档界面自动检查不在本文件（属 tests/ui，共享入口由 fix-01 定）
- 留意：重读后词条字典与内存版 `==` 不等（数值类型经存档变化），用 AffixRefresh.canon 比较相同；非缺陷，记此免误报

### 第四批 · B8 全库配对 test_p05_7_pairs

- 预期读刷新基线表 `refresh_slots.tsv` 的「定义 → 稀有度、主属性」（独立证据），不调用转移的分类函数：同稀有度同主属性可报价，稀有度不同 →「两件稀有度不同」，否则 →「不是同一品类」
- 126 个定义两两 15,876 对（目标 real flat、来源 real edge，值按规则表），只报价：可报价 3,590、异档 11,440、跨类 846、不一致 0，与检验线 6117448fd / a60b4a2d9 探针一致；不扣钱、不占操作号
- 双向差集：基线有、现在不可加工 = 无；现在可加工、基线没有 = blessed_longbow、blessed_shield、tibia_violence（基线后新增，未入配对，交检验线决定是否补表）
- 变异：去掉稀有度检查 → 11,440 对不一致；去掉品类比较 → 846 对不一致
- 三个新文件同跑 `-- /test_p05_7_` 629 项退出 0；warnings 0。日志 `evidence/2026-12-16-fix02-p05-7-tests/all_p05_7.log`

## 交接小结（给 fix-01 / 检验线）

- 可取用：`tests/run/test_p05_7_b10.gd`、`test_p05_7_routes.gd`、`test_p05_7_pairs.gd` 及 .uid，均只新增文件，不改共享入口
- B9 杀进程中断无法在单进程用例里等价复现，未补，仍以检验线 stop.txt 为准
- 仍未覆盖：金档配方（本基线关）、散货摊 / 局内商店来源的补购、条件词条逐格生效休眠、三档中英文界面（tests/ui 由 fix-01 定）

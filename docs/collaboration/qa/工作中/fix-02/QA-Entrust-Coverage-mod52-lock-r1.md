# QA-Entrust-Coverage · MOD-52 借势战斗锁 · r1 · fix-02 认领

- 原单：[QA-Entrust-Coverage#momentum52](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md)「MOD-52 借势开战后仍能改变实持」，排单 #qa-1914（main 8aaf6d3af 表中负责人为 fix-05「46 交接后」）。12-17 23:56 UTC 经修复区调度改由 fix-02 接手；认领时远端无该分支、无在途修复 PR。如检验线另有安排，本分支停在认领提交交回
- 分项：P2 MOD-52 战斗锁，r1
- 线程：fix-02（修复验收返修(二)）· 会话 629640ca · 认领 2026-12-17T23:58Z
- 基线：#1913 b5f371120af9be4d3aab2f5cb89003a344414f33 → 唯一分支 fix/QA-Entrust-Coverage-mod52-lock-r1 → 草稿 PR 目标 collab/mod-52-momentum-rest-r1
- 写入范围：52 的升级入口与专属测试、证据、本目录记录；不与 46、58 混改
- 下次交接点：start 成功至 end_fight 期间 open_up / pick / skip 新请求均拒，不动持牌、待领权益、随机流与行动账本；已成交同号只读不重发

## r1 交件（2026-12-18）

- 代码 `d8d4d54aa`，只改 `core/run/mod_52/mod52_momentum_growth.gd`（open_up / pick / skip 三个入口）与 `tests/run/test_mod_52_momentum_growth.gd`
- 原因：开战锁只锁本场方案份数，升级三个入口在 start 成功到 end_fight 之间没有门，请求原样交给 MOD-31，战中升级成功使实持 1 → 3（本场仍按 1 回耐，下一场读 3）；原 run_plan 把战中升级成功写成预期
- 修法：战中（fight 非空）新请求一律拒 `mod52:in_fight`，返回原状态（持牌、待领升级、账本不动，不取随机）；已成交的只读回原结果：已存在升级的同号重开、已选升级的同一请求重选（不重发）。开战前已待选的、战中被拒的升级都留到战后照常选 / 跳过
- 用例：run_plan 改为战中两次升级被拒、仍 1 份，战后同两次升级 → 下一场 3 份；新增 run_fight_lock（7 种战中新请求均拒且状态不变、随机流不动；已成交两种只读；存读两轮仍锁；战后选待领 → 2、选战中被拒的 → 3、或跳过仍 1；下一场按实持 3）。关借势仍闪避、满耐截断原用例保留
- 命令：按检验线方式临时补入 #1859 53e42e932 的 MOD-31 与行动账本三件（脚本 [overlay_31_sync.sh](../../../../reports/testing/evidence/2026-12-18-fix02-mod52-lock/overlay_31_sync.sh)，不进分支），`godot --headless --script res://tests/run_tests.gd -- test_mod_52 test_mod_31 test_mod_34 test_layering`
- 修前（b5f371120 原代码原用例）：137 项 exit 0；新用例跑旧代码：49 项中 9 项失败 exit 1（复现）
- 修后：156 项 exit 0（跳过 1 = run_alone，带 31 时按设计跳过）；不带配件 `test_mod_52 test_mod_34 test_layering` 42 项 exit 0（run_alone 跑，四项带 31 的按设计跳过）
- 负例：去掉开升级锁 3 项失败；去掉选牌锁 5 项；去掉跳过锁 2 项；已成交也拒 1 项
- 工具 `tools/mod_52_momentum_growth.gd --table`：「开战后再升两份」一行现为「实持 1，本场方案 1 份」（工具未改）
- warnings：本次 0 条（基线 bake.gd 3 条）
- 未覆盖：正式战斗页面（检验线未证实可操作）、完整快速层、实机图形、真人；46、58 未动
- 证据：[docs/reports/testing/evidence/2026-12-18-fix02-mod52-lock/](../../../../reports/testing/evidence/2026-12-18-fix02-mod52-lock/)
- 下次交接点：检验线独立复测

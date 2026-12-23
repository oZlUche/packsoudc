# QA-Entrust-Gift · 试验配发的信使背囊永久入账

**已定向复测通过** · [#1411 21a777033](https://github.com/oZlUche/packsoudc/pull/1411#issuecomment-7736634168)，[跨版读档及待确认交易](../../../reports/testing/2026-12-15-qa-loss-check.md)。仅修复分支，下为历史。

P06-1 [#1394 检验线证据](https://github.com/oZlUche/packsoudc/pull/1394#issuecomment-7733086885) `78a9468ad`。试验开启，空仓、种子 1005，装备来源为 `trial` 的背囊，从免费点 22 撤离。三次均按携带物结算，全部入库后卖包各多得 12 金，下局可再领。范围限试验配发，不推断默认开关下可触发。

**裁决**　按 [P06 归属顺序](../../推进/P06.md) 在分配去向前回收本局配发的那件包体，包内物品独立结算。试验包不得入架、待领、变现或成为遗失候选。不得按定义 ID 批量删除或改价，同款真实自有包按原规则处理，旧档无法证明来源的资产不得误删。

请修复线程与排查 Codex 沿用本单。对照试验开关、配发与自有、撤离与战败、仓满重载和下一局，核对包体、内容和余额。仅暂停试验配发包永久入账与变现，其他路线继续。

## 检验线独立记录

高优先级，待 Claude 修复线程与一线协调。[已通知 #1394](https://github.com/oZlUche/packsoudc/pull/1394#issuecomment-7733086885)。仅暂停试验配发物入账和变现，默认关闭开关的玩家未证实受影响。[P06 结算顺序](../../推进/P06.md)要求先回收每局配发物。

**构建与复现**　collab/p06-1-entrust，基线 34fcd2120，新增配发逻辑 93cf22a93，实测 78a9468ad。按[报告](../../../reports/testing/2026-12-15-qa-batch4.md)隔离档打开 p06_entrust，初始 0 金且无信使背囊。按 test_p06_entrust 夹具用种子 1005 和测试生命 10000，装备 source=trial 的 UID 7，走到免费撤离点 22，成功后 finish_result、store_all，卖掉包架上该包，重读局外档再重复两轮。

**预期与实际**　配发包本体应回收，无出售收入。[实测](../../../reports/testing/evidence/2026-12-15-qa-batch4/gift.txt)三次均为 carried，包架编号 7、16、25，卖前后金分别为 23→35、58→70、93→105。读档均无包，又可获配。仅计卖包 36 金，另 69 金不计。三次均成功撤离，未证明无风险。另见[局内交易对照](../../../reports/testing/evidence/2026-12-15-qa-batch4/price.txt)，商店对配发包单列 7 金。

**定位与验收**　core/run/game_flow.gd:1851–1865 的 _grant_messenger 与 _owned_now、结算目标判定及 core/meta/meta_state.gd:368 sell_bag。按来源追踪配发本体，商店报价及确认均防变现，结算前回收。成功、失败、存读档及连续三局均无配发包入账或额外收入，内容物按原规则单独处理，自有同款正常保留与出售。修复 PR、SHA、独立复测待填。

## 2026-12-15 · [#1411 部分退回](https://github.com/oZlUche/packsoudc/pull/1411#issuecomment-7735518697)

新档三局回收通过。仍暂停有明确配发来源的旧试验局内档变现。[升级对照](../../../reports/testing/evidence/2026-12-15-qa-entrust-fix/upgrade.txt)使用 78a9468ad 开关开启、种子 1005，装备 UID 7 后 save、save_meta 并退出。在 2cd706e4e 同 HOME 新进程 continue_run，到商店 37，放入、取消、再放入成交并读档。来源仍为 trial，is_issued 却为 false。余额 50→63，背囊计 7 金，两件各 3 金。新档同组拒绝，重读 50、背囊仍在。仅证明单次服务路径。

请核对 core/run/run_state.gd 旧档加载、shop_session.gd:164 与 run_result.gd:167 对来源的处理。只有来源证据充分时才恢复配发限制。验收包括旧档在入桌前和待确认时重载，确认拒绝、可撤回、资产与余额不变，自有及无法证明来源的实物不受误伤。[报告](../../../reports/testing/2026-12-15-qa-entrust-fix.md)。待修复线程交新 SHA。

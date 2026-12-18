# QA-Entrust-Coverage · MOD-07 选点后搜索开关失效（P1）· fix-04 r1

原单 [QA-Entrust-Coverage #map-ruling-2007 第 1 项](../qa/未解决区/QA-Entrust-Coverage.md#map-ruling-2007)（复现 [#qa-2002](../qa/未解决区/QA-Entrust-Coverage.md#qa-2002)，reports/testing/2026-12-18-qa-map-spawn-clock.md）。分支 `fix/QA-Entrust-Coverage-MOD07-Spawn-Search-r1`，基线 #1825 `c1a17b51e`，PR #2016 → `collab/mod-07-run-r1`，勿合并。

## 原因

关掉的地图玩法在建图时由 `Mod06MapSource.resolve` 一次性改成过路点。之后 `RunState.pick_spawn` 调 `MapGraph.demote_entries`：没挑的入口直接改成 `search`，两头图 `_settle_two_sided` 还把同侧撤离点改成 `search`。这一步之后没有任何地方再按本趟开关处理，所以 map.search 关着这些点仍给搜索命令、到达建搜索会话、抽池发物。读档收尾 `Mod06Run.settle` 只清内容、不重做过路，续玩同样。

## 改动

- core/run/mod_06/mod06_run.gd：新增 `pass_off(run, cfg)`（按开关把关掉类型、还不是过路点的点改成过路点；不掷随机数、可重复）与 `after_spawn(run)`（有本趟 mod06 快照才做）；`settle` 开头调 `pass_off`，读档时旧档里已冒出来的点也收掉。
- core/run/run_state.gd：`pick_spawn` 在降级与两头图重标撤离点之后调 `Mod06Run.after_spawn(self)`。没有 mod06 快照（未设地图开关）时不改任何东西；开着搜索时不改。
- tests/run/test_qa_mod07_spawn_search.gd：
  - free_mode 种子 7（Mod06Run.start 候选开局）选 3：6、10 关 = 过路点、原类型 search、全图无搜索命令、两轮存读不变；从 3 完整行走到 6、10 不建会话；直调 handle 不建会话，随机流与搜索次数不变。开着对照可搜。
  - clockwork_hourglass 种子 7 选 3（31、1、5）与选 31（3、29、33）：关时无搜索命令、全图无搜索命令、完整行走与直调都不搜、随机流与搜索次数不变；所有剩下的撤离点有路。开着对照可搜。
  - 旧档：选点后把 6、10 改回 search 再存读，`Mod06Run.restore` 收成过路点，随机流不变；再存读一轮仍关。
  - 正式 GameFlow：设置 map.search 开 / 关，begin 种子 7、pick_spawn(3)、save；新局与续玩两轮（continue_run 两次）；6、10 搜索命令与到达后会话按开关。此段只定位最后一边（travel.start_at 到前一点再 GameFlow.step_to），不证明玩家全程路线与撤离入库。

## 结果

见 docs/reports/testing/evidence/2026-12-18-qa-mod07-spawn-search/runs.txt：修复前 36 / 131 失败；修复后 131 项通过；MOD-06 / MOD-07 / 分层相关 10 套件 1113 项通过；快速档 449 套件 61831 项通过；静态警告 0。

## 未改 / 未测

- P2 关门提醒（同单第 2 项）不在本单。#1790、#1999、#2000 未动，接线时由一线沿用。
- 未做图形走查、真人或实机；未验证撤离入库与最终结算明细。

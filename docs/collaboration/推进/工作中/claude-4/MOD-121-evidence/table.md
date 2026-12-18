# MOD-121 搜索遇敌中断与收获续接（free_mode 种子 7，普通搜索点写曲线 [0.0, 1.0, 0.0]：第二次必遇敌）

## 调用点

- capture：RunState.to_dict: events.search_haul -> session snapshot (core/run/run_state.gd)
- restore：RunState.from_dict: after pending / pending_battle, before _offer_loot(search_haul); failed restore falls back to _offer_loot
- rng：NodeEvents.resume_search_rng (P04-5 A3) on for every run, so both search streams are kept in node content
- open：NodeEvents._open_search(node, false) — formal wiring needs a quiet open (no search_shown)
- choose：NodeEvents.choose / pause_search — request id from the event screen and search screen

## 连续搜索（基准）

| 步 | 待处理事件 | 已搜 / 剩 | 收获 UID | 遭遇 | 会话 | 随机状态 |
|---|---|---|---|---|---|---|
| enter | search_default | -1 / -1 | [] | — | 停 | … |
| 搜索 | — | 1 / 2 | [4, 5] | — | 开 | …803712 |
| pause | search_again | 1 / 2 | [4, 5] | — | 开 | …803712 |
| 再搜 | search_encounter | 2 / 1 | [4, 5] | tusk_boar | 停 | …739026 |
| 迎战 | — | 2 / 1 | [4, 5] | tusk_boar | 停 | …739026 |
| smite | search_again | 2 / 1 | [4, 5] | — | 开 | …739026 |
| pause | search_again | 2 / 1 | [4, 5] | — | 开 | …739026 |
| 再搜 | — | 3 / 0 | [4, 5, 11, 12] | — | 开 | …577478 |
| pause | search_done | 3 / 0 | [4, 5, 11, 12] | — | 开 | …577478 |
| 离开 | — | -1 / -1 | [] | — | 停 | … |

## 每一步后存读一次

| 存读点 | 接回 | 读回来与存前 | 后续与连续 |
|---|---|---|---|
| enter 之后 | none | 一致 | 一致 |
| 搜索 之后 | 接回 | 一致 | 一致 |
| pause 之后 | 接回 | 一致 | 一致 |
| 再搜 之后 | 接回 | 一致 | 一致 |
| 迎战 之后 | 接回 | 一致 | 一致 |
| smite 之后 | 接回 | 一致 | 一致 |
| pause 之后 | 接回 | 一致 | 一致 |
| 再搜 之后 | 接回 | 一致 | 一致 |
| pause 之后 | 接回 | 一致 | 一致 |

## 其余情形

| 情形 | 结果 |
|---|---|
| 「搜索」同号两次 | 第一次搜到 1 次，第二次回放（1 次） |
| 存读后同号再来 | 回放 |
| 接回后再接一次 | dup |
| 原流程：遇敌后存读再打赢 | 会话 没了、点用过、待拾取 4 件 |
| 接回：遇敌后存读再打赢 | 会话 接着开、已搜 2、剩 1 |
| 主动离开后存读 | none，总账 1 |
| 搜满三次后存读 | 接回，剩 0，能再搜：false，待处理 search_done |
| 关风险 vs 开风险（4 个种子，开风险遇敌前） | 6 次搜索收获与随机状态相同；开风险遇敌 4 次，关风险 0 次 |
| 读档时关搜索 | off:search，会话 无，已搜 1（不追抽），待拾取 2 / 2 件 |
| 读档时 map.search 填 "yes" | off:invalid |
| 快照被改（已搜改成 0） | bad_snapshot，收获 pending_loot（2 件） |

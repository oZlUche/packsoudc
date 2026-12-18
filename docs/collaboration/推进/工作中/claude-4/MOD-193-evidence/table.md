# MOD-193 奖励暂存与腾位后入库（原 MetaState.store_pending；仓库一页 2×2，第一页塞满）

待存原顺序：同名 1 格两件（不同 UID）→ 券一张（叠 2）→ 一页放不下的一件。「原对照」= 另一份同样的档直接调原 store_pending。

## 调用点

- GameFlow.show_meta (enter camp)：Mod193Pending.store(flow, cfg, book, rid) in place of meta.store_pending() + save_meta(); rid = per entry
- GameFlow._migrate_tutorial_ledger (load)：same store call after the ledger marks; tutorial claims untouched
- camp notice (optional)：show receipt.notice when Mod193Config.notice_why() is empty; never blocks the store
- save / load (save mod193 with meta)：Mod193Run.save / restore

| 情形 | 结果 | 进仓 | 收券 | 仍待存 | 这次加页 | 仓库页数 | 待存行 | 与原对照 |
|---|---|---|---|---|---|---|---|---|
| 第一次进基地 | 入库 + 存档 | 2 | 1 | 1 | 5 | 6 | 1 | 一样 |
| 同号重发 | mod193:done | 2 | 1 | 1 | 5 | 6 | 1 | 一样 |
| 换号再进（放不下的那件） | 入库 + 存档 | 0 | 0 | 1 | 4 | 10 | 1 | 一样 |
| 提醒关再进 | 入库 + 存档 | 0 | 0 | 1 | 4 | 14 | 1 | 一样 |
| 存档失败 | mod193:unsaved | 2 | 1 | 1 | 5 | 6 | 1 | 一样 |
| 同号补存 | 入库 + 存档 | 2 | 1 | 1 | 5 | 6 | 1 | 一样 |
| 对账不过（测试注入，入库已落、不存档） | mod193:check:test | 2 | 1 | 1 | 5 | 6 | 1 | 一样 |

券夹：第一次入库后 {"ticket_elite":2}；原对照 {"ticket_elite":2}。

观察：待存里有一页放不下的件时，原 rescue 每次进基地都把临时页加满（每次 4 页）且留着，页数随进入次数涨；本卡照原样核算（「这次加页」列），不收页，交一线 / 检验线看。

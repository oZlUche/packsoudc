# QA-Transfer-Session · A 档的转移报价可在 B 档扣费并消耗整件

2026-12-15 · [独立复测通过](../../../reports/testing/2026-12-15-qa-batch4.md)。831ae43bb 后在 a60b4a2d9 用双路径、双槽、切回和读档重放确认旧报价失效，双方无损。刷新与补槽另见 [Process-Session](../已复测/QA-Process-Session.md)。

## 原记录

P05-6 新增服务层缺陷，待独立修复线程处理。暂缓跨档转移确认，其他开发并行。[通知主线](https://github.com/oZlUche/packsoudc/pull/1385#issuecomment-7729813432) · [设计](../../推进/P05-6-transfer.md) · [未在 B 预览的实录](../../../reports/testing/evidence/2026-12-15-qa-refresh-identity/only.txt)。未确认玩家界面可触发。

1. collab/p05-6-transfer 的 1fe3f8ff9，父版 7f1f9ac2d 无转移。用 flow_support.flow 建两个不同路径的隔离档 A、B，均为 1000 金尘、零操作。各自 allocate_uid，1 为 kite_shield（flat 1、edge 1），2 为 steel_round_shield（flat 1、room 2），来源 loot，均存盘。
2. 仅在 A 调 test_p05_transfer._quote(f,1,1,2,1) 取得完整 key。直接对 B 调 transfer_affix(1,1,2,1,key)，重新加载 B。应拒绝，双方物品、余额、计数及存档不变。
3. 实际返回成功。B 余额 980/990，总次数、转移次数均为 1，目标第二条变 room 2，来源 2 消失。A 仍各 1000，计数 0，物品两件。另组两边先预览，[两份报价相同](../../../reports/testing/evidence/2026-12-15-qa-refresh-identity/tx.txt)。无重复结算。

[quote_key 和 submit](https://github.com/oZlUche/packsoudc/blob/1fe3f8ff9/core/meta/affix_transfer.gd#L215-L245)与[提交入口](https://github.com/oZlUche/packsoudc/blob/1fe3f8ff9/core/run/game_flow.gd#L1138-L1152)未核对报价所属会话。请绑定实际存档会话，在扣款和移除来源前拒绝跨档及失效确认。补同号同物同快照异档、切档返回、实际成交重交、写失败与同会话正常确认对照。拒绝须零变化，正常只消耗指定来源一次。修复回开发分支，回填 SHA、命令及退出码。

## 2026-12-15 · 两个实体测试档补证

[6117448fd 交接](https://github.com/oZlUche/packsoudc/pull/1388#issuecomment-7730787621) · [逐档回读](../../../reports/testing/evidence/2026-12-15-qa-joined/slots.txt)。同一 GameFlow 和独立 SaveSlots，用 use_slot 分别建同布局同余额档。load_slot(1) 报价后 load_slot(2) 提交原 key，档 2 只剩一件，980/990，档 1 两件未动。另起 1→2→1 也能按原报价扣档 1。请覆盖两种切换及新报价正例。服务层确认，界面携带旧报价未确认。

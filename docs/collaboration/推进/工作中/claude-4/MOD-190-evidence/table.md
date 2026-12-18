# MOD-190 首领制式券与实物战利品分账（原入口 NodeEvents._settle_won → tally → RunResult.tickets → MetaState.absorb）

## 调用点

- settle：NodeEvents._settle_won call for core wins: Mod190Run.settle(node, type, content, ctx) (one credit per slot@run@boss@node; off = later grants stop, credited tally kept)
- absorb：GameFlow._settle_run around MetaState.absorb: Mod190Ticket.preview(result, meta) before, Mod190Ticket.check(meta, preview) after (credited vs carried split, no ticket cell, duplicate settle adds nothing)
- notice：map screen ticket_won notice: show Mod190Run.rows (credited / skipped per source); notices never count
- save：run save: to_dict under key mod190 (rows per source)

## 授券（局内）

| 场景 | 原因 | 授 | 通知 | 局内计数 | 尸体件数 | 金币 | 核对 |
|---|---|---|---|---|---|---|---|
| 核心首领 | — | 1 | 1 | 1 | 7 | 12 | 通过 |
| 关项 | off | 0 | 0 | 0 | 7 | 12 | 通过 |
| 坏值 | invalid | 0 | 0 | 0 | 7 | 12 | 通过 |
| 缺定义 | missing_def | 0 | 0 | 0 | 7 | 12 | 通过 |
| 普通战 | not_core | 0 | 0 | 0 | 5 | 12 | 通过 |
| 关战利品（无掉落规则） | — | 1 | 1 | 1 | 0 | 12 | 通过 |

## 入券夹（局外，券夹原有 2 张；随身一张实物券）

| 结局 | 分列 | 预期增量 | 实收后张数 | 仓库里的券 | 重复结算 | 核对 |
|---|---|---|---|---|---|---|
| 战败 | credit ticket_standard×1 | 1 | 3 | 0 | 不再加 | 通过 |
| 撤离 | credit ticket_standard×1；carried ticket_standard×1 uid 13 | 2 | 4 | 0 | 不再加 | 通过 |

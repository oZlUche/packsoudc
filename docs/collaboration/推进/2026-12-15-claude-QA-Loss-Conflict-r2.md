# QA-Loss-Conflict r2 · 合法遗失混入归属不明时不再覆盖同图旧包（修复线）

记录 [QA-Loss-Conflict](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Loss-Conflict.md) r2 · 候选 `collab/p06-3-map-parcels-r2` `94b846a8d`（代码 `d0d26b5ef`）· 修复分支 `fix/QA-Loss-Conflict-r2` → `collab/p06-3-map-parcels-r2`。与 [QA-Recovery-Switch r2](https://github.com/oZlUche/packsoudc/pull/1475) 改同一文件的不同函数，两个分支试合并无冲突。

## 原因（静态核对属实，单测复现）

- `plan` 里同一编号第一次入 `entries`，第二次入 `held`，`routes` 按编号被后一条改写。
- `commit` 只要 `entries` 非空就替换同图旧包，`held` 另记暂缓。合法遗失混进不明项时，旧包被覆盖。
- 明细读 `routes`。同一件列两次时，明细显示「待核实」，实际却有一份入了包。

## 改了什么（`core/run/p06/map_parcels.gd`）

- `plan` 末尾：既有能入包的，又有暂缓或去向认不出的，调 `_hold_all`。
  - 能入包的那几件改成暂缓，原因新增 `HELD_MIXED = "mixed"`，`entries` 清空。
  - `routes` 里入包的去向同步改成暂缓，明细就把它们列进已有的「去向待核实」组，不加新文字。
  - 于是 `commit` 走暂缓分支：同图旧包原样、不清不换，这一笔原样记一条 `parcel_holds`，不能开。暂缓区本来就计入独一占用，不会出现两处能领的同一件。
- `commit`：同图同事件已有暂缓记录时返回 `DONE_DUPLICATE`，不再记一份。暂缓记录多存 `started` / `at`，方便日后核账。
- 读档：暂缓记录里认得出的那几件走一遍 `ItemInstance.from_dict`，把 JSON 读回的 `0.0` 还原成 `0`。之前这部分会让存档第二次写出时字节不同。
- 纯合法（替换）、纯不明（暂缓）、纯空（清包）的行为不变。

## 测试

新套件 `tests/run/test_qa_loss_conflict_r2.gd`，共 50 项。A、B 都先有旧包。

| 组 | 内容 |
|---|---|
| `run_mixed` | A 一件合法遗失，分别混入同一件列两次、独有别处已有、去向认不出三种情况。逐种检查：`entries` 为空、合法那件去向暂缓、提交结果 `DONE_HELD`；A、B 旧包原样；合法那件可领 0 份、暂缓区 1 份；明细没有「遗失」行，那件列在「去向待核实」；同事件再提交为 `DONE_DUPLICATE`；包、暂缓、历史存读逐字节，重读后重算再提交仍为 `DONE_DUPLICATE`，旧包原样 |
| `run_controls` | 纯空清 A 包、纯不明暂缓且 A 包原样、纯合法替换且可领一份并在明细列为遗失，三种情况下 B 都不变 |

一线测试里有两条断言是按旧的混合行为写的，已改为整笔暂缓：
- `test_p06_map_parcels.run_rules`：「同一件列两次」从 [1 入包, 1 暂缓] 改为 [0, 2]。
- `test_p06_parcel_ledger.run_unverified`：独一冲突时另一件从「遗失」改为「待核实」。

| 命令 | 结果 |
|---|---|
| 导入 / `tools/check_scripts.gd` | 退出 0 / 1366 个脚本无解析错误 |
| `-- test_qa_loss_conflict_r2` | 50 通过 |
| 变异：去掉整笔暂缓、暂缓去重和读档还原 | 26 项失败，见 [mutation_no_hold.txt](evidence/2026-12-15-qa-loss-conflict-r2/mutation_no_hold.txt) |
| `-- test_p06`（5 个套件）/ `test_p06_parcel_ledger` | 341 / 28 通过 |
| `tools/warnings.sh` | 除 bake.gd 旧 3 条外 0 条 |

## 留给主 Codex 与排查线

- 记录写了「核清后至多提交一次」，但 r2 里还没有核清暂缓、再入包的入口，暂缓记录会一直留着，既不能开，也不挡新包。核清由谁触发、按什么依据、核清后合法几件怎么入包，请主 Codex 定。这一笔的事件、地图、时间和全部实物都已存在暂缓记录里，只能提交一次的防线是 `commit` 里的同事件去重。
- 现在暂缓期间同图旧包原样留着，玩家仍可去开。之后同图若有新的合法战败，照常替换旧包，暂缓记录不受影响。这是否符合预期，请一并确认。
- 未测：自然局里制造混合冲突（需要异常数据）、结算页实机截图，由排查线补验。

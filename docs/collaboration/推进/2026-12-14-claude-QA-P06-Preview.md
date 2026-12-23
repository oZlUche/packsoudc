# QA-P06-Preview 返修 · Claude

2026-12-14 · [检验单](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-P06-Preview.md) · 分支 `collab/p06-protection`（[#1343](https://github.com/oZlUche/packsoudc/pull/1343)，原型，勿合并）· 父版 `4d196d374` · 代码提交 `4f5ec7188` · **待排查 Codex 按新 SHA 定向复测**

## 1. 零保护对照

- 原来那组 `bare` 保留，改名「仅托付」（`test_p06_preview.run_demo` 的断言说明、演示图 `p06_preview_entrust_only.png`）。
- 新增 `run_zero_protection`：`_stage(s, false)` 从交出前的同一组物品起步：匣、甲乙在匣里、丙在棋盘上，不托付、不开匣、不设候选。预览没有任何已保住或可追索的项，也没有匣、遗失行囊和模拟输入；甲乙丙和匣都是「已损失 · 没有保护」，逐件数量守恒。每一行都按编号对照 `RunResult.estimate` 的真实去向（损失的那些在真实结算里也是 `lost`）。然后真的战败，执行 `settle` 和 `absorb`，局外一件都没有多。
- 演示增加 `zero` 组：`preview.json` 的 `previews.zero` + `zero_real_destinations`（逐编号的真实去向），原始存档 `zero_save.json`，图 `p06_preview_zero.png`。种子 1 实测：10 件全部损失，真实结算 10 件全部 `lost`。

## 2. 归属与冲突

- **同编号冲突**：`SettlePreview._duplicate_uid` 在原局里查同一编号是否出现在多处（棋盘、地面、托付、节点寄存、开着的店的货架）。出现就把 `error` 写成 `duplicate_uid:<编号>`，`rows` 为空，`box` 和 `lost_bag` 都是 -1，不生成任何可领的结果。以前是按编号写进 `rows` 再遍历全部输出，同编号会被覆盖成两行一样的数据，从而把冲突藏起来。
- **待售**：放上商人秤、还没成交的自有物品，原来完全不在清单里（副本不带店）。现在从原局读出来，列为「不结算 · 待售，还没成交」，计入件数，但不会被保住，也不会被追索。
- 新用例 `run_shop_ownership`：未付的包里装着自有纱布（包不结算，纱布按自有物判）；自有包里装着未付的铁矿石（矿石不结算，包按自有物判）；未付的一摞 5 枚（不结算，按件数记 5）；待售的长剑；每个编号只出现一行；付款成交后这几件改按自有物判；撤桌、存档、读档后再预览，没有冲突，撤回的未付货不在玩家这边。
- 新用例 `run_duplicate_uid`：同编号同时在棋盘和地上 → 报错、无行；去掉双持后恢复正常；商人货架和玩家棋盘有同一编号（QA-Shop-Bag 那种坏档）→ 报错、无行。
- 商店修复本身（QA-Shop-*）不在这里接管，见 #1340 / #1341 / #1345。

## 3. 旧记录

- `old_record.state == "pending"`（上一份还没领）时保留旧记录，这一次不生成第二份，并在 `sim` 里写明。`retrieved`（已经取回）时照旧按现在拿着的东西重新判定。新用例 `run_old_record_pending` 覆盖这两种情况。正式的「只能有一份」约束按 P06-3 验收。
- 仓库和待置入区同时满时的丢弃分支，按 C10 留存待核，这次没有复现，也没有改动。

## 自测

| 命令 | 结果 |
|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- /test_p06_preview` | 107 项全过（原 31 项） |
| `xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p06/preview_demo.gd -- <证据目录>` | EXIT 0，`unchanged=true`，输出 7 个文件，见下 |
| `bash tools/test.sh --full` | 61692 项断言 / 449 套件全过，SCRIPT ERROR 0，非预期 ERROR 0，EXIT 0 |
| `bash tools/warnings.sh` | 共 0 条，EXIT 0 |

证据：[`docs/reports/testing/evidence/2026-12-14-p06-0-qa/`](../../reports/testing/evidence/2026-12-14-p06-0-qa/)，包括 preview.json、zero_save.json 和 6 张图。原证据目录 `2026-12-14-p06-0/` 没有改动。

## 未测

- 仓库和待置入区双满、旧档、写入恢复：仍按 C10 待核。
- 真人和实机：待统一验证。

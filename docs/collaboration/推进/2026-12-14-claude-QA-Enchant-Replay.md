# QA-Enchant-Replay 修复 · Claude

2026-12-14 · [检验单](../qa/未解决区/QA-Enchant-Replay.md) · 分支 `fix/QA-Enchant-Replay`（从 main `cfa58f209` 切出，PR 回 main）· 代码提交 `de37b458c` · [PR #1351](https://github.com/oZlUche/packsoudc/pull/1351) · **待排查 Codex 复测**

## 原因

`InventoryService.enchant` 给了来源容器 `token_from` 时，只在来源里还有这枚铸牌时才摘掉它，来源里没有也照样写武器。于是第一次附魔把铸牌摘掉之后，拿同一个引用再提交一次，第二把武器也会被附魔。

## 改了什么

- `core/inventory/inventory_service.gd`：`token_from` 不为空时，必须满足两点才写武器：`token_from.get_item(uid)` 就是这个实例，并且 `remove` 成功。否则返回 false，来源和目标都不变。这一检查覆盖了已消耗后重复提交、错源、同编号的另一件实例三种情况。
- `token_from` 为空（拖拽手持，铸牌已经离开容器）的语义保持不变。商店两个方向的拦截在 `InventoryPanel` 和 `DragLayer` 里（#1345），这次没有改动，也没有给没有交易上下文的通用容器假定归属。

## 自测

| 命令 | 结果 |
|---|---|
| `-- /test_qa_enchant_replay`（修复后） | 26 项全过 |
| 同上，`core/` 退回 main | 8 项失败：重复提交、错源、同编号实例、从地上重复提交都附魔成功，能复现 |
| `-- /test_forge_175`（原附魔用例） | 131 项全过 |
| `bash tools/test.sh --full` | 59872 项断言 / 438 套件全过，SCRIPT ERROR 0；脚本 EXIT 1 只因静态警告门 |
| `bash tools/warnings.sh` | 共 3 条，全在 main 已有的 `tools/field_kit/bake.gd`（[#1346](https://github.com/oZlUche/packsoudc/pull/1346) 修），本修复新增 0 条 |

新套件 `tests/run/test_qa_enchant_replay.gd`：

- 棋盘作来源，附魔一次后用同一引用给第二把匕首再提交：拒绝，第二把不变，铸牌也没被放回来。
- 错源：铸牌其实在另一个容器，却说来源是棋盘：拒绝。同编号的另一件实例：拒绝。两边都不动，换成正确来源后附魔一次。
- 地上（ItemStash）作来源：生效一次，再提交拒绝。
- 反例：来源为空（手持）照旧能附魔。

## 未测

- 检验单里的变体 4（先卖给商人、取回未付，再直接调用两次）：服务层的重复提交已经被拦住；未付归属的拦截在 #1345 的界面层，这次没有改服务层的归属判断（检验单要求不给通用容器假定归属）。
- 存盘、读档、重访：拒绝发生在提交那一刻，不会产生需要撤回的状态。
- 真人和实机：待统一验证。

# QA-Transfer-Preview 修复简报（fix-01）

2026-12-16 · [QA-Transfer-Preview](../qa/未解决区/QA-Transfer-Preview.md)（P3，英文大号转移预览键下沿裁字）· [认领记录](../qa/工作中/fix-01/QA-Transfer-Preview-r1.md)

- 分支 `fix/QA-Transfer-Preview`，基于 P05-7 候选头 `97235f879`（被测代码 `a6bc6caf0`），PR 目标 `fix/p05-7-final-r1`，**勿合并**。
- 修复代码 `9f9d5dcab`。
- **已并入候选（12-16）**：Codex [采用 A](../qa/未解决区/QA-Transfer-Preview.md#preview-choice)。候选分支上 `c0d4e5ade`（摘自 `9f9d5dcab`）+ `5df5a7d79`（只定位一次，见 §7），和 [B9 修订](2026-12-16-claude-P05-7-B9.md) 一起成为新候选被测代码 `50e48a7f6`（`5df5a7d79` 加新套件 `.uid`）。#1650 不再追加提交，可以关闭。

## 1 原因

- 转移纸最终确认阶段早就有「键下垫 6 像素 + 排版稳定后把键滚进可视区」（`_keys_row` + `_reveal_keys`，由 resized / 滚动范围 changed 信号触发）。
- 预览阶段（选完来源、还没点「查看费用」）没走这套：`_keys_row` 只在最终确认时赋值，垫子也只在最终确认时加；`rebuild()` 又把滚动归零。
- 结果：右栏的「词条变化 / 条件 / 来源 / 两键」比视口高时，键就压在视口下沿外。英文大号字 1600×1000 正好超出：视口底 894.59，键顶 852.86、键底 926.86，约 32 像素在外，与 QA 实测一致。其他五档（中文三档、英文小中）放得下，不滚。

## 2 修法（`ui/game/transfer_box.gd`）

- 预览与最终确认共用同一行键 `_keys_row` 和键下 6 像素垫子 `_keys_pad`。
- `_reveal_keys()` 按垫子（没有就按键行）在内容里的实际位置算滚动量，夹在 0 到最大值之间；放得下就停在顶上不动。
- 不再「直接滚到底」：预览时键在右栏，左栏（候选词条列表）可能比右栏高，滚到底会越过键。
- 报价、成交、费用、文字都没动。

## 3 自测

| 项目 | 结果 |
|---|---|
| `test_p05_transfer_ui` 新增：中英 × 小中大六档，预览时来源行、「查看费用」、「取消」都在视口内 | 修后 237 项通过 |
| 同一用例跑在旧 `transfer_box.gd` 上 | 2 / 237 失败，正是英文大号预览的两键（[tests.txt](evidence/2026-12-16-qa-transfer-preview/tests.txt)） |
| 相邻 8 套件 `p05_transfer p05_refresh_ui p05_fill_ui p05_rollback smithy` | 927 项通过，SCRIPT ERROR 0 |
| 静态告警 | 1426 个脚本，0 条 |

## 4 截图（`tools/p05/transfer_shot.gd`，Xvfb + OpenGL3，1600×1000）

- 截图工具在每张图后打印 `KEYS <键> view_bottom key_top key_bottom inside scroll`，六档全部 `inside=true`：[keys_after.txt](evidence/2026-12-16-qa-transfer-preview/keys_after.txt)。
- 预览滚动：只有英文大号滚 44 像素（键 808.86–882.86，视口底 894.59）；其余五档 0。最终确认阶段的滚动与修前相同（英文大号仍 201）。
- 英文大号预览修前 / 修后：[before](evidence/2026-12-16-qa-transfer-preview/before_en_large_preview.jpg)、[after](evidence/2026-12-16-qa-transfer-preview/after_en_large_preview.jpg)。六档预览与最终确认缩图：`evidence/2026-12-16-qa-transfer-preview/<zh|en>_<small|medium|large>_<3_preview|4_review>.jpg`。

## 5 请 Codex 定（取舍，不是缺陷）

英文大号时，右栏「词条变化 + 条件 + 来源 + 两键」共约 317 像素，视口只有约 293 像素，放不全。现在的修法优先露出两键和来源行，代价是右栏第一行「Affix 2: Edge: Block +1 → Room: Block +2」上半截和左栏标题「Kite Shield [Kept]」滚出顶边（只剩「+2」），玩家可以往上滚看。可选：

- **A（现状，推荐）**：两键与来源可见，变化行可往上滚。改动最小，其他五档不受影响。
- **B**：预览时压缩右栏，例如把「整件放进同一背包、至少空 2 格」条件行挪到「查看费用」之后的最终确认里，或在大号字下缩短。要改排版或文案，所以不自己定。
- **C**：放宽转移纸高度（铁匠页下方还有空间）。影响整页布局，几个加工页一起动。

## 6 并入候选的计划（已执行，见 §7）

主线裁定 B9 后，在 `fix/p05-7-final-r1` 上先修 B9，再摘入本修复，跑一次全量，换一次候选 SHA，更新 #1601 与 P05-7 简报。若 Codex 选 B 或 C，按裁定在本分支续改。

## 7 Codex 采用 A 之后（`5df5a7d79`）

裁定要求「进预览时只定位一次，不能反复抢回滚动位置」。原修法只在排版变化（内容 resized、滚动范围 changed）时滚，玩家滚动不会触发；但之后若再来一次排版变化，会把玩家往上滚的位置抢回去。补一条判断：

- `value_changed` 里分辨三种来源：自己设的（`_setting`）、排版收缩把位置夹到底的（等于夹过的目标值）、玩家滚的（其余）。
- 玩家滚过后，排版信号不再滚动；换一页（`rebuild`，进最终确认、改选、取消）才重新定位一次。最终确认阶段沿用同一套。
- 用例：英文大号预览自动滚过之后，滚到顶，再发一次 resized 和 changed，等排版收敛，仍停在顶上；另查至少一档真的滚过（英文大号）。`test_p05_transfer_ui` 239 项通过；去掉这条判断，该项失败（1 / 239）。明细见 [B9 证据](evidence/2026-12-16-p05-7-b9/tests.txt)。
- 截图工具和六档截图不变（自动定位的结果没变）。


# QA-Star-Reroll · L2-07 改星演练窗键盘焦点（修复线）

- 记录：[QA-Star-Reroll](../qa/未解决区/QA-Star-Reroll.md) 的「L2-07 演练键盘焦点」（作者报告石签没有键盘焦点圈）。
- 分支：`fix/QA-Star-Reroll-Focus`，从 `collab/p07-l2-07-star-reroll-r1` 的 `3f210f26f` 切出，PR 回该分支（不合并）。
- 可测：`e80145177`。
- 证据：[evidence/2026-12-16-qa-star-reroll-focus/](evidence/2026-12-16-qa-star-reroll-focus/)。

## 原因

石片签 `StoneChip` 默认不拿键盘焦点（`FOCUS_NONE`，焦点样式为空），全游戏一样。改星演练窗的签都是石片签，所以 Tab 走不进签里，也没有焦点圈。窗里 `_refresh` 已经写了「重建后焦点留在同一个签」，但签拿不到焦点，这段一直没起作用。已选（深石浅字）和悬停（悬停石片）本来就分得开，缺的只是焦点。

## 改动

1. `ui/widgets/stone_chip.gd` 加 `focus_ring(ring)`：某个窗口要键盘焦点时才开，开了签能拿焦点，拿着时沿边画一道 `ring` 色的框。默认关，别处的石片签不变。这段与 #1558、#1571、#1574、#1577 是同一段代码。
2. `P07StarRerollWindow._chip` 给每个签开金框（`GOLD`）。已选 = 深石浅字，悬停 = 悬停石片，焦点 = 金框，三者能叠加，也分得开。移焦点只是移焦点，按下（回车或鼠标）才选。
3. 重放工具 `_press` 先 `grab_focus` 再按，和用键盘按一样，截图里能看到焦点框落在哪。步骤和判定不变。

## 测试

**新测 `tests/ui/test_qa_star_reroll_focus_ui.gd`（37 条，中英 × 小大号）**：

- 别处新做的石片签不拿焦点、没有框。
- 窗里所有签（样图、质变位、能改的点、走一步、下一章）都能拿焦点、开了框。
- 点 1 号：1 号已选、浅字，5 号没选。
- 焦点放到 5 号，再按三次 Tab：目标、样图、剩余次数、演练状态都不变，1 号仍是已选。
- 在 5 号上按回车：选中 5 号，列表重建，焦点还在 5 号签上，1 号不再是已选，不扣次。
- 在「仅战斗」样图签上按回车：换样图，焦点留在这个样图签上。

| 情况 | 结果 |
|---|---|
| 新测 | 37 全过 |
| star_reroll（4 个套件） | 999 全过 |
| stone_chip | 52 全过 |
| `check_scripts` | EXIT 0（[suites.txt](evidence/2026-12-16-qa-star-reroll-focus/suites.txt)） |
| 告警 | 只有 bake.gd 3 条基线（[warnings.txt](evidence/2026-12-16-qa-star-reroll-focus/warnings.txt)） |
| 重放 `--replay` | 中英 × 小中大六组，24 步 0 不符 |

截图：中英 × 大小号各取 5 步，共 20 张，960 宽。`*_02_look_1`、`*_05_look_5` 里点过的那个点是深石浅字，外加金框（焦点）；没选的签是浅石。

变异（每个只改一处，跑完还原，[mutations.txt](evidence/2026-12-16-qa-star-reroll-focus/mutations.txt)）：

| 变异 | 改了什么 | 失败 |
|---|---|---|
| no_ring | 签不开焦点框（= 本单之前） | 20 / 37 |
| no_focus_keep | 重建后不放回焦点 | 8 / 37 |

## 说明

- 测试里「按 Tab」用 `find_next_valid_focus` 移焦点，「按回车」按下拿着焦点的那个键。这套 frame 测试里窗口的变换是退化的，直接推键盘事件会报 `det == 0`，所以不用推事件的写法。
- 这条分支不带 #1588 的重放报错检查，两单各自独立。

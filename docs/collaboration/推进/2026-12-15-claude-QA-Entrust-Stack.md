# QA-Entrust-Stack · 托付屏里交出去的那摞不再和别的叠（修复线）

- 来源：[#1503 检验线留言](https://github.com/oZlUche/packsoudc/pull/1503#issuecomment-7752502417)，在 `65d63a944` 复现。
- 分支：`fix/QA-Entrust-Stack`，从 `main`（`523f707e8`）切出。缺陷来自 287 托付和大地结晶叠摞，main 上同样存在，所以从 main 修。PR 进 main。
- 代码 + 测试：`b07f06e1b`。证据：[evidence/2026-12-15-qa-entrust-stack/](evidence/2026-12-15-qa-entrust-stack/)。

## 原因

托付格子里「交出去」按每件的编号记（`SafeModule.sealed`）。大地结晶拖到同种一摞上时，走的是棋盘那边的合成搭档 `fuse_partner` → `ItemStack.merge`：被拖的那摞从格子里拿走，个数加到压住的那摞上，只留后者的编号。所以：

- 交出去的 5 压到没交的 3 上，得到一摞没交的 8，可以全部取回；
- 反过来压，没交的 3 跟着变成交出去的 8，没确认就锁死了。

托付屏的落点过滤只拦「交出去的拿出格子」，没有拦合堆。地上那条合堆路连落点过滤都不经过。

## 改动

`ui/game/safe_screen.gd`：挂上背包后，给 `_drag.fuse_partner` 包一层，任一边已交出就不算搭档。

- 格子里两个方向都拦，地上那条路也拦，拿起时也不标小锤。
- 拖上去改按普通挪位处理。
- 没交的两摞之间照常叠。

不改叠摞规则（`ItemStack`），不改托付规则，也不加给玩家的文字。

## 新测 `tests/ui/test_qa_entrust_stack.gd`（25 项）

用真实托付屏、真实 DragLayer 落点：

1. 第一回托 5 颗，关上（交出）。回来再托 3 颗，不确认。
2. 两边互不当搭档。
3. 5 压 3：格子里还是 5（交出）+ 3（没交）。
4. 3 压 5：同样。
5. 交出去的照旧拿不回。
6. 地上同种 2 颗不当交出那摞的搭档。
7. 对照：没交的 2 叠到没交的 3 上，得到 5，还能取回。
8. 关上后交出去的只有原来那 5 颗。

## 结果

| 版本 | 新套件 | 相关套件 |
|---|---|---|
| main `523f707e8`，不带修复 | 7/25 失败（5 压 3 合成没交的 8、反向锁成 8 等，见 [before_no_fix.txt](evidence/2026-12-15-qa-entrust-stack/before_no_fix.txt)） | — |
| `b07f06e1b` | 25 通过 | test_safe 69、test_god_earth 126、test_fusion（4 套件）132 通过 |
| `65d63a944`，不带修复 | 7/25 失败 | — |
| `65d63a944` + 同一提交（cherry-pick 无冲突） | 25 通过 | test_p06_entrust（2 套件）149、test_safe 69 通过 |

`tools/check_scripts.gd` 无解析错误。`tools/warnings.sh` 0 条。字表无缺字。

## 未做（待统一验证）

- 没跑全量。
- 已经叠坏的旧档不修，检验线也没发现数量复制。
- P06 那条线要把这个提交带进最终候选（一线合流时并入，或在整合分支上 cherry-pick）。

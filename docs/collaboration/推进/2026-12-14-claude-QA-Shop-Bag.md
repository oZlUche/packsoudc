# QA-Shop-Bag 修复 · Claude

2026-12-14 · [缺陷记录](../qa/未解决区/QA-Shop-Bag.md) · 分支 `fix/QA-Shop-Bag`（从 main `e0289aff9` 切出，已并入最新 main，PR 回 main）· 代码提交 `d28401ca9` · **待排查 Codex 复测**

## 原因

`GridInventory.remove` 拒绝摘下非空的包（返回 null）。`ShopSession.cancel_table` 不看返回值，照样把同一个对象摆上商人棋盘，于是玩家棋盘和商人棋盘同时持有同一 UID。存档前会调整桌撤单，所以这个状态会写进存档。单件撤回（`ShopScreen.withdraw`）能发现失败，但撤不回。

## 改了什么

- `core/run/shop_session.gd`：新增 `take_back(uid)`。拿着没付的那件，如果是装着东西（或有东西跨在上面）的包，就用 `detach_bag` 摘下，内容物和跨着的东西回到玩家这边：棋盘放得下就放回棋盘，放不下就落到地上，然后交回包。摘不下就返回 null，什么都不动。整桌撤单改用它；第一段归还你上秤物品的循环也改成看 `remove` 的返回值。
- `ui/game/shop_screen.gd`：单件撤回改用 `take_back`。
- 正常成交、空包撤回、估价都不变。已经被污染的旧存档怎么处置（删物或补偿），留给主会话裁决，本次未处理。

## 自测

| 命令 | 结果 |
|---|---|
| `--script res://tests/run_tests.gd -- /test_qa_shop_bag`（修复后） | 70 项全过 |
| 同上，`ui/`、`core/` 退回 main | 9 项失败：两边都有药草囊、单撤失败、读档后玩家仍有药草囊，能复现原缺陷 |
| `bash tools/test.sh --full` | 59916 项断言 / 438 套件全过，SCRIPT ERROR 0，非预期 ERROR 0 |
| `bash tools/warnings.sh` | 共 3 条，全在 main 已有的 `tools/field_kit/bake.gd`，本修复新增 0 条 |

新套件 `tests/ui/test_qa_shop_bag.gd`：在货架摆一只药草囊（商人的），拿过来不付，往里装一卷纱布，然后分别做：

- 直接整桌撤单 + 存档 + 读档：包只在商人那边，纱布留在玩家这边，钱和钱袋不变，桌面清空。
- 单件撤回：成功，然后离店，再存读。
- 自己棋盘塞满后离店：纱布落到地上，包回商人，UID 唯一。
- 反例：空包拿来再撤回；装了纱布后正常成交只扣一次包价，包和纱布都归玩家，离店不再扣钱。

## 未测

- 跨包物：纱布只占 1 格，没构造出跨在包上的物品。代码已经走 `detach_bag` 的跨包分支，但没有专门的断言。
- 地图上实际走 17 → 6 → 17 重访：用的是同一 GameFlow 存档后继续游戏。
- 真人和实机：待统一验证。

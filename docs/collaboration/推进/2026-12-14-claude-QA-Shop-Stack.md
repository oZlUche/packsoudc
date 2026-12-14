# QA-Shop-Stack 修复 · Claude

2026-12-14 · [缺陷记录](../qa/未解决区/QA-Shop-Stack.md) · 分支 `fix/QA-Shop-Stack`（从 main `e0289aff9` 切出，PR 回 main）· 代码提交 `9cf7c2ef3` · **待排查 Codex 复测**

## 原因

商店给背包面板挂了「没成交的不许拿去合成」过滤（`ShopScreen._allow_craft`），但 `InventoryPanel._fuse_partner` 遇到同种可叠的两摞时在过滤之前就返回 true，松手回调直接 `ItemStack.merge`。源那摞的 UID 被并掉，撤桌找不回来：正向白拿回已卖数量，反向玩家那摞被商人那摞吞掉。

## 改了什么

- `ui/game/inventory_panel.gd`：同种叠堆也要两件都过 `fuse_filter`；松手合堆前再核一次，不过就说一句不叠。新增 `_stack_veto`（同种能叠但有一摞没成交 → 返回原因）挂到拖拽层。
- `ui/inventory/drag_layer.gd`：新可选钩子 `fuse_veto`。压在正好一件上且被否决：预览标红、松手弹回原处并 `fuse_refused` 说出来，**不顶替也不合**。其他屏没挂钩子，行为不变。
- `ui/game/shop_screen.gd`：`_allow_craft` 的「没成交」再加上 `pending(uid)`（拿着没付的、放上秤的），覆盖已拖进自己背包或地上的未付货。
- `core/text/ui_text.gd`：新句 `shop.no_stack`「没成交的不能叠在一起，先成交或拿回来」。
- 估价逻辑未动（P05 整摞计价在 #1316，本修复只改归属判断）。

## 自测

环境：云端 Godot 4.7.1 无头，独立 XDG 临时目录。

| 命令 | 结果 |
|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- /test_qa_shop_stack`（修复后） | 88 项断言全过，EXIT 0 |
| 同上，把 `ui/`、`core/` 退回 main（只留新套件） | 23 项失败：正向玩家变 7、反向商人变 7、未付在包里也能叠，复现原缺陷 |
| `bash tools/test.sh --full` | 59935 项断言 / 438 套件全过，SCRIPT ERROR 0，非预期 ERROR 0；脚本 EXIT 1 只因静态警告门 |
| `bash tools/warnings.sh` | 共 3 条，全在 `tools/field_kit/bake.gd`（main `c79d2ef63` 引入，与本修复无关，另行处理），本修复新增 0 条 |

新套件 `tests/ui/test_qa_shop_stack.gd` 走真拖拽层（抓起 + 按格中心松手，先断言命中目标棋盘）：

- 正向：卖 5 成交后把商人那摞拖到自己 2 枚上 → 弹回，不挂待成交；离店、存档、读档后玩家 2、商人 5、总数 7，钱包与钱袋只含首笔。
- 反向：自己 2 枚拖到商人那摞上 → 弹回；同样核对离店与存读。
- 未付在包里：拿过来不付，两向互拖都弹回；离店撤单照常退回。
- 反例：自己的两摞照常叠成 7；卖出后原价买回成交，再叠成 9；单价不同不能叠、也不走商店那句；店外无过滤不拦。

## 未测

- 真人鼠标拖放手感、提示文字在各字号下的显示：待统一验证。
- 实机（非云端软件渲染）：待统一验证。
- 重访用的是同一 GameFlow 的存档 → 继续，没有走地图 17 → 6 → 17 的实际路线。

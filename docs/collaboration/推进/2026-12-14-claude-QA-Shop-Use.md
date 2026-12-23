# QA-Shop-Enchant / Eat / Fuse 修复 · Claude

2026-12-14 · [Enchant](../qa/未解决区/QA-Shop-Enchant.md) · [Eat](../qa/未解决区/QA-Shop-Eat.md) · [Fuse](../qa/未解决区/QA-Shop-Fuse.md) · 分支 `fix/QA-Shop-Use`（从 `fix/QA-Shop-Stack` 切出，复用它的拖放拦截，PR 回 main，须在 #1340 之后合并）· 代码提交 `c149dfd9a` · **待排查 Codex 复测**

三单同根，和 QA-Shop-Stack 也同根：店开着时，没成交的东西（商人的货，不论在货架上还是你拿着没付；你放上秤的）在使用类操作里被当成你自己的。界面只拦了一部分，服务层完全没有检查。合在一个分支修，各单分别有用例。

## 改了什么

- `core/run/shop_session.gd`：新增 `unsettled(uid)`，店开着，且这件属于商人（`_owned`）或在货架上时为真；新增静态的 `blocks(run, uid)`，问当前开着的店，没开店时一律不拦。
- **Eat**：`FoodModule.can_eat` 和 `BruteRagePerk.can_eat` 都先问 `blocks`。`eat` 本身会调用 `can_eat`，所以菜单项、旧菜单回调和直接调用都会被拦。被拒时不移除东西、不加效果或计数。
- **Fuse**：`CraftingModule.fuse_items` 检查两件，两种顺序和地上的情况都走这一处。界面上原有的过滤保留。
- **Enchant**：`DragLayer._enchant_target` 遇到持有方否决（`fuse_veto`）时返回 null，交给 `_veto_grid` 处理：压上去标红，松手弹回，提示「没成交的不能拿来用」。`InventoryPanel` 的否决把铸牌压在武器上的情况也包括进来；松手提交（`enchant_drop`）时再核一次，被拒时铸牌不丢、武器不变。`fuse_veto` 和 `fuse_refused` 的挂接挪到了合成模块判断之外，没有合成模块的章节也能拦住附魔。
- `core/text/ui_text.gd`：新增一句 `shop.no_use`。

## 自测

| 命令 | 结果 |
|---|---|
| `-- /test_qa_shop_use`（修复后） | 72 项全过 |
| 同上，只保留 `ShopSession.blocks` 辅助函数，其余代码退回 | 32 / 68 项失败：两个方向都能附魔、未付的口粮能吃、鳗段能吃、未付的材料能合，能复现三单 |
| `bash tools/test.sh --full` | 60008 项断言 / 439 套件全过，SCRIPT ERROR 0，非预期 ERROR 0 |
| `bash tools/warnings.sh` | 共 3 条，全在 main 已有的 `tools/field_kit/bake.gd`（另有修复 PR），本修复新增 0 条 |

套件 `tests/ui/test_qa_shop_use.gd`：

- Enchant：卖掉铸牌后，从货架直接拖到自己的匕首上会弹回；拿到背包不付再拖，也弹回；松手提交那一步也拒绝；原价买回后附魔一次，铸牌只消耗一次。反向：自己的铸牌拖到已卖出的商人匕首上会弹回；拖到上了秤还没卖的自己匕首上，同样弹回；离店后归属正确。
- Eat：口粮卖掉后拿回不付，菜单里没有「吃」，直接调 `eat` 和旧回调都吃不了，效果条数不变；买回后能吃一次。拿着「啖肉吮血」时，未付的鳗段不能吃，生命上限不涨。
- Fuse：纱布卖掉后拿回不付，两种顺序调用 `CraftingModule.fuse` 都不合，什么都不消耗；买回后合成一次，两件各消耗一次。
- 没开店时 `blocks` 一律不拦。

## 未测

- 存档、读档、重访：本修复在操作发生时就拦住，不产生需要撤回的状态；撤单和存读的路线由 Stack 和 Bag 两个套件覆盖。
- 预览后归属改变（Fuse 单提到）：服务层在提交时检查，但没有构造「确认窗开着时归属改变」的界面用例。
- 地上的未付材料直接合成：服务层同一处检查，但没有单独断言。
- 真人和实机：待统一验证。

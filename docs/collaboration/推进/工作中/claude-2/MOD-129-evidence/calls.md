# MOD-129 调用

- 原链路（基线 b964485e8）：`GameFlow.forge` = `Smithy.can_forge` → `picks_ok` → `Smithy.forge` → `_credit_forge(id, made)`（正在做、当前步 goal = `smith_forge`、`pick` = 配方 → `Commissions.credit(meta, d, s, "forge:%d" % made.uid, items)`）→ `save_meta`。
- `Mod129ForgeHost extends Mod05CampHost`：只重写 `forge`，同一流程去掉 `_credit_forge`，记下 `last_made`；其余（开关、资格、补箭等）全沿用。
- `Mod129ForgeCredit.new(host)`：内含 `Mod104ForgeQuote`（宿主为上面这个），预览 / 凭据 / 副本核对全沿用 MOD-104。
- `Mod129ForgeCredit.due(meta, recipe, made_uid)`（静态只读）：与 `_credit_forge` 同一判断，每行 `{id, stage, times（轮次）, key = "forge:<产物 UID>"}`。
- `confirm(ticket, req)`：MOD-104 成交 → 委托开关（`camp.commissions`）开着才按 `due` 调一次 `Commissions.credit`（唯一写点）→ `save_meta`。回执加 `credit`（每行 credit 的结果）、`credit_rows`、`credit_on`、`saved`。
- 同号重发：MOD-104 重放（不重造）；本卡记账没做完就补（来源键去重）、写盘没成就重写。
- 关委托：只锻造不记账，原进度不动；重开后不补算关着时造的那件。
- 记满停在「办成了」（READY），不自动领奖。
- `to_dict / from_dict`：MOD-104 回执 + 本卡记账回执。

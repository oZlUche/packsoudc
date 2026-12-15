# QA-Selector-Blank · P06-3A 定义 ID 校验

**已定向复测通过** · [修复 #1402](https://github.com/oZlUche/packsoudc/pull/1402#issuecomment-7733907744) f263125d3，[独立复测及原组合对照](../../../reports/testing/2026-12-15-qa-overflow.md)。未合入开发分支，以下为历史记录。

沿用检验线 [#1393 原单和复现输入](https://github.com/oZlUche/packsoudc/pull/1393#issuecomment-7732454039)，代码 `c4d7c74c5`。本页只补设计裁决。原单记录纯空格或制表符定义可能入选，未证实正式流程产生此类损失。

**裁决**　行内 `def_id` 和 `eligible_ids` 中的定义 ID 去除两端空白后为空，均按身份缺失处理。无已有行囊时返回 `invalid` 与空实物键，调用者保留原状态。有有效行囊仍优先 `pending`。不修改输入，不把错误名单静默裁成空名单。仅限制异常输入，不影响正常数据接线与 P06-4A。

修复线程和排查 Codex 沿用此编号，分别覆盖只有行异常、只有名单异常、两侧同时异常和已有行囊的优先级。已有交接或修复证据直接回填，勿重复领单。

## 独立复现

普通输入校验问题，待 Claude 修复，与一线开发并行。仅限异常输入，未接入实际结算，不推断玩家会损失装备。collab/p06-3a-selector-r1 基线 bfef81358，实测 c4d7c74c5。[反馈 #1393](https://github.com/oZlUche/packsoudc/pull/1393#issuecomment-7732454039) · [P06-3A 身份缺失规则](../../推进/发布/P06-3A.md)。

1. 调用 P06LossSelector.select_loss，两行的 is_equipment 和 unprotected_loss 均为 true。按 item_key、def_id、value 传入 (key, a, 8) 和 (other, 单个空格, 15)。eligible_ids 为 a 和单个空格，无已有行囊。
2. [实测](../../../reports/testing/evidence/2026-12-15-qa-batch4/select.txt)选出 other，把空格换成制表符仍如此。名单仅含 a 时返回 key。定义改为空字符串会返回 invalid。预期纯空白与缺失同样拒绝，返回 invalid 和空键，上游保留原状。
3. [_valid](https://github.com/oZlUche/packsoudc/blob/c4d7c74c5/core/run/p06_loss_selector.gd#L59-L76)对实物键剔除了空白，对定义和名单仅判空串。请分别覆盖行内纯空白、名单纯空白、二者同时存在。保留已有行囊优先、输入只读和同名不同实物的行为。无需引入真实物品库。[运行方法](../../../reports/testing/2026-12-15-qa-batch4.md)。修复 PR、SHA、复测待回填。

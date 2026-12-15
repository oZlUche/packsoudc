# QA-Transfer-Data · 非法旧值或超容量重复结果仍消耗整件来源

**已定向复测通过** · [#1388 · 4f5caab9f](https://github.com/oZlUche/packsoudc/pull/1388#issuecomment-7735549474)，[实测及限制](../../../reports/testing/2026-12-15-qa-entrust-fix.md)。仅限修复分支，以下为原单。

待 Claude 修复线程认领，暂停异常数据转移，正常生成路径未确认。[交接 #1388](https://github.com/oZlUche/packsoudc/pull/1388#issuecomment-7730717831) · collab/p05-6-transfer，1fe3f8ff9 到实测 6117448fd 的选位检查未改。[6A 选位和结果](../../推进/P05-6-transfer.md)。

1. 按[双盾输入](../已复测/QA-Transfer-Owner.md)建两件唯一实例，不放副本。old 组仅将鸢盾第二条 edge 实值改 99。third 组从正常档仅在鸢盾末尾追加 flat 1，保留 slots 2。分别存读，选择两件的下标 1 报价、提交、重读。
2. 预期均拒绝，保留原件与来源、余额及计数。[实际日志](../../../reports/testing/evidence/2026-12-15-qa-joined/conflict.txt)两组均成功，来源消失，余额 980/990，两计数各 1。third 仍是 flat、room、flat 三条。对照 new 仅将来源 room 改 99 则拒绝。foreign 的单条附加来源标记行为仅供参考，未单独定性。
3. 请核对 [_slot_why](https://github.com/oZlUche/packsoudc/blob/6117448fd/core/meta/affix_transfer.gd#L181-L206) 的原条取值和完整替换副本。报价和提交均应拒绝非法实值、超容量和重复，包含仅重复或仅超容量的独立反例。正常满槽仍可原位替换一次，不静默修档。[运行方式和范围](../../../reports/testing/2026-12-15-qa-joined.md)，修复 PR、SHA 和复测待回填。

## 2026-12-15 · 72f063ff9 合入 a60b4a2d9 后部分退回

[交接](https://github.com/oZlUche/packsoudc/pull/1388#issuecomment-7732378751) · [原反例](../../../reports/testing/evidence/2026-12-15-qa-batch4/conflict.txt)已拒绝。追加[独立变体](../../../reports/testing/evidence/2026-12-15-qa-batch4/data.txt)，目标仅重复、仅超容量均已拒绝。其余异常各从原双盾单独改一处，选择仍是两侧下标 1，保存再读后报价和提交。

- unknown 将目标第一条 ID 改 unknown，仍保留 unknown 并换入 room。另测 version 或 sver 将目标或来源 v 改 1.5，[读档即为整数 1](../../../reports/testing/evidence/2026-12-15-qa-batch4/version.txt)。ItemInstance._normalize_affixes 在 core/inventory/item_instance.gd:355–368 已做转换，不计为转移直接接受小数。
- svalue 将来源第一条 flat 改 99，sduplicate 改为 room 2，sunknown 改未知 ID，sfull 在两槽来源另加 pct 5。均付 20/10、计数各增一、整件来源消失。上述样本均为异常档预置。
- 请按 6A 校验来源能否整件消耗、目标完整结果，版本兼容性另核。[目标检查](https://github.com/oZlUche/packsoudc/blob/a60b4a2d9/core/meta/affix_transfer.gd#L187-L236)仅核对普通池内数值，[格式检查](https://github.com/oZlUche/packsoudc/blob/a60b4a2d9/core/inventory/item_affixes.gd)将版本转整数。上述未知条及来源异常组应拒绝且磁盘零变化，保留已知合法特殊条的对照，不能简单删除普通池外效果。

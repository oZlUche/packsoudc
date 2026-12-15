# QA-Transfer-Data · 非法旧值或超容量重复结果仍消耗整件来源

待 Claude 修复线程认领，暂停异常数据转移，正常生成路径未确认。[交接 #1388](https://github.com/oZlUche/packsoudc/pull/1388#issuecomment-7730717831) · collab/p05-6-transfer，1fe3f8ff9 到实测 6117448fd 的选位检查未改。[6A 选位和结果](../../推进/P05-6-transfer.md)。

1. 按[双盾输入](QA-Transfer-Owner.md)建两件唯一实例，不放副本。old 组仅将鸢盾第二条 edge 实值改 99。third 组从正常档仅在鸢盾末尾追加 flat 1，保留 slots 2。分别存读，选择两件的下标 1 报价、提交、重读。
2. 预期均拒绝，保留原件与来源、余额及计数。[实际日志](../../../reports/testing/evidence/2026-12-15-qa-joined/conflict.txt)两组均成功，来源消失，余额 980/990，两计数各 1。third 仍是 flat、room、flat 三条。对照 new 仅将来源 room 改 99 则拒绝。foreign 的单条附加来源标记行为仅供参考，未单独定性。
3. 请核对 [_slot_why](https://github.com/oZlUche/packsoudc/blob/6117448fd/core/meta/affix_transfer.gd#L181-L206) 的原条取值和完整替换副本。报价和提交均应拒绝非法实值、超容量和重复，包含仅重复或仅超容量的独立反例。正常满槽仍可原位替换一次，不静默修档。[运行方式和范围](../../../reports/testing/2026-12-15-qa-joined.md)，修复 PR、SHA 和复测待回填。

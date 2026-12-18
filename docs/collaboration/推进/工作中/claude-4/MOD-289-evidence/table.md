# MOD-289 事件奖励冻结、显示和实际定价

free_mode 开局，出生点旁的事件点挂起（原 set_pending 冻结）。演示事件：A 付 med ×1 + 给 med 1 件 + 付 loot ×0.37 + 给 loot 3 件；B 空池；C 付 cheap ×0.0001 + 给 cheap。工具：`tools/mod_289_frozen_rewards.gd`。

| 事件 | 选项 | 键 | 状态 | 冻结件 | 每件定价 | 倍率 | 原始 × 倍率 | 文字里的价 | price_of | 交付 | 实扣 | 对账 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| event_herbalist | 0 | med | frozen | bandage_roll | [12] | 1.0 | 12.0000 | 12 | 12 | bandage_roll | -12 | 无差 |
| t289_multi | 0 | med | frozen | bandage_roll | [12] | 1.0 | 12.0000 | 18 | 12 | bandage_roll,linen_bolt,wool_cloth,wooden_stick | -30 | 无差 |
| t289_multi | 0 | loot | frozen | linen_bolt,wool_cloth,wooden_stick | [15, 24, 10] | 0.37 | 18.1300 | 18 | 18 | bandage_roll,linen_bolt,wool_cloth,wooden_stick | -30 | 无差 |
| t289_multi | 2 | cheap | frozen | ration | [5] | 0.0001 | 0.0005 | 1 | 1 | ration | -1 | 无差 |

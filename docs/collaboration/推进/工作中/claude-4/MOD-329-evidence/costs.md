# MOD-329 侵蚀逐层费用与实际扣款

free_mode 开局 + 只开侵蚀的探针难度（第 1 个行动点起，每 1 个行动点推进一带）。工具：`tools/mod_329_erosion_costs.gd`。

## 实走与原地耗时（原 step_to / MapTravel.wait）

「其他流水」里负数 = 回了（事件给的）。

| 组 · 步 | 行动点 | 侵蚀带 | 逐效果（门 / 请求 / 抗性 → 实扣 / 原因） | 侵蚀流水 | 其他流水 | 实扣 钱 / 体力 | 预览 钱 / 体力 | 核对 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A 掉钱 5+1/层、体力 1+1/层 · 走 1 | 1 | -1 → 0 | 点 2 深 0：money 请求 5 → 5（ok）；vitality 请求 1 → 1（ok） | [["money", 5, "erosion"], ["vitality", 1, "erosion"]] | [["vitality", -1, "event"]] | 5 / 1 | 5 / 1 | 无差 |
| A 掉钱 5+1/层、体力 1+1/层 · 走 2 | 1 | 0 → 1 | 点 1 深 1：money 请求 6 → 6（ok）；vitality 请求 2 → 2（ok） | [["money", 6, "erosion"], ["vitality", 2, "erosion"]] | — | 6 / 2 | 6 / 2 | 无差 |
| A 掉钱 5+1/层、体力 1+1/层 · 走 3 | 1 | 1 → 2 | 点 2 深 2：money 请求 7 → 7（ok）；vitality 请求 3 → 3（ok） | [["money", 7, "erosion"], ["vitality", 3, "erosion"]] | — | 7 / 3 | 7 / 3 | 无差 |
| A 掉钱 5+1/层、体力 1+1/层 · 局终 | | | 体力 0 | | | | | |
| B 同类两次 + 概率 0.5（余额 40） · 走 1 | 1 | -1 → 0 | 点 2 深 0：money 请求 30 → 30（ok）；money 请求 30 → 10（short）；vitality 请求 1 → 1（ok）；vitality 请求 1 → 1（ok）；money[chance_miss] 请求 0 → 0（门外） | [["money", 30, "erosion"], ["money", 10, "erosion"], ["vitality", 1, "erosion"], ["vitality", 1, "erosion"]] | [["vitality", -1, "event"]] | 40 / 2 | 60 / 2 | 无差 |
| B 同类两次 + 概率 0.5（余额 40） · 走 2 | 1 | 0 → 1 | 点 1 深 1：money 请求 30 → 0（broke）；money 请求 30 → 0（broke）；vitality 请求 1 → 1（ok）；vitality 请求 1 → 1（ok）；money[chance_hit] 请求 1 → 0（broke） | [["vitality", 1, "erosion"], ["vitality", 1, "erosion"]] | — | 0 / 2 | 0 / 2 | 无差 |
| B 同类两次 + 概率 0.5（余额 40） · 走 3 | 1 | 1 → 2 | 点 2 深 2：money 请求 30 → 0（broke）；money 请求 30 → 0（broke）；vitality 请求 1 → 1（ok）；vitality 请求 1 → 1（ok）；money[chance_miss] 请求 0 → 0（门外） | [["vitality", 1, "erosion"], ["vitality", 1, "erosion"]] | — | 0 / 2 | 0 / 2 | 无差 |
| B 同类两次 + 概率 0.5（余额 40） · 局终 | | | 体力 0 | | | | | |
| C 抗性 2、体力 1+1/层 · 走 1 | 1 | -1 → 0 | 点 2 深 0：vitality 请求 1 −抗 2 → 0（resisted） | — | — | 0 / 0 | 0 / 0 | 无差 |
| C 抗性 2、体力 1+1/层 · 走 2 | 1 | 0 → 1 | 点 1 深 1：vitality 请求 2 −抗 2 → 0（resisted） | — | — | 0 / 0 | 0 / 0 | 无差 |
| C 抗性 2、体力 1+1/层 · 走 3 | 1 | 1 → 2 | 点 2 深 2：vitality 请求 3 −抗 2 → 1（ok） | [["vitality", 1, "erosion"]] | — | 0 / 1 | 0 / 1 | 无差 |
| C 抗性 2、体力 1+1/层 · 走 4 | 1 | 2 → 3 | 点 1 深 3：vitality 请求 4 −抗 2 → 2（ok） | [["vitality", 2, "erosion"]] | — | 0 / 2 | 0 / 2 | 无差 |
| C 抗性 2、体力 1+1/层 · 走 5 | 1 | 3 → 4 | 点 2 深 4：vitality 请求 5 −抗 2 → 2（short） | [["vitality", 2, "erosion"]] | — | 0 / 2 | 0 / 2 | 无差 |
| C 抗性 2、体力 1+1/层 · 局终 | | | 体力 0 | | | | | |
| D 掉钱 5+1/层、体力 1（连续停留） · 走 1 | 1 | -1 → 0 | 点 2 深 0：money 请求 5 → 5（ok）；vitality 请求 1 → 1（ok） | [["money", 5, "erosion"], ["vitality", 1, "erosion"]] | [["vitality", -1, "event"]] | 5 / 1 | 5 / 1 | 无差 |
| D 掉钱 5+1/层、体力 1（连续停留） · 走 2 | 1 | 0 → 1 | 点 1 深 1：money 请求 6 → 6（ok）；vitality 请求 1 → 1（ok） | [["money", 6, "erosion"], ["vitality", 1, "erosion"]] | — | 6 / 1 | 6 / 1 | 无差 |
| D 掉钱 5+1/层、体力 1（连续停留） · 停 3 | 1 | 1 → 2 | 点 1 深 2：money 请求 7 → 7（ok）；vitality 请求 1 → 1（ok） | [["money", 7, "erosion"], ["vitality", 1, "erosion"]] | — | 7 / 1 | 7 / 1 | 无差 |
| D 掉钱 5+1/层、体力 1（连续停留） · 停 4 | 1 | 2 → 3 | 点 1 深 3：money 请求 8 → 8（ok）；vitality 请求 1 → 1（ok） | [["money", 8, "erosion"], ["vitality", 1, "erosion"]] | — | 8 / 1 | 8 / 1 | 无差 |
| D 掉钱 5+1/层、体力 1（连续停留） · 停 5 | 1 | 3 → 4 | 点 1 深 4：money 请求 9 → 9（ok）；vitality 请求 1 → 1（ok） | [["money", 9, "erosion"], ["vitality", 1, "erosion"]] | — | 9 / 1 | 9 / 1 | 无差 |

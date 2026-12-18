# MOD-319 事件赠物清单与地面实收

free_mode 开局，出生点旁的事件点挂起。工具：`tools/mod_319_event_reward_receipt.gd`。独一物替身：`bengshan`。

| 事件 · 选项 | 后果（条：种类 要 / 抽 / 取 / 截 / 原因） | 原清单 | 预演（入地 / 缺定义 / 独一 / 拒收） | detail.items | item_uids → 入地 id | 核对 |
| --- | --- | --- | --- | --- | --- | --- |
| event_altar · 1 | 1：随机 要1 / 抽1 / 取1 / 截0 | stone_maul | 1 / 0 / 0 / 0 | stone_maul | [4] → stone_maul | 无差 |
| event_cache · 0 | 1：随机 要1 / 抽1 / 取1 / 截0 | steel_twin_blades | 1 / 0 / 0 / 0 | steel_twin_blades | [4] → steel_twin_blades | 无差 |
| t319_mix · 0 | 0：item salve ×2<br>1：随机 要2 / 抽1 / 取1 / 截0 / over_batch<br>2：item t319_nope ×1 / missing_def<br>3：item salve ×0 / zero_count<br>4：随机 要0 / 抽1 / 取0 / 截1 / zero_count<br>5：随机 要99 / 抽1 / 取1 / 截0 / over_batch | salve, salve, stone_maul, wooden_stick | 4 / 0 / 0 / 0 | salve, salve, stone_maul, wooden_stick | [4, 5, 6, 7] → salve, salve, stone_maul, wooden_stick | 无差 |
| t319_uni · 0 | 0：item bengshan ×2<br>1：item salve ×1 | bengshan, bengshan, salve | 2 / 0 / 1 / 0 | bengshan, bengshan, salve | [4, 5] → bengshan, salve | 无差 |
| t319_held · 0 | 0：item bengshan ×1 | bengshan | 0 / 0 / 1 / 0 | bengshan | [] →  | 无差 |
| t319_full · 0 | 0：item salve ×3 | salve, salve, salve | 1 / 0 / 0 / 2 | salve, salve, salve | [4] → salve | 无差 |

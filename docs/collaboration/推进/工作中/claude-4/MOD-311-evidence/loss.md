# MOD-311 事件交物的预告与实际失去的实例

free_mode 开局（皮包 + 短剑 + 小刀），出生点旁的事件点挂起；临时选项的地上另放 salve / dried_herbs / salve。工具：`tools/mod_311_event_item_loss.gd`。

| 事件 · 选项 | 起点种子段 | 挑法 | 处 | 件数 | 候选 | 预告 | 逐轮（uid:id@处） | items_lost | 差 | 下一随机值 | 核对 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| event_altar · 0 | 1 | most | board | 1 | 2 | 2 | 2:shortsword@board | 制式短剑 | 0 | 1945470036 | 无差 |
| event_altar · 0 | 9 | most | board | 1 | 2 | 2 | 2:shortsword@board | 制式短剑 | 0 | 2873020104 | 无差 |
| event_altar · 0 | 17 | most | board | 1 | 2 | 2 | 2:shortsword@board | 制式短剑 | 0 | 936501660 | 无差 |
| event_altar · 1 | 1 | by_id | both | 1 | 2 | 3 | 3:knife@board | 匕首 | 0 | 1945470036 | 无差 |
| event_altar · 1 | 9 | by_id | both | 1 | 2 | 3 | 3:knife@board | 匕首 | 0 | 2873020104 | 无差 |
| event_altar · 1 | 17 | by_id | both | 1 | 2 | 3 | 3:knife@board | 匕首 | 0 | 936501660 | 无差 |
| t311_rand · 0 | 1 | random | both | 2 | 5 | -1 | 3:knife@board 6:salve@ground | 匕首,伤药 | 0 | 1532408607 | 无差 |
| t311_rand · 0 | 9 | random | both | 2 | 5 | -1 | 6:salve@ground 4:salve@ground | 伤药,伤药 | 0 | 1013372591 | 无差 |
| t311_rand · 0 | 17 | random | both | 2 | 5 | -1 | 2:shortsword@board 3:knife@board | 制式短剑,匕首 | 0 | 217701188 | 无差 |
| t311_mix · 0 | 1 | least | both | 3 | 4 | 5 | 5:dried_herbs@ground 3:knife@board 4:salve@ground | 干草药束,匕首,伤药 | 0 | 1945470036 | 无差 |
| t311_mix · 0 | 9 | least | both | 3 | 4 | 5 | 5:dried_herbs@ground 3:knife@board 4:salve@ground | 干草药束,匕首,伤药 | 0 | 2873020104 | 无差 |
| t311_mix · 0 | 17 | least | both | 3 | 4 | 5 | 5:dried_herbs@ground 3:knife@board 4:salve@ground | 干草药束,匕首,伤药 | 0 | 936501660 | 无差 |
| t311_bag · 0 | 1 | by_id | board | 1 | 1 | 1 | 1:bag_leather@board（拒） |  | 1 | 1945470036 | 无差 |
| t311_bag · 0 | 9 | by_id | board | 1 | 1 | 1 | 1:bag_leather@board（拒） |  | 1 | 2873020104 | 无差 |
| t311_bag · 0 | 17 | by_id | board | 1 | 1 | 1 | 1:bag_leather@board（拒） |  | 1 | 936501660 | 无差 |

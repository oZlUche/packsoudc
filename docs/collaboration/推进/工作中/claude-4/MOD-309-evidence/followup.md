# MOD-309 连续事件分支选择和待选状态

free_mode 开局，出生点旁的事件点挂起事件、选第 0 项。演示：t309_a = 给 10 钱 + 随机接续 {b:1, c:2, d:0}；t309_rev 同表、字典插入顺序相反。工具：`tools/mod_309_event_followup.gd`。

| 事件 | 起点种子段 | 排序 | u | 明细目标 | 原 choose 挂起 | 下一随机值 | 前项钱 | 核对 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pantheon_envoy | 1 | — | — | extract_default | extract_default | 1945470036 | 0 | 无差 |
| pantheon_envoy | 9 | — | — | extract_default | extract_default | 2873020104 | 0 | 无差 |
| pantheon_envoy | 17 | — | — | extract_default | extract_default | 936501660 | 0 | 无差 |
| pantheon_envoy | 25 | — | — | extract_default | extract_default | 1859518348 | 0 | 无差 |
| pantheon_envoy | 33 | — | — | extract_default | extract_default | 115123347 | 0 | 无差 |
| t309_a | 1 | t309_b,t309_c,t309_d | 0.4826 | t309_c | t309_c | 1532408607 | 10 | 无差 |
| t309_a | 9 | t309_b,t309_c,t309_d | 0.7058 | t309_c | t309_c | 1013372591 | 10 | 无差 |
| t309_a | 17 | t309_b,t309_c,t309_d | 0.1621 | t309_b | t309_b | 217701188 | 10 | 无差 |
| t309_a | 25 | t309_b,t309_c,t309_d | 0.3257 | t309_b | t309_b | 1502051512 | 10 | 无差 |
| t309_a | 33 | t309_b,t309_c,t309_d | 0.0203 | t309_b | t309_b | 581520431 | 10 | 无差 |
| t309_rev | 1 | t309_b,t309_c,t309_d | 0.4826 | t309_c | t309_c | 1532408607 | 10 | 无差 |
| t309_rev | 9 | t309_b,t309_c,t309_d | 0.7058 | t309_c | t309_c | 1013372591 | 10 | 无差 |
| t309_rev | 17 | t309_b,t309_c,t309_d | 0.1621 | t309_b | t309_b | 217701188 | 10 | 无差 |
| t309_rev | 25 | t309_b,t309_c,t309_d | 0.3257 | t309_b | t309_b | 1502051512 | 10 | 无差 |
| t309_rev | 33 | t309_b,t309_c,t309_d | 0.0203 | t309_b | t309_b | 581520431 | 10 | 无差 |

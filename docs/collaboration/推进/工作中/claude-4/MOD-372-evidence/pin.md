
# MOD-372 诊断包与观看记录逐步

| 步 | 动作 | 结果 | 计数变化 | battles | viewing | pinned |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 写 1（上限 2） | 20261219-000001_mod372_1.diag.tres | {"failures":0,"written":2} | 20261219-000001_mod372_1.diag.tres | 20261219-000001_mod372_1.viewing.json |  |
| 2 | 固定 1 | 同字节 true、读回 true、重跑一致 true | {"failures":0,"written":0} | 20261219-000001_mod372_1.diag.tres | 20261219-000001_mod372_1.viewing.json | 20261219-000001_mod372_1.diag.tres |
| 3 | 写 2 | 写完还在 true | {"failures":0,"written":2} | 20261219-000001_mod372_1.diag.tres, 20261219-000002_mod372_2.diag.tres | 20261219-000001_mod372_1.viewing.json, 20261219-000002_mod372_2.viewing.json | 20261219-000001_mod372_1.diag.tres |
| 4 | 写 3 | 写完还在 true | {"failures":0,"written":2} | 20261219-000002_mod372_2.diag.tres, 20261219-000003_mod372_3.diag.tres | 20261219-000002_mod372_2.viewing.json, 20261219-000003_mod372_3.viewing.json | 20261219-000001_mod372_1.diag.tres |
| 5 | 同主干再写（覆盖 2） | 20261219-000002_mod372_2.diag.tres | {"failures":0,"written":2} | 20261219-000002_mod372_2.diag.tres, 20261219-000003_mod372_3.diag.tres | 20261219-000002_mod372_2.viewing.json, 20261219-000003_mod372_3.viewing.json | 20261219-000001_mod372_1.diag.tres |
| 6 | 写排在前面的主干 | 回路径 0_early.diag.tres、写完还在 false | {"failures":0,"written":2} | 20261219-000002_mod372_2.diag.tres, 20261219-000003_mod372_3.diag.tres | 20261219-000002_mod372_2.viewing.json, 20261219-000003_mod372_3.viewing.json | 20261219-000001_mod372_1.diag.tres |
| 7 | 固定无关文件 notes.txt | 回 notes.txt、读得回 false | {"failures":0,"written":0} | 20261219-000002_mod372_2.diag.tres, 20261219-000003_mod372_3.diag.tres, notes.txt | 20261219-000002_mod372_2.viewing.json, 20261219-000003_mod372_3.viewing.json | 20261219-000001_mod372_1.diag.tres, notes.txt |
| 8 | 固定缺失源 | 回 "" | {"failures":0,"written":0} | 20261219-000002_mod372_2.diag.tres, 20261219-000003_mod372_3.diag.tres, notes.txt | 20261219-000002_mod372_2.viewing.json, 20261219-000003_mod372_3.viewing.json | 20261219-000001_mod372_1.diag.tres, notes.txt |
| 9 | 写入目录指到固定目录（上限 1） | zz_6.diag.tres | {"failures":0,"written":1} | 20261219-000002_mod372_2.diag.tres, 20261219-000003_mod372_3.diag.tres, notes.txt | 20261219-000002_mod372_2.viewing.json, 20261219-000003_mod372_3.viewing.json | notes.txt, zz_6.diag.tres |

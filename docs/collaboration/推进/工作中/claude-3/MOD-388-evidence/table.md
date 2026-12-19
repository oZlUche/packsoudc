# MOD-388 证据表（临时根目录，原 SaveSlots.summary 对照独立复算）

| 情形 | 文件 | 原摘要 | 复算 | 盘上 |
|---|---|---|---|---|
| 空位 | 无 | exists false | 同 | 不变 |
| 全满 | 三位各有 meta | first_empty -1 | 同 | 不变 |
| 单有 run | run.json | exists、has_run，局数 0 | 同 | 不变 |
| 只剩 .prev | meta.json.prev（4 局） | 局数 4 | 来自 meta_prev | 不变 |
| 主件坏 | meta.json 坏 + .prev（5 局） | 局数 5，newer 0 | 主件 bad / 版本 -1 | 不变 |
| 只剩 .bak | meta.json.<秒>.bak | exists false，第 1 位空 | 同 | 不变 |
| 缺物品库 | 当前版本 meta（3 局） | 局数 0 | 3（差异单列） | 不变 |
| 局外版本超限 | meta 版本 +5 | newer = 该版本，局数 0 | 同 | 不变 |
| 局内版本超限 | run 版本 +2 | newer = 该版本 | 同 | 不变 |
| 旧版本 | meta 版本 −1 | 迁移后读局数 | 不迁移、不读 | 新增 meta.json.v9.bak；第二轮不再新增 |
| 修改时间 | 四份文件实测时间 | 取最大 | 同 | 两轮不变 |

# MOD-222 证据表

| 场景 | 状态 | 回值 | 库存 / 另一能力 |
|---|---|---|---|
| 给地图增益 / 查询 | ready | true / true | 增益挂上 |
| 腰带放 1 | ready | 1 | +1 |
| 腰带用成功 | ready | 空串（合法空值） | −1 |
| 查不存在的增益 | ready | false（合法空值） | — |
| 停腰带：放 / 用 | paused | 0 / 原版原因 | 不变；增益照常 |
| 交叉关闭 | paused / paused | 默认 | — |
| 只恢复腰带 | ready / paused | 1 | +1 |
| 重装 | ready | 1 | +1（不重复） |
| 未知名 / 参数不对 | unknown_name / bad_args | 不调 | — |
| 已接再接 | taken | — | 原模块照旧 |
| 别人的凭据撤 | not_ours | — | 不动 |
| 提供者没了 | stale | false（默认） | 可接替 replaced_stale |
| 换局旧回调 | absent | 0（默认） | 新局不多；旧凭据 other_hooks |
| 开关 开 / 关 / 坏值 | — | 一样 | 只差报告 |

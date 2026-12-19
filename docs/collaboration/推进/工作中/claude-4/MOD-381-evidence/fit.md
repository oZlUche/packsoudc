# MOD-381 食材仓和锅扩容逐件去向

## 单轴：仓 3×3 → 5×3

换盘 仓 true / 锅 false；仓 (5, 3)、锅 (2, 2)；余件 0；守恒 true；新仓计数 0（老件最大 3）；读档后计数 store:5,3:3|pot:2,2:1；两轮存读逐件不漂 true

| UID | 定义 | 盘 | 原点 → | 去向 | 序号留着 |
| --- | --- | --- | --- | --- | --- |
| 7001 | wolf_heart_nature | store | (0, 0) → (0, 0) | stay | 是 |
| 7002 | wolf_heart_nature | store | (2, 0) → (2, 0) | stay | 是 |
| 7003 | boar_belly | store | (1, 2) → (1, 2) | stay | 是 |
| 7004 | wolf_heart_nature | pot | (1, 1) → (1, 1) | stay | 是 |

## 双轴反向：仓要 6×2

换盘 仓 true / 锅 false；仓 (6, 3)、锅 (2, 2)；余件 0；守恒 true；新仓计数 0（老件最大 3）；读档后计数 store:6,3:3|pot:2,2:1；两轮存读逐件不漂 true

| UID | 定义 | 盘 | 原点 → | 去向 | 序号留着 |
| --- | --- | --- | --- | --- | --- |
| 7001 | wolf_heart_nature | store | (0, 0) → (0, 0) | stay | 是 |
| 7002 | wolf_heart_nature | store | (2, 0) → (2, 0) | stay | 是 |
| 7003 | boar_belly | store | (1, 2) → (1, 2) | stay | 是 |
| 7004 | wolf_heart_nature | pot | (1, 1) → (1, 1) | stay | 是 |

## 只缩：仓 2×2、锅 1×1

换盘 仓 false / 锅 false；仓 (3, 3)、锅 (2, 2)；余件 0；守恒 true；新仓计数 3（老件最大 3）；读档后计数 store:3,3:3|pot:2,2:1；两轮存读逐件不漂 true

| UID | 定义 | 盘 | 原点 → | 去向 | 序号留着 |
| --- | --- | --- | --- | --- | --- |
| 7001 | wolf_heart_nature | store | (0, 0) → (0, 0) | stay | 是 |
| 7002 | wolf_heart_nature | store | (2, 0) → (2, 0) | stay | 是 |
| 7003 | boar_belly | store | (1, 2) → (1, 2) | stay | 是 |
| 7004 | wolf_heart_nature | pot | (1, 1) → (1, 1) | stay | 是 |

## 两处同时：仓 4×4、锅 3×3

换盘 仓 true / 锅 true；仓 (4, 4)、锅 (3, 3)；余件 0；守恒 true；新仓计数 0（老件最大 3）；读档后计数 store:4,4:3|pot:3,3:1；两轮存读逐件不漂 true

| UID | 定义 | 盘 | 原点 → | 去向 | 序号留着 |
| --- | --- | --- | --- | --- | --- |
| 7001 | wolf_heart_nature | store | (0, 0) → (0, 0) | stay | 是 |
| 7002 | wolf_heart_nature | store | (2, 0) → (2, 0) | stay | 是 |
| 7003 | boar_belly | store | (1, 2) → (1, 2) | stay | 是 |
| 7004 | wolf_heart_nature | pot | (1, 1) → (1, 1) | stay | 是 |


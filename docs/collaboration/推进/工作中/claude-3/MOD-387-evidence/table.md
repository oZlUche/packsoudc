# MOD-387 证据表

| 情形 | 输入 | 结果 |
|---|---|---|
| 真实内容 | 成就表 + 物品库 + 章节 + 难度，新档 | 17 个键；名称条数 = 消费者数；中文名单 = 原 unlock_names |
| 锁定 | 新档 | 未授予键下的物品 = 原 locked_item_ids |
| 授予一个键 | grant_unlock | 已获、算解锁、物品不再锁 |
| 来源 | 真实内容 | 13 个键无成就授予（ascension_2～12、prologue_done、prologue2_done），都由章节 / 难度 grants_unlock 给 |
| 全部解锁 | 开关前后 | 开着无锁；名单与中英文名称两次相同；局外、开关、语言复原 |
| 一键多类 | k_multi → 物品 + 章节 + 难度 | 三条名称；a1、a2 都给，granting 取 a1 |
| 无消费者 | k_orphan、空键 | 单列 |
| 无来源 | k_nobody | 两种来源都没有 |
| 空键 | a1 grants 含空 | 单列；grant_unlock 拒绝，unlocked 视为已解锁 |
| 同名异 ID | c3、c4 同名 | 中英文都撞 |
| 缺局外 | meta = null | 都没获、都不算解锁 |

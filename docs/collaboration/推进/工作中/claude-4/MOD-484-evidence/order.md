# MOD-484 物品自带和套装解锁的掉落效果次序（工具 tools/mod_484_loot_scope_order.gd 生成）

plain = 不要包的 4×4 盘，packed = 要包的 6×4 盘，地上 = ItemStash。物品自带：ia [ia]、ia2 [—]、ib [ib, 地图 ib_o]、ix [shared, ix]、ig [ig]、包 pack [pack]、套装 a 的包 bag_a [baga]。
套装（按实例计件，注册次序 b 在前）：a 档位表 [3 件: a3a, 地图 a3o, a3b] [1 件: a1a]；b 档位表 [2 件: b2a, shared] [4 件: b4a]。shared 是同一个资源。
掉落修改 Mod484Mark 按施加次序记标记并折出不交换的终值；「终值」= 新建 LootContext 施加 effects_in_scope(loot) 的结果，原 RunState._loot_context 连续调两次也逐项对照。

| 情形 | 操作 | 物品自带 | 套装解锁 | 合并（loot） | 地图作用域 | 终值 / 抽取 | 批量中途 | 对照 |
|---|---|---|---|---|---|---|---|---|
| 放入次序与 UID 相反 | bind plain | — | — | — | — | 0 / 1 |  | 一致 |
|  | put ix 9 | shared ix | — | shared ix | — | 56599 / 3 |  |  |
|  | put ib 7 | ib shared ix | — | ib shared ix | ib_o | 47269 / 4 |  |  |
|  | put ia 5 | ia ib shared ix | a1a | ia ib shared ix a1a | ib_o | 582078 / 6 |  |  |
|  | put ia2 3 | ia ib shared ix | a1a | ia ib shared ix a1a | ib_o | 582078 / 6 |  |  |
| 两套同时跨档 | bind plain | — | — | — | — | 0 / 1 |  | 一致 |
|  | begin | — | — | — | — | 0 / 1 | 是 |  |
|  | put ia 11 | ia | — | ia | — | 115 / 2 | 是 |  |
|  | put ia 12 | ia ia | — | ia ia | — | 15180 / 3 | 是 |  |
|  | put ia2 13 | ia ia | — | ia ia | — | 15180 / 3 | 是 |  |
|  | put ib 14 | ia ia ib | — | ia ia ib | ib_o | 988693 / 4 | 是 |  |
|  | put ib 15 | ia ia ib ib | — | ia ia ib ib | ib_o ib_o | 518512 / 5 | 是 |  |
|  | end | ia ia ib ib | a3a a3b a1a b2a shared | ia ia ib ib a3a a3b a1a b2a shared | ib_o ib_o a3o | 965905 / 10 |  |  |
| 同一效果两个来源 | bind plain | — | — | — | — | 0 / 1 |  | 一致 |
|  | put ix 21 | shared ix | — | shared ix | — | 56599 / 3 |  |  |
|  | put ib 23 | shared ix ib | — | shared ix ib | ib_o | 414564 / 4 |  |  |
|  | put ib 22 | shared ix ib ib | b2a shared | shared ix ib ib b2a shared | ib_o ib_o | 880011 / 7 |  |  |
| 单件未成套 | bind plain | — | — | — | — | 0 / 1 |  | 一致 |
|  | put ib 31 | ib | — | ib | ib_o | 116 / 2 |  |  |
| 撤档 | bind plain | — | — | — | — | 0 / 1 |  | 一致 |
|  | put ia 41 | ia | a1a | ia a1a | — | 15608 / 3 |  |  |
|  | put ia 42 | ia ia | a1a | ia ia a1a | — | 989120 / 4 |  |  |
|  | put ia 43 | ia ia ia | a3a a3b a1a | ia ia ia a3a a3b a1a | a3o | 450455 / 7 |  |  |
|  | take 43 | ia ia | a1a | ia ia a1a | — | 989120 / 4 |  |  |
|  | take 42 | ia | a1a | ia a1a | — | 15608 / 3 |  |  |
|  | take 41 | — | — | — | — | 0 / 1 |  |  |
| 地面物 | bind plain | — | — | — | — | 0 / 1 |  | 一致 |
|  | ground ig 51 | — | — | — | — | 0 / 1 |  |  |
|  | ground ia 53 | — | — | — | — | 0 / 1 |  |  |
|  | put ia 52 | ia | a1a | ia a1a | — | 15608 / 3 |  |  |
| 作包用的 | bind packed | — | — | — | — | 0 / 1 |  | 一致 |
|  | put pack 61 | pack | — | pack | — | 251 / 2 |  |  |
|  | put bag_a 62 | pack baga | — | pack baga | — | 33621 / 3 |  |  |
|  | put ia 63 | pack baga ia | a1a | pack baga ia a1a | — | 983861 / 5 |  |  |
| 空追踪器 | q | — | — | — | — | 0 / 1 |  | 一致 |
|  | bind plain | — | — | — | — | 0 / 1 |  |  |
|  | put ia 71 | ia | a1a | ia a1a | — | 15608 / 3 |  |  |
|  | bind none | — | — | — | — | 0 / 1 |  |  |
|  | put ib 72 | — | — | — | — | 0 / 1 |  |  |
| 无套装库 | bind plain | — | — | — | — | 0 / 1 |  | 一致 |
|  | put ia 81 | ia | — | ia | — | 115 / 2 |  |  |
|  | put ib 82 | ia ib | — | ia ib | ib_o | 15181 / 3 |  |  |
|  | put ib 83 | ia ib ib | — | ia ib ib | ib_o ib_o | 988824 / 4 |  |  |

两轮重放逐字一致：是。连续查询各用新上下文：终值、抽取次数与 _loot_context 每次一致；同一上下文施两次会翻倍（原入口不这样用）。

观察（不改宿主，交主 Codex）：
- 作包用的包：不计套装件数，但它自带的掉落效果照算。
- 批量操作中途：物品自带读的是当前盘，套装解锁还停在批量前，同一次查询的两半来自不同时刻。
- 同一效果资源挂在物品和套装上：两处各算一次，不去重。
- item_effects_in_scope 不看休眠信仰物（recount 会跳过），读代码所见，本表未造信仰物。

不一致 0 组。

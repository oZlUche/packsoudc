
# MOD-406 战斗账出手种类与战斗类型

## 真实战斗（BattleCompiler.compile_board + BattleSim.run，对 4000 血木桩 8 秒）

### 第 1 场（种子 406，没赢）

我方出手 28 次、敌方 0 次；原账 fired_total 28，node_type「battle」

| uid | 定义 | 次数 | 在板上 | 标签 |
| --- | --- | --- | --- | --- |
| 902 | armor_piercer | 11 | 是 | weapon,melee,rapid,dagger |
| 900 | longbow | 6 | 是 | weapon,ranged,rapid,nature |
| 901 | longbow | 6 | 是 | weapon,ranged,rapid,nature |
| 903 | barbarian_scimitar | 5 | 是 | weapon,melee,rapid,one_hand,bleed,barbarian |

| 行为 | 独立 | 原 | 一致 |
| --- | --- | --- | --- |
| 不同种类（不限标签，每种 10） | 30 | 30 | 是 |
| 不同种类（weapon，每种 10，上限 25） | 25 | 25 | 是 |
| 战斗（只算赢，普通 5） | 0 | 0 | 是 |

### 第 2 场（种子 407，没赢）

我方出手 28 次、敌方 0 次；原账 fired_total 28，node_type「battle」

| uid | 定义 | 次数 | 在板上 | 标签 |
| --- | --- | --- | --- | --- |
| 902 | armor_piercer | 11 | 是 | weapon,melee,rapid,dagger |
| 900 | longbow | 6 | 是 | weapon,ranged,rapid,nature |
| 901 | longbow | 6 | 是 | weapon,ranged,rapid,nature |
| 903 | barbarian_scimitar | 5 | 是 | weapon,melee,rapid,one_hand,bleed,barbarian |

| 行为 | 独立 | 原 | 一致 |
| --- | --- | --- | --- |
| 不同种类（不限标签，每种 10） | 30 | 30 | 是 |
| 不同种类（weapon，每种 10，上限 25） | 25 | 25 | 是 |
| 战斗（只算赢，普通 5） | 0 | 0 | 是 |

## 构造载荷

### 两把长弓 + 同名不同 id 的复制件 + 不在板上的 uid 777

我方出手 5 次、敌方 0 次；原账 fired_total 5，node_type「elite」

| uid | 定义 | 次数 | 在板上 | 标签 |
| --- | --- | --- | --- | --- |
| 900 | longbow | 1 | 是 | weapon,ranged,rapid,nature |
| 901 | longbow | 2 | 是 | weapon,ranged,rapid,nature |
| 902 | mod406_longbow_twin | 1 | 是 | weapon,ranged,rapid,nature |
| 777 | （无） | 1 | 否 |  |

| 行为 | 独立 | 原 | 一致 |
| --- | --- | --- | --- |
| 不同种类（不限标签，每种 10） | 20 | 20 | 是 |
| 不同种类（weapon，每种 10，上限 25） | 20 | 20 | 是 |
| 战斗（只算赢，普通 5） | 0 | 0 | 是 |

## 按类型（只算赢；普通 5 / 精英 20 / 猎手 30 / BOSS 50）

| 输赢 | 类型 | 得分 | 原因 |
| --- | --- | --- | --- |
| 赢 | battle | 5（原 5） | by_type |
| 赢 | elite | 20（原 20） | by_type |
| 赢 | hunter | 30（原 30） | by_type |
| 赢 | core | 50（原 50） | by_type |
| 赢 | chest | 0（原 0） | type_missing |
| 赢 | （空） | 0（原 0） | type_missing |
| 输 | core | 0（原 0） | lost |


## 同趟组合（1V 样例：安德烈乌斯真实新局与工具包，真实地图；战斗不掷随机）

| 路线 | 五个位置（等级:所选） | 暗记到达 | 战斗 | 做法与偷袭 | 藏身（替身 · 1V 账） | 这一战前 2.5 秒（时间 出手 → 打出，挨打，牌的记录） | 首次掉血 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A | 6:01P4 12:01P1 18:card_crit_damage 24:01P3 30:01S4 之后:last_slot | 15 +[14, 16] · 24 +[14, 33] · 15(seen) +[] | 14 | ambush 120.8→72.5 削 40%（暗记 2）偷袭 3→2 | 替身 1.6s 挡 2 剩 0 · 1V 账 1.6s 挡 2 剩 0 | 0.9 hand_axe<br>先手+3<br>→9.2<br>1.6 挨beast_fang 7 掉0<br>1.6 挨beast_fang#2 7 掉2<br>1.6 先手断(hit)<br>1.8 hand_axe<br>→6.2<br>2.0 bandage<br>2.0 挨viper_gland 4 掉0 | 实际 1.6s · 1V 账 1.6s |
|  |  |  | 2（先用构造填包） | feint 115→115 削 0%（暗记 0）偷袭 2→2 | 不生效（cross_only） | 扣住至 3.0<br>1.0 挨shortbow 13 掉8<br>1.0 先手断(hit)<br>1.0 放手(掉血)<br>1.0 hand_axe<br>假退+12(hit)<br>→18.2<br>1.9 hand_axe<br>→6.2<br>2.0 bandage<br>2.0 挨shortbow 13 掉8 | 实际 1.0s · 1V 账 1.0s |
| B | 6:01S3 12:01S1 18:01S4 24:01P1 30:01P3 之后:last_slot |  | 2 | feint 115→115 削 0%（暗记 0）偷袭 3→3 | 替身 1.0s 挡 8 剩 0 · 1V 账 1.0s 挡 8 剩 0 | 扣住至 3.0<br>1.0 挨shortbow 13 掉0<br>1.0 放手(无伤)<br>1.0 hand_axe<br>假退+20(hit)<br>先手+3<br>→29.2<br>1.9 hand_axe<br>先手+6<br>→12.2<br>2.0 bandage<br>2.0 挨shortbow 13 掉8<br>2.0 先手断(hit) | 实际 2.0s · 1V 账 2.0s · 探头估 2.0s （不算藏身 1.0s） |
|  |  |  | 14 | rush 120.8→96.6 削 20%（暗记 0）偷袭 3→2 | 替身 1.6s 挡 2 剩 0 · 1V 账 1.6s 挡 2 剩 0 | 抢先 0.9→0.0<br>0.0 hand_axe<br>先手+3<br>→9.2<br>0.9 hand_axe<br>先手+6<br>→12.2<br>1.6 挨beast_fang 7 掉0<br>1.6 挨beast_fang#2 7 掉2<br>1.6 先手断(hit)<br>1.8 hand_axe<br>→6.2<br>2.0 bandage<br>2.0 挨viper_gland 4 掉0 | 实际 1.6s · 1V 账 1.6s |

## 八个 ID：实测、引用与差集

| ID | 结算方 | 本趟实测 | 引用 | 差集（本趟未覆盖） |
| --- | --- | --- | --- | --- |
| 01P1 | L2-03 | A fights:2；B fights:2 | tests/run/test_p07_andreus_opener.gd (A1 / A2) | — |
| 01P2 | 1T | — | QA-Faithless-Choice retest (#1530 9fbddaa9e) | 求饶增量按 QA-Faithless-Choice 复测版本单独核对；1T 旧报价不计入；未与本趟组合 |
| 01P3 | 1V | A fights:1；B fights:2 | tests/run/test_p07_faithless_scout.gd (ledger) | 战内用替身（格挡、护甲之后结算；不含承伤倍率与识破），正式战斗由 1V 一侧接入 |
| 01P4 | L2-03 | A marks:4 | tests/run/test_p07_andreus_opener.gd (routes) | 到达在副本地图上构造，副本不移动 |
| 01S1 | L2-03 | B fights:1 | tests/run/test_p07_andreus_opener.gd (A1) | — |
| 01S2 | 1T | — | QA-Faithless-Choice retest (#1530 9fbddaa9e) | 求饶增量按 QA-Faithless-Choice 复测版本单独核对；1T 旧报价不计入；未与本趟组合 |
| 01S3 | 1V | B looks:1 | tests/run/test_p07_faithless_scout.gd (peek); tests/run/test_qa_faithless_scout.gd (QA-Faithless-Scout #1552) | 探头估时按 QA-Faithless-Scout 修正版（#1552 8b56a96f0，含藏身；随机挑选后的行写未知，本趟没有随机挑选）；#1552 待排查线复测 |
| 01S4 | L2-03 | A fights:1；B fights:1 | tests/run/test_p07_andreus_opener.gd (A2) | — |

地图：出生 3；神射手 2、毒蛇 14 与出生相邻；事件 15、休息 24 与毒蛇相邻。藏身按 1V 的真实空位判定，填包用 1V 的构造（绷带）。

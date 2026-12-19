## MOD-362 短战斗场景复核

沿 FeelScenarios 的候选顺序（我方配装 → 敌人 → 种子 0..59）逐场打，时限 30 秒。「无命中」是本卡加的固定样例，目录里没有。

| 场景 | 选中 | 第几场 | 配装 | 敌人 / 档 | 种子 | 胜方 | 时长 | 余血 我 / 敌 | 耐力见底 | 决定性窗口 | 第一次伤害 | 与 _search 一致 | 条件拆分一致 | 可复现 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| crush_win | 是 | 2 | longsword+shortsword+salve 120 | raider / 0 | 993446931 | 0 | 6.00 | 100% / 0% | — | 1.60–3.20（1 挨 52%） | 1.00 | 是 | 是 | 是 |
| close_call | 是 | 30 | longsword+shortsword 100 | raider / 1 | 2310413772 | 0 | 6.40 | 15% / 0% | — | 4.00–6.40（1 挨 54%） | 0.90 | 是 | 是 | 是 |
| stamina_short | 否（候选里没有满足条件的） | — | — | — | — | — | — | — | — | — | — | 是 | 是 | — |
| no_hit | 是 | 1 | salve 100 | raider / 0 | 304996321 | -1 | 30.00 | 100% / 100% | — | — | — | — | 是 | 是 |

### crush_win：前序 1 场落选

去向 {"hit":1,"miss":1}；第一条没过的条件 {"我方余血 >= 0.8":1}
我方耐力最低：所有场里最低 0.6600（「耐力见底」要打到 0）

| 第几场 | 配装 | 敌人 / 档 | 种子 | 去向 | 落在 | 实测 | 临界 | 胜负 | 时长 | 余血 我 / 敌 | 我方耐力最低 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | longsword+shortsword+salve | raider / 0 | 993446930 | miss | 我方余血 >= | 0.525 | 0.800 | win | 8.00 | 52% / 0% | 66% |
| 2 | longsword+shortsword+salve | raider / 0 | 993446931 | hit | — | — | — | win | 6.00 | 100% / 0% | 74% |

### close_call：前序 29 场落选

去向 {"hit":1,"miss":29}；第一条没过的条件 {"我方余血 <= 0.15":4,"胜负 == win":25}
我方耐力最低：所有场里最低 0.6100（「耐力见底」要打到 0）

| 第几场 | 配装 | 敌人 / 档 | 种子 | 去向 | 落在 | 实测 | 临界 | 胜负 | 时长 | 余血 我 / 敌 | 我方耐力最低 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 19 | longsword+shortsword | raider / 1 | 2310413738 | miss | 我方余血 <= | 1.000 | 0.150 | win | 7.00 | 100% / 0% | 69% |
| 20 | longsword+shortsword | raider / 1 | 2310413739 | miss | 胜负 == | loss | win | loss | 4.80 | 0% / 64% | 77% |
| 21 | longsword+shortsword | raider / 1 | 2310413763 | miss | 胜负 == | loss | win | loss | 4.50 | 0% / 48% | 81% |
| 22 | longsword+shortsword | raider / 1 | 2310413764 | miss | 胜负 == | loss | win | loss | 4.20 | 0% / 48% | 81% |
| 23 | longsword+shortsword | raider / 1 | 2310413765 | miss | 我方余血 <= | 1.000 | 0.150 | win | 7.00 | 100% / 0% | 69% |
| 24 | longsword+shortsword | raider / 1 | 2310413766 | miss | 胜负 == | loss | win | loss | 5.40 | 0% / 61% | 74% |
| 25 | longsword+shortsword | raider / 1 | 2310413767 | miss | 胜负 == | loss | win | loss | 4.80 | 0% / 35% | 77% |
| 26 | longsword+shortsword | raider / 1 | 2310413768 | miss | 胜负 == | loss | win | loss | 4.20 | 0% / 68% | 81% |
| 27 | longsword+shortsword | raider / 1 | 2310413769 | miss | 胜负 == | loss | win | loss | 9.00 | 0% / 4% | 61% |
| 28 | longsword+shortsword | raider / 1 | 2310413770 | miss | 胜负 == | loss | win | loss | 7.20 | 0% / 2% | 69% |
| 29 | longsword+shortsword | raider / 1 | 2310413771 | miss | 胜负 == | loss | win | loss | 6.30 | 0% / 53% | 74% |
| 30 | longsword+shortsword | raider / 1 | 2310413772 | hit | — | — | — | win | 6.40 | 15% / 0% | 69% |

### stamina_short：前序 480 场落选

去向 {"miss":480}；第一条没过的条件 {"我方耐力见底 != <null>":480}
我方耐力最低：所有场里最低 0.0040（「耐力见底」要打到 0）

| 第几场 | 配装 | 敌人 / 档 | 种子 | 去向 | 落在 | 实测 | 临界 | 胜负 | 时长 | 余血 我 / 敌 | 我方耐力最低 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 469 | greatsword+warhammer+battle_axe | warden / 1 | 2591515874 | miss | 我方耐力见底 != | — | — | win | 11.70 | 18% / 0% | 14% |
| 470 | greatsword+warhammer+battle_axe | warden / 1 | 2591515875 | miss | 我方耐力见底 != | — | — | win | 7.50 | 44% / 0% | 33% |
| 471 | greatsword+warhammer+battle_axe | warden / 1 | 2591515899 | miss | 我方耐力见底 != | — | — | win | 7.50 | 47% / 0% | 33% |
| 472 | greatsword+warhammer+battle_axe | warden / 1 | 2591515900 | miss | 我方耐力见底 != | — | — | win | 6.00 | 60% / 0% | 45% |
| 473 | greatsword+warhammer+battle_axe | warden / 1 | 2591515901 | miss | 我方耐力见底 != | — | — | win | 8.00 | 46% / 0% | 25% |
| 474 | greatsword+warhammer+battle_axe | warden / 1 | 2591515902 | miss | 我方耐力见底 != | — | — | loss | 13.48 | 0% / 12% | 7% |
| 475 | greatsword+warhammer+battle_axe | warden / 1 | 2591515903 | miss | 我方耐力见底 != | — | — | win | 12.00 | 6% / 0% | 8% |
| 476 | greatsword+warhammer+battle_axe | warden / 1 | 2591515904 | miss | 我方耐力见底 != | — | — | win | 7.50 | 47% / 0% | 33% |
| 477 | greatsword+warhammer+battle_axe | warden / 1 | 2591515905 | miss | 我方耐力见底 != | — | — | win | 8.00 | 47% / 0% | 25% |
| 478 | greatsword+warhammer+battle_axe | warden / 1 | 2591515906 | miss | 我方耐力见底 != | — | — | win | 7.50 | 42% / 0% | 33% |
| 479 | greatsword+warhammer+battle_axe | warden / 1 | 2591515907 | miss | 我方耐力见底 != | — | — | win | 8.00 | 46% / 0% | 25% |
| 480 | greatsword+warhammer+battle_axe | warden / 1 | 2591515908 | miss | 我方耐力见底 != | — | — | win | 7.50 | 44% / 0% | 33% |

### no_hit：前序 0 场落选

去向 {"hit":1}；第一条没过的条件 {}

| 第几场 | 配装 | 敌人 / 档 | 种子 | 去向 | 落在 | 实测 | 临界 | 胜负 | 时长 | 余血 我 / 敌 | 我方耐力最低 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | salve | raider / 0 | 304996321 | hit | — | — | — | timeout | 30.00 | 100% / 100% | — |


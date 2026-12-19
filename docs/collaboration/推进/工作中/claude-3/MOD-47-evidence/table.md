
# MOD-47 行动选单到共享次数结算（L2-14 共享账本，3/3 起）

## 一、分路逐步账

| 路 | 步 | 页上可选 | 动作 | 结果 | 去向 | 扣 | 余量 |
|---|---|---|---|---|---|---|---|
| A 未偷免费逃 | 1 | free、fight、ambush、steal | free | 成 | stay | 0 | 3/3 |
| B 偷袭 | 1 | free、fight、ambush、steal | ambush | 成 | battle | 1 | 2/3 |
| C 偷中选物整理再溜走 | 1 | free、fight、ambush、steal | steal（hit） | 成 | pick | 1 | 2/3 |
| C 偷中选物整理再溜走 | 2 | — | 选物 | 成 | tidy | 0 | 2/3 |
| C 偷中选物整理再溜走 | 3 | — | 整理完 | 成 | back | 0 | 2/3 |
| C 偷中选物整理再溜走 | 4 | slip、fight、steal | slip | 成 | stay | 1 | 1/3 |
| D 偷失强制迎战 | 1 | free、fight、ambush、steal | steal（miss） | 成 | forced | 1 | 2/3 |
| D 偷失强制迎战 | 2 | fight | fight | 成 | battle | 0 | 2/3 |

## 二、开关对照（同一页）

| 情形 | 到点可选 | 偷中整理回页可选 |
|---|---|---|
| 全开 | free、fight、ambush、steal | slip、fight、steal |
| 关偷取 | free、fight、ambush | slip、fight |
| 关逃跑 | fight、ambush、steal | fight、steal |
| 关偷袭 | free、fight、steal | slip、fight、steal |
| 总开关关（旧版） | retreat、fight、ambush | retreat、fight、ambush |

## 三、首次实付与留一手

| 步 | 供选含留一手 | first_spend_up | 余量 |
|---|---|---|---|
| 实付前开升级 up1 | 否 | -1 | 3/3 |
| 免费逃 | — | -1 | 3/3 |
| 偷袭（首次实付） | — | 1 | 2/3 |
| 下一次升级 up2 | 是 | 1 | 2/3 |
| 选留一手 | — | — | 3/4 |

## 四、休息补次（偷袭后 2/3 起）

| 情形 | 结果 | 给回 | 余量 |
|---|---|---|---|
| 开，rest1 | 成 | 1 | 3/3 |
| 同号 rest1 再发 | rest_seen | 0 | 3/3 |
| 满额，rest2 | 成 | 0 | 3/3 |
| 取消，rest3 | cancelled | 0 | 2/3 |
| 关，rest4 | disabled | 0 | 2/3 |
| 再开，同号 rest4 | rest_seen | 0 | 2/3 |

## 五、拒单与重试

| 请求 | 结果 | 余量（前 → 后） | 重放 |
|---|---|---|---|
| 旧价换敌（foe1 的偷取凭据交到 foe2） | stale | 3/3 → 3/3 | 否 |
| 零次（构造 0/3）硬交偷取 | left | 0/3 → 0/3 | 否 |
| 偷袭 w1，写入失败 | write | 3/3 → 3/3 | 否 |
| 两次读回后重试 w1 | 成 | 3/3 → 2/3 | 否 |
| 同号再发 w1 | 成 | 2/3 → 2/3 | 是 |

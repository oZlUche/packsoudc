# MOD-119 地图商店交易盘与找零（真实 ShopSession；左 = 本层报价 + 确认，右 = 同种子另开一家店直接走原 deal）

## 调用点

- 宿主需要：no quote / request id; a double tap after a refresh of the table deals the new table. The host must quote, then Mod119Table.confirm with the same ticket（ShopSession.deal）
- 宿主需要：grants while dealing; the quote needs a read-only room probe (opts.belt_room) to show how many belt slots will really be taken（ShopSession.belt_grant）

## 成交对照

| 情形 | 拿 / 给 / 随身 | 左盘 · 右盘 | 你补 · 他找 | 确认 | 余额 · 钱袋 前 → 后 | 原 deal 后余额 · 钱袋 | 一样 |
|---|---|---|---|---|---|---|---|
| 以物易物（长剑换最便宜的货） | 1 / 1 / 0 | 5 · 14 | 0 · 9 | 过 | 0 · 160 → 9 · 151 | 9 · 151 | true |
| 只买：你补差 | 1 / 0 / 0 | 10 · 0 | 10 · 0 | 过 | 100000 · 160 → 99990 · 170 | 99990 · 170 | true |
| 只卖：他付 | 0 / 1 / 0 | 0 · 14 | 0 · 14 | 过 | 0 · 160 → 14 · 146 | 14 · 146 | true |
| 随身格 + 卖刀，腰带满 | 0 / 1 / 1 | 30 · 3 | 0 · 3 | 过 | 100000 · 160 → 100003 · 157 | 100003 · 157 | true |
| 随身格，腰带能收 | 0 / 0 / 1 | 20 · 0 | 20 · 0 | 过 | 100000 · 160 → 99980 · 180 | 99980 · 180 | true |

## 拒、撤与过期（每行之后余额、钱袋、物主都不变）

| 情形 | 结果 |
|---|---|
| 商人零钱不足（钱袋 1） | mod119:short:his |
| 你钱不够 | mod119:short:mine |
| 关地图商店 map.shop=false 时确认 | mod119:off:disabled |
| map.shop 坏值 | mod119:off:invalid |
| 临时撤单 | 过（回他盘 [85]，回你这 [86]；物主还原 true） |
| 撤单后用旧单确认 | mod119:empty |
| 报价后又放上一件 | mod119:stale |
| 成交 x4 | 过（事件：拿 [85]，给 [86]，付 0，找 9） |
| 重复确认 x4 | mod119:done |
| 两轮存读后重复确认 x4 | mod119:done（回执一致 true） |
| 离点后旧请求 | mod119:left（货回他盘 true） |
| 关地图商店，盘上有你的长剑 | 过（回你这 [99]，店关 true） |
| 营地集市关 camp.market=false | 过 |

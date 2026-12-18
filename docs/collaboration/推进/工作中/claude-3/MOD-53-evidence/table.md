
# MOD-53 乘机持牌到首次自主命中

## 一 · 逐次升级（全开）

| 升级 | 供选 | 乘机预览 now → then | 选 | 份数 |
|---|---|---|---|---|
| up0 | light_step,scurry,momentum,see_through,seize,case_mark | [0, 0] → [4, 8] | seize | 1 |
| up1 | light_step,scurry,momentum,see_through,seize,case_mark | [4, 8] → [8, 16] | seize | 2 |

## 二 · 份数 × 两键 × 路线

| 份数 | 关 | 路线 | 交 wait | 有效 | 敌余 | 先动 | 首击乘机 |
|---|---|---|---|---|---|---|---|
| 0 | — | plain | 0 | 0 | 140 | foe | +0 |
| 0 | — | rush | 0 | 0 | 160 | me | +0 |
| 0 | card.seize | plain | 0 | 0 | 140 | foe | +0 |
| 0 | card.seize | rush | 0 | 0 | 160 | me | +0 |
| 0 | combat.wait_hit | plain | 0 | 0 | 140 | foe | +0 |
| 0 | combat.wait_hit | rush | 0 | 0 | 160 | me | +0 |
| 0 | card.seize,combat.wait_hit | plain | 0 | 0 | 140 | foe | +0 |
| 0 | card.seize,combat.wait_hit | rush | 0 | 0 | 160 | me | +0 |
| 1 | — | plain | 1 | 1 | 140 | foe | +4 |
| 1 | — | rush | 1 | 1 | 160 | me | +8 |
| 1 | card.seize | plain | 1 | 1 | 140 | foe | +4 |
| 1 | card.seize | rush | 1 | 1 | 160 | me | +8 |
| 1 | combat.wait_hit | plain | 1 | 0 | 140 | foe | +0 |
| 1 | combat.wait_hit | rush | 1 | 0 | 160 | me | +0 |
| 1 | card.seize,combat.wait_hit | plain | 1 | 0 | 140 | foe | +0 |
| 1 | card.seize,combat.wait_hit | rush | 1 | 0 | 160 | me | +0 |
| 2 | — | plain | 2 | 2 | 140 | foe | +8 |
| 2 | — | rush | 2 | 2 | 160 | me | +16 |
| 2 | card.seize | plain | 2 | 2 | 140 | foe | +8 |
| 2 | card.seize | rush | 2 | 2 | 160 | me | +16 |
| 2 | combat.wait_hit | plain | 2 | 0 | 140 | foe | +0 |
| 2 | combat.wait_hit | rush | 2 | 0 | 160 | me | +0 |
| 2 | card.seize,combat.wait_hit | plain | 2 | 0 | 140 | foe | +0 |
| 2 | card.seize,combat.wait_hit | rush | 2 | 0 | 160 | me | +0 |

## 三 · 逐事件（一份，全开）

| 场景 | 事件（id:乘机） | 首次命中 | 合计 |
|---|---|---|---|
| main | a1:0 f1:0 m1:4 m2:0 | 2.4 s | 4 |
| miss | a1:0 f1:0 m1:0 m2:4 | 4.5 s | 4 |
| dodged | a1:0 f1:0 m1:4 m2:0 | 2.4 s | 4 |
| extra | a1:0 e1:0 f1:0 c1:0 m1:4 m2:0 | 2.4 s | 4 |
| tie_foe | a1:0 f1:0 m1:4 m2:0 | 1.2 s | 4 |
| tie_me | a1:0 m1:8 f1:0 m2:0 | 1.2 s | 8 |

## 四 · 回执与取值

| 情形 | 结果 |
|---|---|
| 一份开战后再升级、关效果，同号再开 | 重放 true，份数 1，+4 |
| 升级后新一场 | 份数 2，+8 |
| 预览后关乘机再选 / 改选轻步 | disabled / ok，乘机 1 份 |
| 换敌 / 换场同请求号 | 新一场 +4 / 新一场 +8，共 3 场 |
| 两轮存读 | 事实一致 true，份数 1 |

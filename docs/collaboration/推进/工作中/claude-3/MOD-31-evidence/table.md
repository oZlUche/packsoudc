# MOD-31 七牌供选与补次前后表（L2-14 原账本与七牌服务）

新趟 3/3，偷袭、偷取、付费溜走后依次 2/3, 1/3, 0/3；第一次升级选留一手 → 1/4。

## 下一次升级 × 开关

| 开关 | 应测供选 | 实测供选 | 拿掉 | 选被拿掉的牌 | 改选 | 份数（留 轻 游 势 看 乘 踩） | 余量/上限 | 重发差集 |
|---|---|---|---|---|---|---|---|---|
| 全开 | keep, light_step, scurry, momentum, see_through, seize, case_mark | keep, light_step, scurry, momentum, see_through, seize, case_mark | — | — | keep 成 | 2 0 0 0 0 0 0 | 2/5 | 空 |
| 关 card.keep | light_step, scurry, momentum, see_through, seize, case_mark | light_step, scurry, momentum, see_through, seize, case_mark | keep | keep 拒 disabled | light_step 成 | 1 1 0 0 0 0 0 | 1/4 | 空 |
| 关 card.light_step | keep, scurry, momentum, see_through, seize, case_mark | keep, scurry, momentum, see_through, seize, case_mark | light_step | light_step 拒 disabled | keep 成 | 2 0 0 0 0 0 0 | 2/5 | 空 |
| 关 card.scurry | keep, light_step, momentum, see_through, seize, case_mark | keep, light_step, momentum, see_through, seize, case_mark | scurry | scurry 拒 disabled | keep 成 | 2 0 0 0 0 0 0 | 2/5 | 空 |
| 关 card.momentum | keep, light_step, scurry, see_through, seize, case_mark | keep, light_step, scurry, see_through, seize, case_mark | momentum | momentum 拒 disabled | keep 成 | 2 0 0 0 0 0 0 | 2/5 | 空 |
| 关 card.see_through | keep, light_step, scurry, momentum, seize, case_mark | keep, light_step, scurry, momentum, seize, case_mark | see_through | see_through 拒 disabled | keep 成 | 2 0 0 0 0 0 0 | 2/5 | 空 |
| 关 card.seize | keep, light_step, scurry, momentum, see_through, case_mark | keep, light_step, scurry, momentum, see_through, case_mark | seize | seize 拒 disabled | keep 成 | 2 0 0 0 0 0 0 | 2/5 | 空 |
| 关 card.case_mark | keep, light_step, scurry, momentum, see_through, seize | keep, light_step, scurry, momentum, see_through, seize | case_mark | case_mark 拒 disabled | keep 成 | 2 0 0 0 0 0 0 | 2/5 | 空 |
| 七张全关 |  |  | keep, light_step, scurry, momentum, see_through, seize, case_mark | keep 拒 disabled | card_hp_flat 成 | 1 0 0 0 0 0 0 | 1/4 | 空 |
| 关补次 | keep, light_step, scurry, momentum, see_through, seize, case_mark | keep, light_step, scurry, momentum, see_through, seize, case_mark | — | — | keep 成 | 2 0 0 0 0 0 0 | 2/5 | 空 |

## 补次路线

| 步 | 开关 | 动作 | 结果 | 给回 | 余量/上限 | 历史末行 |
|---|---|---|---|---|---|---|
| 1 | 关补次 | 休息 r1 | disabled | 0 | 0/3 | ["slip",2,1,"stay",0,3] |
| 2 | 全开 | 休息 r1 | rest_seen | 0 | 0/3 | ["slip",2,1,"stay",0,3] |
| 3 | 全开 | 休息 r2 | 成 | 1 | 1/3 | ["rest","r2",1,1,3] |
| 4 | 全开 | 休息 r2 | rest_seen | 0 | 1/3 | ["rest","r2",1,1,3] |
| 5 | 关补次 | 休息 r3（取消） | cancelled | 0 | 1/3 | ["rest","r2",1,1,3] |
| 6 | 关补次 | 休息 r4 | disabled | 0 | 1/3 | ["rest","r2",1,1,3] |
| 7 | 全开 | 休息 r5 | 成 | 1 | 2/3 | ["rest","r5",1,2,3] |
| 8 | 全开 | 休息 r6 | 成 | 1 | 3/3 | ["rest","r6",1,3,3] |
| 9 | 全开 | 休息 r7 | 成 | 0 | 3/3 | ["rest","r7",0,3,3] |

本层已消费的休息号（补次关着时）：["r1","r4"]

旧档剩 1：1/3（不补满）。

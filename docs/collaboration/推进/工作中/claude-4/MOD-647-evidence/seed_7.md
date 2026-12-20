# MOD-647 吃下时记的包倍率与食物翻倍分开核（种子 7）

每个场景开一局新的自由模式（套装 standard、不奉神、猎手关）。「编译差」= 同一刻编译两次（带饱食 / 饱食模块暂停）的基线差；「预期」= 自己从定义推：基础属性 × 吃下那一刻自己找的包倍率 × 翻倍（急速不翻），轴层数只按定义。乘算因子为 1 时两者应相等。

## A 包对照

- 布置：种子 7、套装 standard、不奉神、猎手关
- A：放药草囊 #7（(6, 0)）、药水带 #8（(6, 2)）
- A6：药草囊挪到 (4, 4)：成

| 阶段 | 来源 | 吃下的件（编号 / 在哪 / 宿主包效果） | 倍率 宿主·自推 | 步数 宿主·自推 | 生效中（定义 剩步 ×倍率） | 翻倍 | 编译差 | 预期 | 明细 | 对上 |
|---|---|---|---|---|---|---|---|---|---|---|
| A0 什么都没吃 | 人工 | — | — | — | 无 | ×1 | 无 | 无 | 无 | 是 |
| A1 普通格：套装口粮在皮包里原位吃 | 自然 | ration #6 / bag_leather#2 / bag_leather ×1 | 1 · 1 | 7 · 7 | ration 7 ×1 | ×1 | max_stamina 80、regen_stamina 4 | max_stamina 80、regen_stamina 4 | ration×1：max_stamina 80、regen_stamina 4（最短的一份饱腹度还剩 7） | 是 |
| A2 非对口包：口粮从皮包挪进药水带后吃 | 人工 | ration #9 / belt_potion#8 / 无 | 1 · 1 | 5 · 5 | ration 7 ×1、ration 5 ×1 | ×1 | max_stamina 160、regen_stamina 8 | max_stamina 160、regen_stamina 8 | ration×2：max_stamina 160、regen_stamina 8（最短的一份饱腹度还剩 5） | 是 |
| A3 对口包：口粮从皮包挪进药草囊后吃 | 人工 | ration #10 / herb_pouch#7 / herb_pouch ×1.25 | 1.25 · 1.25 | 7 · 7 | ration 7 ×1、ration 5 ×1、ration 7 ×1.25 | ×1 | max_stamina 260、regen_stamina 13 | max_stamina 260、regen_stamina 13 | ration×3：max_stamina 260、regen_stamina 13（最短的一份饱腹度还剩 5） | 是 |
| A4 移入再移出：进药草囊又挪回皮包后吃 | 人工 | ration #11 / bag_leather#1 / bag_leather ×1 | 1 · 1 | 6 · 6 | ration 7 ×1、ration 5 ×1、ration 7 ×1.25、ration 6 ×1 | ×1 | max_stamina 340、regen_stamina 17 | max_stamina 340、regen_stamina 17 | ration×4：max_stamina 340、regen_stamina 17（最短的一份饱腹度还剩 5） | 是 |
| A5 对口包：行军军粮放在药草囊里吃（带生命上限） | 人工 | field_rations #12 / herb_pouch#7 / herb_pouch ×1.25 | 1.25 · 1.25 | 13 · 13 | ration 7 ×1、ration 5 ×1、ration 7 ×1.25、ration 6 ×1、field_rations 13 ×1.25 | ×1 | max_hp 25、max_stamina 665、regen_stamina 33.25 | max_hp 25、max_stamina 665、regen_stamina 33.25 | field_rations×1：max_hp 25、max_stamina 325、regen_stamina 16.25（最短的一份饱腹度还剩 13）<br>ration×4：max_stamina 340、regen_stamina 17（最短的一份饱腹度还剩 5） | 是 |
| A6 吃下后挪药草囊：已记的倍率不变 | 人工 | — | — | — | ration 7 ×1、ration 5 ×1、ration 7 ×1.25、ration 6 ×1、field_rations 13 ×1.25 | ×1 | max_hp 25、max_stamina 665、regen_stamina 33.25 | max_hp 25、max_stamina 665、regen_stamina 33.25 | field_rations×1：max_hp 25、max_stamina 325、regen_stamina 16.25（最短的一份饱腹度还剩 13）<br>ration×4：max_stamina 340、regen_stamina 17（最短的一份饱腹度还剩 5） | 是 |
| A7 挪过的药草囊里再放一份口粮吃 | 人工 | ration #13 / herb_pouch#7 / herb_pouch ×1.25 | 1.25 · 1.25 | 5 · 5 | ration 7 ×1、ration 5 ×1、ration 7 ×1.25、ration 6 ×1、field_rations 13 ×1.25、ration 5 ×1.25 | ×1 | max_hp 25、max_stamina 765、regen_stamina 38.25 | max_hp 25、max_stamina 765、regen_stamina 38.25 | field_rations×1：max_hp 25、max_stamina 325、regen_stamina 16.25（最短的一份饱腹度还剩 13）<br>ration×5：max_stamina 440、regen_stamina 22（最短的一份饱腹度还剩 5） | 是 |

## B 同类两份先后吃

- 布置：种子 7、套装 standard、不奉神、猎手关

| 阶段 | 来源 | 吃下的件（编号 / 在哪 / 宿主包效果） | 倍率 宿主·自推 | 步数 宿主·自推 | 生效中（定义 剩步 ×倍率） | 翻倍 | 编译差 | 预期 | 明细 | 对上 |
|---|---|---|---|---|---|---|---|---|---|---|
| B1 第一份：药草囊里 | 人工 | ration #8 / herb_pouch#7 / herb_pouch ×1.25 | 1.25 · 1.25 | 7 · 7 | ration 7 ×1.25 | ×1 | max_stamina 100、regen_stamina 5 | max_stamina 100、regen_stamina 5 | ration×1：max_stamina 100、regen_stamina 5（最短的一份饱腹度还剩 7） | 是 |
| B2 真走 1 步（收到走完一步 1 次、行动点 1） | 自然 | — | — | — | ration 6 ×1.25 | ×1 | max_stamina 100、regen_stamina 5 | max_stamina 100、regen_stamina 5 | ration×1：max_stamina 100、regen_stamina 5（最短的一份饱腹度还剩 6） | 是 |
| B3 第二份：皮包里 | 人工 | ration #24 / bag_leather#1 / bag_leather ×1 | 1 · 1 | 5 · 5 | ration 6 ×1.25、ration 5 ×1 | ×1 | max_stamina 180、regen_stamina 9 | max_stamina 180、regen_stamina 9 | ration×2：max_stamina 180、regen_stamina 9（最短的一份饱腹度还剩 5） | 是 |

## C 翻倍取得前后

- 布置：种子 7、套装 standard、不奉神、猎手关

| 阶段 | 来源 | 吃下的件（编号 / 在哪 / 宿主包效果） | 倍率 宿主·自推 | 步数 宿主·自推 | 生效中（定义 剩步 ×倍率） | 翻倍 | 编译差 | 预期 | 明细 | 对上 |
|---|---|---|---|---|---|---|---|---|---|---|
| C1 没翻倍：药草囊里吃一份 | 人工 | ration #8 / herb_pouch#7 / herb_pouch ×1.25 | 1.25 · 1.25 | 7 · 7 | ration 7 ×1.25 | ×1 | max_stamina 100、regen_stamina 5 | max_stamina 100、regen_stamina 5 | ration×1：max_stamina 100、regen_stamina 5（最短的一份饱腹度还剩 7） | 是 |
| C2 取得翻倍（人工造）：先前那份跟着翻 | 人工 | — | — | — | ration 7 ×1.25 | ×2 | max_stamina 200、regen_stamina 10 | max_stamina 200、regen_stamina 10 | ration×1：max_stamina 200、regen_stamina 10（最短的一份饱腹度还剩 7） | 是 |
| C3 翻倍中：皮包里再吃一份 | 人工 | ration #9 / bag_leather#1 / bag_leather ×1 | 1 · 1 | 5 · 5 | ration 7 ×1.25、ration 5 ×1 | ×2 | max_stamina 360、regen_stamina 18 | max_stamina 360、regen_stamina 18 | ration×2：max_stamina 360、regen_stamina 18（最短的一份饱腹度还剩 5） | 是 |
| C4 翻倍中：药草囊里吃行军军粮 | 人工 | field_rations #10 / herb_pouch#7 / herb_pouch ×1.25 | 1.25 · 1.25 | 13 · 13 | ration 7 ×1.25、ration 5 ×1、field_rations 13 ×1.25 | ×2 | max_hp 50、max_stamina 1010、regen_stamina 50.5 | max_hp 50、max_stamina 1010、regen_stamina 50.5 | field_rations×1：max_hp 50、max_stamina 650、regen_stamina 32.5（最短的一份饱腹度还剩 13）<br>ration×2：max_stamina 360、regen_stamina 18（最短的一份饱腹度还剩 5） | 是 |
| C5 去掉翻倍：三份都回到不翻 | 人工 | — | — | — | ration 7 ×1.25、ration 5 ×1、field_rations 13 ×1.25 | ×1 | max_hp 25、max_stamina 505、regen_stamina 25.25 | max_hp 25、max_stamina 505、regen_stamina 25.25 | field_rations×1：max_hp 25、max_stamina 325、regen_stamina 16.25（最短的一份饱腹度还剩 13）<br>ration×2：max_stamina 180、regen_stamina 9（最短的一份饱腹度还剩 5） | 是 |

## D 轴层数

- 布置：种子 7、套装 standard、不奉神、猎手关

| 阶段 | 来源 | 吃下的件（编号 / 在哪 / 宿主包效果） | 倍率 宿主·自推 | 步数 宿主·自推 | 生效中（定义 剩步 ×倍率） | 翻倍 | 编译差 | 预期 | 明细 | 对上 |
|---|---|---|---|---|---|---|---|---|---|---|
| D1 麦酒在药草囊里、翻倍中吃 | 人工 | ale #8 / herb_pouch#7 / herb_pouch ×1.25 | 1.25 · 1.25 | 5 · 5 | ale 5 ×1.25 | ×2 | 无；轴 attack_speed 3、damage_taken 1 | 无；轴 attack_speed 3、damage_taken 1 | ale×1：无（加速 +3 / 易伤 +1 / 最短的一份饱腹度还剩 5） | 是 |
| D2 再一杯在皮包里吃：轴层数两份相加 | 人工 | ale #9 / bag_leather#1 / bag_leather ×1 | 1 · 1 | 3 · 3 | ale 5 ×1.25、ale 3 ×1 | ×2 | 无；轴 attack_speed 6、damage_taken 2 | 无；轴 attack_speed 6、damage_taken 2 | ale×2：无（加速 +6 / 易伤 +2 / 最短的一份饱腹度还剩 3） | 是 |
| D3 同时一份口粮（药草囊、翻倍）：数值放大、轴不动 | 人工 | ration #10 / herb_pouch#7 / herb_pouch ×1.25 | 1.25 · 1.25 | 7 · 7 | ale 5 ×1.25、ale 3 ×1、ration 7 ×1.25 | ×2 | max_stamina 200、regen_stamina 10；轴 attack_speed 6、damage_taken 2 | max_stamina 200、regen_stamina 10；轴 attack_speed 6、damage_taken 2 | ale×2：无（加速 +6 / 易伤 +2 / 最短的一份饱腹度还剩 3）<br>ration×1：max_stamina 200、regen_stamina 10（最短的一份饱腹度还剩 7） | 是 |

## E 到期

- 布置：种子 7、套装 standard、不奉神、猎手关

| 阶段 | 来源 | 吃下的件（编号 / 在哪 / 宿主包效果） | 倍率 宿主·自推 | 步数 宿主·自推 | 生效中（定义 剩步 ×倍率） | 翻倍 | 编译差 | 预期 | 明细 | 对上 |
|---|---|---|---|---|---|---|---|---|---|---|
| E0 药草囊里吃一份口粮 | 人工 | ration #8 / herb_pouch#7 / herb_pouch ×1.25 | 1.25 · 1.25 | 7 · 7 | ration 7 ×1.25 | ×1 | max_stamina 100、regen_stamina 5 | max_stamina 100、regen_stamina 5 | ration×1：max_stamina 100、regen_stamina 5（最短的一份饱腹度还剩 7） | 是 |
| E0 皮包里吃一杯麦酒 | 人工 | ale #9 / bag_leather#1 / bag_leather ×1 | 1 · 1 | 3 · 3 | ration 7 ×1.25、ale 3 ×1 | ×1 | max_stamina 100、regen_stamina 5；轴 attack_speed 3、damage_taken 1 | max_stamina 100、regen_stamina 5；轴 attack_speed 3、damage_taken 1 | ale×1：无（加速 +3 / 易伤 +1 / 最短的一份饱腹度还剩 3）<br>ration×1：max_stamina 100、regen_stamina 5（最短的一份饱腹度还剩 7） | 是 |
| E1 真走 1 步（走完一步 1 次、行动点 1） | 自然 | — | — | — | ration 6 ×1.25、ale 2 ×1 | ×1 | max_stamina 100、regen_stamina 5；轴 attack_speed 3、damage_taken 1 | max_stamina 100、regen_stamina 5；轴 attack_speed 3、damage_taken 1 | ale×1：无（加速 +3 / 易伤 +1 / 最短的一份饱腹度还剩 2）<br>ration×1：max_stamina 100、regen_stamina 5（最短的一份饱腹度还剩 6） | 是 |
| E2 真走 1 步（走完一步 1 次、行动点 1） | 自然 | — | — | — | ration 5 ×1.25、ale 1 ×1 | ×1 | max_stamina 100、regen_stamina 5；轴 attack_speed 3、damage_taken 1 | max_stamina 100、regen_stamina 5；轴 attack_speed 3、damage_taken 1 | ale×1：无（加速 +3 / 易伤 +1 / 最短的一份饱腹度还剩 1）<br>ration×1：max_stamina 100、regen_stamina 5（最短的一份饱腹度还剩 5） | 是 |
| E3 真走 1 步（走完一步 1 次、行动点 1） | 自然 | — | — | — | ration 4 ×1.25 | ×1 | max_stamina 100、regen_stamina 5 | max_stamina 100、regen_stamina 5 | ration×1：max_stamina 100、regen_stamina 5（最短的一份饱腹度还剩 4） | 是 |
| E4 真走 1 步（走完一步 1 次、行动点 1） | 自然 | — | — | — | ration 3 ×1.25 | ×1 | max_stamina 100、regen_stamina 5 | max_stamina 100、regen_stamina 5 | ration×1：max_stamina 100、regen_stamina 5（最短的一份饱腹度还剩 3） | 是 |
| E5 真走 1 步（走完一步 1 次、行动点 1） | 自然 | — | — | — | ration 2 ×1.25 | ×1 | max_stamina 100、regen_stamina 5 | max_stamina 100、regen_stamina 5 | ration×1：max_stamina 100、regen_stamina 5（最短的一份饱腹度还剩 2） | 是 |
| E6 真走 1 步（走完一步 1 次、行动点 1） | 自然 | — | — | — | ration 1 ×1.25 | ×1 | max_stamina 100、regen_stamina 5 | max_stamina 100、regen_stamina 5 | ration×1：max_stamina 100、regen_stamina 5（最短的一份饱腹度还剩 1） | 是 |
| E7 真走 1 步（走完一步 1 次、行动点 1） | 自然 | — | — | — | 无 | ×1 | 无 | 无 | 无 | 是 |

## F 预览不消耗

| 看了什么 | 宿主状态前后一样 |
|---|---|
| 预览编译两遍 | 是 |
| 开战编译一遍 | 是 |
| 明细行两遍 | 是 |
- 布置：种子 7、套装 standard、不奉神、猎手关
- F：包里还放着一份没吃的口粮 #9（herb_pouch#7），三样看完还在：是

| 阶段 | 来源 | 吃下的件（编号 / 在哪 / 宿主包效果） | 倍率 宿主·自推 | 步数 宿主·自推 | 生效中（定义 剩步 ×倍率） | 翻倍 | 编译差 | 预期 | 明细 | 对上 |
|---|---|---|---|---|---|---|---|---|---|---|
| F0 药草囊里吃一份 | 人工 | ration #8 / herb_pouch#7 / herb_pouch ×1.25 | 1.25 · 1.25 | 7 · 7 | ration 7 ×1.25 | ×1 | max_stamina 100、regen_stamina 5 | max_stamina 100、regen_stamina 5 | ration×1：max_stamina 100、regen_stamina 5（最短的一份饱腹度还剩 7） | 是 |
| F1 看完：份数、剩步、编译差不变 | 人工 | — | — | — | ration 7 ×1.25 | ×1 | max_stamina 100、regen_stamina 5 | max_stamina 100、regen_stamina 5 | ration×1：max_stamina 100、regen_stamina 5（最短的一份饱腹度还剩 7） | 是 |

## G 拒绝不吞件

| 吃什么 | 吃前在哪 | 吃后在哪 | 宿主返回空 | 份数 前→后 | 吃过几次 前→后 |
|---|---|---|---|---|---|
| 地上的口粮 | 地上 | 地上 | 是 | 0→0 | 0→0 |
| 棋盘上的绷带（不能吃） | bag_leather#1 | bag_leather#1 | 是 | 0→0 | 0→0 |
| 已吃掉的那件再吃一次 | 没了 | 没了 | 是 | 1→1 | 1→1 |

| 阶段 | 来源 | 吃下的件（编号 / 在哪 / 宿主包效果） | 倍率 宿主·自推 | 步数 宿主·自推 | 生效中（定义 剩步 ×倍率） | 翻倍 | 编译差 | 预期 | 明细 | 对上 |
|---|---|---|---|---|---|---|---|---|---|---|
| G0 先正常吃掉套装口粮 | 自然 | ration #6 / bag_leather#2 / bag_leather ×1 | 1 · 1 | 7 · 7 | ration 7 ×1 | ×1 | max_stamina 80、regen_stamina 4 | max_stamina 80、regen_stamina 4 | ration×1：max_stamina 80、regen_stamina 4（最短的一份饱腹度还剩 7） | 是 |
| G1 三次拒绝之后 | 人工 | — | — | — | ration 7 ×1 | ×1 | max_stamina 80、regen_stamina 4 | max_stamina 80、regen_stamina 4 | ration×1：max_stamina 80、regen_stamina 4（最短的一份饱腹度还剩 7） | 是 |

对不上的行：0

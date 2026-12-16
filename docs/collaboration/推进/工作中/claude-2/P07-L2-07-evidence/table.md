
## 样图与合法点（站在出生点，无牌 / 带远引）

### full · 权重来自 data/authoring/node_rules/standard.json

| 点 | 类型 | 来源 | 边数 | 无牌 | 远引 |
| --- | --- | --- | --- | --- | --- |
| 0 | spawn | special | 0 | structural | structural |
| 1 | battle | pool | 1 | 可选 | 可选 |
| 2 | search | pool | 1 | visited | visited |
| 3 | random | pool | 1 | unknown | unknown |
| 4 | shop | pool | 2 | guard | guard |
| 5 | event | pool | 2 | 可选 | 可选 |
| 6 | battle | pool | 2 | 可选 | 可选 |
| 7 | elite | special | 2 | special | special |
| 8 | search | pool | 3 | progress | progress |
| 9 | rest | pool | 3 | needs_far | 可选 |
| 10 | chest | pool | 3 | needs_far | 可选 |
| 11 | battle | pool | 4 | far | far |
| 12 | extract | special | 5 | structural | structural |
| 13 | rest | pool | 4 | far | far |
| 14 | battle | hunter | 4 | hunter | hunter |
| 15 | event | special | 2 | special | special |
| 16 | search | stash | 3 | stash | stash |
| 17 | battle | anchor | 4 | anchor | anchor |
| 18 | event | pool | 1 | unresolved | unresolved |
| 19 | battle | pool | 3 | needs_far | 可选 |

### battle_only · 权重来自 data/authoring/node_rules/slice_ruins.json

| 点 | 类型 | 来源 | 边数 | 无牌 | 远引 |
| --- | --- | --- | --- | --- | --- |
| 0 | spawn | special | 0 | structural | structural |
| 1 | battle | pool | 1 | no_candidate | no_candidate |
| 2 | battle | pool | 1 | no_candidate | no_candidate |
| 3 | battle | pool | 2 | no_candidate | no_candidate |
| 4 | rest | special | 2 | special | special |
| 5 | battle | pool | 3 | needs_far | no_candidate |
| 6 | extract | special | 4 | structural | structural |

### special_only · 权重来自 data/authoring/node_rules/standard.json

| 点 | 类型 | 来源 | 边数 | 无牌 | 远引 |
| --- | --- | --- | --- | --- | --- |
| 0 | spawn | special | 0 | structural | structural |
| 1 | event | special | 1 | special | special |
| 2 | shop | special | 1 | special | special |
| 3 | rest | special | 1 | special | special |
| 4 | elite | special | 2 | special | special |
| 5 | extract | special | 3 | structural | structural |
| 6 | core | special | 3 | structural | structural |

## 替代概率（全池样图，站在出生点）

| 点 | 原类 | 边数 | 可变成（权重/合计） |
| --- | --- | --- | --- |
| 1 | battle | 1 | event 2/7 · search 2/7 · chest 1/7 · rest 1/7 · shop 1/7 |
| 5 | event | 2 | battle 3/8 · search 2/8 · chest 1/8 · rest 1/8 · shop 1/8 |
| 6 | battle | 2 | event 2/6 · search 2/6 · chest 1/6 · shop 1/6 |
| 9 | rest | 3 | battle 3/9 · event 2/9 · search 2/9 · chest 1/9 · shop 1/9 |
| 10 | chest | 3 | battle 3/8 · event 2/8 · search 2/8 · shop 1/8 |
| 19 | battle | 3 | event 2/7 · search 2/7 · chest 1/7 · rest 1/7 · shop 1/7 |

## 八张牌：无牌 / 持牌未用 / 使用

| 牌 | 无牌 | 持牌未用 | 使用 |
| --- | --- | --- | --- |
| 04P1 | 0 层，首次自主命中 +0 | 0 层，首次自主命中 +0 | 1 层，首次自主命中 +4 |
| 04P2 | 路标 0 → 0→3 花 1 | 路标 0 → 0→3 花 1 | 路标 1 → 0→3 花 0 |
| 04P3 | 首战剩 2 次，盾 0 | 首战剩 0 次，盾 0 | 首战剩 2 次，盾 16 |
| 04P4 | 本章经验 0 | 本章经验 0 | 本章经验 4 |
| 04S1 | 6 号 → search，剩 1 | 6 号 → search，剩 1 | 6 号 → search/shop（待选），剩 1 |
| 04S2 | 9 号：needs_far，剩 2 | 9 号：needs_far，剩 2 | 9 号：改成 event，剩 1 |
| 04S3 | 1 号 → rest，剩 1，锁 true | 1 号 → rest，剩 1，锁 true | 1 号 → battle，剩 1，锁 true |
| 04S4 | 表 5 项 → rest | 表 5 项 → rest | 表 4 项 → search |

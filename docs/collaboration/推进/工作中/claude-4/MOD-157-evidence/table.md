# MOD-157 搜索额外背包与新词条各自投放（free_mode 构筑小样；同一颗种子）

## 调用点

- eligibility：RunState search_opened handler: Mod157Roll.eligibility(run, node, session) decides extra_ids (extra_bags) instead of the inline condition
- process：RunState._search_found: Mod157Roll.process(run, node, session) (record source, original _stamp_new once, verify)
- rng：NodeEvents._open_search: resume_search_rng stays = build_sample (not tied to items.extra_bags)
- save：run save: to_dict under key mod157 (receipts per node@commit)

## 交叉关 × 途径

| 开关 | 途径 | 新件 | 带词条 | 额外包候选 | 续抽 | 来源 | 本层核对 |
|---|---|---|---|---|---|---|---|
| on | 普通搜索 1 | 2 | 0 | lone_king_pack,studded_satchel | 开 | search | 通过 |
| on | 普通搜索 2 | 2 | 0 | lone_king_pack,studded_satchel | 开 | search | 通过 |
| on | 剧本点（同名两件）1 | 2 | 2 | lone_king_pack,studded_satchel | 开 | search | 通过 |
| on | 剧本点（同名两件）2 | 2 | 2 | lone_king_pack,studded_satchel | 开 | search | 通过 |
| on | 资源点 | 2 | 0 | —（resource） | 开 | search | 通过 |
| on | 宝箱 | 2 | 0 | —（not_search） | 开 | 无 | 通过 |
| on | 发掘 | 1 | 0 | —（not_search） | 开 | 无 | 通过 |
| bags_off | 普通搜索 1 | 2 | 0 | —（off） | 开 | search | 通过 |
| bags_off | 普通搜索 2 | 2 | 0 | —（off） | 开 | search | 通过 |
| bags_off | 剧本点（同名两件）1 | 2 | 2 | —（off） | 开 | search | 通过 |
| bags_off | 剧本点（同名两件）2 | 2 | 2 | —（off） | 开 | search | 通过 |
| bags_off | 资源点 | 2 | 0 | —（resource） | 开 | search | 通过 |
| bags_off | 宝箱 | 2 | 0 | —（not_search） | 开 | 无 | 通过 |
| bags_off | 发掘 | 1 | 0 | —（not_search） | 开 | 无 | 通过 |
| affix_off | 普通搜索 1 | 2 | 0 | lone_king_pack,studded_satchel | 开 | search | 通过 |
| affix_off | 普通搜索 2 | 2 | 0 | lone_king_pack,studded_satchel | 开 | search | 通过 |
| affix_off | 剧本点（同名两件）1 | 2 | 0 | lone_king_pack,studded_satchel | 开 | search | 通过 |
| affix_off | 剧本点（同名两件）2 | 2 | 0 | lone_king_pack,studded_satchel | 开 | search | 通过 |
| affix_off | 资源点 | 2 | 0 | —（resource） | 开 | search | 通过 |
| affix_off | 宝箱 | 2 | 0 | —（not_search） | 开 | 无 | 通过 |
| affix_off | 发掘 | 1 | 0 | —（not_search） | 开 | 无 | 通过 |
| both_off | 普通搜索 1 | 2 | 0 | —（off） | 开 | search | 通过 |
| both_off | 普通搜索 2 | 2 | 0 | —（off） | 开 | search | 通过 |
| both_off | 剧本点（同名两件）1 | 2 | 0 | —（off） | 开 | search | 通过 |
| both_off | 剧本点（同名两件）2 | 2 | 0 | —（off） | 开 | search | 通过 |
| both_off | 资源点 | 2 | 0 | —（resource） | 开 | search | 通过 |
| both_off | 宝箱 | 2 | 0 | —（not_search） | 开 | 无 | 通过 |
| both_off | 发掘 | 1 | 0 | —（not_search） | 开 | 无 | 通过 |

# QA-Bag-Access · 两只新包不进正数保底位（修复线）

记录 [QA-Bag-Access](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Bag-Access.md) · 2A 候选 [#1442](https://github.com/oZlUche/packsoudc/pull/1442) `b6ab4af23` · 修复分支 `fix/QA-Bag-Access` → `collab/p06-2a-bag-access-r1`。

## 原因

`SearchSession.draw_items` 的保底位和普通位共用一份候选（含 P06-2A 显式放行的信使背囊、牺牲匣），`_draw_at_least` 又按放行档位（蓝 2）比下限，所以下限 1、2 的保底位都能抽中两只新包。2A 自测「下限 2 能抽到」把这个当成了要求。

## 改了什么

- `core/run/search_session.gd`
  - 原始下限为正的保底位改用没有 `p_tier` 时的原候选、原权重（旧两包照旧走 `p_extra`）。降档（被 rarity_cap 夹低）也看原始下限，照样不放行。
  - 下限 ≤ 0 的位和普通位不变，两只新包照旧能出。
  - `_draw_at_least` 去掉 `p_tier` 参数，只按道具自己的稀有度比，正数下限没有别的入口能放进新包。
  - 新增 `draw_items(..., p_slots)` 与只读的 `SearchSession.last_slots`：按洗牌前的顺序记每一位 `{id, floor}`，普通位记 -1。不存档。
  - 没有放行名单时（旧局、资源点、材料回落、关着来源），候选和权重与改前完全一样。
- `tests/run/test_p06_bag_access.gd`
  - 原「下限 2 能抽到」改为：下限 0 的位能抽到，下限 2 的保底位抽不到。
  - 牺牲匣自然路线 `5/41/2` 原本出在保底位，改用重跑工具后的 `28/27/1`。信使背囊 `21/10/3` 不变。
- 新套件 `tests/run/test_qa_bag_access.gd`，共 32 项：
  - `run_real_floor`：正式废墟新局开来源，难度 ascension_2，真实普通点会话下限表 [1, 1, 0]、进阶点 [2, 1, 1]，用会话自己的参数抽。普通点 4000 次：保底位新包 0 次，信使背囊、牺牲匣在下限 0 的位分开计数，两只都出。进阶点 1000 次：没有任意位，两只新包都不出（设计如此），旧两包照旧进保底位。另做一次真实 `search()`，核对 `last_slots` 前几位就是下限表。
  - `run_same_draws`：同一颗种子下，放行与不放行的件数相同，正数保底位逐位抽到同一件。原档位概率和其他候选的相对权重没有变化。下限表取 [1,1,0]、[2,1,1]、[3,2]、[]，各 150 颗种子。
  - `run_positive_only`：下限表全为正数且没有普通位时，新包 0 次。上限压到绿、新包按绿档放行时，新包也是 0 次。

## 结果

| 命令 | 结果 |
|---|---|
| `godot --headless --path . --import` | 退出 0 |
| `tools/check_scripts.gd` | 1366 个脚本，无解析错误 |
| `-- test_qa_bag_access` | 32 通过，退出 0（约 68 秒） |
| 变异：正数保底位分支改成 `elif false:` | 7/32 失败，见 [mutation_floor_slot.txt](evidence/2026-12-15-qa-bag-access/mutation_floor_slot.txt) |
| `-- test_p06_bag_access`（含界面） | 169 通过 |
| `-- test_p06` / `test_p04` / `test_p00` / `test_material_nodes_267` / `test_fusion_reform_c` / `test_node_events` | 377 / 2196 / 229 / 63 / 21 / 253，全部通过 |
| `tools/p06/bag_seeds.gd -- 1 60` | 开来源 1919 次普通搜索：信使背囊 4、牺牲匣 3，旧两包 7/8，资源点 0。见 [bag_seeds_after.txt](evidence/2026-12-15-qa-bag-access/bag_seeds_after.txt) |
| `tools/warnings.sh` | 我的改动 0 条。2A 分支原有 2 条：`tests/ui/test_p06_bag_access_ui.gd:5` SHADOWED_GLOBAL_IDENTIFIER（Warehouse）、`ui/game/meta_screen.gd:560` SHADOWED_VARIABLE（page）。不在本单范围，转检验区 |

## 待核与交接

- 进阶点在 A2 的下限表是 [2, 1, 1]，每次 1～2 件，没有任意位，所以 A2 起进阶普通搜索点不会出两只新包。普通点仍可出。这是「只进下限 0 主抽位」的直接后果，记录在此，由主 Codex 判断是否符合预期。
- 记录第三条（存读名单遇到外来 ID 或非法档位、真实行走带入）属排查线补验，本单未做。
- 截图、真人行走待统一验证。

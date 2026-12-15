# P07-1H 牌池预览 · 逐样例对照

由 `tools/p07/earth_pool_preview.gd -- --table=<out.md>` 生成。期望 = 默认可抽减去这一张；实际 = 独立副本把这一张记成本局移除后重算的可抽（`LevelModule.eligible`）。

## default · 奉 `earth` · 普通选牌可抽 25 张（每次摆 3 张）· 质变位 10 张

| 可排除 | 名字 | 期望少掉 | 实际少掉 | 新增 | 每次摆出 | 质变位不变 | 一致 |
|---|---|---|---|---|---|---|---|
| `god_earth_camp` | 驻扎 | `god_earth_camp` | `god_earth_camp` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_dig` | 发掘 | `god_earth_dig` | `god_earth_dig` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_gem` | 宝石化 | `god_earth_gem` | `god_earth_gem` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_grounded` | 脚踏实地 | `god_earth_grounded` | `god_earth_grounded` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_heavy` | 万钧 | `god_earth_heavy` | `god_earth_heavy` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_jade` | 玉石俱焚 | `god_earth_jade` | `god_earth_jade` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_quake` | 反震 | `god_earth_quake` | `god_earth_quake` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_ram` | 冲撞 | `god_earth_ram` | `god_earth_ram` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_ranges` | 层峦 | `god_earth_ranges` | `god_earth_ranges` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_select` | 甄选 | `god_earth_select` | `god_earth_select` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_sisyphus` | 西西弗斯 | `god_earth_sisyphus` | `god_earth_sisyphus` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_strive` | 自强不息 | `god_earth_strive` | `god_earth_strive` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_thick` | 厚实 | `god_earth_thick` | `god_earth_thick` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_tunnel` | 密道 | `god_earth_tunnel` | `god_earth_tunnel` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_vital` | 生机 | `god_earth_vital` | `god_earth_vital` | 无 | 3 → 3 | 是 | 是 |

| 不可排除 | 名字 | 状态 | 原因 | 还需要它的牌 |
|---|---|---|---|---|
| `god_earth_compress` | 压缩 | protected | `prereq` | god_earth_refine |
| `god_earth_echo` | 大地共鸣 | protected | `qual` | - |
| `god_earth_echo_up` | 大地共鸣（升级） | unavailable | `base:god_earth_echo` | - |
| `god_earth_light` | 举重若轻 | protected | `qual` | - |
| `god_earth_light_up` | 举重若轻（升级） | unavailable | `base:god_earth_light` | - |
| `god_earth_myriad` | 万象 | protected | `qual` | - |
| `god_earth_myriad_up` | 万象（升级） | unavailable | `base:god_earth_myriad` | - |
| `god_earth_pillar` | 支柱 | protected | `qual` | - |
| `god_earth_pillar_sky` | 擎天一柱 | unavailable | `after:god_earth_pillar` | - |
| `god_earth_pillar_up` | 支柱（升级） | unavailable | `base:god_earth_pillar` | - |
| `god_earth_practice` | 修行 | protected | `qual` | - |
| `god_earth_practice_up` | 修行（升级） | unavailable | `base:god_earth_practice` | - |
| `god_earth_refine` | 提炼 | unavailable | `after:god_earth_compress` | - |
| `god_earth_rock` | 磐石 | protected | `qual` | - |
| `god_earth_rock_up` | 磐石（升级） | unavailable | `base:god_earth_rock` | - |
| `god_earth_select_0` | 甄选 | unavailable | `hidden` | - |
| `god_earth_select_1` | 甄选 | unavailable | `hidden` | - |
| `god_earth_select_2` | 甄选 | unavailable | `hidden` | - |
| `god_earth_sky` | 天光 | protected | `qual` | - |
| `god_earth_sky_up` | 天光（升级） | unavailable | `base:god_earth_sky` | - |
| `god_earth_stone` | 基石 | protected | `qual` | - |
| `god_earth_stone_up` | 基石（升级） | unavailable | `base:god_earth_stone` | - |
| `god_earth_toil` | 苦劳 | protected | `qual` | - |
| `god_earth_toil_up` | 苦劳（升级） | unavailable | `base:god_earth_toil` | - |
| `god_earth_train` | 锻炼 | protected | `qual` | - |
| `god_earth_train_up` | 锻炼（升级） | unavailable | `base:god_earth_train` | - |

## prereq · 奉 `earth` · 普通选牌可抽 26 张（每次摆 3 张）· 质变位 10 张

| 可排除 | 名字 | 期望少掉 | 实际少掉 | 新增 | 每次摆出 | 质变位不变 | 一致 |
|---|---|---|---|---|---|---|---|
| `god_earth_camp` | 驻扎 | `god_earth_camp` | `god_earth_camp` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_dig` | 发掘 | `god_earth_dig` | `god_earth_dig` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_gem` | 宝石化 | `god_earth_gem` | `god_earth_gem` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_grounded` | 脚踏实地 | `god_earth_grounded` | `god_earth_grounded` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_heavy` | 万钧 | `god_earth_heavy` | `god_earth_heavy` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_jade` | 玉石俱焚 | `god_earth_jade` | `god_earth_jade` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_pillar_sky` | 擎天一柱 | `god_earth_pillar_sky` | `god_earth_pillar_sky` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_quake` | 反震 | `god_earth_quake` | `god_earth_quake` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_ram` | 冲撞 | `god_earth_ram` | `god_earth_ram` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_ranges` | 层峦 | `god_earth_ranges` | `god_earth_ranges` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_refine` | 提炼 | `god_earth_refine` | `god_earth_refine` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_select` | 甄选 | `god_earth_select` | `god_earth_select` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_sisyphus` | 西西弗斯 | `god_earth_sisyphus` | `god_earth_sisyphus` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_strive` | 自强不息 | `god_earth_strive` | `god_earth_strive` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_thick` | 厚实 | `god_earth_thick` | `god_earth_thick` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_tunnel` | 密道 | `god_earth_tunnel` | `god_earth_tunnel` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_vital` | 生机 | `god_earth_vital` | `god_earth_vital` | 无 | 3 → 3 | 是 | 是 |

| 不可排除 | 名字 | 状态 | 原因 | 还需要它的牌 |
|---|---|---|---|---|
| `god_earth_compress` | 压缩 | unavailable | `taken` | - |
| `god_earth_echo` | 大地共鸣 | unavailable | `taken` | - |
| `god_earth_echo_up` | 大地共鸣（升级） | protected | `upgrade` | - |
| `god_earth_light` | 举重若轻 | unavailable | `taken` | - |
| `god_earth_light_up` | 举重若轻（升级） | protected | `upgrade` | - |
| `god_earth_myriad` | 万象 | unavailable | `taken` | - |
| `god_earth_myriad_up` | 万象（升级） | protected | `upgrade` | - |
| `god_earth_pillar` | 支柱 | unavailable | `taken` | - |
| `god_earth_pillar_up` | 支柱（升级） | protected | `upgrade` | - |
| `god_earth_practice` | 修行 | unavailable | `taken` | - |
| `god_earth_practice_up` | 修行（升级） | protected | `upgrade` | - |
| `god_earth_rock` | 磐石 | unavailable | `taken` | - |
| `god_earth_rock_up` | 磐石（升级） | protected | `upgrade` | - |
| `god_earth_select_0` | 甄选 | unavailable | `hidden` | - |
| `god_earth_select_1` | 甄选 | unavailable | `hidden` | - |
| `god_earth_select_2` | 甄选 | unavailable | `hidden` | - |
| `god_earth_sky` | 天光 | unavailable | `taken` | - |
| `god_earth_sky_up` | 天光（升级） | protected | `upgrade` | - |
| `god_earth_stone` | 基石 | unavailable | `taken` | - |
| `god_earth_stone_up` | 基石（升级） | protected | `upgrade` | - |
| `god_earth_toil` | 苦劳 | unavailable | `taken` | - |
| `god_earth_toil_up` | 苦劳（升级） | protected | `upgrade` | - |
| `god_earth_train` | 锻炼 | unavailable | `taken` | - |
| `god_earth_train_up` | 锻炼（升级） | protected | `upgrade` | - |

## all_quals · 奉 `earth` · 普通选牌可抽 26 张（每次摆 3 张）· 质变位 9 张（改出通用牌）

| 可排除 | 名字 | 期望少掉 | 实际少掉 | 新增 | 每次摆出 | 质变位不变 | 一致 |
|---|---|---|---|---|---|---|---|
| `god_earth_camp` | 驻扎 | `god_earth_camp` | `god_earth_camp` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_dig` | 发掘 | `god_earth_dig` | `god_earth_dig` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_gem` | 宝石化 | `god_earth_gem` | `god_earth_gem` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_grounded` | 脚踏实地 | `god_earth_grounded` | `god_earth_grounded` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_heavy` | 万钧 | `god_earth_heavy` | `god_earth_heavy` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_jade` | 玉石俱焚 | `god_earth_jade` | `god_earth_jade` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_pillar_sky` | 擎天一柱 | `god_earth_pillar_sky` | `god_earth_pillar_sky` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_quake` | 反震 | `god_earth_quake` | `god_earth_quake` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_ram` | 冲撞 | `god_earth_ram` | `god_earth_ram` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_ranges` | 层峦 | `god_earth_ranges` | `god_earth_ranges` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_select` | 甄选 | `god_earth_select` | `god_earth_select` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_sisyphus` | 西西弗斯 | `god_earth_sisyphus` | `god_earth_sisyphus` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_strive` | 自强不息 | `god_earth_strive` | `god_earth_strive` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_thick` | 厚实 | `god_earth_thick` | `god_earth_thick` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_tunnel` | 密道 | `god_earth_tunnel` | `god_earth_tunnel` | 无 | 3 → 3 | 是 | 是 |
| `god_earth_vital` | 生机 | `god_earth_vital` | `god_earth_vital` | 无 | 3 → 3 | 是 | 是 |

| 不可排除 | 名字 | 状态 | 原因 | 还需要它的牌 |
|---|---|---|---|---|
| `god_earth_compress` | 压缩 | protected | `prereq` | god_earth_refine |
| `god_earth_echo` | 大地共鸣 | unavailable | `taken` | - |
| `god_earth_echo_up` | 大地共鸣（升级） | unavailable | `taken` | - |
| `god_earth_light` | 举重若轻 | unavailable | `taken` | - |
| `god_earth_light_up` | 举重若轻（升级） | unavailable | `taken` | - |
| `god_earth_myriad` | 万象 | unavailable | `taken` | - |
| `god_earth_myriad_up` | 万象（升级） | unavailable | `taken` | - |
| `god_earth_pillar` | 支柱 | unavailable | `taken` | - |
| `god_earth_pillar_up` | 支柱（升级） | unavailable | `taken` | - |
| `god_earth_practice` | 修行 | unavailable | `taken` | - |
| `god_earth_practice_up` | 修行（升级） | unavailable | `taken` | - |
| `god_earth_refine` | 提炼 | unavailable | `after:god_earth_compress` | - |
| `god_earth_rock` | 磐石 | unavailable | `taken` | - |
| `god_earth_rock_up` | 磐石（升级） | unavailable | `taken` | - |
| `god_earth_select_0` | 甄选 | unavailable | `hidden` | - |
| `god_earth_select_1` | 甄选 | unavailable | `hidden` | - |
| `god_earth_select_2` | 甄选 | unavailable | `hidden` | - |
| `god_earth_sky` | 天光 | unavailable | `taken` | - |
| `god_earth_sky_up` | 天光（升级） | unavailable | `taken` | - |
| `god_earth_stone` | 基石 | unavailable | `taken` | - |
| `god_earth_stone_up` | 基石（升级） | unavailable | `taken` | - |
| `god_earth_toil` | 苦劳 | unavailable | `taken` | - |
| `god_earth_toil_up` | 苦劳（升级） | unavailable | `taken` | - |
| `god_earth_train` | 锻炼 | unavailable | `taken` | - |
| `god_earth_train_up` | 锻炼（升级） | unavailable | `taken` | - |

# P07-T14 A1 / A2 对照表

A1 可测 `ba3069e92`，A2 可测 `ae6fb6a6f`（本表在 `de1a3dba3` 上重出，核心未变；之后只改界面）。命令：`godot --headless --path . --script res://tools/p07/p07_trial_appraiser.gd -- --table`，退出码 0。


**样本**（编号 = 演练 uid；号 = 同名两件的编号；每槽：当前词条 · 原规则判定 · 真实候选，只给验收看，窗口确认前不露）

| 样本 | 列表顺序 | 持有 | 件 | 号 | 词条 | 每槽 | 已查过 | 鉴定资格 | 能达标的件 |
|---|---|---|---|---|---|---|---|---|---|
| pair | 1401+1402+1403+1404 | 08P2 | 1401 bone_broadsword | 1 | [flat, edge] | 0 flat · 可查 · pct<br>1 edge · 可查 · pct/room | — | 有 | 1401 |
| pair | 1401+1402+1403+1404 | 08P2 | 1402 bone_broadsword | 2 | [flat, pct] | 0 flat · fixed · edge/room<br>1 pct · 可查 · edge/room | — | 有 |  |
| pair | 1401+1402+1403+1404 | 08P2 | 1403 chain_mail | — | [pct] | 0 pct · 可查 · flat/edge/room | 0 | trunk |  |
| pair | 1401+1402+1403+1404 | 08P2 | 1404 kite_shield | — | [flat, room] | 0 flat · slot_empty · 无<br>1 room · 可查 · edge | 1 | trunk |  |
| swapped | 1402+1401+1403+1404 | 08P2 | 1402 bone_broadsword | 2 | [flat, pct] | 0 flat · fixed · edge/room<br>1 pct · 可查 · edge/room | — | 有 |  |
| swapped | 1402+1401+1403+1404 | 08P2 | 1401 bone_broadsword | 1 | [flat, edge] | 0 flat · 可查 · pct<br>1 edge · 可查 · pct/room | — | 有 | 1401 |
| swapped | 1402+1401+1403+1404 | 08P2 | 1403 chain_mail | — | [pct] | 0 pct · 可查 · flat/edge/room | 0 | trunk |  |
| swapped | 1402+1401+1403+1404 | 08P2 | 1404 kite_shield | — | [flat, room] | 0 flat · slot_empty · 无<br>1 room · 可查 · edge | 1 | trunk |  |
| moved | 1401+1402+1403+1404 | 08P2 | 1401 bone_broadsword | 1 | [flat, edge] | 0 flat · fixed · pct<br>1 edge · 可查 · pct/room | — | 有 |  |
| moved | 1401+1402+1403+1404 | 08P2 | 1402 bone_broadsword | 2 | [flat, pct] | 0 flat · 可查 · edge/room<br>1 pct · 可查 · edge/room | — | 有 | 1402 |
| moved | 1401+1402+1403+1404 | 08P2 | 1403 chain_mail | — | [pct] | 0 pct · 可查 · flat/edge/room | 0 | trunk |  |
| moved | 1401+1402+1403+1404 | 08P2 | 1404 kite_shield | — | [flat, room] | 0 flat · slot_empty · 无<br>1 room · 可查 · edge | 1 | trunk |  |
| no_p2 | 1401+1402+1403+1404 | 无 08P2 | 1401 bone_broadsword | 1 | [flat, edge] | 0 flat · 可查 · pct<br>1 edge · 可查 · pct/room | — | 有 |  |
| no_p2 | 1401+1402+1403+1404 | 无 08P2 | 1402 bone_broadsword | 2 | [flat, pct] | 0 flat · fixed · edge/room<br>1 pct · 可查 · edge/room | — | 有 |  |
| no_p2 | 1401+1402+1403+1404 | 无 08P2 | 1403 chain_mail | — | [pct] | 0 pct · 可查 · flat/edge/room | 0 | trunk |  |
| no_p2 | 1401+1402+1403+1404 | 无 08P2 | 1404 kite_shield | — | [flat, room] | 0 flat · slot_empty · 无<br>1 room · 可查 · edge | 1 | trunk |  |
| empty | 1411+1412+1403+1404 | 08P2 | 1411 knight_plate | 1 | [flat, pct, edge] | 0 flat · slot_empty · 无<br>1 pct · slot_empty · 无<br>2 edge · 可查 · room | — | trunk |  |
| empty | 1411+1412+1403+1404 | 08P2 | 1412 knight_plate | 2 | [flat, pct] | 0 flat · 可查 · edge/room<br>1 pct · 可查 · edge/room | — | trunk | 1412 |
| empty | 1411+1412+1403+1404 | 08P2 | 1403 chain_mail | — | [pct] | 0 pct · 可查 · flat/edge/room | 0 | trunk |  |
| empty | 1411+1412+1403+1404 | 08P2 | 1404 kite_shield | — | [flat, room] | 0 flat · slot_empty · 无<br>1 room · 可查 · edge | 1 | trunk |  |
| seen_one | 1401+1402+1403+1404 | 08P2 | 1401 bone_broadsword | 1 | [flat, edge] | 0 flat · 可查 · pct<br>1 edge · 可查 · pct/room | 0 | 有 |  |
| seen_one | 1401+1402+1403+1404 | 08P2 | 1402 bone_broadsword | 2 | [flat, pct] | 0 flat · fixed · edge/room<br>1 pct · 可查 · edge/room | — | 有 |  |
| seen_one | 1401+1402+1403+1404 | 08P2 | 1403 chain_mail | — | [pct] | 0 pct · 可查 · flat/edge/room | — | trunk |  |
| seen_one | 1401+1402+1403+1404 | 08P2 | 1404 kite_shield | — | [flat, room] | 0 flat · slot_empty · 无<br>1 room · 可查 · edge | 1 | trunk |  |

**A1 对照**（每行从初态起按步骤走；判定 = 与初态比：同一实例新增的槽、扣次、鉴定状态与每件鉴定资格）

| 行 | 样本 | 步骤 | 拒绝 | 新增最多的件 | 新增的槽 | 扣次 | 剩余 | 鉴定保留 | 差距 | 达标 |
|---|---|---|---|---|---|---|---|---|---|---|
| start | pair | （不动） | — | — | — | 0 | 1 | 是 | untried | 否 |
| no1_both | pair | 点 1401 的 0 槽 → 点 1401 的 1 槽 → 确认 | — | 1401 | 0+1 | 1 | 0 | 是 | — | 是 |
| no1_one | pair | 点 1401 的 0 槽 → 确认 | — | 1401 | 0 | 1 | 0 | 是 | one_slot | 否 |
| no2_one | pair | 点 1402 的 1 槽 → 确认 | — | 1402 | 1 | 1 | 0 | 是 | one_slot | 否 |
| no2_fixed | pair | 点 1402 的 0 槽 | fixed | — | — | — | — | — | — | — |
| cross | pair | 点 1401 的 0 槽 → 点 1402 的 1 槽 | cross | — | — | — | — | — | — | — |
| same_twice | pair | 点 1401 的 0 槽 → 点 1401 的 0 槽 → 确认 | no_pick | — | — | — | — | — | — | — |
| raw_same_slot | pair | 直接请求 1401 [0, 0] | bad_slot | — | — | — | — | — | — | — |
| raw_fixed | pair | 直接请求 1402 [0, 1] | fixed | — | — | — | — | — | — | — |
| stale | pair | 点 1401 的 0 槽 → 点 1401 的 1 槽 → 按旧版本确认 | stale | — | — | — | — | — | — | — |
| switch_drops | pair | 点 1401 的 0 槽 → 换到 1402 → 点 1402 的 1 槽 → 确认 | — | 1402 | 1 | 1 | 0 | 是 | one_slot | 否 |
| one_then_both | pair | 点 1401 的 0 槽 → 确认 → 点 1401 的 0 槽 → 点 1401 的 1 槽 → 确认 | no_checks | — | — | — | — | — | — | — |
| retry | pair | 点 1401 的 0 槽 → 确认 → 重试 | — | — | — | 0 | 1 | 是 | untried | 否 |
| mail_again | pair | 点 1403 的 0 槽 → 确认 | — | — | — | 0 | 1 | 是 | untried | 否 |
| kite_slot0_empty | pair | 点 1404 的 0 槽 | slot_empty | — | — | — | — | — | — | — |
| swapped_no1_both | swapped | 点 1401 的 0 槽 → 点 1401 的 1 槽 → 确认 | — | 1401 | 0+1 | 1 | 0 | 是 | — | 是 |
| moved_no1_fixed | moved | 点 1401 的 0 槽 | fixed | — | — | — | — | — | — | — |
| moved_no2_both | moved | 点 1402 的 0 槽 → 点 1402 的 1 槽 → 确认 | — | 1402 | 0+1 | 1 | 0 | 是 | — | 是 |
| no_p2_two | no_p2 | 点 1401 的 0 槽 → 点 1401 的 1 槽 | too_many | — | — | — | — | — | — | — |
| no_p2_one | no_p2 | 点 1401 的 0 槽 → 确认 | — | 1401 | 0 | 1 | 0 | 是 | one_slot | 否 |
| empty_no1_slot0 | empty | 点 1411 的 0 槽 | slot_empty | — | — | — | — | — | — | — |
| empty_no1_slot2 | empty | 点 1411 的 2 槽 → 确认 | — | 1411 | 2 | 1 | 0 | 是 | one_slot | 否 |
| empty_no2_both | empty | 点 1412 的 0 槽 → 点 1412 的 1 槽 → 确认 | — | 1412 | 0+1 | 1 | 0 | 是 | — | 是 |

**A2 对照**（1 号已看一槽、到下一章、卸下与放回、换成同名另一件、关窗再开；只算第 1 章；剩余 = 第 1 章的）

| 行 | 样本 | 步骤 | 拒绝 | 新增最多的件 | 新增的槽 | 扣次 | 剩余 | 鉴定保留 | 差距 | 达标 |
|---|---|---|---|---|---|---|---|---|---|---|
| seen_start | seen_one | （不动） | — | — | — | 0 | 1 | 是 | untried | 否 |
| seen_new_old | seen_one | 点 1401 的 0 槽 → 点 1401 的 1 槽 → 确认 | — | 1401 | 1 | 1 | 0 | 是 | one_slot | 否 |
| seen_all_old_at_zero | seen_one | 点 1401 的 0 槽 → 点 1401 的 1 槽 → 确认 → 点 1401 的 0 槽 → 点 1401 的 1 槽 → 确认 | — | 1401 | 1 | 1 | 0 | 是 | one_slot | 否 |
| seen_old_only | seen_one | 点 1401 的 0 槽 → 确认 | — | — | — | 0 | 1 | 是 | untried | 否 |
| seen_new_at_zero | seen_one | 点 1401 的 1 槽 → 确认 → 点 1402 的 1 槽 → 确认 | no_checks | — | — | — | — | — | — | — |
| next_then_both | pair | 到下一章 → 点 1401 的 0 槽 → 点 1401 的 1 槽 → 确认 | — | — | — | 0 | 1 | 是 | untried | 否 |
| one_next_again | pair | 点 1401 的 0 槽 → 确认 → 到下一章 → 点 1401 的 0 槽 → 确认 | — | 1401 | 0 | 1 | 0 | 是 | one_slot | 否 |
| unload_drops_pick | pair | 点 1401 的 0 槽 → 卸下 1401 → 按旧版本确认 | stale | — | — | — | — | — | — | — |
| unloaded_slot | pair | 卸下 1401 → 点 1401 的 0 槽 | gone | — | — | — | — | — | — | — |
| unload_back_both | pair | 卸下 1401 → 放回 1401 → 点 1401 的 0 槽 → 点 1401 的 1 槽 → 确认 | — | 1401 | 0+1 | 1 | 0 | 是 | — | 是 |
| replace_drops_pick | pair | 点 1401 的 0 槽 → 1401 换成同名另一件 → 按旧版本确认 | stale | — | — | — | — | — | — | — |
| replace_old_gone | pair | 1401 换成同名另一件 → 直接请求 1401 [0, 1] | no_piece | — | — | — | — | — | — | — |
| replace_both | pair | 1401 换成同名另一件 → 点 1501 的 0 槽 → 点 1501 的 1 槽 → 确认 | — | 1501 | 0+1 | 1 | 0 | 是 | — | 是 |
| reopen_drops_pick | pair | 点 1401 的 0 槽 → 点 1401 的 1 槽 → 关窗再开 → 按旧版本确认 | stale | — | — | — | — | — | — | — |
| reopen_keeps_record | pair | 点 1401 的 0 槽 → 确认 → 关窗再开 | — | 1401 | 0 | 1 | 0 | 是 | one_slot | 否 |
TABLE OK · A1 23 rows · A2 15 rows · 0 mismatches

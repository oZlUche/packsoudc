`godot --headless --path . --script res://tools/mod_402_count_forms.gd -- --table`（Godot 4.7.1），退出 0。

# MOD-402 单复数与语言回退
子进程：`zh → en → fr → zh`，退出 0，起始语言 zh，结束 zh。
- zh 轮：与独立期望不一致 0 行
- en 轮：与独立期望不一致 0 行
- fr 轮：与独立期望不一致 0 行
- zh 轮：与独立期望不一致 0 行
- 切回 zh 后与第一轮：逐行相同，无残留

## 按数取键与填值（子进程原实现）
| 键 | n | 选到 | zh | en | fr | 占位 |
|---|---:|---|---|---|---|---|
| ledger.items | 0 | ledger.items | `0 件` | `0 items` | `0 件` | d（实填） |
| ledger.items | 1 | ledger.items_one | `1 件` | `1 item` | `1 件` | d（实填） |
| ledger.items | 2 | ledger.items | `2 件` | `2 items` | `2 件` | d（实填） |
| ledger.items | -1 | ledger.items | `-1 件` | `-1 items` | `-1 件` | d（实填） |
| ledger.items_safe | 0 | ledger.items_safe | `%d 件 · 托付 %d 件` | `%d items · %d entrusted` | `%d 件 · 托付 %d 件` | d d（只核个数） |
| ledger.items_safe | 1 | ledger.items_safe_one | `%d 件 · 托付 %d 件` | `%d item · %d entrusted` | `%d 件 · 托付 %d 件` | d d（只核个数） |
| ledger.items_safe | 2 | ledger.items_safe | `%d 件 · 托付 %d 件` | `%d items · %d entrusted` | `%d 件 · 托付 %d 件` | d d（只核个数） |
| ledger.items_safe | -1 | ledger.items_safe | `%d 件 · 托付 %d 件` | `%d items · %d entrusted` | `%d 件 · 托付 %d 件` | d d（只核个数） |
| records.ledger | 0 | records.ledger | `%d 局 · 总分 %d · 图鉴 %d / %d · ` | `%d runs · score %d · collection %d / %d · ` | `%d 局 · 总分 %d · 图鉴 %d / %d · ` | d d d d（只核个数） |
| records.ledger | 1 | records.ledger_one | `%d 局 · 总分 %d · 图鉴 %d / %d · ` | `%d run · score %d · collection %d / %d · ` | `%d 局 · 总分 %d · 图鉴 %d / %d · ` | d d d d（只核个数） |
| records.ledger | 2 | records.ledger | `%d 局 · 总分 %d · 图鉴 %d / %d · ` | `%d runs · score %d · collection %d / %d · ` | `%d 局 · 总分 %d · 图鉴 %d / %d · ` | d d d d（只核个数） |
| records.ledger | -1 | records.ledger | `%d 局 · 总分 %d · 图鉴 %d / %d · ` | `%d runs · score %d · collection %d / %d · ` | `%d 局 · 总分 %d · 图鉴 %d / %d · ` | d d d d（只核个数） |
| altar.offer_line | 0 | altar.offer_line | `%d 件 · 经验值 +%d` | `%d items · XP +%d` | `%d 件 · 经验值 +%d` | d d（只核个数） |
| altar.offer_line | 1 | altar.offer_line_one | `%d 件 · 经验值 +%d` | `%d item · XP +%d` | `%d 件 · 经验值 +%d` | d d（只核个数） |
| altar.offer_line | 2 | altar.offer_line | `%d 件 · 经验值 +%d` | `%d items · XP +%d` | `%d 件 · 经验值 +%d` | d d（只核个数） |
| altar.offer_line | -1 | altar.offer_line | `%d 件 · 经验值 +%d` | `%d items · XP +%d` | `%d 件 · 经验值 +%d` | d d（只核个数） |
| altar.preview | 0 | altar.preview | `献祭 %d 件：经验值 +%d` | `Offer %d items: XP +%d` | `献祭 %d 件：经验值 +%d` | d d（只核个数） |
| altar.preview | 1 | altar.preview_one | `献祭 %d 件：经验值 +%d` | `Offer %d item: XP +%d` | `献祭 %d 件：经验值 +%d` | d d（只核个数） |
| altar.preview | 2 | altar.preview | `献祭 %d 件：经验值 +%d` | `Offer %d items: XP +%d` | `献祭 %d 件：经验值 +%d` | d d（只核个数） |
| altar.preview | -1 | altar.preview | `献祭 %d 件：经验值 +%d` | `Offer %d items: XP +%d` | `献祭 %d 件：经验值 +%d` | d d（只核个数） |
| enemy.summary | 0 | enemy.summary | `%s　生命 %d　%d 件：%s` | `%s · Health %d · %d items: %s` | `%s　生命 %d　%d 件：%s` | s d d s（只核个数） |
| enemy.summary | 1 | enemy.summary_one | `%s　生命 %d　%d 件：%s` | `%s · Health %d · %d item: %s` | `%s　生命 %d　%d 件：%s` | s d d s（只核个数） |
| enemy.summary | 2 | enemy.summary | `%s　生命 %d　%d 件：%s` | `%s · Health %d · %d items: %s` | `%s　生命 %d　%d 件：%s` | s d d s（只核个数） |
| enemy.summary | -1 | enemy.summary | `%s　生命 %d　%d 件：%s` | `%s · Health %d · %d items: %s` | `%s　生命 %d　%d 件：%s` | s d d s（只核个数） |
| log.offered | 0 | log.offered | `献祭 %d 件，%s：经验值 +%d` | `Offered %d items to %s: XP +%d` | `献祭 %d 件，%s：经验值 +%d` | d s d（只核个数） |
| log.offered | 1 | log.offered_one | `献祭 %d 件，%s：经验值 +%d` | `Offered %d item to %s: XP +%d` | `献祭 %d 件，%s：经验值 +%d` | d s d（只核个数） |
| log.offered | 2 | log.offered | `献祭 %d 件，%s：经验值 +%d` | `Offered %d items to %s: XP +%d` | `献祭 %d 件，%s：经验值 +%d` | d s d（只核个数） |
| log.offered | -1 | log.offered | `献祭 %d 件，%s：经验值 +%d` | `Offered %d items to %s: XP +%d` | `献祭 %d 件，%s：经验值 +%d` | d s d（只核个数） |
| map.row_items | 0 | map.row_items | `%d 件 · 值 [coin]%d%s` | `%d items · worth [coin]%d%s` | `%d 件 · 值 [coin]%d%s` | d d s（只核个数） |
| map.row_items | 1 | map.row_items_one | `%d 件 · 值 [coin]%d%s` | `%d item · worth [coin]%d%s` | `%d 件 · 值 [coin]%d%s` | d d s（只核个数） |
| map.row_items | 2 | map.row_items | `%d 件 · 值 [coin]%d%s` | `%d items · worth [coin]%d%s` | `%d 件 · 值 [coin]%d%s` | d d s（只核个数） |
| map.row_items | -1 | map.row_items | `%d 件 · 值 [coin]%d%s` | `%d items · worth [coin]%d%s` | `%d 件 · 值 [coin]%d%s` | d d s（只核个数） |
| meta.sell_skip_fav | 0 | meta.sell_skip_fav | `（跳过收藏 0 件）` | ` (keeps 0 favorites)` | `（跳过收藏 0 件）` | d（实填） |
| meta.sell_skip_fav | 1 | meta.sell_skip_fav_one | `（跳过收藏 1 件）` | ` (keeps 1 favorite)` | `（跳过收藏 1 件）` | d（实填） |
| meta.sell_skip_fav | 2 | meta.sell_skip_fav | `（跳过收藏 2 件）` | ` (keeps 2 favorites)` | `（跳过收藏 2 件）` | d（实填） |
| meta.sell_skip_fav | -1 | meta.sell_skip_fav | `（跳过收藏 -1 件）` | ` (keeps -1 favorites)` | `（跳过收藏 -1 件）` | d（实填） |
| node.stash | 0 | node.stash | `地上（0 件）：` | `Ground (0 items): ` | `地上（0 件）：` | d（实填） |
| node.stash | 1 | node.stash_one | `地上（1 件）：` | `Ground (1 item): ` | `地上（1 件）：` | d（实填） |
| node.stash | 2 | node.stash | `地上（2 件）：` | `Ground (2 items): ` | `地上（2 件）：` | d（实填） |
| node.stash | -1 | node.stash | `地上（-1 件）：` | `Ground (-1 items): ` | `地上（-1 件）：` | d（实填） |
| repair.dropped | 0 | repair.dropped | `0 件按版本说明移除` | `0 items were removed as the update notes say` | `0 件按版本说明移除` | d（实填） |
| repair.dropped | 1 | repair.dropped_one | `1 件按版本说明移除` | `1 item was removed as the update notes say` | `1 件按版本说明移除` | d（实填） |
| repair.dropped | 2 | repair.dropped | `2 件按版本说明移除` | `2 items were removed as the update notes say` | `2 件按版本说明移除` | d（实填） |
| repair.dropped | -1 | repair.dropped | `-1 件按版本说明移除` | `-1 items were removed as the update notes say` | `-1 件按版本说明移除` | d（实填） |
| repair.refunded | 0 | repair.refunded | `%d 件道具已随版本更新折算为 %s%d` | `%d items removed by the update were refunded for %s%d` | `%d 件道具已随版本更新折算为 %s%d` | d s d（只核个数） |
| repair.refunded | 1 | repair.refunded_one | `%d 件道具已随版本更新折算为 %s%d` | `%d item removed by the update was refunded for %s%d` | `%d 件道具已随版本更新折算为 %s%d` | d s d（只核个数） |
| repair.refunded | 2 | repair.refunded | `%d 件道具已随版本更新折算为 %s%d` | `%d items removed by the update were refunded for %s%d` | `%d 件道具已随版本更新折算为 %s%d` | d s d（只核个数） |
| repair.refunded | -1 | repair.refunded | `%d 件道具已随版本更新折算为 %s%d` | `%d items removed by the update were refunded for %s%d` | `%d 件道具已随版本更新折算为 %s%d` | d s d（只核个数） |
| repair.rehomed | 0 | repair.rehomed | `0 件放不回原位，换了位置` | `0 items did not fit their old spot and were moved` | `0 件放不回原位，换了位置` | d（实填） |
| repair.rehomed | 1 | repair.rehomed_one | `1 件放不回原位，换了位置` | `1 item did not fit its old spot and was moved` | `1 件放不回原位，换了位置` | d（实填） |
| repair.rehomed | 2 | repair.rehomed | `2 件放不回原位，换了位置` | `2 items did not fit their old spot and were moved` | `2 件放不回原位，换了位置` | d（实填） |
| repair.rehomed | -1 | repair.rehomed | `-1 件放不回原位，换了位置` | `-1 items did not fit their old spot and were moved` | `-1 件放不回原位，换了位置` | d（实填） |
| repair.replaced | 0 | repair.replaced | `0 件换成了新版本里的对应道具` | `0 items were replaced with their new versions` | `0 件换成了新版本里的对应道具` | d（实填） |
| repair.replaced | 1 | repair.replaced_one | `1 件换成了新版本里的对应道具` | `1 item was replaced with its new version` | `1 件换成了新版本里的对应道具` | d（实填） |
| repair.replaced | 2 | repair.replaced | `2 件换成了新版本里的对应道具` | `2 items were replaced with their new versions` | `2 件换成了新版本里的对应道具` | d（实填） |
| repair.replaced | -1 | repair.replaced | `-1 件换成了新版本里的对应道具` | `-1 items were replaced with their new versions` | `-1 件换成了新版本里的对应道具` | d（实填） |
| safe.title_count | 0 | safe.title_count | `托付　%d × %d 格　%d 件` | `Entrust · %d × %d cells · %d items` | `托付　%d × %d 格　%d 件` | d d d（只核个数） |
| safe.title_count | 1 | safe.title_count_one | `托付　%d × %d 格　%d 件` | `Entrust · %d × %d cells · %d item` | `托付　%d × %d 格　%d 件` | d d d（只核个数） |
| safe.title_count | 2 | safe.title_count | `托付　%d × %d 格　%d 件` | `Entrust · %d × %d cells · %d items` | `托付　%d × %d 格　%d 件` | d d d（只核个数） |
| safe.title_count | -1 | safe.title_count | `托付　%d × %d 格　%d 件` | `Entrust · %d × %d cells · %d items` | `托付　%d × %d 格　%d 件` | d d d（只核个数） |
| setup.ground_count | 0 | setup.ground_count | `地上　0 件` | `Ground · 0 items` | `地上　0 件` | d（实填） |
| setup.ground_count | 1 | setup.ground_count_one | `地上　1 件` | `Ground · 1 item` | `地上　1 件` | d（实填） |
| setup.ground_count | 2 | setup.ground_count | `地上　2 件` | `Ground · 2 items` | `地上　2 件` | d（实填） |
| setup.ground_count | -1 | setup.ground_count | `地上　-1 件` | `Ground · -1 items` | `地上　-1 件` | d（实填） |
| tip.battle_data | 0 | tip.battle_data | `%s　生命 %d　%d 件：%s` | `%s  Health %d  %d items: %s` | `%s　生命 %d　%d 件：%s` | s d d s（只核个数） |
| tip.battle_data | 1 | tip.battle_data_one | `%s　生命 %d　%d 件：%s` | `%s  Health %d  %d item: %s` | `%s　生命 %d　%d 件：%s` | s d d s（只核个数） |
| tip.battle_data | 2 | tip.battle_data | `%s　生命 %d　%d 件：%s` | `%s  Health %d  %d items: %s` | `%s　生命 %d　%d 件：%s` | s d d s（只核个数） |
| tip.battle_data | -1 | tip.battle_data | `%s　生命 %d　%d 件：%s` | `%s  Health %d  %d items: %s` | `%s　生命 %d　%d 件：%s` | s d d s（只核个数） |
| tip.cycle_slots | 0 | tip.cycle_slots | `装载槽 [b]%d[/b] 个：装上魔晶石后顺时针轮流读，颗间 [b]%s[/b] 秒，一轮后歇 [b]%s[/b] 秒` | `[b]%d[/b] loading slots: loaded Crystals fire in turn, clockwise, [b]%s[/b]s between shots, [b]%s[/b]s rest after each round` | `装载槽 [b]%d[/b] 个：装上魔晶石后顺时针轮流读，颗间 [b]%s[/b] 秒，一轮后歇 [b]%s[/b] 秒` | d s s（只核个数） |
| tip.cycle_slots | 1 | tip.cycle_slots_one | `装载槽 [b]%d[/b] 个：装上魔晶石后顺时针轮流读，颗间 [b]%s[/b] 秒，一轮后歇 [b]%s[/b] 秒` | `[b]%d[/b] loading slot: loaded Crystals fire in turn, clockwise, [b]%s[/b]s between shots, [b]%s[/b]s rest after each round` | `装载槽 [b]%d[/b] 个：装上魔晶石后顺时针轮流读，颗间 [b]%s[/b] 秒，一轮后歇 [b]%s[/b] 秒` | d s s（只核个数） |
| tip.cycle_slots | 2 | tip.cycle_slots | `装载槽 [b]%d[/b] 个：装上魔晶石后顺时针轮流读，颗间 [b]%s[/b] 秒，一轮后歇 [b]%s[/b] 秒` | `[b]%d[/b] loading slots: loaded Crystals fire in turn, clockwise, [b]%s[/b]s between shots, [b]%s[/b]s rest after each round` | `装载槽 [b]%d[/b] 个：装上魔晶石后顺时针轮流读，颗间 [b]%s[/b] 秒，一轮后歇 [b]%s[/b] 秒` | d s s（只核个数） |
| tip.cycle_slots | -1 | tip.cycle_slots | `装载槽 [b]%d[/b] 个：装上魔晶石后顺时针轮流读，颗间 [b]%s[/b] 秒，一轮后歇 [b]%s[/b] 秒` | `[b]%d[/b] loading slots: loaded Crystals fire in turn, clockwise, [b]%s[/b]s between shots, [b]%s[/b]s rest after each round` | `装载槽 [b]%d[/b] 个：装上魔晶石后顺时针轮流读，颗间 [b]%s[/b] 秒，一轮后歇 [b]%s[/b] 秒` | d s s（只核个数） |
| tip.cycle_slots_ammo | 0 | tip.cycle_slots_ammo | `装填格 [b]0[/b] 个：放上箭，每一发加上箭的伤害` | `[b]0[/b] loading slots: put Arrows on them and each shot adds their damage` | `装填格 [b]0[/b] 个：放上箭，每一发加上箭的伤害` | d（实填） |
| tip.cycle_slots_ammo | 1 | tip.cycle_slots_ammo_one | `装填格 [b]1[/b] 个：放上箭，每一发加上箭的伤害` | `[b]1[/b] loading slot: put an Arrow on it and each shot adds their damage` | `装填格 [b]1[/b] 个：放上箭，每一发加上箭的伤害` | d（实填） |
| tip.cycle_slots_ammo | 2 | tip.cycle_slots_ammo | `装填格 [b]2[/b] 个：放上箭，每一发加上箭的伤害` | `[b]2[/b] loading slots: put Arrows on them and each shot adds their damage` | `装填格 [b]2[/b] 个：放上箭，每一发加上箭的伤害` | d（实填） |
| tip.cycle_slots_ammo | -1 | tip.cycle_slots_ammo | `装填格 [b]-1[/b] 个：放上箭，每一发加上箭的伤害` | `[b]-1[/b] loading slots: put Arrows on them and each shot adds their damage` | `装填格 [b]-1[/b] 个：放上箭，每一发加上箭的伤害` | d（实填） |
| unit.item | 0 | unit.item | `0 件` | `0 items` | `0 件` | d（实填） |
| unit.item | 1 | unit.item_one | `1 件` | `1 item` | `1 件` | d（实填） |
| unit.item | 2 | unit.item | `2 件` | `2 items` | `2 件` | d（实填） |
| unit.item | -1 | unit.item | `-1 件` | `-1 items` | `-1 件` | d（实填） |
| unit.page | 0 | unit.page | `0 页` | `0 pages` | `0 页` | d（实填） |
| unit.page | 1 | unit.page_one | `1 页` | `1 page` | `1 页` | d（实填） |
| unit.page | 2 | unit.page | `2 页` | `2 pages` | `2 页` | d（实填） |
| unit.page | -1 | unit.page | `-1 页` | `-1 pages` | `-1 页` | d（实填） |
| records.col_steps | 0 | records.col_steps | `0 步` | `0 steps` | `0 步` | d（实填） |
| records.col_steps | 1 | records.col_steps_one | `1 步` | `1 step` | `1 步` | d（实填） |
| records.col_steps | 2 | records.col_steps | `2 步` | `2 steps` | `2 步` | d（实填） |
| records.col_steps | -1 | records.col_steps | `-1 步` | `-1 steps` | `-1 步` | d（实填） |

## 回退（自造小表，子进程原 pick，fallback = `<缺>`）
| 情形 | zh | en | fr |
|---|---|---|---|
| 齐全 | `中` | `E` | `中` |
| 缺英文 | `中` | `中` | `中` |
| 缺中文 | `<缺>` | `E` | `<缺>` |
| 英文空串 | `中` | （空串） | `中` |
| 中文空串 | （空串） | `E` | （空串） |
| 两种都缺 | `<缺>` | `<缺>` | `<缺>` |
| 不是表 | `plain` | `plain` | `plain` |
| 空 | `<缺>` | `<缺>` | `<缺>` |

## 共享表体检（只读，2504 条）
- orphan_one：4 bag.displaced_one，meta.sold_one，setup.roster_one，tip.cycle_one
- missing_en：0 
- missing_zh：0 
- empty：3 forge.missing_sep.zh，tip.adj_and_sep.zh，tip.bracket_sep.zh
- not_dict：0 
- spec_lang：0 
- spec_one：0 
隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变 · 本进程语言 不变 · 对照 一致

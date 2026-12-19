
# MOD-399 说明占位键来源

扫了 318 份资源，104 个带文字的对象；记号：样式 / 带类型 223、自己字段 136、只能靠外部上下文 54

与原 TextParams.of 逐键不一致：0 个对象 

没导出、却进了键表的脚本变量：无

字典整数键报错：无

## 同名遮蔽（带文字的对象里，同一个键不止一个候选；没进来的那个）

| 资源 | 对象 | 键 | 被遮的字段 | 进来的字段 |
| --- | --- | --- | --- | --- |
| events/tut_elite.tres | options[2] | has_item_count | requires[1].count | requires[0].count |
| events/tut_elite.tres | options[2] | has_item_where | requires[1].where | requires[0].where |
| events/tut_elite.tres | options[2] | has_item_count | requires[2].count | requires[0].count |
| events/tut_elite.tres | options[2] | has_item_where | requires[2].where | requires[0].where |

## 只能靠外部上下文的记号（自己字段里没有；屏上下文或事件奖励给，给不到就原样显示）

| 资源 | 字段 | 记号 |
| --- | --- | --- |
| events/event_altar.tres | options[0].label | {lose_name} |
| events/event_altar.tres | options[0].labels{en} | {lose_name} |
| events/event_ambush.tres | options[1].label | {flee_chance} |
| events/event_ambush.tres | options[1].labels{en} | {flee_chance} |
| events/event_clock_oiler.tres | options[0].outcomes[2].text | {reward_name} |
| events/event_clock_oiler.tres | options[0].outcomes[2].texts{en} | {reward_name} |
| events/event_clock_oiler.tres | options[1].outcomes[2].text | {reward_name} |
| events/event_clock_oiler.tres | options[1].outcomes[2].texts{en} | {reward_name} |
| events/event_cracked_foundry.tres | options[0].outcomes[2].text | {reward_name} |
| events/event_cracked_foundry.tres | options[0].outcomes[2].texts{en} | {reward_name} |
| events/event_cracked_foundry.tres | options[1].outcomes[2].text | {reward_name} |
| events/event_cracked_foundry.tres | options[1].outcomes[2].texts{en} | {reward_name} |
| events/event_herbalist.tres | options[0].label | {reward_name} |
| events/event_herbalist.tres | options[0].label | {reward_price} |
| events/event_herbalist.tres | options[0].labels{en} | {reward_name} |
| events/event_herbalist.tres | options[0].labels{en} | {reward_price} |
| events/event_herbalist.tres | options[0].outcomes[2].text | {reward_name} |
| events/event_herbalist.tres | options[0].outcomes[2].texts{en} | {reward_name} |
| events/event_herbalist.tres | options[1].label | {reward_name} |
| events/event_herbalist.tres | options[1].labels{en} | {reward_name} |
| events/event_herbalist.tres | options[1].outcomes[2].text | {reward_name} |
| events/event_herbalist.tres | options[1].outcomes[2].texts{en} | {reward_name} |
| events/event_stuck_cart.tres | options[0].label | {reward_name} |
| events/event_stuck_cart.tres | options[0].labels{en} | {reward_name} |
| events/event_stuck_cart.tres | options[0].outcomes[2].text | {reward_name} |
| events/event_stuck_cart.tres | options[0].outcomes[2].texts{en} | {reward_name} |
| events/event_stuck_cart.tres | options[1].outcomes[1].text | {reward_name} |
| events/event_stuck_cart.tres | options[1].outcomes[1].texts{en} | {reward_name} |
| events/event_supply_bundle.tres | options[0].outcomes[2].text | {reward_name} |
| events/event_supply_bundle.tres | options[0].outcomes[2].texts{en} | {reward_name} |
| events/event_supply_bundle.tres | options[1].outcomes[1].text | {reward_name} |
| events/event_supply_bundle.tres | options[1].outcomes[1].texts{en} | {reward_name} |
| events/event_ward_recess.tres | options[0].outcomes[1].text | {reward_name} |
| events/event_ward_recess.tres | options[0].outcomes[1].texts{en} | {reward_name} |
| events/event_ward_recess.tres | options[1].outcomes[2].text | {reward_name} |
| events/event_ward_recess.tres | options[1].outcomes[2].texts{en} | {reward_name} |
| events/extract_default.tres | .text | {extract_fee_line} |
| events/extract_default.tres | .texts{en} | {extract_fee_line} |
| events/rest_default.tres | options[0].label | {rest_restore} |
| events/rest_default.tres | options[0].labels{en} | {rest_restore} |
| events/rest_default.tres | options[1].label | {rest_total} |
| events/rest_default.tres | options[1].labels{en} | {rest_total} |
| events/search_encounter.tres | options[1].label | {flee_chance} |
| events/search_encounter.tres | options[1].labels{en} | {flee_chance} |
| events/tut2_lesson.tres | .text | {vitality} |
| events/tut2_lesson.tres | .text | {loss_cost} |
| events/tut2_lesson.tres | .texts{en} | {vitality} |
| events/tut2_lesson.tres | .texts{en} | {loss_cost} |
| events/tut_rest.tres | .text | {vitality} |
| events/tut_rest.tres | .texts{en} | {vitality} |
| events/tut_rest.tres | options[0].label | {rest_restore} |
| events/tut_rest.tres | options[0].labels{en} | {rest_restore} |
| events/tut_rest.tres | options[1].label | {rest_total} |
| events/tut_rest.tres | options[1].labels{en} | {rest_total} |

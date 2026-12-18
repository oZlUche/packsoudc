# MOD-312 事件改点后续行动与原节点内容

free_mode 开局，出生点旁的事件点挂起，战前停。工具：`tools/mod_312_event_retype.gd`。

## 事件内改型（原 choose）

| 事件 · 选项 | 旧类型 | 要改 | 写 | 采用 | 后续 | 打的类型 | 敌人来源 | 信号 | resolved_type | 核对 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| event_altar · 2 | event | battle | 是 | battle | battle | battle | temp_battle | option_chosen → type_changed → event_resolved → battle_pending | battle | 无差 |
| t312_invalid · 0 | event | nope（无效） | 否 | event | event |  |  | option_chosen → event_resolved → event_resolved |  | 无差 |
| t312_same · 0 | event | event | 否 | event | visited |  |  | option_chosen → event_resolved |  | 无差 |
| t312_repeat · 0 | event | rest,search | 是 | search | search |  |  | option_chosen → type_changed → event_resolved → search_opened | search | 无差 |
| t312_pb · 0 | event | battle | 是 | battle | battle | battle | none | option_chosen → type_changed → event_resolved | battle | 无差 |
| t312_elite · 0 | event | elite | 是 | elite | battle | elite | temp_battle | option_chosen → type_changed → event_resolved → battle_pending | elite | 无差 |

## 直接改造（原 retype）

| 点 | 原类型 | 改成 | 同型 | 清掉 | 现造敌人 | 配事件 | 信号 | 核对 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | core | elite | 否 | enemy,items,strength,board | 是 |  | type_changed | 无差 |
| 0 | elite | battle | 否 | enemy,items,strength,board | 是 |  | type_changed | 无差 |
| 0 | battle | rest | 否 | enemy,items,strength,board | 否 | rest_default | type_changed | 无差 |
| 13 | battle | search | 否 | enemy,items,strength,board | 否 | search_default | type_changed | 无差 |
| 15 | battle | nope | 否 |  | 否 |  |  | 无差 |

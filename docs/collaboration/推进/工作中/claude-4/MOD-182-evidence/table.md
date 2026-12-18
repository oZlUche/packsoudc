# MOD-182 局外选用增益与科技增益分开生效（原入口 GameFlow.toggle_meta_buff / meta_buffs / begin → RunState.start）

## 调用点

- begin：GameFlow.begin: RunState.start(..., Mod182Sources.ids(meta, buff_defs, cfg), ...) instead of meta_buffs()
- preview：setup / tech pages buff list: Mod182Sources.look(flow, cfg) rows + notices (notice switch only hides notices)
- config：module settings: buffs.selected / buffs.tech / buffs.notice (default on; non-bool stops only that item)
- resume：GameFlow.continue_run: keep RunState.meta_buffs from the run save (no re-derive from current meta)

## 来源（选用 active_buffs = [&"tech_hauling_1", &"tech_endurance_1", &"tech_hauling_1", &"mod182_missing"]；科技 tech_buffs = [&"tech_endurance_1", &"tech_thorough_search_1"]）

| 项 | 选用里 | 科技里 | 定义 | 全开生效 | 原因 |
|---|---|---|---|---|---|
| tech_hauling_1 | 2 | 0 | 有 | 是 |  |
| tech_endurance_1 | 1 | 1 | 有 | 是 |  |
| mod182_missing | 1 | 0 | 缺 | 否 | mod182:missing_def |
| tech_thorough_search_1 | 0 | 1 | 有 | 是 |  |

## 四组合（实际开局）

| 选用 | 科技 | 生效列表 | 这一局带进去的 | 体力上限 | 搜索 +次 | 负重 % | 核对 |
|---|---|---|---|---|---|---|---|
| 开 | 开 | [&"tech_hauling_1", &"tech_endurance_1", &"tech_thorough_search_1"] | ["tech_hauling_1", "tech_endurance_1", "tech_thorough_search_1"] | 6 | 1 | 15 | 通过 |
| 关 | 开 | [&"tech_endurance_1", &"tech_thorough_search_1"] | ["tech_endurance_1", "tech_thorough_search_1"] | 6 | 1 | 0 | 通过 |
| 开 | 关 | [&"tech_hauling_1", &"tech_endurance_1"] | ["tech_hauling_1", "tech_endurance_1"] | 6 | 0 | 15 | 通过 |
| 关 | 关 | [] | [] | 5 | 0 | 0 | 通过 |

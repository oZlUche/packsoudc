# MOD-178 对照表

`godot --headless --path . --script res://tools/mod_178_tech_target.gd -- --table`（真科技表；「changed」= 局外 changed 累计次数；「查」行只读，不改任何值）

| 情形 | 走法 | 拒绝 | 内存 | 盘上 | changed | 还差 | 那一行 |
|---|---|---|---|---|---|---|---|
| 设为不屈 | MOD-178 |  | undaunted | undaunted | 1 | bone_dice×1 hardwood_plank×2 steel_ingot×2 | 有 |
| 同项再设 | MOD-178 |  | undaunted | undaunted | 1 | bone_dice×1 hardwood_plank×2 steel_ingot×2 | 有 |
| 换侦察 | MOD-178 |  | scouting | scouting | 2 | 见识×2 | 有 |
| 同项再点 | MOD-178 |  |  |  | 3 |  | 无 |
| 无效项 | MOD-178 | mod178:unknown |  |  | 3 |  | 无 |
| 写盘失败 | MOD-178 | mod178:save_failed | undaunted | undaunted | 4 | bone_dice×1 hardwood_plank×2 steel_ingot×2 | 有 |
| 重试 | MOD-178 |  | scouting | scouting | 5 | 见识×2 | 有 |
| 缺材料（有 1 钢锭） | 查 |  | undaunted | undaunted | 6 | bone_dice×1 hardwood_plank×2 steel_ingot×1 | 有 |
| 缺材料，提示关 | 查 |  | undaunted | undaunted | 6 | bone_dice×1 hardwood_plank×2 steel_ingot×1 | 无 |
| 满级 | 查 |  | undaunted | undaunted | 6 |  | 无 |
| 写盘失败 | 原 track_tech |  | scouting | undaunted | 2 | 见识×2 | 有 |

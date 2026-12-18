# MOD-306 调用说明

- `Mod306Retreat.make(run, flow := null)`：给了 `flow` 就走 `GameFlow.retreat_battle`（记录、存档、往下走），否则直接走 `NodeEvents.retreat_pending_battle`。
- `look()`：`{ok, code, original_ok, node, back, route（edge / portal / teleport）, kind, cost, ticket}`。`code` 照原判断顺序：`no_run / prologue / no_battle / not_node_kind / not_battle_type / not_here / no_back / same_spot`；原判断放行但旅程不收这一步（进点挂起、不在地图阶段）时是 `move_refused`，`original_ok` 仍为真。
- `submit(ticket, req := "")`：票（点、来处、走法、这一场的指纹、时钟、步数）要和现在一致，否则 `stale`；`move_refused` 不清战斗、不发信号；万一挪人失败，把那一场原样放回。成功的请求号留回执，再交照回执答复（`replayed`），不再退、不再算步。返回 `{ok, code, before, after, signals, replayed}`，`before / after` 是 `snapshot()`。
- `snapshot()`：位置、步数历史长度、时钟、付费步、距离、侵蚀（`ErosionField.to_dict`）、猎手（uid、位置、冷却、存活）、等着的一场的指纹。
- `original(run)`：原样调原函数，供对照。
- 开关键名 `battle.prebattle_retreat`（常量，供一线接线；本卡不读不写配置）。

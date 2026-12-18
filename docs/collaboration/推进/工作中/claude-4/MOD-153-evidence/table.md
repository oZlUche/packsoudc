# MOD-153 编译副本与原装备的消耗归属（free_mode；法杖 9101 + 供能晶石 9102 + 同名晶石 9105 + 词条短刀 9103 + 军功牌 9104）

## 调用点

- look：battle prep screen / bag tooltip: Mod153Origin.look(run) (read-only compile, origin pairs)
- begin：NodeEvents._fight right after hooks.player_spec(): Mod153Run.begin(battle_id, spec) before BattleSim.run
- gate：wear write point (WearModule on battle_finished): iterate Mod153Run.allowed(battle_id) instead of spec.fed_uids
- settle：after battle_finished handlers: Mod153Run.finish(battle_id, events.last_battle); smite and replay write nothing
- save：run save: to_dict under key mod153 (settled receipts only; open tickets are not saved)

## 真实战斗与秒杀

| 开关 | 途径 | 预览只读 | 副本 | 真实消耗（来源磨损） | 同名另一颗 | 替身（只报） | 其他写点（军功） | 对账 |
|---|---|---|---|---|---|---|---|---|
| 全开 | 战斗 | 是 | 否 | 9102×1 | 不动 | — | 9104 | 通过 |
| 全开 | 秒杀 | 是 | 否 | — | 不动 | — | 9104 | 通过 |
| 词条关 | 战斗 | 是 | 是 | 9102×1 | 不动 | 9103 | 9104 | 通过 |
| 词条关 | 秒杀 | 是 | 是 | — | 不动 | 9103 | 9104 | 通过 |
| 阶段关 | 战斗 | 是 | 是 | 9102×1 | 不动 | 9104 | 9104 | 通过 |
| 阶段关 | 秒杀 | 是 | 是 | — | 不动 | 9104 | 9104 | 通过 |
| 独行关 | 预览 | 是 | 是 | — | — | 行囊 9100 拿掉 solo_bags | — | — |

## 拒写

| 情形 | 放行 | 拒写 |
|---|---|---|
| 原样 | [9102] | [] |
| 同格换同名新件（旧编译） | [] | [{ "uid": 9102, "why": "swapped" }] |
| 同格换同名新件（新编译） | [] | [{ "uid": 1, "why": "unknown_source" }] |

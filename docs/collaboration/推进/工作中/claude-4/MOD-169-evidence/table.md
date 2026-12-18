# MOD-169 返营一键入库与食材分流（原入口 GameFlow.store_all / MetaState.store_all）

## 调用点

- look：WarehousePanel store key: show Mod169Store.look rows (per UID destination and stuck reason) instead of composing text from the result after the fact
- confirm：WarehousePanel store key: Mod169Run.confirm(rid, ticket) instead of GameFlow.store_all (stage on copy, write, then move + note_action; write failure leaves the live meta untouched)
- param：formal wiring: MetaState.store_all(split) / GameFlow.store_all(split) parameter = Mod169Store.store_on; no temporary removal of the canteen grant
- config：module settings: store.canteen_split (default on; non-bool stops only this item)

## 情形

| 情形 | 物品 | 预演 | 实收 | 卡住 | 记动作 | 写档 | 核对 |
|---|---|---|---|---|---|---|---|
| 分流开 | wild_berry | canteen | canteen | — | 是 | 是 | 通过 |
| 分流开 | bandage | warehouse | warehouse | — | 是 | 是 | 通过 |
| 分流关 | wild_berry | warehouse | warehouse | — | 是 | 是 | 通过 |
| 满仓、包上三件 | bag_leather | board | board | carrying | 是 | 是 | 通过 |
| 满仓、包上三件 | bandage | warehouse | warehouse | — | 是 | 是 | 通过 |
| 满仓、包上三件 | bandage | warehouse | warehouse | — | 是 | 是 | 通过 |
| 满仓、包上三件 | bandage | board | board | full | 是 | 是 | 通过 |
| 连续再按 | bag_leather | board | — | carrying | 否 | 否 | 通过 |
| 连续再按 | bandage | board | — | full | 否 | 否 | 通过 |

## 只读预拒与实际写错

| 情形 | 回执 | 真局外档 | 搬了几件 | 记动作 | 写盘 |
|---|---|---|---|---|---|
| 只读档位（更新版本的存档） | read_only | 纱布仍在板上：是 | 0 | 否 | 否 |
| 实际写错（档位路径写不进去） | write_failed | 纱布仍在板上：是；未动：是 | 0 | 否 | 否 |
| 同号再交 | write_failed（回放：是） | — | — | — | — |
| 同档修好后新号重查 | 通过 | 纱布进主仓：是 | 1 | 是 | 是 |

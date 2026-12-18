# MOD-169 返营一键入库与食材分流（原入口 GameFlow.store_all / MetaState.store_all）

## 调用点

- look：WarehousePanel store key: show Mod169Store.look rows (per UID destination and stuck reason) instead of composing text from the result after the fact
- confirm：WarehousePanel store key: Mod169Run.confirm(rid, ticket) instead of GameFlow.store_all (canteen split switch store.canteen_split; write failure reported)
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
| 连续再按 | bag_leather | board | board | carrying | 否 | 是 | 通过 |
| 连续再按 | bandage | board | board | full | 否 | 是 | 通过 |
| 写档失败 | bandage | warehouse | warehouse | — | 是 | 否 | write_failed |

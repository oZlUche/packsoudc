# MOD-99 集市付费换货与返营补货分开结算（MOD-05 宿主 + 真实 GameFlow / Market）

## 开关

| 键 | 归属 | 默认 | 依赖 | 存档 | 在 |
|---|---|---|---|---|---|
| market.paid_refresh | MOD-99 | true | ["MOD-05 camp.barter"] | mod99 (switch + paid receipts by request id) | true |
| market.after_run_restock | MOD-99 | true | ["MOD-05 camp.barter"] | mod99 (switch + restock receipts by run id) | true |
| camp.* | MOD-05 | true | — | 交 MOD-05 快照 | — |

## 调用点

- market page opens / before the paid refresh key → `Mod99Market.quote(flow, cfg) — read only, shows cost and keeps {ver, cost} as the ticket`
- player confirms the paid refresh → `Mod99Market.pay(flow, cfg, book, ticket, rid)`
- return to camp after a run → `Mod99Market.after_run(flow, cfg, book, run_id) instead of after_run_market`
- save / load (save mod99 with meta) → `Mod99Run.save / restore; the next submit settles a pending left by an interrupted one`
- 宿主需要：no quote / version / request id; the host must call Mod99Market.pay with the quote's ticket（GameFlow.refresh_market）
- 宿主需要：no run id; called once per return by the host — MOD-99 dedupes by the run id the host passes（GameFlow.after_run_market）

## 逐步（左 = 本层，右 = 原 GameFlow 同样的有效操作）

| 步 | 本层结果 | 本层货列 | 余额 | 种子 | 付费次数 | 原货列 | 余额 | 种子 | 付费次数 |
|---|---|---|---|---|---|---|---|---|---|
| 报价（费 40） | 成 | poison_arrows poison_vial battle_axe bitter_root | 100000 | 1 | 0 | poison_arrows poison_vial battle_axe bitter_root | 100000 | 1 | 0 |
| 付费 r1 | 成 | scimitar gilded_palace_lamp steel_bow dense_basalt | 99960 | 2 | 1 | scimitar gilded_palace_lamp steel_bow dense_basalt | 99960 | 2 | 1 |
| 同号重发 r1 | mod99:done | scimitar gilded_palace_lamp steel_bow dense_basalt | 99960 | 2 | 1 | scimitar gilded_palace_lamp steel_bow dense_basalt | 99960 | 2 | 1 |
| 旧报价 r2 | mod99:stale_stall | scimitar gilded_palace_lamp steel_bow dense_basalt | 99960 | 2 | 1 | scimitar gilded_palace_lamp steel_bow dense_basalt | 99960 | 2 | 1 |
| 余额不足 r3 | mod99:poor | scimitar gilded_palace_lamp steel_bow dense_basalt | 59 | 2 | 1 | scimitar gilded_palace_lamp steel_bow dense_basalt | 59 | 2 | 1 |
| 返营 run1 | 成 | gilded_ring bonefang_dagger datura_flower tower_shield | 99960 | 3 | 0 | gilded_ring bonefang_dagger datura_flower tower_shield | 99960 | 3 | 0 |
| 同趟再返营 run1 | mod99:done | gilded_ring bonefang_dagger datura_flower tower_shield | 99960 | 3 | 0 | gilded_ring bonefang_dagger datura_flower tower_shield | 99960 | 3 | 0 |
| 返营 run2 | 成 | dense_basalt tanned_leather panacea eel_cut | 99960 | 4 | 0 | dense_basalt tanned_leather panacea eel_cut | 99960 | 4 | 0 |
| 关付费：付费 r4 | mod99:off:disabled | dense_basalt tanned_leather panacea eel_cut | 99960 | 4 | 0 | dense_basalt tanned_leather panacea eel_cut | 99960 | 4 | 0 |
| 关付费：返营 run3 | 成 | brass_plating strong_salve oathkeeper_sword decapitator_blade | 99960 | 5 | 0 | brass_plating strong_salve oathkeeper_sword decapitator_blade | 99960 | 5 | 0 |
| 关补货：返营 run4 | mod99:off:disabled | brass_plating strong_salve oathkeeper_sword decapitator_blade | 99960 | 5 | 0 | brass_plating strong_salve oathkeeper_sword decapitator_blade | 99960 | 5 | 0 |
| 关补货：付费 r5 | 成 | pendulum_blade broadsword permafrost_marrow fire_arrows | 99920 | 6 | 1 | pendulum_blade broadsword permafrost_marrow fire_arrows | 99920 | 6 | 1 |
| 开回来重发 run4 | mod99:done | pendulum_blade broadsword permafrost_marrow fire_arrows | 99920 | 6 | 1 | pendulum_blade broadsword permafrost_marrow fire_arrows | 99920 | 6 | 1 |
| MOD-05 关换货：返营 run5 | mod05:off | pendulum_blade broadsword permafrost_marrow fire_arrows | 99920 | 6 | 1 | pendulum_blade broadsword permafrost_marrow fire_arrows | 99920 | 6 | 1 |
| 中断（已落账未记）后重发 r6 | mod99:done | salve great_club ooze_sludge bitter_root | 99860 | 7 | 2 | salve great_club ooze_sludge bitter_root | 99860 | 7 | 2 |
| 中断（未落账）后重发 r7 | 成 | ironwood_steel_sword seasoned_timber bone_twin_axes golden_peacock | 99780 | 8 | 3 | ironwood_steel_sword seasoned_timber bone_twin_axes golden_peacock | 99780 | 8 | 3 |

回执本：付费 ["r1", "r5", "r6", "r7"]；补货 ["run1", "run2", "run3", "run4", "run5"]

# QA-Entrust-Coverage 4B 补测证据（fix-03）

测试提交 `35c2e0e55`，基线 #1503 `65d63a944`，Godot 4.7.1 headless。

- `suites.txt`：相关五个套件结果（parcel_join 167、parcel_trip 87、parcel_trip_ui 48、entrust 79、qa_parcel_held_view 71，全过，0 SCRIPT ERROR）。
- `mutate.py` + `mutation_*.txt`：五个变异逐个打进去、只跑受影响套件、`git checkout` 还原。
  | 变异 | 内容 | 结果 |
  |---|---|---|
  | no_slot_check | 去掉 `_parcel_decide` 的存档槽核对 | 11 项失败，其中真切存档位 6 项 |
  | box_left_lost | 结算把容器里没拿的也算损失 | 22 项失败，其中部分取件 14 项 |
  | entrust_as_lost | 托付格封存的按损失结算 | 3 项失败，均在部分取件托付路 |
  | cancel_charges | 「暂不开启」时局外少 1 金币（只在内存） | frame_ask 2 项失败 |
  | cancel_writes | 「暂不开启」时重写一次局内档（内存不变） | frame_ask 2 项失败 |
- `warnings.txt`：`tools/warnings.sh`（本地把等待收集器的 3 秒放宽到 25 秒，云端慢机 3 秒连不上；脚本本身未改）。3 条 INTEGER_DIVISION 全在基线已有的 `tools/field_kit/bake.gd`，本单文件 0 条。

重跑：`godot --headless --path . --script res://tests/run_tests.gd -- /test_p06_parcel_join.gd`；变异：`python3 -I docs/reports/testing/evidence/2026-12-16-qa-entrust-coverage-4b/mutate.py <输出目录>`。

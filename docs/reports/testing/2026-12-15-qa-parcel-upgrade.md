# 已出售原件的跨版迁移与两项背包复测

main 14e72031c，Godot 4.7.1 无头，独立测试档。按 r2 新规则验旧数据，不继续旧次数或重建资格专项。

## [旧档迁移](../../collaboration/qa/未解决区/QA-Recovery-Switch.md)

顺序运行 06ca6380d 和 d0d26b5ef，使用相同测试路径。预置仓库大魔导杖，种子 1 战败，种子 1005 走到原件，转入背包，再走到商店 37，转给商人，sync、deal、离店存读。用 fail 与 force_extract 分别走两组逻辑结算。未改写旧档。新版从磁盘读回，检查原键、历史、why_bad 和 instances，保存后再读。

两组旧档均已在真实商店成交，旧键却仍在 waiting。新版未隔离，校验原因空串，均能还原一个同键原件。撤离组售款仍在。此处确认的是有效包裹数据，未验证开启界面、重复领取或第二次出售。新开档不在此次影响证明范围内。

旧进程在输出结算及读回结果后异常退出 134，原因未定，不能算旧版套件通过。撤离另起一组延后一帧退出仍复现。新版独立进程两次读盘结果一致。end 列为操作、趟次、钱包、结算判断、是否同键、状态、余次、局外原件数、局外资金。

```text
QA seed sale grand_magus_staff waiting
QA sale  180
QA wallet 80 -> 260
QA end ["sale", 1, 260, "left", true, "waiting", 2, 0, 0]
QA verdict [true, "grand_magus_staff", false, "recoverable"]
QA old { "key": "run-1a27ad19f44-89d983db#000007", "def": "grand_magus_staff", "item": { "uid": 7, "def": "grand_magus_staff", "rot": 0, "origin": [0, 0], "seq": 7, "state": { "run_in": true, "basis": 600 } }, "run_id": "run-1a27ad19f44-89d983db", "chapter": "free_mode", "node": 1, "danger": 0, "difficulty": 0, "lost_at": 1797356888, "chances": 3, "status": "waiting", "remaining": 2, "active_run": "", "charged_runs": ["run-1a27ad1a148-5fc8ba27"] }
QA source user://test_n39salegrand_magus_staff_meta.json
QA r2 0 { "map": "free_mode", "event": "run-1a27ad19f44-89d983db", "started": 1797356887876, "at": 1797356888, "items": [{ "key": "run-1a27ad19f44-89d983db#000007", "item": { "uid": 0, "def": "grand_magus_staff", "rot": 0, "origin": [0, 0], "seq": 7, "state": { "run_in": true, "basis": 600 } } }] } history=0 valid= instances=1
QA r2 1 { "map": "free_mode", "event": "run-1a27ad19f44-89d983db", "started": 1797356887876, "at": 1797356888, "items": [{ "key": "run-1a27ad19f44-89d983db#000007", "item": { "uid": 0, "def": "grand_magus_staff", "rot": 0, "origin": [0, 0], "seq": 7, "state": { "run_in": true, "basis": 600 } } }] } history=0 valid= instances=1
QA seed sale grand_magus_staff waiting
QA sale  180
QA wallet 80 -> 260
QA end ["sale", 1, 260, "left", true, "waiting", 2, 0, 260]
QA verdict [true, "grand_magus_staff", false, "recoverable"]
QA old { "key": "run-1a27ad318f2-707594a7#000007", "def": "grand_magus_staff", "item": { "uid": 7, "def": "grand_magus_staff", "rot": 0, "origin": [0, 0], "seq": 7, "state": { "run_in": true, "basis": 600 } }, "run_id": "run-1a27ad318f2-707594a7", "chapter": "free_mode", "node": 1, "danger": 0, "difficulty": 0, "lost_at": 1797356985, "chances": 3, "status": "waiting", "remaining": 2, "active_run": "", "charged_runs": ["run-1a27ad31b12-ee346f4d"] }
QA source user://test_n70salegrand_magus_staff_meta.json
QA funds 260
QA r2 0 { "map": "free_mode", "event": "run-1a27ad318f2-707594a7", "started": 1797356984562, "at": 1797356985, "items": [{ "key": "run-1a27ad318f2-707594a7#000007", "item": { "uid": 0, "def": "grand_magus_staff", "rot": 0, "origin": [0, 0], "seq": 7, "state": { "run_in": true, "basis": 600 } } }] } history=0 valid= instances=1
QA funds 260
QA r2 1 { "map": "free_mode", "event": "run-1a27ad318f2-707594a7", "started": 1797356984562, "at": 1797356985, "items": [{ "key": "run-1a27ad318f2-707594a7#000007", "item": { "uid": 0, "def": "grand_magus_staff", "rot": 0, "origin": [0, 0], "seq": 7, "state": { "run_in": true, "basis": 600 } } }] } history=0 valid= instances=1
```

## 新包来源

- #1467 aab7a0c2c，复用 [Bag-Save](../../collaboration/qa/已复测/QA-Bag-Save.md) 的异常快照，点 5 搜索随机种子 404 与 322。外来 ID 和错档位整份拒绝，合法双包仍为蓝档。原探针在拒绝后仍遍历大量随机种子超时，改用原命中种子直接检验实际会话。
- #1459 768da3bc7，正式构筑样本局种子 1，取普通搜索点 5 的会话参数，以独立随机种子 515 和 [2,1,0] 验证洗牌前来源。1600 抽均核对返回数与槽数一致且至少三件。floor 列为节点、正数位总数、正数位新包数、其余位牺牲匣与信使背囊数。未把这组抽样当成自然撤离带回。两个候选分别运行，尚未验证合流或实机。

```text
QA valid node=5 tags={ &"messenger_pack": 2, &"sacrifice_box": 2 } chana=false old=false
QA session [&"tower_shield", &"great_club"]
QA chana node=5 tags={  } chana=false old=false
QA session [&"arc_coil_core", &"chain_mail"]
QA travelers_old_pack node=5 tags={  } chana=false old=false
QA session [&"tower_shield", &"great_axe"]
QA bad node=5 tags={  } chana=false old=false
QA session [&"tower_shield", &"great_axe"]
通过  40 项断言，1 个套件，耗时 4419 ms
QA floor 5 [3200, 0, 1, 4]
通过  32 项断言，1 个套件，耗时 57743 ms
```

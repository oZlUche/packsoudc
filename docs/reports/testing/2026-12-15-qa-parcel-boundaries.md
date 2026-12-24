# 遗失包裹 r2 开启、升级与冲突复测

主线 327eba64e。Godot 4.7.1 headless，独立测试存档，三个候选分开运行。未合入 4B，未跑真人实机或全量。正常开启与重访沿用[主线记录](2026-12-15-parcel-handoff.md)。

## 开启时的物品守恒

[#1466](https://github.com/oZlUche/packsoudc/pull/1466) f48f31ad9。沿 test_p06_parcel_trip 的 _flow、_go、_fail，种子 1 地面增加指定数量板甲，战败。种子 60 使用 _at_parcel 站位后 open_parcel，重建流程 continue_run。未实际走图。size 是额外板甲数，parcel 是来源条目数，why 为空表示成功，reload 是续局容器数，meta 是剩余地图包数。

该布局下 45 件完整，46 件开始丢失，76 件缺 31。不是通用件数上限。[装箱](https://github.com/oZlUche/packsoudc/blob/f48f31ad9/core/run/p06/parcel_trip.gd#L158-L176) 尝试到 64 行就返回部分结果，[开启](https://github.com/oZlUche/packsoudc/blob/f48f31ad9/core/run/game_flow.gd#L1155-L1180) 未核对全量就提交。应完整移交或拒绝并保留原包。

另以一件额外板甲构造三组异常。missing 仅设置局内 opened 并保存，续局后没有容器（-1），局外盘上包也已删除。duplicate 在开启前让第二条复用首条键，仍成功，未据此判定重复发物。unknown 将一条定义改为不存在，解析警告符合预期，但残缺容器提交属于缺陷。均非自然局证据。双写失败及切槽待合流复测。

```text
QA size=2 parcel=8 why= width=6 box=8
QA reload 8 meta=0
QA size=70 parcel=76 why= width=6 box=45
QA reload 45 meta=0
QA size=39 parcel=45 why= width=6 box=45
QA reload 45 meta=0
QA size=40 parcel=46 why= width=6 box=45
QA reload 45 meta=0
QA size=41 parcel=47 why= width=6 box=45
QA reload 45 meta=0
QA size=42 parcel=48 why= width=6 box=45
QA reload 45 meta=0
QA reload missing count=-1 source=0
QA input duplicate count=7 why=
QA reload duplicate count=7 source=0
QA input unknown count=7 why=
QA reload unknown count=6 source=0
```

## 旧档迁移

[#1475](https://github.com/oZlUche/packsoudc/pull/1475) 150e88b96。上轮已中转的带入装备档保留余额 260，原包隔离。构造旧 waiting 完整记录，已扣一次拒绝、未扣通过。未扣样本单改顶层定义为 knife、将编号 7 改为 17 保留原键、将 origin 改为空数组，三组均错误迁移。第三组 ItemInstance.from_dict 第 310 行越界两次。请在 map_parcels.gd 的 migrate_legacy 解析前拦截。

新增跨版路径。06ca6380d 试验开，free_mode 种子 1 用地面夹具放大魔导杖并战败，种子 1005 取回，到商店 37 成交、存读、撤离结算。旧版输出账本后异常退出 134，未定位原因。随后独立进程 d0d26b5ef 读同一磁盘档并保存，150e88b96 再读两次。序号为零、无临时键导致 legacy_unchecked 无法识别中转来源。仅证实有效记录可还原一个实例，未证实自然掉落或再次入库。原始档、未修中转、修复后依次如下。

```text
QA actual 260 0 1 legacy_unchecked
QA sold parcels=0 history=legacy_unproven
QA new parcels=1 history=legacy_migrated
QA contradiction parcels=1 history=legacy_migrated
QA identity parcels=1 history=legacy_migrated
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
QA broken parcels=1 history=legacy_migrated
通过  111 项断言，1 个套件，耗时 2719 ms
QA seed sale grand_magus_staff waiting
QA sale  180
QA wallet 80 -> 260
QA end ["sale", 1, 260, "left", true, "waiting", 2, 0, 260]
QA verdict [true, "grand_magus_staff", false, "recoverable"]
QA old { "key": "run-1a27b0b7d45-940ed58b#000010", "def": "grand_magus_staff", "item": { "uid": 10, "def": "grand_magus_staff", "rot": 0, "origin": [0, 0], "seq": 0, "state": {  } }, "run_id": "run-1a27b0b7d45-940ed58b", "chapter": "free_mode", "node": 1, "danger": 0, "difficulty": 0, "lost_at": 1797360680, "chances": 3, "status": "waiting", "remaining": 2, "active_run": "", "charged_runs": ["run-1a27b0b7f3e-d3bf9261"] }
QA source user://test_g81salegrand_magus_staff_meta.json
QA r2 0 { "map": "free_mode", "event": "run-1a27b0b7d45-940ed58b", "started": 1797360680261, "at": 1797360680, "items": [{ "key": "run-1a27b0b7d45-940ed58b#000010", "item": { "uid": 0, "def": "grand_magus_staff", "rot": 0, "origin": [0, 0], "seq": 0, "state": {  } } }] } history=0 valid= instances=1
QA r2 1 { "map": "free_mode", "event": "run-1a27b0b7d45-940ed58b", "started": 1797360680261, "at": 1797360680, "items": [{ "key": "run-1a27b0b7d45-940ed58b#000010", "item": { "uid": 0, "def": "grand_magus_staff", "rot": 0, "origin": [0, 0], "seq": 0, "state": {  } } }] } history=0 valid= instances=1
QA r2 0 { "map": "free_mode", "event": "run-1a27b0b7d45-940ed58b", "started": 1797360680261, "at": 1797360680, "items": [{ "key": "run-1a27b0b7d45-940ed58b#000010", "item": { "uid": 0, "def": "grand_magus_staff", "rot": 0, "origin": [0, 0], "seq": 0, "state": {  } } }] } history=0 valid= instances=1
QA r2 1 { "map": "free_mode", "event": "run-1a27b0b7d45-940ed58b", "started": 1797360680261, "at": 1797360680, "items": [{ "key": "run-1a27b0b7d45-940ed58b#000010", "item": { "uid": 0, "def": "grand_magus_staff", "rot": 0, "origin": [0, 0], "seq": 0, "state": {  } } }] } history=0 valid= instances=1
```

## 混合异常暂缓

[#1478](https://github.com/oZlUche/packsoudc/pull/1478) fb1e02e10。用专属夹具创建 A、B 各一旧包。A 的正常损失依次混入重复编号、仓库已有独有件、未知去向。分别 plan、commit、JSON 往返，再从结果重新计算并提交。同事件未重复暂缓，两图全量字典保持不变。专属套件覆盖纯空、合法与异常对照。未验证合流。引擎退出有资源释放提示，未计为物品损失。

```text
QA 同一件列两次 held duplicate held=1 unchanged=true
QA 独有别处已有 held duplicate held=1 unchanged=true
QA 去向认不出 held duplicate held=1 unchanged=true
通过  50 项断言，1 个套件，耗时 1295 ms
```

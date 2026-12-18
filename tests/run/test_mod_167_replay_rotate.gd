## MOD-167：新局首场回放与旧回放保留（隔离临时目录，两个存档位、几局；真 RunReplays 写读）。
extends RefCounted

const Q := preload("res://core/run/mod_167/mod167_replay_rotate.gd")
const N272 := preload("res://tests/battle/test_battle_narrator_272.gd")
const ROOT := "user://test_mod167_slots"


static func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		return
	for d in DirAccess.get_directories_at(path):
		_wipe(path.path_join(d))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
		RunReplays._live.erase(path.path_join(f))
	DirAccess.remove_absolute(path)


static func _slot(n: int, root: String = ROOT) -> String:
	return "%s/%d" % [root, n]


static func _info(step: int) -> Dictionary:
	return {"step": step, "won": true, "enemy_content": {"enemy": "x"}}


## 原流程照抄（[method GameFlow._record_replay] 的顺序）：新局第一场先 keep_only 再写
static func legacy(slot_dir: String, run_id: String, r: BattleResult, step: int) -> String:
	var dir := RunReplays.dir_of(slot_dir, run_id)
	if RunReplays.count(dir) == 0:
		RunReplays.keep_only(slot_dir, dir.get_file())
	return RunReplays.append(dir, r, _info(step), null, null, null)


static func _w(slot_dir: String, run_id: String, r: BattleResult, step: int, on: bool = true, cancelled: bool = false) -> Dictionary:
	return Q.write(slot_dir, run_id, r, _info(step), null, null, null, on, cancelled)


## 两个存档位各打完一局：1 号 old_a（2 场），2 号 other（1 场）
static func seed_slots(r: BattleResult, root: String = ROOT) -> void:
	_wipe(root)
	_w(_slot(1, root), "old_a", r, 1)
	_w(_slot(1, root), "old_a", r, 2)
	_w(_slot(2, root), "other", r, 1)


## 让这一局的第一份文件写不进去：把 001.json 的位置先占成目录
static func block_first(slot_dir: String, run_id: String) -> void:
	DirAccess.make_dir_recursive_absolute(RunReplays.path_of(RunReplays.dir_of(slot_dir, run_id), 1))


## 让某个别局目录删不掉：里面多一层子目录（清理只删文件再删空目录）
static func stick(slot_dir: String, run_id: String) -> String:
	var sub := RunReplays.dir_of(slot_dir, run_id).path_join("stuck")
	DirAccess.make_dir_recursive_absolute(sub)
	return sub


static func run_order(t: TestCase) -> void:
	t.begin("MOD-167 · 原顺序对照：新局首写失败时原流程先删光旧局，新接口一份不删")
	var r: BattleResult = N272._result()
	seed_slots(r)
	block_first(_slot(1), "new_b")
	t.eq(legacy(_slot(1), "new_b", r, 1), "", "原流程：首写失败")
	t.eq(Q.status(_slot(1), "new_b")["runs"].get("old_a", -1), -1, "原流程：上一局回放已经删掉")
	seed_slots(r)
	block_first(_slot(1), "new_b")
	var w := _w(_slot(1), "new_b", r, 1)
	t.eq(w["why"], Q.WRITE_FAILED, "新接口：首写失败")
	t.eq(Q.valid(RunReplays.dir_of(_slot(1), "old_a")), 2, "新接口：上一局两场都还读得回")
	t.eq(w["left"], ["old_a"], "新接口：旧局原样留着")
	t.eq(Q.valid(RunReplays.dir_of(_slot(2), "other")), 1, "另一个存档位不受影响")
	_wipe(ROOT)


static func run_first(t: TestCase) -> void:
	t.begin("MOD-167 · 新局首场：写成并读回后才删本存档位别的局；另一个存档位不动")
	var r: BattleResult = N272._result()
	seed_slots(r)
	var w := _w(_slot(1), "new_b", r, 1)
	t.check(bool(w["ok"]) and bool(w["clean"]), "写成并清理完")
	t.eq(String(w["path"]).get_file(), "001.json", "从 1 数")
	t.eq(w["pruned"], ["old_a"], "删掉的是上一局")
	var st := Q.status(_slot(1), "new_b")
	t.eq(st["runs"], {"new_b": 1}, "这个存档位只剩这一局")
	t.eq(RunReplays.read(w["path"]).get("step"), 1, "回放格式不变：读回来就是写进去的")
	t.eq(Q.status(_slot(2), "other")["runs"], {"other": 1}, "2 号存档位一份不少")
	_wipe(ROOT)


static func run_skip(t: TestCase) -> void:
	t.begin("MOD-167 · 无存档位 / 开关关着 / 取消：不写也不删")
	var r: BattleResult = N272._result()
	seed_slots(r)
	t.eq(_w("", "new_b", r, 1)["why"], Q.NO_SLOT, "无存档位")
	t.eq(_w(_slot(1), "new_b", r, 1, false)["why"], Q.OFF, "开关关着")
	t.eq(_w(_slot(1), "new_b", r, 1, true, true)["why"], Q.CANCELLED, "取消")
	t.eq(_w(_slot(1), "new_b", BattleResult.new(), 1)["why"], Q.WRITE_FAILED, "空回放（原样不记）")
	var st := Q.status(_slot(1), "new_b")
	t.eq(st["run"], 0, "这一局一份没写")
	t.eq(st["runs"].get("old_a", 0), 2, "上一局两场都在")
	t.check(not bool(st["pending"]), "没有待清理")
	t.eq(Q.recover(_slot(1), "new_b")["why"], Q.NO_VALID, "这一局没有有效回放时恢复也不删")
	t.eq(Q.valid(RunReplays.dir_of(_slot(1), "old_a")), 2, "恢复后上一局还在")
	_wipe(ROOT)


static func run_toggle(t: TestCase) -> void:
	t.begin("MOD-167 · 开关先关后开：关着那场不补，开了之后写的这场照常轮换")
	var r: BattleResult = N272._result()
	seed_slots(r)
	_w(_slot(1), "new_b", r, 1, false)
	t.eq(Q.valid(RunReplays.dir_of(_slot(1), "old_a")), 2, "关着：旧局还在")
	var w := _w(_slot(1), "new_b", r, 2, true)
	t.check(bool(w["ok"]), "开了：写成")
	t.eq(String(w["path"]).get_file(), "001.json", "关着那场不占序号")
	t.eq(RunReplays.read(w["path"]).get("step"), 2, "记的是开着那一场")
	t.eq(Q.status(_slot(1), "new_b")["runs"], {"new_b": 1}, "旧局这时才删")
	_w(_slot(1), "new_b", r, 3, false)
	t.eq(Q.valid(RunReplays.dir_of(_slot(1), "new_b")), 1, "再关：本局已写的不动")
	_wipe(ROOT)


static func run_unreadable(t: TestCase) -> void:
	t.begin("MOD-167 · 本局目录里只有读不回的文件：不算有效回放，不删旧局")
	var r: BattleResult = N272._result()
	seed_slots(r)
	var dir := RunReplays.dir_of(_slot(1), "new_b")
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir.path_join("000.json"), FileAccess.WRITE)     # 本局目录里先有一份坏的
	f.store_string("{bad")
	f.close()
	t.eq(Q.recover(_slot(1), "new_b")["why"], Q.NO_VALID, "只有坏文件不算有效回放：不删旧局")
	t.eq(Q.valid(RunReplays.dir_of(_slot(1), "old_a")), 2, "旧局还在")
	var w := _w(_slot(1), "new_b", r, 1)
	t.check(bool(w["ok"]), "新写的这份读得回才清理")
	t.eq(Q.status(_slot(1), "new_b")["run"], 1, "坏文件不算份数")
	_wipe(ROOT)


static func run_stuck(t: TestCase) -> void:
	t.begin("MOD-167 · 写成但清理没删完：之后只重做清理，不重写这一场；反复恢复不出错")
	var r: BattleResult = N272._result()
	seed_slots(r)
	var sub := stick(_slot(1), "old_a")
	var w := _w(_slot(1), "new_b", r, 1)
	t.check(bool(w["ok"]) and not bool(w["clean"]), "这场写成，但这次没清完")
	t.eq(String(w["path"]).get_file(), "001.json", "这一场已经写成")
	t.eq(w["left"], ["old_a"], "记下删不掉的那个")
	t.check(bool(Q.status(_slot(1), "new_b")["pending"]), "一览里是待清理")
	var mtime := FileAccess.get_modified_time(w["path"])
	var again := Q.recover(_slot(1), "new_b")
	t.eq(again["left"], ["old_a"], "还删不掉就还留着")
	t.eq(RunReplays.count(RunReplays.dir_of(_slot(1), "new_b")), 1, "恢复不重写这一场")
	DirAccess.remove_absolute(sub)
	var ok := Q.recover(_slot(1), "new_b")
	t.check(bool(ok["ok"]), "挡着的拿掉后恢复删干净")
	t.eq(ok["pruned"], ["old_a"], "删的就是它")
	t.eq(Q.recover(_slot(1), "new_b"), {"ok": true, "why": "", "pruned": [], "left": []}, "再恢复一次什么也不做")
	t.eq(FileAccess.get_modified_time(w["path"]), mtime, "这一场文件没被动过")
	t.eq(Q.status(_slot(2), "other")["runs"], {"other": 1}, "2 号存档位不动")
	_wipe(ROOT)


static func run_second(t: TestCase) -> void:
	t.begin("MOD-167 · 新局第二场：接着编号；首场没清完的，第二场写成后顺手清掉")
	var r: BattleResult = N272._result()
	seed_slots(r)
	var sub := stick(_slot(1), "old_a")
	_w(_slot(1), "new_b", r, 1)
	DirAccess.remove_absolute(sub)
	var w := _w(_slot(1), "new_b", r, 4)
	t.eq(String(w["path"]).get_file(), "002.json", "第二场 002")
	t.eq(w["pruned"], ["old_a"], "顺手把上次没删掉的删了")
	t.eq(RunReplays.list(RunReplays.dir_of(_slot(1), "new_b")).size(), 2, "回放簿两场")
	var w3 := _w(_slot(1), "new_b", r, 6)
	t.eq(w3["pruned"], [], "第三场没有可删的")
	t.check(bool(w3["ok"]), "照常写成")
	_wipe(ROOT)


static func run_live(t: TestCase) -> void:
	t.begin("MOD-167 · 删掉的旧局不再从内存缓存给出；留下的这局照旧给打完那一份")
	var r: BattleResult = N272._result()
	seed_slots(r)
	var old_path := RunReplays.path_of(RunReplays.dir_of(_slot(1), "old_a"), 1)
	t.check(RunReplays._live.has(old_path), "旧局写时进了缓存")
	var w := _w(_slot(1), "new_b", r, 1)
	t.check(not RunReplays._live.has(old_path), "删后缓存也清了")
	t.check(RunReplays.result_of(w["path"], {}) == r, "新这场直接给打完那一份")
	_wipe(ROOT)

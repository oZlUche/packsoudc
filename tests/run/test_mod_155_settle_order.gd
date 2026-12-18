## MOD-155：局终日志与正式存档的失败恢复（真 GameFlow、隔离存档目录、真 CalibrationRecorder 写到测试路径）。
extends RefCounted

const Q := preload("res://core/run/mod_155/mod155_settle_order.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod155_"


static func _runs(tag: String) -> String:
	return "user://%s%s_runs.jsonl" % [PREFIX, tag]


static func _flow(c: TestSupport.Content, tag: String, keep: bool = false, log_on: bool = true) -> GameFlow:
	var f := S.flow(c, PREFIX + tag, 10000.0, null, keep)
	if not keep:
		S.pass_tutorials(f)
	if log_on:
		f.recorder = CalibrationRecorder.new("user://%s%s_snap.jsonl" % [PREFIX, tag], _runs(tag))
	return f


static func _clean(tag: String) -> void:
	S.cleanup(PREFIX + tag)
	for p in [_runs(tag), "user://%s%s_snap.jsonl" % [PREFIX, tag]]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	var faith := ProjectSettings.globalize_path(_runs(tag).get_basename() + "_faith")
	if DirAccess.dir_exists_absolute(faith):
		for f in DirAccess.get_files_at(faith):
			DirAccess.remove_absolute(faith.path_join(f))
		DirAccess.remove_absolute(faith)


## 把 [param path] 变成目录：写文件必然失败
static func _block(path: String) -> String:
	var held := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(held)
	DirAccess.make_dir_recursive_absolute(held)
	return held


static func _unblock(held: String) -> void:
	DirAccess.remove_absolute(held)


## 开一局（写一次局外，同正式出发）、存一次档、按 [param end] 结束（extract / defeat）
static func _play(f: GameFlow, c: TestSupport.Content, end: String) -> RunState:
	var s := f.begin_direct(c.chapter, 5)
	if s == null:
		return null
	s.wallet.earn(123, &"test")
	MetaSave.write(f.meta, f.meta_path)     # 正式出发写过一次局外（departed_run）
	f.save()
	if end == "defeat":
		s.fail(&"mod155_test")
	else:
		s.force_extract()
	return s


static func _disk(f: GameFlow, c: TestSupport.Content) -> MetaState:
	return MetaSave.read(c.items, f.meta_path, f.meta_rules)


static func run_normal_extract_and_defeat(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	for end in ["extract", "defeat"]:
		var tag: String = "n_" + end
		var f := _flow(c, tag)
		var s := _play(f, c, end)
		if s == null:
			t.check(false, "run started")
			continue
		var g := Q.new(f)
		var r := g.settle()
		t.check(bool(r["ok"]) and String(r["stage"]) == Q.CLEAN, "%s: settled clean" % end)
		t.eq(int(r["logged"]), 1, "%s: one log row" % end)
		t.check(not RunSave.exists(f.save_path), "%s: run save removed" % end)
		var disk := _disk(f, c)
		t.check(disk != null and disk.settled_runs.count(s.run_id) == 1 and disk.funds == f.meta.funds, "%s: formal save once" % end)
		t.eq(disk.warehouse.item_count(), f.meta.warehouse.item_count(), "%s: warehouse saved as settled" % end)
		t.eq(int(g.settle()["logged"]), 1, "%s: settling again adds no row" % end)
		_clean(tag)


static func run_no_recorder_and_log_off(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "norec", false, false)
	var s := _play(f, c, "extract")
	var r := Q.new(f).settle()
	t.check(String(r["stage"]) == Q.CLEAN and int(r["logged"]) == 0, "no recorder: clean, no log")
	t.check(_disk(f, c).settled_runs.has(s.run_id), "no recorder: formal save written")
	_clean("norec")
	var g := _flow(c, "logoff")
	g.module_switches = {"progress.stats": false}
	var s2 := _play(g, c, "extract")
	var r2 := Q.new(g).settle()
	t.check(String(r2["stage"]) == Q.CLEAN and int(r2["logged"]) == 0, "log off: clean, no log")
	t.check(_disk(g, c).settled_runs.has(s2.run_id), "log off: rewards saved")
	_clean("logoff")


static func run_log_write_fails(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "logfail")
	var s := _play(f, c, "extract")
	var held := _block(_runs("logfail"))
	var r := Q.new(f).settle()
	_unblock(held)
	t.check(String(r["stage"]) == Q.CLEAN, "log write failed: still clean")
	var disk := _disk(f, c)
	t.check(disk.settled_runs.has(s.run_id) and disk.funds == f.meta.funds, "log error does not block rewards")
	_clean("logfail")


static func run_write_fail_same_login(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "wf")
	var s := _play(f, c, "extract")
	var held := _block(f.meta_path)
	var g := Q.new(f)
	var r := g.settle()
	t.check(String(r["stage"]) == Q.LOG_ONLY and RunSave.exists(f.save_path), "formal save failed: run save kept, log only")
	var funds := f.meta.funds
	t.eq(String(g.retry_write()["why"]), "write_failed", "retry while still blocked: refused")
	_unblock(held)
	var again := g.retry_write()
	t.check(bool(again["ok"]) and String(again["stage"]) == Q.CLEAN, "retry: written, run save removed")
	var disk := _disk(f, c)
	t.check(disk.settled_runs.count(s.run_id) == 1 and disk.funds == funds, "retry: no second reward")
	t.eq(Q.log_rows(_runs("wf"), s.run_id), 1, "retry: no second log row")
	_clean("wf")


static func run_write_fail_restart(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "rs")
	var s := _play(f, c, "extract")
	var start := _disk(f, c).funds
	var held := _block(f.meta_path)
	Q.new(f).settle()
	var owed := f.meta.funds
	_unblock(held)
	var h := _flow(c, "rs", true)
	var g := Q.new(h)
	t.eq(String(g.judge()["stage"]), Q.LOG_ONLY, "restart: log only")
	var rec := g.recover()
	t.check(bool(rec["resumed"]) and h.run != null and h.run.run_id == s.run_id, "restart: same run resumed from its save")
	h.run.force_extract()
	var r := g.settle()
	t.eq(int(r["logged"]), 1, "restart: no second log row")
	t.eq(String(r["stage"]), Q.CLEAN, "restart: clean after settling")
	var disk := _disk(h, c)
	t.check(disk.settled_runs.count(s.run_id) == 1, "restart: rewarded once")
	t.check(owed > start and disk.funds == owed, "restart: rewards arrived once (%d → %d)" % [start, disk.funds])
	var k := _flow(c, "rs", true)
	t.eq(String(Q.new(k).judge(s.run_id)["stage"]), Q.CLEAN, "second login: clean")
	t.check(not k.continue_run(), "second login: nothing to continue")
	_clean("rs")


static func run_before_write_and_written_kept(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "bw", false, false)
	var s := _play(f, c, "defeat")
	var held := _block(f.meta_path)
	Q.new(f).settle()
	_unblock(held)
	var h := _flow(c, "bw", true)
	var g := Q.new(h)
	t.eq(String(g.judge()["stage"]), Q.BEFORE_WRITE, "nothing written: before write")
	var rec0 := g.recover()
	t.check(bool(rec0["resumed"]) and h.run != null, "before write: run resumed %s" % str(rec0))
	if h.run == null:
		_clean("bw")
		return
	h.run.fail(&"mod155_test")
	var r := g.settle()
	t.check(int(r["logged"]) == 1 and String(r["stage"]) == Q.CLEAN, "before write: settled once with one log row")
	_clean("bw")
	var k := _flow(c, "wk")
	var s2 := _play(k, c, "extract")
	var copy := FileAccess.get_file_as_string(k.save_path)
	Q.new(k).settle()
	var w := FileAccess.open(k.save_path, FileAccess.WRITE)
	w.store_string(copy)
	w.close()
	var m := _flow(c, "wk", true)
	var funds := _disk(m, c).funds
	var g2 := Q.new(m)
	t.eq(String(g2.judge()["stage"]), Q.WRITTEN_KEPT, "written but run save kept")
	var rec := g2.recover()
	t.check(String(rec["after"]) == Q.CLEAN and not bool(rec["resumed"]), "written kept: only the run save removed")
	t.check(_disk(m, c).funds == funds and Q.log_rows(_runs("wk"), s2.run_id) == 1, "written kept: no reward, no log")
	_clean("wk")
	t.check(s != null, "defeat run played")

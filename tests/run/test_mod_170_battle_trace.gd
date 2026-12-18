extends RefCounted
## MOD-170：诊断（调试档案、校准）与回放簿、伤害统计分开许可。临时目录里同种子实跑：诊断 × 回放四组合、
## 缺记录器、写入失败、第二局；核文件、校准行数、胜负、掉落与统计；回放开不连带诊断；场次凭据不靠空 battle_id。

const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const M := preload("res://core/run/mod_170/mod170_trace.gd")
const R := preload("res://core/run/mod_170/mod170_run.gd")
const ROOT := "user://test_mod170"
const PREFIX := "mod170_"


static func _wipe(dir: String) -> void:
	var full := ProjectSettings.globalize_path(dir)
	if not DirAccess.dir_exists_absolute(full):
		return
	for d in DirAccess.get_directories_at(full):
		_wipe(dir.path_join(d))
	for f in DirAccess.get_files_at(full):
		DirAccess.remove_absolute(full.path_join(f))
	DirAccess.remove_absolute(full)


static func _files(dir: String, ext: String = "") -> int:
	if not DirAccess.dir_exists_absolute(dir):
		return 0
	return Array(DirAccess.get_files_at(dir)).filter(func(f): return ext == "" or String(f).ends_with(ext)).size()


static func _lines(path: String) -> int:
	if not FileAccess.file_exists(path):
		return 0
	return FileAccess.get_file_as_string(path).strip_edges().split("\n", false).size()


## 一局：同种子走到战斗点打完。返回 {flow, out, plan, won, coins, items, battle_id, key}
static func _fight(t: TestCase, c: TestSupport.Content, tag: String, diag: Variant, replay: bool, recorder: bool = true, out_dir: String = "") -> Dictionary:
	var f := S.flow(c, PREFIX + tag)
	f.slots = SaveSlots.new(ROOT + "/" + tag + "/slots")
	f.slot = 1
	f.settings = GameSettings.new()
	f.settings.battle_trace = true
	if recorder:
		f.recorder = CalibrationRecorder.new()
		f.recorder.assumptions_path = ROOT + "/" + tag + "/never.jsonl"     # 隔离后不该写到这里
	if not replay:
		f.settle_switch = func(key: String) -> Variant: return key != Mod10Settle.KEY_REPLAY
	var seed_ := int(GF._seed_with(c, &"battle").get("seed", 3))
	var s := f.begin_direct(c.chapter, seed_)
	if s == null:
		t.check(false, "开局")
		return {}
	var cfg := {} if diag == null else {M.KEY_DIAG: diag}
	var out := out_dir if out_dir != "" else ROOT + "/" + tag + "/out"
	M.apply(f, cfg, out)
	var p := M.plan(f, cfg)
	var got := {"won": null}
	s.events.battle_finished.connect(func(_n, _r, w): got["won"] = w)
	f.pick_spawn(s.map.entry_ids[0])
	var fought := false
	for n in s.map.neighbors(s.map.entry_ids[0]):
		var ty := s.map.get_node(n).type
		if ty == &"battle" or ty == &"elite":
			f.step_to(n)
			S.settle(f)
			fought = true
			break
	BattleTraceWriter.flush()
	t.check(fought, "%s：打了一场" % tag)
	var lb: Dictionary = s.events.last_battle
	return {"flow": f, "out": out, "plan": p, "won": got["won"],
		"coins": s.wallet.balance if s.wallet != null else -1, "items": s.board.items().size(),
		"battle_id": String(lb.get("battle_id", "")), "key": M.battle_key(s, int(s.events._rng_for(s.map.get_node(int(lb.get("node", 0))), "battle").seed) if lb.has("node") else 0),
		"seed": seed_}


static func run_four(t: TestCase) -> void:
	t.begin("MOD-170 · 诊断 × 回放四组合：各自落点、互不连带；胜负、掉落与统计相同；默认目录不被写")
	var c := GF._content()
	_wipe(ROOT)
	var was := BattleArchive.enabled
	BattleArchive.enabled = true
	var rows := {}
	for combo in [[true, true], [true, false], [false, true], [false, false]]:
		var tag := "d%s_r%s" % [combo[0], combo[1]]
		rows[tag] = _fight(t, c, tag, combo[0], combo[1])
	BattleArchive.enabled = was
	var base: Dictionary = rows["dtrue_rtrue"]
	if base.is_empty():
		return
	for tag in rows:
		var r: Dictionary = rows[tag]
		if r.is_empty():
			continue
		var f: GameFlow = r["flow"]
		var diag_on := String(tag).begins_with("dtrue")
		var rep_on := String(tag).ends_with("rtrue")
		var p: Dictionary = r["plan"]
		t.eq(p[M.ARCHIVE]["on"], diag_on, "%s：档案许可" % tag)
		t.eq(p[M.REPLAY]["on"], rep_on, "%s：回放许可" % tag)
		t.check(p[M.STATS]["on"], "%s：统计照开" % tag)
		t.eq(_files(r["out"] + "/battle_logs", BattleArchive.REPLAY_EXT) > 0, diag_on, "%s：调试档案 %s" % [tag, "有" if diag_on else "无"])
		t.eq(_lines(r["out"] + "/assumptions.jsonl") > 0, diag_on, "%s：校准行 %d" % [tag, _lines(r["out"] + "/assumptions.jsonl")])
		t.eq(_lines(ROOT + "/" + tag + "/never.jsonl"), 0, "%s：原校准路径没被写" % tag)
		var slot_dir := "%s/%d" % [f.slots.root, f.slot]
		t.eq(RunReplays.count(RunReplays.dir_of(slot_dir, f.run.run_id)) > 0, rep_on, "%s：回放簿" % tag)
		t.eq((DamageStatsLog.read(DamageStatsLog.path_of(slot_dir, f.run.run_id)).get("battles", []) as Array).size(), 1, "%s：统计一场" % tag)
		t.eq([r["won"], r["coins"], r["items"]], [base["won"], base["coins"], base["items"]], "%s：胜负、钱、件数与全开同" % tag)
		t.eq(r["battle_id"] != "", diag_on, "%s：原 battle_id 只在诊断开时有" % tag)
		t.check(String(r["key"]) != "", "%s：候选场次凭据始终有" % tag)
		f.run.dispose()
	t.eq(M.trace_info(null), {}, "无流程：空")
	for tag in rows:
		S.cleanup(PREFIX + tag)
	_wipe(ROOT)


static func run_limits(t: TestCase) -> void:
	t.begin("MOD-170 · 原限制保留：设置关或 BattleArchive 关时候选键开也不诊断；缺记录器只停校准；写入失败不影响战斗；第二局分开")
	var c := GF._content()
	_wipe(ROOT)
	var was := BattleArchive.enabled
	BattleArchive.enabled = false
	var off := _fight(t, c, "archive_off", true, true)
	if not off.is_empty():
		t.eq(off["plan"][M.ARCHIVE]["why"], M.WHY_ARCHIVE_OFF, "BattleArchive 关：不诊断")
		t.eq(_files(off["out"] + "/battle_logs"), 0, "没有档案")
		t.check(off["plan"][M.REPLAY]["on"], "回放照开（不连带）")
		(off["flow"] as GameFlow).run.dispose()
	BattleArchive.enabled = true
	var f := S.flow(c, PREFIX + "set_off")
	f.slots = SaveSlots.new(ROOT + "/set_off/slots")
	f.slot = 1
	f.settings = GameSettings.new()
	f.settings.battle_trace = false
	f.begin_direct(c.chapter, 3)
	t.eq(M.plan(f, {M.KEY_DIAG: true})[M.ARCHIVE]["why"], M.WHY_TRACE_OFF, "设置关：候选键开也不诊断")
	t.eq(M.trace_info(f, {M.KEY_DIAG: true}), {}, "设置关：trace_info 空（与原同）")
	f.apply_battle_trace()
	t.eq(f.run.events.trace_info, {}, "原 apply_battle_trace 同样为空")
	f.settings.battle_trace = true
	f.apply_battle_trace()
	var host: Dictionary = f.run.events.trace_info
	var mine := M.trace_info(f, {})
	t.eq(mine, host, "未隔离、键缺：与原 trace_info 逐项相同")
	t.eq(M.plan(f, {M.KEY_DIAG: 0})[M.ARCHIVE]["why"], M.WHY_BAD, "非布尔：只停诊断")
	t.check(M.plan(f, {M.KEY_DIAG: 0})[M.STATS]["on"], "非布尔：统计照开")
	f.run.dispose()
	var norec := _fight(t, c, "no_rec", true, true, false)
	if not norec.is_empty():
		t.eq(norec["plan"][M.CALIBRATION]["why"], M.WHY_NO_RECORDER, "缺记录器：校准停")
		t.check(norec["plan"][M.ARCHIVE]["on"], "缺记录器：档案照写")
		t.check(_files(norec["out"] + "/battle_logs", BattleArchive.REPLAY_EXT) > 0, "档案有")
		t.eq(_lines(norec["out"] + "/assumptions.jsonl"), 0, "校准无")
		(norec["flow"] as GameFlow).run.dispose()
	var ok := _fight(t, c, "w_ok", true, true)
	var bad := _fight(t, c, "w_bad", true, true, true, "/proc/mod170_no_write")
	if not ok.is_empty() and not bad.is_empty():
		t.eq([bad["won"], bad["coins"], bad["items"]], [ok["won"], ok["coins"], ok["items"]], "写入失败：胜负、钱、件数不变")
		var bf: GameFlow = bad["flow"]
		var slot_dir := "%s/%d" % [bf.slots.root, bf.slot]
		t.eq(RunReplays.count(RunReplays.dir_of(slot_dir, bf.run.run_id)), 1, "写入失败：回放簿照写")
		# 第二局：新局标识、回放簿分开、凭据不同
		var of: GameFlow = ok["flow"]
		var first_id := of.run.run_id
		var first_dir := RunReplays.dir_of("%s/%d" % [of.slots.root, of.slot], first_id)
		of.run.dispose()
		var again := _fight(t, c, "w_ok", true, true)
		if not again.is_empty():
			var af: GameFlow = again["flow"]
			t.check(af.run.run_id != first_id, "第二局：新局标识")
			t.check(String(again["key"]) != String(ok["key"]), "第二局：场次凭据不同")
			t.eq(RunReplays.count(RunReplays.dir_of("%s/%d" % [af.slots.root, af.slot], af.run.run_id)), 1, "第二局：自己的回放簿一场")
			t.eq(RunReplays.count(first_dir), 0, "第二局：上一局的回放按原规则清掉")
			af.run.dispose()
		bf.run.dispose()
	BattleArchive.enabled = was
	var dump: Dictionary = R.dump(null)
	t.eq(dump[R.KEY], {}, "导出：无流程空")
	for tag in ["archive_off", "set_off", "no_rec", "w_ok", "w_bad"]:
		S.cleanup(PREFIX + tag)
	_wipe(ROOT)

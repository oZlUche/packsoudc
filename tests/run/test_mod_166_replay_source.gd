extends RefCounted
## MOD-166：只凭回放簿还原伤害统计。真实一局打几场（回放与统计都写），清掉本次开机缓存后独立解析、逐场比对；
## 同点两战、空伤害、残缺文件、版本不对、旧局清理、关闭回放、跨档同名。

const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const DM := preload("res://tests/battle/test_damage_meter_435.gd")
const H := preload("res://tests/battle/test_effect_system.gd")
const Pipe := preload("res://tests/battle/test_damage_pipeline.gd")
const M := preload("res://core/run/mod_166/mod166_source.gd")
const R := preload("res://core/run/mod_166/mod166_run.gd")
const ROOT := "user://test_mod166_slots"
const PREFIX := "mod166_"


static func _wipe(dir: String) -> void:
	var full := ProjectSettings.globalize_path(dir)
	if not DirAccess.dir_exists_absolute(full):
		return
	for d in DirAccess.get_directories_at(full):
		_wipe(dir.path_join(d))
	for f in DirAccess.get_files_at(full):
		DirAccess.remove_absolute(full.path_join(f))
	DirAccess.remove_absolute(full)


## 真实一局：走到有战斗的点打完（回放与统计各写一次）。返回 flow（run 还开着）
static func _fought(t: TestCase, c: TestSupport.Content, tag: String, switches: Callable = Callable()) -> GameFlow:
	var f := S.flow(c, PREFIX + tag)
	f.slots = SaveSlots.new(ROOT + "_" + tag)
	f.slot = 1
	if switches.is_valid():
		f.settle_switch = switches
	var seed_ := int(GF._seed_with(c, &"battle").get("seed", 3))
	var s := f.begin_direct(c.chapter, seed_)
	if s == null:
		t.check(false, "开局")
		return null
	f.pick_spawn(s.map.entry_ids[0])
	for n in s.map.neighbors(s.map.entry_ids[0]):
		if s.map.get_node(n).type == &"battle" or s.map.get_node(n).type == &"elite":
			f.step_to(n)
			S.settle(f)
			break
	return f


static func _battle_result(dmg: float) -> BattleResult:
	var ctx := H._battle(Pipe._attacker(dmg), Pipe._defender())
	Pipe._run(ctx)
	var r := BattleResult.new()
	r.log.assign(ctx.log)
	r.winner = 0
	return r


static func run_real(t: TestCase) -> void:
	t.begin("MOD-166 · 真实战斗：清掉本次开机缓存后只凭回放簿还原，与原 BattleResult 写的统计逐场一致；缺字段列证据")
	var c := GF._content()
	var f := _fought(t, c, "real")
	if f == null:
		return
	var slot_dir := "%s/%d" % [f.slots.root, f.slot]
	var p := M.paths(slot_dir, f.run.run_id)
	t.check(RunReplays.count(p["replays"]) >= 1, "回放写了 %d 场" % RunReplays.count(p["replays"]))
	t.eq((DamageStatsLog.read(p["stats"]).get("battles", []) as Array).size(), RunReplays.count(p["replays"]), "统计同场数")
	var before := FileAccess.get_file_as_string(p["stats"])
	RunReplays._live.clear()     # 相当于重启：不用打完那一刻的结果
	var res := M.check(slot_dir, f.run.run_id, f.buff_defs)
	t.check(res["ok"], "整局可还原（%s）" % [res["why"]])
	for b in res["battles"]:
		t.check(b["eligible"], "第 %d 场一致（差异 %s）" % [b["index"], b["diff"]])
		t.check((b["missing"] as Array).has("when") and (b["missing"] as Array).has("chapter"), "缺字段证据：when、chapter")
	t.eq(FileAccess.get_file_as_string(p["stats"]), before, "不改原统计文件")
	t.eq(R.dump(f)[R.KEY]["ok"], res["ok"], "导出同一结果")
	var empty_defs := M.check(slot_dir, f.run.run_id, {})
	t.check(empty_defs["battles"].all(func(b): return b["eligible"] or b["why"] == M.WHY_DIFF), "缺 buff 定义：要么一致要么明确 diff")
	f.run.dispose()
	_wipe(ROOT + "_real")
	S.cleanup(PREFIX + "real")


static func run_same_node(t: TestCase) -> void:
	t.begin("MOD-166 · 同点两战：按点找拒绝 ambiguous，给步数能分开；按序号核对照常")
	var slot_dir := ROOT + "_node/1"
	_wipe(ROOT + "_node")
	var dir := RunReplays.dir_of(slot_dir, "run_n")
	var path := DamageStatsLog.path_of(slot_dir, "run_n")
	for step in [3, 5]:
		var r := _battle_result(10.0)
		var info := {"step": step, "node": 7, "type": "battle", "won": true, "character": "brutus", "enemy_content": {"enemy": "rat"}}
		RunReplays.append(dir, r, info, null, null, null)
		DamageStatsLog.append_battle(path, "run_n", r, {"when": "x", "node": "7", "type": "battle", "enemy": "rat", "won": true, "chapter": "c"}, {})
	RunReplays._live.clear()
	var hit := M.find(slot_dir, "run_n", 7)
	t.eq(hit["why"], M.WHY_AMBIGUOUS, "同点两战：拒绝")
	t.eq((hit["candidates"] as Array).size(), 2, "列出两份")
	t.check(M.find(slot_dir, "run_n", 7, 5)["ok"], "给步数：找到")
	t.eq(M.find(slot_dir, "run_n", 9)["why"], M.WHY_NOT_FOUND, "没打过的点")
	var res := M.check(slot_dir, "run_n")
	t.check(res["ok"], "按序号核对：一致")
	_wipe(ROOT + "_node")


static func run_broken(t: TestCase) -> void:
	t.begin("MOD-166 · 空伤害不记、残缺文件、版本不对、缺结果、统计少一场：都明确拒绝")
	var slot_dir := ROOT + "_bad/1"
	_wipe(ROOT + "_bad")
	var dir := RunReplays.dir_of(slot_dir, "run_b")
	var path := DamageStatsLog.path_of(slot_dir, "run_b")
	t.eq(RunReplays.append(dir, BattleResult.new(), {}, null, null, null), "", "空伤害：回放不记")
	t.check(not DamageStatsLog.append_battle(path, "run_b", BattleResult.new(), {}, {}), "空伤害：统计不记")
	t.eq(M.check(slot_dir, "run_b")["why"], M.WHY_NO_DIR, "空伤害局：没有回放簿")
	var r := _battle_result(10.0)
	var p1 := RunReplays.append(dir, r, {"step": 1, "node": 1, "type": "battle", "won": true, "enemy_content": {"enemy": "a"}}, null, null, null)
	DamageStatsLog.append_battle(path, "run_b", r, {"node": "1", "type": "battle", "enemy": "a", "won": true}, {})
	RunReplays._live.clear()
	var full := M.check(slot_dir, "run_b")
	t.check(full["ok"], "完整时一致 %s" % [full["battles"]])
	var good := FileAccess.get_file_as_string(p1)
	var w := FileAccess.open(p1, FileAccess.WRITE)
	w.store_string(good.substr(0, good.length() >> 1))
	w.close()
	var res := M.check(slot_dir, "run_b")
	t.eq(res["battles"][0]["why"], M.WHY_BAD_JSON, "残缺：bad_json")
	t.check(not res["ok"], "残缺：整局拒绝")
	var doc: Dictionary = JSON.parse_string(good)
	doc["version"] = 99
	w = FileAccess.open(p1, FileAccess.WRITE)
	w.store_string(JSON.stringify(doc))
	w.close()
	t.eq(M.parse(p1)["why"], M.WHY_VERSION, "版本不对")
	doc["version"] = RunReplays.VERSION
	doc.erase("result")
	w = FileAccess.open(p1, FileAccess.WRITE)
	w.store_string(JSON.stringify(doc))
	w.close()
	t.eq(M.parse(p1)["why"], M.WHY_NO_RESULT, "缺结果")
	w = FileAccess.open(p1, FileAccess.WRITE)
	w.store_string(good)
	w.close()
	RunReplays.append(dir, r, {"step": 2, "node": 2, "type": "battle", "won": true, "enemy_content": {"enemy": "b"}}, null, null, null)
	RunReplays._live.clear()
	var more := M.check(slot_dir, "run_b")
	t.eq(more["why"], M.WHY_COUNT, "统计少一场：count_mismatch")
	t.eq(more["battles"][1]["why"], M.WHY_NO_STATS, "第二场：no_stats")
	t.check(more["battles"][0]["eligible"], "第一场仍一致")
	_wipe(ROOT + "_bad")


static func run_cleanup_off_slots(t: TestCase) -> void:
	t.begin("MOD-166 · 旧局清理后拒绝；关回放没有回放簿拒绝；跨存档位同名局互不串")
	_wipe(ROOT + "_x")
	var a := ROOT + "_x/1"
	var b := ROOT + "_x/2"
	var r1 := _battle_result(10.0)
	var r2 := _battle_result(25.0)
	for pair in [[a, r1, "n1"], [b, r2, "n2"]]:
		RunReplays.append(RunReplays.dir_of(pair[0], "same"), pair[1], {"step": 1, "node": 1, "type": "battle", "won": true, "enemy_content": {"enemy": pair[2]}}, null, null, null)
		DamageStatsLog.append_battle(DamageStatsLog.path_of(pair[0], "same"), "same", pair[1], {"node": "1", "type": "battle", "enemy": pair[2], "won": true}, {})
	RunReplays._live.clear()
	t.check(M.check(a, "same")["ok"] and M.check(b, "same")["ok"], "两个存档位各自一致")
	# 把 1 号位的统计换成 2 号位的：同名局也要比出不同
	var stats_a := DamageStatsLog.path_of(a, "same")
	var keep := FileAccess.get_file_as_string(stats_a)
	var w := FileAccess.open(stats_a, FileAccess.WRITE)
	w.store_string(FileAccess.get_file_as_string(DamageStatsLog.path_of(b, "same")))
	w.close()
	var cross := M.check(a, "same")
	t.eq(cross["why"], M.WHY_DIFF, "跨档同名：明确 diff")
	t.check(not (cross["battles"][0]["diff"] as Array).is_empty(), "列出不同的键 %s" % [cross["battles"][0]["diff"]])
	w = FileAccess.open(stats_a, FileAccess.WRITE)
	w.store_string(keep)
	w.close()
	RunReplays.append(RunReplays.dir_of(a, "next"), r1, {"step": 1}, null, null, null)
	RunReplays.keep_only(a, "next")
	t.eq(M.check(a, "same")["why"], M.WHY_NO_DIR, "旧局清理后：拒绝")
	t.eq(M.check("", "same")["why"], M.WHY_NO_SLOT, "没有存档位")
	_wipe(ROOT + "_x")
	# 关回放：真实一局只写统计
	var c := GF._content()
	var f := _fought(t, c, "off", func(key: String) -> Variant: return key != Mod10Settle.KEY_REPLAY)
	if f != null:
		var slot_dir := "%s/%d" % [f.slots.root, f.slot]
		t.eq(M.check(slot_dir, f.run.run_id)["why"], M.WHY_NO_DIR, "关回放：没有回放簿，拒绝")
		t.check(FileAccess.file_exists(M.paths(slot_dir, f.run.run_id)["stats"]), "统计照写")
		f.run.dispose()
	_wipe(ROOT + "_off")
	S.cleanup(PREFIX + "off")

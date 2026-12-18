extends RefCounted
## MOD-152：战后伤害统计与回放簿分项写入。真实 GameFlow 开局、真实一场战斗、真实写点与文件；隔离临时存档位。

const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const M := preload("res://core/run/mod_10/mod10_settle.gd")
const O := preload("res://core/run/mod_152/mod152_output.gd")
const PREFIX := "mod152_"
const SLOTS := "user://test_mod_152_slots"


static func _wipe(path: String) -> void:
	var full := ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(full):
		return
	for d in DirAccess.get_directories_at(full):
		_wipe(path + "/" + d)
	for f in DirAccess.get_files_at(full):
		DirAccess.remove_absolute(full + "/" + f)
	DirAccess.remove_absolute(full)


static func _found(c: TestSupport.Content) -> Dictionary:
	var kit := GF._loadout(c, &"standard")
	var found := GF._seed_with(c, &"battle", kit.items)
	found["kit"] = kit
	return found


## 开局、装本层、走到战斗点前（不开打）。[param off]：原开关里关掉的键
static func _ready(c: TestSupport.Content, found: Dictionary, tag: String, off: Array = []) -> Dictionary:
	_wipe(SLOTS)
	var f := S.flow(c, PREFIX + tag)
	f.chapters = [c.chapter] as Array[ChapterDef]
	f.slots = SaveSlots.new(SLOTS)
	f.slot = 1
	if not off.is_empty():
		f.settle_switch = func(key: String) -> bool: return not off.has(key)
	var o := O.new()
	o.install(f)
	f.begin(c.chapter, found["kit"], int(found["seed"]), [] as Array[int], null)
	if f.run == null:
		return {}
	o.attach()
	f.pick_spawn(int(found["entry"]))
	f.step_to(int(found["next"]))
	return {"f": f, "o": o}


static func _only(o: O) -> String:
	return o.book.keys()[0] if o.book.size() == 1 else ""


static func run_switch_combos(t: TestCase) -> void:
	t.begin("MOD-152 · 四种开关组合：开的项各写一次（宿主不再重复写），关的记 disabled 不写；回放屏拿到路径；账落盘")
	ItemInstance.reset_uid_counter()
	var c := GF._content()
	var found := _found(c)
	if not found.has("seed"):
		t.check(false, "找不到战斗点种子")
		return
	var combos := {"both": [], "no_stats": [M.KEY_STATS], "no_replay": [M.KEY_REPLAY], "none": [M.KEY_STATS, M.KEY_REPLAY]}
	for tag in combos:
		var x := _ready(c, found, tag, combos[tag])
		if x.is_empty():
			t.check(false, "开局 " + tag)
			return
		var f: GameFlow = x["f"]
		var o: O = x["o"]
		var want_s := not (combos[tag] as Array).has(M.KEY_STATS)
		var want_r := not (combos[tag] as Array).has(M.KEY_REPLAY)
		t.eq([o.enabled(O.STATS), o.enabled(O.REPLAY)], [want_s, want_r], "%s：原开关读得到" % tag)
		t.check(f.start_battle(), "开战 " + tag)
		t.eq(f.screen, GameFlow.Screen.BATTLE, "回放屏照常 " + tag)
		var fight := _only(o)
		t.check(fight != "" and fight.begins_with("battle:" + f.run.run_id), "%s：一条场次账 %s" % [tag, fight])
		t.eq(o.state_of(fight, O.STATS), O.OK if want_s else O.DISABLED, "%s：统计" % tag)
		t.eq(o.state_of(fight, O.REPLAY), O.OK if want_r else O.DISABLED, "%s：回放" % tag)
		t.eq([o.landed(O.STATS), o.landed(O.REPLAY)], [1 if want_s else 0, 1 if want_r else 0], "%s：真实文件各一份（宿主没重写）" % tag)
		var rp := String(f.last_payload.get("replay_path", ""))
		t.eq(rp != "" and FileAccess.file_exists(rp), want_r, "%s：回放屏路径" % tag)
		t.check(FileAccess.file_exists(o.book_path()), "%s：账落盘" % tag)
		t.check(f.run.mod09_ledger.has(fight), "%s：宿主事件号照样认领" % tag)
		S.cleanup(PREFIX + tag)
	_wipe(SLOTS)


static func run_replay_and_two(t: TestCase) -> void:
	t.begin("MOD-152 · 同一场再来不写（重放 / 重发只计次数）；同点同步第二场（场次号不同）各写一次")
	ItemInstance.reset_uid_counter()
	var c := GF._content()
	var found := _found(c)
	var x := _ready(c, found, "again")
	if x.is_empty():
		t.check(false, "开局")
		return
	var f: GameFlow = x["f"]
	var o: O = x["o"]
	t.check(f.start_battle(), "开战")
	var fight := _only(o)
	var ev := f.run.events
	var node := f.run.map.get_node(f.run.travel.current_id)
	var r := BattleResult.new()
	var last_r: BattleResult = null
	var rp := String(f.last_payload.get("replay_path", ""))
	if rp != "":
		last_r = RunReplays.result_of(rp, RunReplays.read(rp))
	r = last_r if last_r != null else r
	ev.battle_finished.emit(node, r, true)
	t.eq(int(o.book[fight]["again"]), 1, "同一场再来：计 1 次")
	t.eq([o.landed(O.STATS), o.landed(O.REPLAY)], [1, 1], "不再写")
	ev.last_battle["battle_id"] = str(ev.last_battle.get("battle_id", "")) + "b"
	ev.battle_finished.emit(node, r, true)
	t.eq(o.book.size(), 2, "同点第二场：新场次号")
	t.eq([o.landed(O.STATS), o.landed(O.REPLAY)], [2, 2], "第二场各写一次")
	var d := Mod152Run.dump(o)
	t.eq((d["mod152"]["rows"] as Array).size(), 2, "导出两行")
	S.cleanup(PREFIX + "again")
	_wipe(SLOTS)


static func run_fail_and_resume(t: TestCase) -> void:
	t.begin("MOD-152 · 统计明确失败、回放写成；续写只补统计一项，回放不重写；不重打、奖励不动")
	ItemInstance.reset_uid_counter()
	var c := GF._content()
	var found := _found(c)
	var x := _ready(c, found, "fail")
	if x.is_empty():
		t.check(false, "开局")
		return
	var f: GameFlow = x["f"]
	var o: O = x["o"]
	o.inject = {O.STATS: "fail"}
	t.check(f.start_battle(), "开战")
	var fight := _only(o)
	t.eq([o.state_of(fight, O.STATS), o.state_of(fight, O.REPLAY)], [O.FAILED, O.OK], "统计失败、回放写成")
	t.eq([o.landed(O.STATS), o.landed(O.REPLAY)], [0, 1], "真实文件：统计 0、回放 1")
	var funds := f.meta.funds
	var hist := f.run.travel.history.size()
	var ledger := f.run.mod09_ledger.seen.duplicate()
	o.inject = {}
	var res := o.resume(fight)
	t.eq(res["items"], {O.STATS: O.OK, O.REPLAY: O.OK}, "续写：两项都成")
	t.eq([o.landed(O.STATS), o.landed(O.REPLAY)], [1, 1], "只补统计，回放没重写")
	t.eq([f.meta.funds, f.run.travel.history.size(), f.run.mod09_ledger.seen], [funds, hist, ledger], "没重打、没重发奖励、事件账不变")
	t.eq(o.resume(fight)["why"], "nothing", "再续：没有要补的")
	t.eq(o.resume("battle:x")["why"], "unknown", "未知场次")
	S.cleanup(PREFIX + "fail")
	_wipe(SLOTS)


static func run_interrupt(t: TestCase) -> void:
	t.begin("MOD-152 · 写入中断：写前中断留待核、续写补写；写后核前中断留待核、续写核过不重写；读档后无源答 no_source")
	ItemInstance.reset_uid_counter()
	var c := GF._content()
	var found := _found(c)
	# A：回放写之前中断
	var x := _ready(c, found, "cut")
	if x.is_empty():
		t.check(false, "开局")
		return
	var f: GameFlow = x["f"]
	var o: O = x["o"]
	o.inject = {O.REPLAY: "crash"}
	t.check(f.start_battle(), "开战")
	var fight := _only(o)
	t.eq([o.state_of(fight, O.STATS), o.state_of(fight, O.REPLAY)], [O.OK, O.PENDING], "统计写成、回放待核")
	t.eq(o.landed(O.REPLAY), 0, "回放没落盘")
	t.eq(String(f.last_payload.get("replay_path", "")), "", "回放屏暂无路径")
	# 读档：新实例只读回账，没有这一场的结果
	var o2 := O.new()
	o2.flow = f
	o2.load_book()
	t.eq(o2.state_of(fight, O.REPLAY), O.PENDING, "读回：回放仍待核")
	t.eq(o2.resume(fight)["why"], "no_source", "读档后没有那一场的结果：不补写")
	o.inject = {}
	t.eq(o.resume(fight)["items"], {O.STATS: O.OK, O.REPLAY: O.OK}, "续写：回放补上")
	t.eq([o.landed(O.STATS), o.landed(O.REPLAY)], [1, 1], "统计没重写，回放一份")
	t.check(FileAccess.file_exists(String(f.last_payload.get("replay_path", ""))), "回放屏补上路径")
	S.cleanup(PREFIX + "cut")
	# B：统计写完、核之前中断
	x = _ready(c, found, "cut2")
	f = x["f"]
	o = x["o"]
	o.inject = {O.STATS: "crash_after"}
	t.check(f.start_battle(), "开战（二）")
	fight = _only(o)
	t.eq([o.state_of(fight, O.STATS), o.state_of(fight, O.REPLAY)], [O.PENDING, O.TODO], "统计待核、回放还没轮到")
	t.eq(o.landed(O.STATS), 1, "统计其实已落盘")
	o.inject = {}
	o.resume(fight)
	t.eq(o.book[fight]["items"][O.STATS]["why"], "verified", "统计：核过，不重写")
	t.eq([o.landed(O.STATS), o.landed(O.REPLAY)], [1, 1], "统计仍一条，回放补上")
	S.cleanup(PREFIX + "cut2")
	_wipe(SLOTS)


static func run_disabled_kept(t: TestCase) -> void:
	t.begin("MOD-152 · 停用不新写、不清旧档；之后开回来也不补关停时的场次；结算时局记录不被拦")
	ItemInstance.reset_uid_counter()
	var c := GF._content()
	var found := _found(c)
	var switch := {M.KEY_REPLAY: false, M.KEY_STATS: false}
	_wipe(SLOTS)
	var old_dir := RunReplays.dir_of(SLOTS + "/1", "old_run")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(old_dir))
	var fh := FileAccess.open(RunReplays.path_of(old_dir, 1), FileAccess.WRITE)
	fh.store_string("{}")
	fh.close()
	var f := S.flow(c, PREFIX + "off")
	f.chapters = [c.chapter] as Array[ChapterDef]
	f.slots = SaveSlots.new(SLOTS)
	f.slot = 1
	f.settle_switch = func(key: String) -> bool: return bool(switch.get(key, true))
	var o := O.new()
	o.install(f)
	f.begin(c.chapter, found["kit"], int(found["seed"]), [] as Array[int], null)
	o.attach()
	f.pick_spawn(int(found["entry"]))
	f.step_to(int(found["next"]))
	t.check(f.start_battle(), "开战")
	var fight := _only(o)
	t.eq([o.state_of(fight, O.STATS), o.state_of(fight, O.REPLAY)], [O.DISABLED, O.DISABLED], "两项都 disabled")
	t.eq([o.landed(O.STATS), o.landed(O.REPLAY)], [0, 0], "不新写")
	t.eq(RunReplays.count(old_dir), 1, "别的局的旧回放没被清")
	switch.clear()
	t.check(o.enabled(O.REPLAY), "开回来")
	t.eq(o.resume(fight)["why"], "nothing", "不补关停时的场次")
	t.eq([o.landed(O.STATS), o.landed(O.REPLAY)], [0, 0], "仍未写")
	t.check(not f.settle_on(M.KEY_STATS), "战斗中：宿主问统计 = 关（本层接管）")
	f.result = RunResult.new()
	t.check(f.settle_on(M.KEY_STATS), "结算时：局记录照原开关")
	f.result = null
	o.uninstall()
	t.check(f.settle_on(M.KEY_STATS), "卸下后宿主原样")
	S.cleanup(PREFIX + "off")
	_wipe(SLOTS)

extends RefCounted
## MOD-10 A1：结算与进度写点先问再交。替身「可选全关」时仍可战败、撤离，必需权益各记一次，旧凭据与旧计数不删。

const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const M := preload("res://core/run/mod_10/mod10_settle.gd")
const PREFIX := "mod10_"
const SLOTS := "user://test_mod_10_slots"


static func _flow(c: TestSupport.Content, tag: String, all_off: bool) -> GameFlow:
	var f := S.flow(c, PREFIX + tag)
	S.pass_tutorials(f)
	f.meta.facility_levels[Market.ID] = 1
	if all_off:
		f.settle_switch = func(_key: String) -> bool: return false
	return f


## 结算后必需那几项的账（两边比对）
static func _required(f: GameFlow) -> Dictionary:
	var m := f.meta
	return {"funds": m.funds, "insight": m.insight, "runs": m.runs, "items": m.warehouse.items().size(),
		"unlocks": m.unlocks.duplicate(), "settled": m.settled_runs.duplicate(),
		"formal": m.commissions.formal_extractions, "arrived": m.commissions.arrived.duplicate()}


static func run_table(t: TestCase) -> void:
	t.begin("MOD-10 · 结算步骤表：必需永远跑，可选按键问，未登记不跑，非布尔沿用原基线")
	var off := func(_key: String) -> bool: return false
	var req := M.ids("", M.REQUIRED)
	for id in [M.ABSORB, M.CORE_CLEAR, M.FORMAL_COUNT, M.PANTHEON_VISIT, M.COMMISSION_ARRIVE, M.CHAPTER_UNLOCK,
			M.TUTORIAL_REWARD, M.DIFFICULTY_UNLOCK, M.META_SAVE]:
		t.check(req.has(id), "必需：" + id)
	var ran := 0
	for row in M.plan(off):
		if row["kind"] == M.REQUIRED:
			t.check(bool(row["run"]), "全关仍跑：" + String(row["id"]))
		else:
			t.check(not bool(row["run"]) and row["why"] == "off", "全关跳过：" + String(row["id"]))
			ran += 1
	t.eq(ran, 9, "可选九步")
	t.eq(M.optional_keys().size(), 7, "可选七个键")
	t.eq(M.allow("nope", off), {"run": false, "why": "unknown", "key": ""}, "未登记不跑")
	t.check(M.runs(M.REPLAY, func(_key: String) -> Variant: return "x"), "非布尔：沿用原基线（开）")
	t.check(M.runs(M.REPLAY), "没给开关：全开")
	t.eq(M.ids(M.BATTLE), [M.DAMAGE_STATS, M.REPLAY], "战后两处写点")


static func run_fail_all_off(t: TestCase) -> void:
	t.begin("MOD-10 · 可选全关仍可战败：必需各记一次，图鉴、委托、苗圃、告示栏、换货、成就、战绩都不写，重复结算不动")
	ItemInstance.reset_uid_counter()
	var c := GF._content()
	var f := _flow(c, "fail_off", true)
	var g := _flow(c, "fail_on", false)
	var codex: Dictionary = f.meta.codex.duplicate()
	var stock: Variant = f.meta.to_dict().get("market_stock", null)
	var notes: Dictionary = f.meta.commissions.notes.duplicate(true)
	var board_init := f.meta.commissions.board_init
	var ach: Variant = f.meta.to_dict().get("achievements", null)
	var s := f.begin_direct(c.chapter, 7)
	var s2 := g.begin_direct(c.chapter, 7)
	t.not_null(s, "开局")
	if s == null or s2 == null:
		return
	s.fail(&"time_out")
	s2.fail(&"time_out")
	f._settle_run()
	g._settle_run()
	t.not_null(f.result, "战败结算出结果")
	t.eq(f.meta.settled_runs.count(s.run_id), 1, "settled_runs 记一次")
	t.eq(f.meta.runs, 1, "局数记一次")
	var a := _required(f)
	var b := _required(g)
	a.erase("settled")
	b.erase("settled")
	t.eq(a, b, "必需权益与全开一致")
	t.eq(f.meta.codex, codex, "图鉴不动")
	t.eq(int(f.last_absorbed.get("lit", -1)), 0, "本局点亮 0")
	t.eq(f.meta.to_dict().get("market_stock", null), stock, "不补货、不抽")
	t.eq(f.meta.market_refreshes, 0, "刷新价照原样从头算")
	t.eq(f.meta.commissions.notes, notes, "告示栏不扣时限、不补位")
	t.eq(f.meta.commissions.board_init, board_init, "告示栏不首次贴")
	t.check(f.last_commissions.is_empty(), "委托不汇入")
	t.eq(f.meta.to_dict().get("achievements", null), ach, "成就不检查")
	var saved: Dictionary = f.meta.to_dict()
	f.result = null
	f._settled = false
	f._settle_run()
	t.eq(f.meta.to_dict(), saved, "重复结算：一项都不再动")
	var back := MetaSave.read(c.items, f.meta_path, f.meta_rules)
	t.check(back != null and back.settled_runs.count(s.run_id) == 1, "写盘读回：仍只一次")
	S.cleanup(PREFIX + "fail_off")
	S.cleanup(PREFIX + "fail_on")


static func run_extract_all_off(t: TestCase) -> void:
	t.begin("MOD-10 · 可选全关仍可撤离：钱物、见识、撤离局数、解锁与全开一致；旧委托计数不删")
	ItemInstance.reset_uid_counter()
	var c := GF._content()
	var f := _flow(c, "ext_off", true)
	var g := _flow(c, "ext_on", false)
	var found := GF._seed_with(c, &"battle")
	var seed_ := int(found.get("seed", 3))
	for fl: GameFlow in [f, g]:
		var s := fl.begin_direct(c.chapter, seed_)
		if s == null:
			t.check(false, "开局")
			return
		fl.pick_spawn(s.map.entry_ids[0])
		var step: int = s.map.neighbors(s.map.entry_ids[0])[0]
		fl.step_to(step)
		S.settle(fl)
		s.force_extract()
		fl._settle_run()
	t.check(f.result != null and f.result.is_extracted(), "撤离结算")
	t.eq(_required(f).size(), 8, "必需账齐")
	var a := _required(f)
	var b := _required(g)
	a.erase("settled")
	b.erase("settled")
	t.eq(a, b, "必需权益与全开一致（撤离局数 %d）" % f.meta.commissions.formal_extractions)
	t.eq(f.meta.settled_runs.size(), 1, "只结一次")
	t.eq(f.meta.codex, {}, "图鉴关：不点亮")
	t.check(f.last_commissions.is_empty(), "委托关：不汇入")
	S.cleanup(PREFIX + "ext_off")
	S.cleanup(PREFIX + "ext_on")


## 一局走一步再撤离（正式局）或原地撤离（0 步 = 非正式局），结算
static func _extract(t: TestCase, f: GameFlow, c: TestSupport.Content, seed_: int, walk: bool) -> RunState:
	var s := f.begin_direct(c.chapter, seed_)
	if s == null:
		t.check(false, "开局")
		return null
	f.pick_spawn(s.map.entry_ids[0])
	if walk:
		f.step_to(s.map.neighbors(s.map.entry_ids[0])[0])
		S.settle(f)
	s.force_extract()
	f._settle_run()
	return s


## QA-Entrust-Coverage#mod10-a2：委托关着，到来照 MOD-10 必需表只记一次 —— 正式局到、非正式局不到、重复吸收不再到、关后重开不补
static func run_arrive_commissions_off(t: TestCase) -> void:
	t.begin("MOD-10 · 委托关：正式局照常到来并给起始声望；非正式局不到；同一局重复吸收不再到；重开委托不补也不重复")
	ItemInstance.reset_uid_counter()
	var c := GF._content()
	var seed_ := int(GF._seed_with(c, &"battle").get("seed", 3))
	var off := func(key: String) -> bool: return key != M.KEY_COMMISSIONS
	var on := _flow(c, "arr_on", false)
	var f := _flow(c, "arr_off", false)
	f.settle_switch = off
	var casual := _flow(c, "arr_casual", false)
	casual.settle_switch = off
	_extract(t, casual, c, seed_, false)
	t.check(casual.result != null and not casual.formal_run(), "原地撤离：非正式局")
	t.eq(casual.meta.commissions.arrived, {}, "非正式局：没有谁到来")
	var runs := []
	for fl: GameFlow in [on, f]:
		runs.append(_extract(t, fl, c, seed_, true))
	t.check(f.formal_run() and on.formal_run(), "走过一步再撤离：正式局")
	t.check(not f.last_arrived.is_empty(), "委托关也到来：%s" % [f.last_arrived])
	t.eq(f.last_arrived, on.last_arrived, "和委托开时到来的是同几方")
	t.eq(f.meta.commissions.arrived, on.meta.commissions.arrived, "到来记录（第几局）一致")
	t.eq(f.meta.commissions.rep, on.meta.commissions.rep, "起始声望一致")
	t.check(f.last_commissions.is_empty(), "委托关：本局进度不汇入（可选步骤照旧跳过）")
	var book := f.meta.commissions.to_dict().duplicate(true)
	var settled := f.meta.settled_runs.duplicate()
	f.result = null
	f._settled = false
	f._settle_run()     # 同一局再吸收一遍（重启后重新结算的路径）
	t.check(bool(f.last_absorbed.get("duplicate", false)), "重复吸收被认出")
	t.eq(f.last_arrived, [] as Array[StringName], "重复吸收：不再到来")
	t.eq(f.meta.commissions.to_dict(), book, "重复吸收：声望、到来、委托簿都不动")
	t.eq(f.meta.settled_runs, settled, "重复吸收：结算记录不加")
	f.settle_switch = Callable()     # 重开委托
	_extract(t, f, c, seed_ + 1, true)
	t.check(f.formal_run(), "重开后又一局正式局")
	t.eq(f.last_arrived, [] as Array[StringName], "重开后：已到的不再到来")
	for k in book["arrived"]:
		t.eq(f.meta.commissions.arrived[k], book["arrived"][k], "%s 到来局数不变" % k)
	for k in book["rep"]:
		t.check(int(f.meta.commissions.rep[k]) >= int(book["rep"][k]), "%s 声望没被起始值重置" % k)
	for r in runs + [f.run, on.run, casual.run]:
		if r is RunState:
			(r as RunState).dispose()
	for tag in ["arr_on", "arr_off", "arr_casual"]:
		S.cleanup(PREFIX + tag)


static func run_battle_points(t: TestCase) -> void:
	t.begin("MOD-10 · 战后写点：回放、伤害统计关了不写，开着照写；战斗与战利品照旧")
	ItemInstance.reset_uid_counter()
	var c := GF._content()
	var kit := GF._loadout(c, &"standard")
	var found := GF._seed_with(c, &"battle", kit.items)
	if found.is_empty():
		t.check(false, "找不到出生点旁边就是战斗点的种子")
		return
	var counts := {}
	for tag in ["off", "on"]:
		var f := S.flow(c, PREFIX + "battle_" + tag)
		f.chapters = [c.chapter] as Array[ChapterDef]
		f.slots = SaveSlots.new(SLOTS)
		f.slot = 1
		if tag == "off":
			f.settle_switch = func(key: String) -> bool: return key != M.KEY_REPLAY and key != M.KEY_STATS
		f.begin(c.chapter, kit, int(found["seed"]), [] as Array[int], null)
		if f.run == null:
			t.check(false, "开局 " + tag)
			return
		f.pick_spawn(int(found["entry"]))
		f.step_to(int(found["next"]))
		t.check(f.start_battle(), "开战 " + tag)
		t.eq(f.screen, GameFlow.Screen.BATTLE, "回放屏照常 " + tag)
		var stats := DamageStatsLog.path_of("%s/%d" % [SLOTS, 1], f.run.run_id)
		counts[tag] = [RunReplays.count(f.replays_dir()), FileAccess.file_exists(stats)]
		RunReplays.keep_only(SLOTS + "/1", "")
		if FileAccess.file_exists(stats):
			DirAccess.remove_absolute(stats)
		S.cleanup(PREFIX + "battle_" + tag)
	t.eq(counts["off"], [0, false], "关：不写回放簿、不写统计")
	t.eq(counts["on"], [1, true], "开：照写")

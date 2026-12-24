## MOD-186：同一步多场战斗的场次接线（[method RunState.battle_seq] + [Mod175Order] 随局档）。
## 胜场（_tally_battle）、伤害统计、回放各自凭「battle#<局>:<序号>」加后缀去重：同一步两场是两个号、各写一次；
## 同一结果重报不多计；写失败的那项重报时补写，写过的不再写；单关一项不牵连另两项；序号随局档存读、跨进程复用；
## 旧档开账前的旧收据只留着，不补认。真实路线（free_mode 进阶三种子 5）见 tools/mod_186_route.gd 与记录
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const GF := preload("res://tests/run/test_game_flow.gd")
const PREFIX := "mod186"


## 出发站到出生点 2、先打完 12 号一场（真实写点都开着，存档位在 user://）
static func _flow(c: TestSupport.Content, switch: Callable = Callable()) -> GameFlow:
	var f := S.flow(c, PREFIX, 10000.0)
	f.slots = SaveSlots.new("user://mod186_slots")
	f.slot = 1
	f.settle_switch = switch
	var diff: DifficultyDef = load("res://data/difficulties/ascension_3.tres")
	f.difficulties = [diff] as Array[DifficultyDef]
	f.meta.grant_unlock(diff.requires_unlock)
	if f.begin(c.chapter, GF._loadout(c, &"standard"), 5, [] as Array[int], null, [], diff) == null:
		return null
	f.pick_spawn(2)
	f.run.events.battle_finished.connect(func(_n: MapNode, r: BattleResult, _w: bool): f.set_meta("last_result", r))
	f.step_to(12)
	S.settle(f)
	return f


static func _counts(f: GameFlow) -> Array:
	var stats: Array = DamageStatsLog.read(DamageStatsLog.path_of(f.slots.root + "/1", f.run.run_id)).get("battles", [])
	return [int(f.run.tally.get("battles_won", 0)), RunReplays.count(f.replays_dir()), stats.size()]


## 再打一场：同一步、同一个 last_battle（同点同种子同 battle_id，只有结果对象不同）
static func _same_step_again(f: GameFlow) -> BattleResult:
	var r := BattleResult.new()     # 另一场：照上一场的真实结果抄一份（另一个对象）
	var src: BattleResult = f.get_meta("last_result")
	for p in src.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			r.set(p["name"], src.get(p["name"]))
	var node := f.run.map.get_node(f.run.travel.current_id)
	f.run.events.battle_finished.emit(node, r, true)
	return r


static func _cleanup() -> void:
	S.cleanup(PREFIX)
	var d := DirAccess.open("user://")
	if d != null and d.dir_exists("mod186_slots"):
		OS.move_to_trash(ProjectSettings.globalize_path("user://mod186_slots"))


static func run_same_step(t: TestCase) -> void:
	t.begin("MOD-186 · 同一步第二场（同点同种子同 battle_id）：新序号，胜场、回放、统计各多一条；旧版按步数会漏")
	var c := TestSupport.load_content("free_mode", ["hunter_defs", "loadouts"])
	var f := _flow(c)
	if f == null:
		t.check(false, "出发")
		return
	t.eq(_counts(f), [1, 1, 1], "12 号一场：1 胜 1 回放 1 统计")
	var step := f.run.travel.history.size()
	var r := _same_step_again(f)
	t.eq(f.run.travel.history.size(), step, "还是同一步")
	t.eq(_counts(f), [2, 2, 2], "同一步第二场：各多一条")
	t.eq(f.run.battle_order.seq, 2, "两个序号")
	var keys := f.run.mod09_ledger.seen.filter(func(k: String) -> bool: return k.begins_with("battle#"))
	t.eq(keys.size(), 6, "两场 × 胜场 / 统计 / 回放三张收据")
	var node := f.run.map.get_node(f.run.travel.current_id)
	f.run.events.battle_finished.emit(node, r, true)
	t.eq(_counts(f), [2, 2, 2], "同一结果重报：不多计胜场、不重写回放与统计")
	t.eq(f.run.battle_order.seq, 2, "重报沿用原号")
	_cleanup()


static func run_save_reuse(t: TestCase) -> void:
	t.begin("MOD-186 · 序号随局档：两次存读后接着编号；存读逐字一致；读回后同号收据不重写")
	var c := TestSupport.load_content("free_mode", ["hunter_defs", "loadouts"])
	var f := _flow(c)
	if f == null:
		t.check(false, "出发")
		return
	var d1: Dictionary = JSON.parse_string(JSON.stringify(f.run.to_dict()))
	var b1 := RunState.from_dict(d1, f.run.chapter, f.run.items, f.run.enemies, f.run.sets)
	var d2: Dictionary = JSON.parse_string(JSON.stringify(b1.to_dict()))
	var b2 := RunState.from_dict(d2, f.run.chapter, f.run.items, f.run.enemies, f.run.sets)
	t.eq(JSON.stringify(b2.to_dict()["mod175_order"]), JSON.stringify(b1.to_dict()["mod175_order"]), "两次存读：场次账逐字一致（整数不变小数）")
	t.eq([b2.battle_order.seq, b2.battle_order.run_id], [1, f.run.run_id], "序号、局号读回")
	t.check(b2.mod09_ledger.has(Mod175Order.key_of(f.run.run_id, 1) + RunState.TALLY_TAG), "胜场收据随档")
	var info := b2.battle_seq(null, BattleResult.new(), true)
	t.eq([int(info["seq"]), bool(info["fresh"])], [2, true], "读回后下一场接着编 2（不从 1 重来）")
	_cleanup()


static func run_write_fail(t: TestCase) -> void:
	t.begin("MOD-186 · 统计写失败：不记收据，同一结果重报只补统计；回放、胜场不重写")
	var c := TestSupport.load_content("free_mode", ["hunter_defs", "loadouts"])
	var f := _flow(c)
	if f == null:
		t.check(false, "出发")
		return
	var path := DamageStatsLog.path_of(f.slots.root + "/1", f.run.run_id)
	var bak := path + ".bak"
	DirAccess.rename_absolute(path, bak)
	DirAccess.make_dir_recursive_absolute(path)     # 同名目录挡住统计文件：写不进去
	var r := _same_step_again(f)
	var key := Mod175Order.key_of(f.run.run_id, 2)
	t.eq([f.run.mod09_ledger.has(key + GameFlow.STATS_TAG), f.run.mod09_ledger.has(key + GameFlow.REPLAY_TAG), f.run.mod09_ledger.has(key + RunState.TALLY_TAG)],
		[false, true, true], "统计没写成：不记；回放、胜场记了")
	DirAccess.remove_absolute(path)
	DirAccess.rename_absolute(bak, path)
	var replays := RunReplays.count(f.replays_dir())
	f.run.events.battle_finished.emit(f.run.map.get_node(f.run.travel.current_id), r, true)
	t.eq(_counts(f), [2, replays, 2], "重报：只补统计（2 条），回放不重写，胜场不多计")
	t.check(f.run.mod09_ledger.has(key + GameFlow.STATS_TAG), "补写后记收据")
	_cleanup()


static func run_single_off(t: TestCase) -> void:
	t.begin("MOD-186 · 单关一项：关统计只停统计；关回放只停回放；胜场都照记；关着的那项不留收据")
	var c := TestSupport.load_content("free_mode", ["hunter_defs", "loadouts"])
	for off in [Mod10Settle.KEY_STATS, Mod10Settle.KEY_REPLAY]:
		var f := _flow(c, func(k: String) -> bool: return k != off)
		if f == null:
			t.check(false, "出发")
			continue
		_same_step_again(f)
		var want := [2, 0, 2] if off == Mod10Settle.KEY_REPLAY else [2, 2, 0]
		t.eq(_counts(f), want, "%s 关：胜 / 回放 / 统计" % off)
		var key := Mod175Order.key_of(f.run.run_id, 2)
		var tag := GameFlow.STATS_TAG if off == Mod10Settle.KEY_STATS else GameFlow.REPLAY_TAG
		t.eq(f.run.mod09_ledger.has(key + tag), false, "%s 关：不留收据" % off)
		_cleanup()


static func run_old_save(t: TestCase) -> void:
	t.begin("MOD-186 · 旧档：没有场次账的局读回后下一场开账；旧「battle:」收据只当开账前的，留着不补认、不补发")
	var c := TestSupport.load_content("free_mode", ["hunter_defs", "loadouts"])
	var f := _flow(c)
	if f == null:
		t.check(false, "出发")
		return
	var d: Dictionary = JSON.parse_string(JSON.stringify(f.run.to_dict()))
	d.erase("mod175_order")
	var old_key := Mod09Ledger.battle_id(f.run.run_id, 2) + ":"
	(d["mod09_ledger"]["seen"] as Array).append(old_key)
	var b := RunState.from_dict(d, f.run.chapter, f.run.items, f.run.enemies, f.run.sets)
	t.check(b.battle_order == null, "旧档：没有场次账")
	var info := b.battle_seq(null, BattleResult.new(), true)
	t.eq(int(info["seq"]), 1, "读回后第一场开账从 1 起")
	t.check(b.battle_order.baseline.has(old_key), "旧收据记为开账前，不认领")
	t.eq((b.battle_order.legacy(b.mod09_ledger.seen)["claimed"] as Dictionary).size(), 0, "不补认")
	t.check(b.mod09_ledger.has(old_key), "旧收据原样留着")
	_cleanup()

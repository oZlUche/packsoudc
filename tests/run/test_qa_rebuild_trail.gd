## QA-Rebuild-Trail（修复线）：到期的扣次记录要逐条有据 —— 三条互不相同、非空、形如远征编号、不是丢失那一局本身。
## 只比条数时 ["a","a","a"] / ["","",""] / [1,2,3] 都冒充到期给了重建资格。当前行囊和遗失登记簿两处，都要存盘读回后再判。
extends RefCounted

const RB := preload("res://tests/run/test_p06_rebuild.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const PATH := "user://qa_rebuild_trail_meta.save"


## 各种冒充的扣次记录（origin 是丢失那一局）
static func _bad_trails(origin: String) -> Dictionary:
	return {
		"三条相同 a/a/a": ["a", "a", "a"],
		"三条空串": ["", "", ""],
		"三个数字 1/2/3": [1, 2, 3],
		"三条相同的远征编号": ["run-1-aa", "run-1-aa", "run-1-aa"],
		"两条相同": ["run-1-aa", "run-1-bb", "run-1-aa"],
		"含丢失那一局本身": [origin, "run-1-bb", "run-1-cc"],
		"不是远征编号": ["x1", "x2", "x3"],
		"只有前缀": ["run-", "run-1-bb", "run-1-cc"],
		"带首尾空白": [" run-1-aa", "run-1-bb", "run-1-cc"],
		"混进字典": [{}, "run-1-bb", "run-1-cc"],
		"混进 null": [null, "run-1-bb", "run-1-cc"],
	}


## 存盘、新读回、快照 → 判定；返回 [loss_state, reason, eligible]
static func _round_trip(c, meta: MetaState, rec: Dictionary) -> Array:
	MetaSave.write(meta, PATH)
	var back := MetaSave.read(c.items, PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	if back == null:
		return []
	var snap := P06Rebuild.snapshot(back, c.items, P06Rebuild.load_allowed(), null, rec)
	var before := MetaSave.to_text(back)
	var out := P06Rebuild.evaluate(snap)
	return [String(snap["loss_state"]), String(out["reason"]), bool(out["eligible"]), MetaSave.to_text(back) == before]


static func run_trail_forged(t: TestCase) -> void:
	t.begin("QA-Rebuild-Trail：冒充的三次扣次记录（当前行囊 / 遗失登记簿）存读后都是 unconfirmed → not_final，不写账；三条真实不同的远征编号才 expired")
	var c = NodeScreens._content()
	var red := RB._red(c)
	if red == null:
		t.check(false, "名单里有独一装备")
		return
	var origin := "run-18f0-0000abcd"
	var ok := RB._expired(red, origin)
	ok["charged_runs"] = ["run-18f1-00000001", "run-18f2-00000002", "run-18f3-00000003"]
	ok[P06Recovery.LEFT_RUNS] = (ok["charged_runs"] as Array).duplicate()     # QA-Recovery-Identity：三趟都有没取回的凭据
	t.eq(P06Rebuild.loss_state(ok, c.items), P06Recovery.EXPIRED, "三条不同的远征编号 → expired")
	var m0 := MetaState.new()
	m0.lost_pack = ok.duplicate(true)
	t.eq(_round_trip(c, m0, m0.lost_pack), [P06Recovery.EXPIRED, P06RebuildEligibility.REASON_ELIGIBLE, true, true], "当前行囊存读：真到期给资格（只读）")
	var trails := _bad_trails(origin)
	for name in trails:
		var rec := ok.duplicate(true)
		rec["charged_runs"] = trails[name]
		t.eq(P06Rebuild.loss_state(rec, c.items), P06Rebuild.UNCONFIRMED, name + " → unconfirmed")
		var mp := MetaState.new()
		mp.lost_pack = rec.duplicate(true)
		var want := [P06Rebuild.UNCONFIRMED, P06RebuildEligibility.REASON_NOT_FINAL, false, true]
		t.eq(_round_trip(c, mp, mp.lost_pack), want, "当前行囊存读 · " + name + " → not_final、不写账")
		var mb := MetaState.new()
		mb.lost_book = [rec.duplicate(true)]
		t.eq(_round_trip(c, mb, mb.lost_book[0]), want, "遗失登记簿存读 · " + name + " → not_final、不写账")
	var m := MetaState.new()
	m.lost_book = [ok.duplicate(true)]
	var forged := ok.duplicate(true)
	forged["key"] = P06LostPack.key_of(origin, int(forged["item"]["uid"]) + 1) if forged["item"] is Dictionary and forged["item"].has("uid") else String(forged["key"]) + "x"
	forged["charged_runs"] = ["a", "a", "a"]
	m.lost_pack = forged
	var rows := P06Rebuild.report(m, c.items, P06Rebuild.load_allowed())
	t.eq(rows.map(func(r: Dictionary) -> bool: return bool(r["eligible"])), [true, false], "资格说明：登记簿里的真到期给资格，当前那份冒充的不给")
	var shrink := ok.duplicate(true)
	shrink["chances"] = 2
	t.eq(P06Rebuild.loss_state(shrink, c.items), P06Rebuild.UNCONFIRMED, "条数和机会数对不上 → unconfirmed")

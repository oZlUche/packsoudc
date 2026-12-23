## MOD-525：旧物品换名、失效附魔与耗尽换件的先后。原路径 [SaveReconcile.item] 与 [Mod525OrderCheck] 副本各对账两遍比对。
## 碎件那条路现行数据里没人写 broken_into（246），下面都是【构造】临时写在共享定义上、末尾还原；别名表现在是空表，别名分支只能【注入】进副本
extends RefCounted

const C := preload("res://core/save/mod_525/mod525_order_check.gd")
const GOOD := {"trigger": "metal", "effect": "bone", "magnitude": 1}
const BAD := {"trigger": "gone", "effect": "bone"}


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _raw(def: String, state: Dictionary, uid: int = 41, origin: Array = [2, 1], rot: int = 1) -> Dictionary:
	return {"uid": uid, "def": def, "rot": rot, "origin": origin, "seq": 0, "state": state.duplicate(true)}


## 共享定义上临时写/清 broken_into，返回原值
static func _into(db: ItemDatabase, id: StringName, to: StringName) -> StringName:
	var w := db.get_def(id).wear
	var old := w.broken_into
	w.broken_into = to
	return old


static func run_copy_matches_original(t: TestCase) -> void:
	t.begin("MOD-525 · 副本与原路径逐遍一致（真名 / 退役换件 / 丢掉 / 折钱 / 空 def；附魔好坏；次数缺 / 0 / 非 0；碎件在 / 缺）")
	var db := _db()
	var old := _into(db, &"ice_crystal", &"crystal_shards")
	var retired := {&"old_ice": {"replace": "ice_crystal"}, &"old_trash": {"drop": true}, &"old_coin": {"refund": true, "value": 9}}
	var cases := [
		_raw("ice_crystal", {WearProfile.CHARGES_KEY: 0}),
		_raw("ice_crystal", {WearProfile.CHARGES_KEY: 0, Forge.KEY: GOOD}),
		_raw("ice_crystal", {WearProfile.CHARGES_KEY: 0, Forge.KEY: BAD}),
		_raw("ice_crystal", {Forge.KEY: BAD}),
		_raw("ice_crystal", {WearProfile.CHARGES_KEY: 3, Forge.KEY: "x"}),
		_raw("knife", {Forge.KEY: GOOD}),
		_raw("old_ice", {WearProfile.CHARGES_KEY: 0, Forge.KEY: BAD}),
		_raw("old_trash", {}),
		_raw("old_coin", {}),
		_raw("", {}),
	]
	for raw in cases:
		var r := C.twice(raw, db, {}, retired)
		t.eq(r["orig_vs_copy"], "", "%s %s：两边逐遍一致" % [raw["def"], str(raw["state"])])
	_into(db, &"ice_crystal", old)


static func run_exact_order(t: TestCase) -> void:
	t.begin("MOD-525 · 真名：先查附魔、后看耗尽；耗尽换件编号原点不动、朝向归 0、状态清空；好附魔随状态静默清掉")
	var db := _db()
	var old := _into(db, &"ice_crystal", &"crystal_shards")
	var bad := C.twice(_raw("ice_crystal", {WearProfile.CHARGES_KEY: 0, Forge.KEY: BAD}), db)
	var s1: Dictionary = bad["orig"][0]["snap"]
	t.eq(s1["def"], "crystal_shards", "坏附魔 + 0 次：换成碎件")
	t.eq(s1["uid"], 41, "编号不动")
	t.eq(s1["origin"], str([2, 1]), "原点不动")
	t.eq(s1["rot"], 0, "朝向 1 → 0")
	t.eq((s1["state"] as Dictionary).size(), 0, "状态清空")
	t.eq(str(bad["orig"][0]["seq"].map(func(x): return x[0])), str(["unenchant", "replace"]), "报告先摘附魔、后换件")
	t.eq(bad["orig_round2"].size(), 0, "第二遍不动")
	var good := C.twice(_raw("ice_crystal", {WearProfile.CHARGES_KEY: 0, Forge.KEY: GOOD}), db)
	t.eq(good["orig"][0]["snap"]["def"], "crystal_shards", "好附魔 + 0 次：照样换件")
	t.eq(str(good["orig"][0]["seq"].map(func(x): return x[0])), str(["replace"]), "好附魔被状态清空带走，报告只记换件（不记摘附魔）")
	var missing := C.twice(_raw("ice_crystal", {Forge.KEY: GOOD}), db)
	t.eq(missing["orig"][0]["snap"]["def"], "ice_crystal", "次数缺失：按满次算，不换")
	t.eq(missing["steps"][0][2], "shatter:not_empty", "副本步骤：not_empty")
	var full := C.twice(_raw("ice_crystal", {WearProfile.CHARGES_KEY: 5}), db)
	t.eq(full["orig"][0]["snap"]["def"], "ice_crystal", "非 0：不换")
	_into(db, &"ice_crystal", &"no_such_shard")
	var lost := C.twice(_raw("ice_crystal", {WearProfile.CHARGES_KEY: 0, Forge.KEY: BAD}), db)
	t.eq(lost["orig"][0]["snap"]["def"], "ice_crystal", "碎件定义缺失：留原件")
	t.eq(lost["steps"][0][2], "shatter:into_missing", "副本步骤：into_missing")
	t.eq(int(lost["orig"][0]["snap"]["state"][WearProfile.CHARGES_KEY]), 0, "0 次照旧留着")
	t.eq(str(lost["orig"][0]["seq"].map(func(x): return x[0])), str(["unenchant"]), "只摘坏附魔")
	_into(db, &"ice_crystal", &"")
	var none := C.twice(_raw("ice_crystal", {WearProfile.CHARGES_KEY: 0}), db)
	t.eq(none["steps"][0][2], "shatter:no_into", "现行数据（246）：没写 broken_into，不换")
	_into(db, &"ice_crystal", old)


static func run_alias_second_round(t: TestCase) -> void:
	t.begin("MOD-525 · 【注入】别名：第一遍改名 + 查附魔、不看耗尽；第二遍按真名才换碎件")
	var db := _db()
	var old := _into(db, &"ice_crystal", &"crystal_shards")
	var r := C.twice(_raw("old_ice", {WearProfile.CHARGES_KEY: 0, Forge.KEY: BAD}), db, {&"old_ice": &"ice_crystal"}, {})
	var c1: Dictionary = r["copy"][0]
	var c2: Dictionary = r["copy"][1]
	t.eq(c1["snap"]["def"], "ice_crystal", "第一遍：改成新名")
	t.eq(str(c1["seq"].map(func(x): return x[0])), str(["unenchant"]), "第一遍：只摘坏附魔")
	t.eq(int(c1["snap"]["state"][WearProfile.CHARGES_KEY]), 0, "第一遍：0 次还在原件上")
	t.eq(c1["snap"]["rot"], 1, "第一遍：朝向不动")
	t.eq(c2["snap"]["def"], "crystal_shards", "第二遍：才换成碎件")
	t.eq(c2["snap"]["rot"], 0, "第二遍：朝向归 0")
	t.eq(str(c2["seq"].map(func(x): return x[0])), str(["replace"]), "第二遍：报告换件")
	t.eq(c2["snap"]["uid"], 41, "编号始终不动")
	t.check(r["copy_round2"].size() > 0, "副本第二遍有变化：%s" % str(r["copy_round2"]))
	t.eq(r["orig"][0]["snap"]["def"], "", "原路径别名表为空：查不到 → 清空折 0")
	t.check(r["orig_vs_copy"].begins_with("round 1 def"), "原路径与注入副本首个分歧在第一遍 def（%s）" % r["orig_vs_copy"])
	_into(db, &"ice_crystal", old)


static func run_retired_second_round(t: TestCase) -> void:
	t.begin("MOD-525 · 退役换件：第一遍只换 def，附魔与次数原样带过去；第二遍按新件查坏附魔、换碎件")
	var db := _db()
	var old := _into(db, &"ice_crystal", &"crystal_shards")
	var retired := {&"old_ice": {"replace": "ice_crystal"}}
	var r := C.twice(_raw("old_ice", {WearProfile.CHARGES_KEY: 0, Forge.KEY: BAD}), db, {}, retired)
	var o1: Dictionary = r["orig"][0]
	var o2: Dictionary = r["orig"][1]
	t.eq(o1["snap"]["def"], "ice_crystal", "第一遍：换成接班件")
	t.check((o1["snap"]["state"] as Dictionary).has(Forge.KEY), "第一遍：坏附魔还在")
	t.eq(str(o1["seq"].map(func(x): return x[1] + ">" + x[0])), str(["old_ice>replace"]), "第一遍报告：旧名换件")
	t.eq(o2["snap"]["def"], "crystal_shards", "第二遍：换成碎件")
	t.eq(str(o2["seq"].map(func(x): return x[1] + ">" + x[0])), str(["ice_crystal>unenchant", "ice_crystal>replace"]), "第二遍报告：先摘附魔、再换件，记新名")
	t.eq(r["orig_vs_copy"], "", "原路径与副本一致")
	var ok := C.twice(_raw("old_ice", {WearProfile.CHARGES_KEY: 4, Forge.KEY: GOOD}), db, {}, retired)
	t.eq(ok["orig_round2"].size(), 0, "好附魔 + 非 0：第二遍不动")
	_into(db, &"ice_crystal", old)


static func run_kind(t: TestCase) -> void:
	t.begin("MOD-525 · kind 分类：附魔 ok/bad/none，次数 missing/zero/n，碎件在不在")
	var db := _db()
	t.eq(C.kind(_raw("ice_crystal", {Forge.KEY: GOOD}), db)["enchant"], "ok", "好附魔")
	t.eq(C.kind(_raw("ice_crystal", {Forge.KEY: BAD}), db)["enchant"], "bad", "坏附魔")
	t.eq(C.kind(_raw("ice_crystal", {Forge.KEY: "x"}), db)["enchant"], "bad", "不是字典也算坏")
	t.eq(C.kind(_raw("ice_crystal", {}), db)["charges"], "missing", "次数缺")
	t.eq(C.kind(_raw("ice_crystal", {WearProfile.CHARGES_KEY: 0}), db)["charges"], "zero", "0 次")
	t.eq(C.kind(_raw("ice_crystal", {}), db)["into_ok"], false, "现行数据没有碎件")

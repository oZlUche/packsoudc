extends RefCounted
## MOD-292：深层侵蚀命中实物与到限损毁。真局（侵蚀第 1 行动起、只开道具侵蚀）：同名两把短剑、锁定、无候选、原地耗时、层数差一、
## 换位后再命中、旧档无层数；副本上走原结算，对照预言、损毁通知、剩余实例、下一随机值；撤离清零 / 战败保留；损毁件读回不复活；真局不动。

const K := preload("res://core/run/mod_292/mod292_keys.gd")
const M := preload("res://core/run/mod_292/mod292_erode.gd")
const E := preload("res://tests/run/test_erosion.gd")


static func _diff(limit: int = 3) -> DifficultyDef:
	var eff := ErodeItemLayer.new()
	eff.limit = limit
	return E._difficulty(1, 100, 1, [eff])


static func _ready(c: TestSupport.Content, d: DifficultyDef) -> Dictionary:
	var s := E._start(c, d)
	if s == null or not E._step(s):
		return {}
	var f := E._field(s)
	for id in s.map.node_ids():
		if f.is_eroded(s.map.get_node(id)):
			return {"s": s, "node": id}
	return {}


static func _put(s: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(s.items.get_def(id), 0)
	for y in s.board.size.y:
		for x in s.board.size.x:
			if s.board.can_place_item(inst, Vector2i(x, y), 0) and s.board.place(inst, Vector2i(x, y), 0):
				return inst
	return null


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-292 · 开关：缺键开着、布尔照用、别的值只停这一项")
	t.check(K.resolve({}) == {"on": true, "why": "default"}, "缺键 = 开着")
	t.check(K.resolve({K.KEY: false}) == {"on": false, "why": "set"}, "布尔 false 关")
	t.check(K.resolve({K.KEY: true}) == {"on": true, "why": "set"}, "布尔 true 开")
	t.check(K.resolve({K.KEY: {}}) == {"on": false, "why": "bad_value"}, "字典：只停这一项")
	t.check(M.trial(null, null, 0, true, {K.KEY: false}) == {"on": false, "why": "set"}, "关了只给开关结果")


static func run_hit(t: TestCase) -> void:
	t.begin("MOD-292 · 命中：同名两件各算一个候选、锁定照算；副本走原结算 = 预言；真局不动；原地耗时不结算")
	var c := E._content()
	var d := _diff()
	var su := _ready(c, d)
	t.check(not su.is_empty(), "开局、有被侵蚀的点")
	if su.is_empty():
		return
	var s: RunState = su["s"]
	var twin := _put(s, &"shortsword")
	t.not_null(twin, "再放一把短剑")
	var knife: ItemInstance = null
	for inst in s.board.items():
		if inst.def.id == &"knife":
			knife = inst
	if knife != null:
		knife.set_locked(true)
	var cand := M.candidates(s)
	var swords := (cand["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["id"] == "shortsword")
	t.eq(swords.size(), 2, "同名两把短剑：两个候选，各自 UID")
	t.check((cand["rows"] as Array).any(func(r: Dictionary) -> bool: return r["locked"]), "锁定的照算候选")
	t.check((cand["skipped"] as Array).any(func(r: Dictionary) -> bool: return r["why"] == "bag"), "包不算，记原因")
	var real := JSON.stringify(s.to_dict())
	var want := M.predict(s, su["node"])
	var got := M.trial(s, d, su["node"])
	t.eq(want["why"], "ok", "能预言")
	var pre: Array = (cand["rows"] as Array).filter(func(r: Dictionary) -> bool: return int(r["uid"]) == int(want["uid"]))
	t.eq([got["uid"], got["count_after"], got["limit"], got["first_limit"], got["destroyed"]], [want["uid"], want["count_after"], want["limit"], not bool(pre[0]["has_limit"]), want["destroyed"]], "副本抽中的就是预言那件（%d → %d / %d）" % [pre[0]["count"], want["count_after"], want["limit"]])
	t.eq([got["rng_before"], got["rng_after"]], [want["index"], want["index"] + 1], "取了 erosion 流一次")
	t.eq(JSON.stringify(s.to_dict()), real, "真局一个字节没动")
	var stay := M.trial(s, d, su["node"], false)
	t.eq([stay["uid"], stay["rng_after"] - stay["rng_before"]], [-1, 1], "原地耗时：不侵蚀道具（结算仍取一次流）")
	t.eq(M.predict(s, su["node"], false)["why"], "stayed", "预言也说原地不算")


static func run_limit(t: TestCase) -> void:
	t.begin("MOD-292 · 层数差一 → 损毁：通知一次、剩余实例少这件、读回不复活；换位后层数跟着走；旧档无层数从 0 起")
	var c := E._content()
	var d := _diff()
	var su := _ready(c, d)
	if su.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = su["s"]
	var want := M.predict(s, su["node"])
	var target: ItemInstance = s.board.get_item(int(want["uid"]))
	target.state[ItemErosion.KEY] = 2
	target.state[ItemErosion.LIMIT_KEY] = 3
	var p2 := M.predict(s, su["node"])
	t.eq([p2["uid"], p2["destroyed"]], [want["uid"], true], "同一件、差一层：预言损毁")
	var got := M.trial(s, d, su["node"])
	t.eq([got["uid"], got["destroyed"], got["notices"]], [want["uid"], true, [[want["uid"], "erosion"]]], "副本损毁、发一次损毁通知")
	t.check(not (got["left"] as Array).has(want["uid"]), "剩余实例里没有它")
	var copy: RunState = got["copy"]
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(copy.to_dict())), copy.chapter, c.items, c.enemies, c.sets)
	t.check(back.board.get_item(int(want["uid"])) == null, "损毁件读回不复活")
	t.check(s.board.get_item(int(want["uid"])) != null, "真局那件还在")
	# 换位：同一实例挪到别处，层数跟着走
	target.state[ItemErosion.KEY] = 1
	var at := target.origin
	s.board.remove(target.uid)
	var moved := false
	for y in s.board.size.y:
		for x in s.board.size.x:
			if not moved and Vector2i(x, y) != at and s.board.can_place_item(target, Vector2i(x, y), 0) and s.board.place(target, Vector2i(x, y), 0):
				moved = true
	t.check(moved, "挪了位置")
	var row := (M.candidates(s)["rows"] as Array).filter(func(r: Dictionary) -> bool: return int(r["uid"]) == target.uid)
	t.eq([row[0]["count"], row[0]["limit"]] if not row.is_empty() else [], [1, 3], "换位后层数、上限跟着实例")
	var again := M.trial(s, d, su["node"])
	if int(again["uid"]) == target.uid:
		t.eq([again["count_after"], again["first_limit"]], [2, false], "再命中：2/3，上限不重写")
	else:
		t.check(int(again["uid"]) == int(M.predict(s, su["node"])["uid"]), "换位后抽到别的件（%d），仍与预言一致" % again["uid"])
	# 旧档：没有层数键
	target.state.erase(ItemErosion.KEY)
	target.state.erase(ItemErosion.LIMIT_KEY)
	var old := (M.candidates(s)["rows"] as Array).filter(func(r: Dictionary) -> bool: return int(r["uid"]) == target.uid)
	t.eq([old[0]["count"], old[0]["limit"], old[0]["has_limit"]], [0, 3, false], "旧档无层数：0 层、默认上限、未写上限")


static func run_none_and_finish(t: TestCase) -> void:
	t.begin("MOD-292 · 无候选、撤离清零与战败保留、首次上限取效果的数")
	var c := E._content()
	var d := _diff(2)
	var su := _ready(c, d)
	if su.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = su["s"]
	var got := M.trial(s, d, su["node"])
	t.eq([got["limit"], got["first_limit"]], [2, true], "效果上限 2：首次写下 2")
	var copy: RunState = got["copy"]
	var hit := int(got["uid"])
	var dead := M.finish(M.copy_of(copy, d), false)
	t.eq([dead["outcome"], int((dead["counts"] as Dictionary).get(hit, -1))], ["defeated", 1], "战败：不清，仍 1 层")
	var out := M.finish(M.copy_of(copy, d), true)
	t.eq([out["outcome"], int((out["counts"] as Dictionary).get(hit, -1)), int(out["cleared"]) >= 1], ["extracted", 0, true], "撤离：幸存道具清零")
	# 无候选：拿掉所有能侵蚀的
	for inst in s.board.items():
		if ItemErosion.eligible(inst):
			s.board.remove(inst.uid)
	t.eq([M.candidates(s)["rows"].size(), M.predict(s, su["node"])["why"]], [0, "none"], "无候选")
	var none := M.trial(s, d, su["node"])
	t.eq([none["uid"], (none["left"] as Array).size(), none["notices"]], [-1, s.board.items().size(), []], "副本什么也不侵蚀、不损毁")

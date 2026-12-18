## MOD-317：信仰没开的局，掉落与精英宝箱的归神物品过滤（真一局 free_mode；真实信物 thorn_seed / tibia_violence、
## 手写赐福道具 blessed_longbow、派生赐福版 shortsword_brute；普通同名多件 knife ×2；缺定义 no_such_item_317）。
extends RefCounted

const Q := preload("res://core/run/mod_317/mod317_faith_filter.gd")
const R248 := preload("res://tests/run/test_retreat_flee_248.gd")
const CS := preload("res://tests/run/test_character_skills.gd")

const MISSING := &"no_such_item_317"


static func start_run(faith: bool) -> RunState:
	var s := R248._start(CS._content())
	if s != null:
		s.faith_enabled = faith
		s.events.faith_enabled = faith
	return s


static func rolled() -> Dictionary:
	return {"dropped": [&"thorn_seed", &"knife", &"shortsword_brute", &"knife", MISSING] as Array[StringName],
		"treasure": [&"blessed_longbow", &"tibia_violence"] as Array[StringName],
		"bounty": [&"thorn_seed"] as Array[StringName]}


static func run_strip(t: TestCase) -> void:
	t.begin("MOD-317 · 直接掉落：普通掉落 / 珍宝 / 额外奖励三处逐件去向；开关两头对照原函数；顺序、件数、全被滤空、缺定义照留")
	var off := start_run(false)
	var on := start_run(true)
	if off == null or on == null:
		t.check(false, "开局")
		return
	var items := off.items
	for id in [&"thorn_seed", &"tibia_violence", &"blessed_longbow", &"shortsword_brute", &"knife"]:
		t.check(items.get_def(id) != null, "真库里有 %s" % id)
	t.check(items.get_def(&"thorn_seed").has_faith() and items.get_def(&"shortsword_brute").is_blessed() and items.get_def(&"blessed_longbow").has_faith(), "信物、派生赐福版、手写赐福道具都归神")
	t.check(bool(Q.check_strip(off.events, rolled())["ok"]), "关信仰：和原函数一样")
	t.check(bool(Q.check_strip(on.events, rolled())["ok"]), "开信仰：和原函数一样（不过滤）")
	var src := rolled()
	var before := JSON.stringify(src)
	var r := Q.strip(src, items, false)
	t.eq(JSON.stringify(src), before, "输入不动")
	var out: Dictionary = r["rolled"]
	t.eq(out["dropped"], [&"knife", &"knife", MISSING] as Array[StringName], "普通掉落：按原顺序留下两把小刀和缺定义的那件")
	t.eq(out["treasure"], [] as Array[StringName], "珍宝全被滤空：空表，不补")
	t.eq(out["bounty"], [] as Array[StringName], "额外奖励的信物：拿掉，不补抽")
	t.eq(int(r["removed"]), 5, "拿掉 5 件")
	t.eq(int(r["missing"]), 1, "缺定义 1 件照留（异常，单独记）")
	var fates: Array = (r["rows"] as Array).map(func(x): return x["fate"])
	t.eq(fates, [Q.REMOVED, Q.KEPT, Q.REMOVED, Q.KEPT, Q.KEPT_MISSING, Q.REMOVED, Q.REMOVED, Q.REMOVED], "逐件去向")
	var rows: Array = r["rows"]
	t.check(int(rows[1]["to"]) == 0 and int(rows[3]["to"]) == 1 and int(rows[4]["to"]) == 2, "留下的落位 0 / 1 / 2")
	var on_r := Q.strip(src, items, true)
	t.eq(JSON.stringify(on_r["rolled"]), before, "开信仰：原样")
	var nokey := {"dropped": [&"knife"] as Array[StringName]}
	t.check(not (Q.strip(nokey, items, false)["rolled"] as Dictionary).has("bounty") and bool(Q.check_strip(off.events, nokey)["ok"]), "没有额外奖励这一项：不新加")


static func run_corpse(t: TestCase) -> void:
	t.begin("MOD-317 · 直接掉落的实际去向：过滤后装包、摆尸体，尸体里就是留下的那几件（同名多件两把都在、缺定义摆不出来）；关开两头只差归神的")
	var off := start_run(false)
	var on := start_run(true)
	if off == null or on == null:
		t.check(false, "开局")
		return
	var node := off.map.get_node(off.travel.current_id)
	var content := {"board": [6, 5], "items": []}
	var got := Q.corpse_ids(off.events, node, content, rolled())
	var knives := got.filter(func(x): return x == &"knife").size()
	t.eq(knives, 2, "尸体里两把小刀")
	t.check(not got.any(func(x): return off.items.get_def(x) != null and off.items.get_def(x).has_faith()), "尸体里没有归神的 %s" % [got])
	t.check(not got.has(MISSING), "缺定义的摆不出来（原函数在装尸体时丢掉）")
	var all_on := Q.corpse_ids(on.events, on.map.get_node(on.travel.current_id), content, rolled())
	t.check(all_on.has(&"thorn_seed") and all_on.has(&"blessed_longbow"), "开信仰：归神的都在 %s" % [all_on])
	var ids_on := all_on.filter(func(x): return not on.items.get_def(x).has_faith())
	t.eq(ids_on.size(), got.size(), "两头不归神的件数一样（%d）" % got.size())


static func run_chest(t: TestCase) -> void:
	t.begin("MOD-317 · 精英宝箱：必出与多给的一件归神就换成空（不补抽）；入箱、开箱：随机那几件两头一样，关的少那几件；关后存档重读还是空")
	var off := start_run(false)
	var on := start_run(true)
	if off == null or on == null:
		t.check(false, "开局")
		return
	for pair in [[&"thorn_seed", &"knife"], [&"knife", &"shortsword_brute"], [&"blessed_longbow", &"tibia_violence"], [&"knife", &""], [MISSING, &"knife"]]:
		t.check(bool(Q.check_chest(off.events, pair[0], pair[1])["ok"]) and bool(Q.check_chest(on.events, pair[0], pair[1])["ok"]), "%s / %s：和原函数一样" % pair)
	var c := Q.chest(&"thorn_seed", &"shortsword_brute", off.items, false)
	t.check(c["prize"] == &"" and c["bonus"] == &"", "关信仰：两件都换成空")
	var finds := {}
	for pack in [[off, false], [on, true]]:
		var s: RunState = pack[0]
		var node := _elite_node(s)
		if node == null:
			t.check(false, "图上有能放宝箱的点")
			return
		var cc := Q.chest(&"thorn_seed", &"shortsword_brute", s.items, bool(pack[1]))
		ChestPlacer.place_elite(node, 2, &"ruins", cc["prize"], cc["bonus"])
		s.travel.current_id = node.id
		var saved := s.to_dict()
		var back := RunState.from_dict(saved, s.chapter, s.items, s.enemies, s.sets)
		var bn := back.map.get_node(node.id) if back != null else null
		t.check(bn != null and ChestPlacer.prize_of(bn) == cc["prize"] and ChestPlacer.bonus_of(bn) == cc["bonus"] and back.faith_enabled == bool(pack[1]), "%s：存档重读，宝箱两件还是 %s / %s" % ["开" if pack[1] else "关", cc["prize"], cc["bonus"]])
		t.check(s.events.open_chest(node), "%s：开箱" % ("开" if pack[1] else "关"))
		var sess := s.events.current_search
		finds[pack[1]] = sess.found.duplicate() if sess != null else []
		if sess != null:
			sess.leave()
	var f_off: Array = finds[false]
	var f_on: Array = finds[true]
	t.check(f_on.has(&"thorn_seed") and f_on.has(&"shortsword_brute"), "开信仰：开箱有那两件 %s" % [f_on])
	t.check(not f_off.has(&"thorn_seed") and not f_off.has(&"shortsword_brute"), "关信仰：开箱没有 %s" % [f_off])
	t.eq(f_off.size(), f_on.size() - 2, "关的少两件，不补抽（%d vs %d）" % [f_off.size(), f_on.size()])
	var rest_on := f_on.filter(func(x): return x != &"thorn_seed" and x != &"shortsword_brute")
	t.eq(f_off, rest_on, "随机的那几件两头逐件一样（顺序也一样）")


## 一个没有宝箱的普通点（放精英宝箱用）
static func _elite_node(s: RunState) -> MapNode:
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if n.type == &"battle" and ChestPlacer.chest_of(n).is_empty():
			return n
	return null

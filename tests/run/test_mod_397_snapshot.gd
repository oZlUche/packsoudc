## MOD-397：内容快照旧表对现表的逐件分类与别名落点（自造快照 + 自造表；另跑仓内冻结快照对现内容一遍）
extends RefCounted

const X := preload("res://core/run/mod_397/mod397_diff.gd")


static func _e(cells: Array, bag: bool = false) -> Dictionary:
	var w := 0
	var h := 0
	for c in cells:
		w = maxi(w, int(c[0]) + 1)
		h = maxi(h, int(c[1]) + 1)
	return {"cells": cells.size(), "size": [w, h], "shape": cells, "bag": bag}


## JSON 往返一遍（数都成浮点，跟冻结快照读回来一样）
static func _json(d: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(d))


static func _empty_tables() -> Dictionary:
	return {"items": {}, "retired_items": {}, "reshaped": {}, "retired": {"tags": [], "faiths": [], "chapters": [], "enemies": []},
		"alias_tables": {"tags": {}, "faiths": {}, "chapters": {}}}


static func _row(r: Dictionary, id: String) -> Dictionary:
	for x in r["rows"]:
		if x["id"] == id:
			return x
	return {}


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细，原检查照报；未知键留；存读回")
	var old := _json({"items": {"a": _e([[0, 0]])}})
	var now := {"items": {}}
	t.eq(String(X.look(old, now, {}, _empty_tables())["why"]), "", "缺省开")
	var off := X.look(old, now, {"content.snapshot_changes_detail": false})
	t.eq(String(off["why"]), "off", "关")
	t.check(not off.has("rows") and (off["problems"] as Array).size() == 1, "关了不出明细，原检查照报 1 条")
	t.eq(String(X.look(old, now, {"content.snapshot_changes_detail": 1})["why"]), "invalid", "非布尔")
	var c := Mod397Config.from({"content.snapshot_changes_detail": false, "zz": 2})
	t.eq(c.unknown, {"zz": 2}, "未知键留")
	var back := Mod397Run.restore(_json(Mod397Run.save(c)))
	t.eq(back.why(), "off", "存读回")
	t.eq(Mod397Run.restore({}).why(), "", "没存过 = 缺省开")


static func run_real(t: TestCase) -> void:
	t.begin("仓内冻结快照对现内容：原检查与独立分类报的一样；登记过的退役 / 换件都落到现物")
	var old := ContentSnapshot.load_frozen()
	t.check(not old.is_empty(), "冻结快照读得到")
	var now := ContentSnapshot.capture()
	var r := X.compare(old, now)
	t.check(bool(r["same"]), "两边报的一样：原 %s / 独立 %s %s" % [str(r["host"]), str(r["mine_items"]), str(r["mine_ids"])])
	t.check((r["not_landed"] as Array).is_empty(), "未落到现物：%s" % str(r["not_landed"]))
	var now_items: Dictionary = now["items"]
	for k in IdAliases.RETIRED_ITEMS:
		var how: Dictionary = IdAliases.RETIRED_ITEMS[k]
		if how.has("replace"):
			t.check(now_items.has(String(how["replace"])), "退役换件 %s → %s 在现表" % [k, how["replace"]])
	var unchanged_reg: Array = (r["rows"] as Array).filter(func(x): return x["kind"] == "kept" and (x["registered"] as Array).has("reshaped")).map(func(x): return x["id"])
	var reg_missing: Array = IdAliases.RESHAPED.keys().filter(func(k): return not now_items.has(String(k)))
	t.check(reg_missing.is_empty(), "变形登记表里的都在现表（其中冻结与现表之间没变的 %d 件）：缺 %s" % [unchanged_reg.size(), str(reg_missing)])


static func run_added(t: TestCase) -> void:
	t.begin("仅新增：原检查不报；独立分类成 added")
	var old := _json({"items": {"a": _e([[0, 0]])}})
	var now := _json({"items": {"a": _e([[0, 0]]), "b": _e([[0, 0], [1, 0]])}})
	var r := X.compare(old, now, _empty_tables())
	t.check((r["problems"] as Array).is_empty(), "原检查不报")
	t.eq(String(_row(r, "b")["kind"]), "added", "b 新增")
	t.eq(String(_row(r, "a")["kind"]), "kept", "a 不变")
	t.check(bool(r["same"]), "两边一致")


static func run_reshape(t: TestCase) -> void:
	t.begin("变形：形状变而格数不变、尺寸变、包属性变；没登记报、登记不报")
	var old := _json({"items": {
		"same_cells": _e([[0, 0], [1, 0], [2, 0]]),
		"bigger": _e([[0, 0]]),
		"to_bag": _e([[0, 0], [0, 1]]),
		"reg": _e([[0, 0], [1, 0]]),
	}})
	var now := _json({"items": {
		"same_cells": _e([[0, 0], [1, 0], [1, 1]]),
		"bigger": _e([[0, 0], [1, 0]]),
		"to_bag": _e([[0, 0], [0, 1]], true),
		"reg": _e([[0, 0], [0, 1]]),
	}})
	var tb := _empty_tables()
	tb["reshaped"] = {&"reg": "test"}
	var r := X.compare(old, now, tb)
	var sc := _row(r, "same_cells")
	t.check(sc["kind"] == "reshaped_unregistered" and bool(sc["change"]["shape"]) and bool(sc["change"]["cells_same"]), "格数不变形状变：报")
	t.check(bool(sc["change"]["size"]), "3×1 → 2×2：尺寸也变")
	var bg := _row(r, "bigger")
	t.check(bg["kind"] == "reshaped_unregistered" and bool(bg["change"]["size"]) and not bool(bg["change"]["cells_same"]), "尺寸变：报")
	var tob := _row(r, "to_bag")
	t.check(tob["kind"] == "reshaped_unregistered" and bool(tob["change"]["bag"]) and not bool(tob["change"]["shape"]), "只改是否包：报")
	t.eq(String(_row(r, "reg")["kind"]), "reshaped", "登记过的变形：不报")
	t.eq(r["host"]["items"].size(), 3, "原检查报 3 件")
	t.check(bool(r["same"]), "两边一致")
	t.begin("变形：只换格子次序不算变；登记了但两份之间没变，单记一笔")
	var old2 := _json({"items": {"o": _e([[0, 0], [1, 0]]), "r": _e([[0, 0]])}})
	var now2 := _json({"items": {"o": _e([[1, 0], [0, 0]]), "r": _e([[0, 0]])}})
	var tb2 := _empty_tables()
	tb2["reshaped"] = {&"r": "test"}
	var r2 := X.compare(old2, now2, tb2)
	var o := _row(r2, "o")
	t.check(o["kind"] == "reshaped_unregistered" and (r2["problems"] as Array).size() == 1, "格子次序换了：原检查按次序比，判成变形（独立分类跟着原规则）")
	t.check(String(_row(r2, "r")["note"]).contains("没变"), "登记了没变：单列")


static func run_gone(t: TestCase) -> void:
	t.begin("消失：没交代报；进退役不报；改名不报；退役换件目标不在现表 → 已登记但未落到现物")
	var old := _json({"items": {"x": _e([[0, 0]]), "y": _e([[0, 0]]), "z": _e([[0, 0]]), "w": _e([[0, 0]]), "k": _e([[0, 0]])}})
	var now := _json({"items": {"k": _e([[0, 0]]), "n": _e([[0, 0]])}})
	var tb := _empty_tables()
	tb["retired_items"] = {&"y": {"refund": true, "value": 1}, &"w": {"replace": "nowhere"}}
	tb["items"] = {&"z": &"n"}
	var r := X.compare(old, now, tb)
	t.eq(String(_row(r, "x")["kind"]), "gone", "x 没交代")
	t.eq(r["host"]["items"], ["x"], "原检查只报 x")
	t.check(_row(r, "y")["kind"] == "retired" and bool(_row(r, "y")["lands"]), "y 折钱退役：算落地")
	var z := _row(r, "z")
	t.check(z["kind"] == "renamed" and bool(z["lands"]) and z["follow"]["target"] == "n", "z 改名到 n：落地")
	var w := _row(r, "w")
	t.check(w["kind"] == "retired" and not bool(w["lands"]), "w 换件到不存在的 nowhere：已登记、未落地")
	t.eq(r["not_landed"], ["w"], "未落到现物单列：只有 w（原检查不报它）")


static func run_alias(t: TestCase) -> void:
	t.begin("改名：目标不在现表、链式别名（一跳停在中间名）、多个旧名同目标、改名同时退役、未知旧名")
	var old := _json({"items": {"a": _e([[0, 0]]), "b": _e([[0, 0]]), "c": _e([[0, 0]]), "d": _e([[0, 0]]), "e": _e([[0, 0]])}})
	var now := _json({"items": {"t": _e([[0, 0]]), "c2": _e([[0, 0]])}})
	var tb := _empty_tables()
	tb["items"] = {&"a": &"t", &"b": &"t", &"c": &"c1", &"c1": &"c2", &"d": &"ghost", &"e": &"t"}
	tb["retired_items"] = {&"e": {"refund": true, "value": 1}}
	var r := X.compare(old, now, tb)
	t.check((r["problems"] as Array).is_empty(), "原检查一条都不报（登记了就过）")
	t.check(bool(_row(r, "a")["lands"]) and bool(_row(r, "b")["lands"]), "a、b → t：落地")
	var c := _row(r, "c")
	t.check(not bool(c["lands"]) and bool(c["follow"]["chain"]) and c["follow"]["target"] == "c1", "c 一跳到 c1（还是旧名），没落地")
	t.check(c["follow"]["end"] == "c2" and bool(c["follow"]["end_lands"]), "沿链走到底才是 c2")
	t.check(not bool(_row(r, "d")["lands"]), "d → ghost：目标不在现表")
	t.check(String(_row(r, "e")["note"]).contains("退役"), "e 同时在改名表和退役表：记一笔（按改名走）")
	var nl: Array = r["not_landed"]
	nl.sort()
	t.eq(nl, ["c", "d"], "未落到现物：c、d")
	var audit := X.alias_audit(tb["items"], func(x: String) -> bool: return (now["items"] as Dictionary).has(x))
	var at: Dictionary = {}
	for a in audit:
		at[a["target"]] = a
	var olds_t: Array = at["t"]["olds"]
	olds_t.sort()
	t.eq(olds_t, ["a", "b", "e"], "多个旧名同目标：old_names 列全")
	t.check(bool(at["c1"]["chain"]) and not bool(at["c1"]["exists"]), "c1 既是目标又是旧名：链")
	t.check(not bool(at["ghost"]["exists"]), "ghost 不在现表")
	var unk := X.follow(tb["items"], &"never_seen", func(x: String) -> bool: return (now["items"] as Dictionary).has(x))
	t.check(unk["target"] == "never_seen" and not bool(unk["lands"]), "未知旧名：resolve 原样返回，不落地")
	t.check(IdAliases.resolve(tb["items"], &"c") == &"c1", "原 resolve 只走一跳")
	t.begin("改名成环：a → b、b → a；一跳与走到底都标出")
	var loop := X.follow({&"p": &"q", &"q": &"p"}, &"p", func(_x: String) -> bool: return false)
	t.check(bool(loop["loop"]) and bool(loop["chain"]), "环：%s" % str(loop["path"]))


static func run_ids(t: TestCase) -> void:
	t.begin("标签 / 信仰 / 章节 / 敌人：没交代报、改名不报（目标不在现表单列）、退役不报")
	var old := _json({"tags": ["t1", "t2", "t3"], "faiths": ["f1"], "chapters": ["c1"], "enemies": ["e1"], "items": {}})
	var now := _json({"tags": ["t1"], "faiths": [], "chapters": ["c9"], "enemies": [], "items": {}})
	var tb := _empty_tables()
	tb["alias_tables"] = {"tags": {&"t2": &"t1"}, "faiths": {&"f1": &"f_gone"}, "chapters": {&"c1": &"c9"}}
	tb["retired"] = {"tags": [&"t3"], "faiths": [], "chapters": [], "enemies": []}
	var r := X.compare(old, now, tb)
	t.eq(r["host"]["ids"], ["enemies:e1"], "原检查只报敌人 e1")
	t.eq(r["mine_ids"], ["enemies:e1"], "独立也只报 e1")
	t.eq(r["not_landed"], ["faiths:f1"], "f1 改名到不存在的 f_gone：未落地")
	t.check(bool(r["same"]), "两边一致")


static func run_order(t: TestCase) -> void:
	t.begin("交换输入键次序：分类结果一样")
	var a := {"z": _e([[0, 0]]), "a": _e([[0, 0]]), "m": _e([[0, 0], [1, 0]])}
	var b := {"m": _e([[0, 0], [1, 0]]), "a": _e([[0, 0]]), "z": _e([[0, 0]])}
	var now := _json({"items": {"a": _e([[0, 0]]), "m": _e([[0, 0]])}})
	var r1 := X.compare(_json({"items": a}), now, _empty_tables())
	var r2 := X.compare(_json({"items": b}), now, _empty_tables())
	t.eq(JSON.stringify(r1["rows"]), JSON.stringify(r2["rows"]), "逐件行一样")
	t.eq(r1["problems"].size(), r2["problems"].size(), "原检查条数一样")

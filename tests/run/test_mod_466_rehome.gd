## MOD-466：存档尺寸覆盖后的原位恢复、改放和剩余件；原 from_dict 照跑，与独立重建对照（会告警的组合只在工具里跑）
extends RefCounted

const X := preload("res://core/run/mod_466/mod466_rehome.gd")
const MODES := ["none", "array", "prefilled"]


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	var s: Dictionary = X.scene("原尺寸")
	t.eq(String(X.row(s, "array")["why"]), "", "缺省开")
	t.eq(String(X.row(s, "array", Mod466Config.from({"inventory.resize_rehome_detail": false}))["why"]), "off", "关")
	t.eq(String(X.row(s, "array", Mod466Config.from({"inventory.resize_rehome_detail": 1}))["why"]), "invalid", "非布尔")
	var c := Mod466Config.from({"inventory.resize_rehome_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod466Run.restore(JSON.parse_string(JSON.stringify(Mod466Run.save(c)))).why(), "off", "存读回")


static func run_quiet(t: TestCase) -> void:
	t.begin("不告警的组合：尺寸、占格、包覆盖、落点、剩余数组、序号、已有元素、重存")
	var n := 0
	for s: Dictionary in X.scenes():
		for m: String in MODES:
			if not (X.expect(s, m)["warns"] as Array).is_empty():
				continue
			var r: Dictionary = X.row(s, m)
			t.eq(r["bad"], [], "%s / %s" % [s["name"], m])
			n += 1
	t.check(n >= 22, "跑了 %d 组（会告警的只在工具里）" % n)


static func run_points(t: TestCase) -> void:
	t.begin("关键读数")
	var e: Dictionary = X.expect(X.scene("原尺寸"), "array")
	t.eq(e["handed"], [], "原尺寸：全部原位")
	t.eq(e["size"], Vector2i(4, 3), "原尺寸：尺寸不变")
	e = X.expect(X.scene("仅单轴有效·宽"), "array")
	t.eq(e["size"], Vector2i(4, 3), "只给宽：照存档尺寸")
	t.eq(e["handed"], [2], "只给宽：叠格的那件走不覆盖路径，交给数组")
	t.eq(X.expect(X.scene("仅单轴有效·宽"), "none")["warns"], ["discard:2"], "只给宽、无数组：告警丢弃")
	t.eq(X.expect(X.scene("仅单轴有效·高"), "none")["size"], Vector2i(4, 3), "只给高：照存档尺寸")
	e = X.expect(X.scene("缩宽"), "none")
	t.eq(e["size"], Vector2i(3, 3), "缩宽：3×3")
	t.eq(e["warns"], [], "缩宽：找空位就放下，不告警")
	t.eq(e["at"][1], [Vector2i(1, 0), 0], "缩宽：越界的横两格改放到第一个空位")
	t.eq(e["at"][4], [Vector2i(1, 1), 0], "缩宽：禁用格按扁平下标落到新宽度的 (0,2)，竖放那件改横放")
	e = X.expect(X.scene("物包倒序"), "array")
	t.eq(e["handed"], [], "物包倒序：包先放，存档里排在前面的东西也回原位")
	e = X.expect(X.scene("物包倒序·缩宽"), "array")
	t.eq(e["warns"], ["grown:1:2"], "包越界：加两行才放下")
	t.eq(e["at"][2], [Vector2i(0, 1), 0], "包外的东西改放到第一个有包覆盖的空格")
	e = X.expect(X.scene("必须旋转"), "none")
	t.eq(e["at"][1], [Vector2i(1, 0), 1], "必须旋转：竖放")
	t.eq(X.expect(X.scene("加一行刚好"), "array")["warns"], ["grown:3:1"], "加一行刚好：加 1 行")
	e = X.expect(X.scene("两向都过宽"), "array")
	t.eq(e["handed"], [1], "两向都过宽：交给数组")
	t.eq(e["size"], Vector2i(3, 11), "两向都过宽：加满的 8 行留着")
	t.eq(X.expect(X.scene("两向都过宽"), "none")["warns"], ["grow_fail:1"], "两向都过宽、无数组：告警丢弃")
	t.eq(X.expect(X.scene("加行后旋转"), "array")["warns"], ["grown:1:4"], "加行后旋转：加 4 行竖放")


static func run_actual_points(t: TestCase) -> void:
	t.begin("原读档实测（不告警的）")
	var a: Dictionary = X.actual(X.scene("两向都过宽"), "prefilled")
	t.eq(a["handed"], [1], "已有元素后追加")
	t.eq(int(a["pre"]), 1, "已有元素保留")
	t.check(bool(a["pre_first"]), "已有元素仍在第一位")
	t.eq(a["size"], Vector2i(3, 11), "加满的行留着")
	a = X.actual(X.scene("仅单轴有效·宽"), "prefilled")
	t.eq(a["handed"], [2], "不覆盖路径：交出叠格件")
	t.eq(int(a["dup"]) + int(a["cross"]), 0, "重存后成功件无重复、不与交出的相交")

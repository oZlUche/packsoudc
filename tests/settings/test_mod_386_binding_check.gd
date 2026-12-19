## MOD-386：按键配置读写与重复键归一（[Mod386BindingCheck]）。原输入 → 键码 → 去向，临时路径读写两轮；
## 不碰默认设置文件，也不碰 InputMap。
extends RefCounted

const B := preload("res://core/settings/mod_386/mod386_binding_check.gd")
const TMP := "user://mod386_bindings_test.json"


static func _map() -> String:
	var out: Array[String] = []
	for a in InputMap.get_actions():
		out.append("%s=%s" % [a, InputMap.action_get_events(a).map(func(e): return e.as_text())])
	out.sort()
	return "\n".join(out)


static func _keys(t: Dictionary, action: String) -> Array:
	for row in t["actions"]:
		if row["action"] == action:
			return row["keys"]
	return []


static func _row(t: Dictionary, action: String) -> Dictionary:
	for row in t["actions"]:
		if row["action"] == action:
			return row
	return {}


static func _clean() -> void:
	for p in [TMP, AtomicFile.prev_path(TMP)]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


static func run_mixed(t: TestCase) -> void:
	t.begin("MOD-386 · 键名与数字同键：首项保留、后面的记重复；浮点截断；0 / 负数 / 认不出 / 类型不收各记去向")
	var raw := {"confirm": ["Enter", 4194309, "enter", 65.9, "A", 0.5, 0, -3, "Nope", "65", true, null, [1], 32]}
	var tc := B.trace(raw)
	var ks := _keys(tc, "confirm")
	t.eq(ks.map(func(e): return e["fate"]), [B.KEPT, B.DUP, B.DUP, B.KEPT, B.DUP, B.ZERO, B.ZERO, B.NONPOSITIVE, B.UNKNOWN_NAME, B.UNKNOWN_NAME,
		B.BAD_TYPE, B.BAD_TYPE, B.BAD_TYPE, B.KEPT], "逐项去向")
	t.eq(tc["out"]["confirm"], [4194309, 65, 32] as Array[int], "留下 Enter、A、Space，按首次出现的次序")
	t.eq([ks[1]["first"], ks[2]["first"], ks[4]["first"]], [0, 0, 1], "重复项指向首项下标")
	t.check(bool(ks[3]["cast"]) and int(ks[3]["code"]) == 65, "65.9 截成 65（记截断）")
	t.eq(ks[9]["fate"], B.UNKNOWN_NAME, "纯数字字符串 \"65\" 不认")
	t.check(B.same(tc["out"], GameSettings.read_bindings(raw)), "重建 = read_bindings")


static func run_actions(t: TestCase) -> void:
	t.begin("MOD-386 · 动作层：空名、非数组、空数组、一个都没留下的都扔掉；跨动作复用同一个键各自保留")
	var raw := {"": ["A"], "left": "A", "up": [], "down": [0, "Nope"], "map_zoom": ["F", "Space"], "skip": ["Space"], "n": {"a": 1}}
	var tc := B.trace(raw)
	t.eq([_row(tc, "")["fate"], _row(tc, "left")["fate"], _row(tc, "up")["fate"], _row(tc, "down")["fate"], _row(tc, "n")["fate"]],
		[B.EMPTY_NAME, B.NOT_ARRAY, B.NO_KEYS, B.NO_KEYS, B.NOT_ARRAY], "五种扔法")
	t.eq(tc["out"].keys(), ["map_zoom", "skip"], "只剩两个动作")
	t.eq(tc["reuse"], {32: ["map_zoom", "skip"]}, "Space 两个动作都用（不跨动作去重，只列出来）")
	t.check(B.same(tc["out"], GameSettings.read_bindings(raw)), "重建 = read_bindings")
	t.eq(B.trace([1, 2])["not_dict"], true, "整个不是字典：全扔")
	t.eq(GameSettings.read_bindings("x"), {}, "read_bindings 也返回空")


static func run_engine(t: TestCase) -> void:
	t.begin("MOD-386 · 解析成功不等于引擎认得：带修饰位的 Shift+A、越界的大数字都留下了，但标出来")
	var raw := {"a": ["Shift+A", 999999999, "Kp 1", 65]}
	var tc := B.trace(raw)
	var ks := _keys(tc, "a")
	t.eq(ks.map(func(e): return e["fate"]), [B.KEPT, B.KEPT, B.KEPT, B.KEPT], "四个都留下")
	t.eq(ks.map(func(e): return e["engine"]), ["modifier", "out_of_range", "ok", "ok"], "Shift+A 带修饰位、999999999 越界、Kp 1 和 A 认得")


static func run_roundtrip(t: TestCase) -> void:
	t.begin("MOD-386 · 临时路径读写两轮：第 1、2 轮一样，文件逐字一样；不碰默认设置文件和 InputMap")
	_clean()
	var before_map := _map()
	var def_path := GameSettings._resolve(GameSettings.DEFAULT_PATH)
	var had := FileAccess.file_exists(def_path)
	var def_text := FileAccess.get_file_as_string(def_path) if had else ""
	t.eq(B.roundtrip({"a": ["A"]}, GameSettings.DEFAULT_PATH).get("error", ""), "不写默认路径", "拒绝默认路径")
	var raw := {"confirm": ["Enter", 4194309, 65.9], "skip": ["Space", 32.0], "": ["A"], "up": []}
	var r := B.roundtrip(raw, TMP)
	t.eq(r.get("error", ""), "", "写读成功")
	t.check(bool(r["stable"]) and bool(r["file_same"]), "两轮读回一样、文件逐字一样")
	t.check(bool(r["matches_trace"]), "第 0 轮 = 重建")
	t.eq(r["r1"], {"confirm": [4194309, 65], "skip": [32]}, "读回：Enter、A；Space（浮点 32.0 归成 32）")
	t.eq(_map(), before_map, "InputMap 没动")
	t.eq(FileAccess.file_exists(def_path), had, "默认设置文件在不在没变")
	if had:
		t.eq(FileAccess.get_file_as_string(def_path), def_text, "默认设置文件内容没变")
	_clean()


static func run_precision(t: TestCase) -> void:
	t.begin("MOD-386 · 超大整数：直接读和过一遍 JSON 不一样（JSON 只有双精度），之后两轮稳定")
	_clean()
	var big := 1152921504606846977
	var r := B.roundtrip({"a": [big]}, TMP)
	t.eq(int(r["direct"]["a"][0]), big, "内存里直接读：原样")
	t.check(int(r["r0"]["a"][0]) != big, "过一遍 JSON：变成 %d" % int(r["r0"]["a"][0]))
	t.check(bool(r["stable"]), "之后两轮稳定")
	t.eq(r["trace"]["actions"][0]["keys"][0]["engine"], "out_of_range", "这种数引擎也不认")
	_clean()

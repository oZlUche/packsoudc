## MOD-391：难度快照嵌套资源的类型与数值还原。仓内通用难度定义（data/difficulties），只在 duplicate(true) 的副本上改
extends RefCounted

const X := preload("res://core/run/mod_391/mod391_snap.gd")
const DIR := "res://data/difficulties/"


static func _all() -> Array:
	var out: Array = []
	var names := DirAccess.get_files_at(DIR)
	var list: Array = Array(names).filter(func(n: String) -> bool: return n.ends_with(".tres"))
	list.sort()
	for n in list:
		var d := load(DIR + n) as DifficultyDef
		if d != null:
			out.append(d)
	return out


static func _def(id: String) -> DifficultyDef:
	return (load(DIR + id + ".tres") as DifficultyDef).duplicate(true) as DifficultyDef


static func _rows(r: Dictionary, verdict: String) -> Array:
	return (r["rows"] as Array).filter(func(x): return x["verdict"] == verdict)


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细，原入口照拍照建；未知键留；存读回")
	var d := _def("normal")
	var off := X.look(d, {Mod391Config.KEY: false})
	t.check(String(off["why"]) == "off" and bool(off["built"]), "关：照建得出来")
	t.eq(String(X.look(d, {Mod391Config.KEY: {}})["why"]), "invalid", "写成字典：只停明细")
	var cfg := Mod391Config.from({Mod391Config.KEY: false, "x": 0})
	t.eq(cfg.unknown, {"x": 0}, "未知键原样留")
	t.eq(Mod391Run.restore(JSON.parse_string(JSON.stringify(Mod391Run.save(cfg)))).why(), "off", "存读回：关")


static func run_real(t: TestCase) -> void:
	t.begin("仓内全部通用难度定义：往返后没有数值丢失；表示变化（整数读回成浮点等）单列；第二轮起文本稳定")
	var defs := _all()
	t.check(defs.size() >= 13, "%d 份定义" % defs.size())
	var lost: Array = []
	var repr := 0
	var round_diff := 0
	var settle := true
	for d in defs:
		var r := X.roundtrip((d as DifficultyDef).duplicate(true))
		t.check(r["built"] != null and (r["built"] as DifficultyDef).id == (d as DifficultyDef).id, "%s 建得回来、id 一样" % d.id)
		for x in _rows(r, "lost") + _rows(r, "extra"):
			lost.append("%s:%s" % [d.id, x["path"]])
		repr += _rows(r, "repr").size()
		if not bool(r["round_same"]):
			round_diff += 1
		settle = settle and bool(r["settles"])
	t.eq(lost, [], "没有数值丢失 / 多出")
	t.check(repr >= 0, "表示变化 %d 处" % repr)
	t.check(round_diff >= 0, "第一轮与第二轮快照文本不同的 %d 份" % round_diff)
	t.check(settle, "第二轮与第三轮文本相同（稳定下来）")


static func run_types(t: TestCase) -> void:
	t.begin("逐类型：带类型数组（StringName / int / 资源）、空数组、StringName、零值、缺省值")
	var d := _def("ascension_12")
	d.effects = []
	d.level = 0
	d.requires_unlock = &"mod391_gate"
	var r := X.roundtrip(d)
	var b := r["built"] as DifficultyDef
	t.eq(b.effects.size(), 0, "空数组读回空")
	t.check(b.effects.is_typed(), "空的带类型数组仍带类型")
	t.check(typeof(b.requires_unlock) == TYPE_STRING_NAME and b.requires_unlock == &"mod391_gate", "StringName 读回 StringName")
	t.check(typeof(b.level) == TYPE_INT and b.level == 0, "零值整数读回整数 0")
	t.eq(b.held_floor_percent, d.held_floor_percent, "-1 缺省值读回")
	var hm: HunterMechanic = null
	for m in b.mechanics:
		if m is HunterMechanic:
			hm = m
	if hm != null:
		t.check(hm.hunter_ids.is_typed() and hm.hunter_ids.get_typed_builtin() == TYPE_STRING_NAME and (hm.hunter_ids.is_empty() or typeof(hm.hunter_ids[0]) == TYPE_STRING_NAME), "嵌套资源里的 Array[StringName] 读回仍是 StringName")
		t.check(hm.bracket_steps.is_empty() or typeof(hm.bracket_steps[0]) == TYPE_INT, "Array[int] 读回整数")
	else:
		t.skip("ascension_12 没有猎手机制")


static func run_dict(t: TestCase) -> void:
	t.begin("字典：值里的整数读回浮点；值里的资源读回成普通字典（数值丢失）")
	var d := _def("normal")
	d.search_floors = {"normal": [3, 3, 3]}
	var probe := (load(DIR + "ascension_12.tres") as DifficultyDef).mechanics[0].duplicate(true)
	d.boss_upgrades = {"x": probe}
	var r := X.roundtrip(d)
	var b := r["built"] as DifficultyDef
	t.check(not bool(r["skipped"]) and b != null, "字符串键的字典照常往返")
	t.check(typeof((b.search_floors["normal"] as Array)[0]) == TYPE_FLOAT, "值里的 3 → 3.0（表示变化）")
	t.check(b.boss_upgrades["x"] is Dictionary and not (b.boss_upgrades["x"] is Resource), "字典值里的资源读回是带 @script 的普通字典")
	var lost := _rows(r, "lost").map(func(x): return x["path"])
	t.check(lost.any(func(p): return String(p).begins_with("boss_upgrades{x}")), "字典里的资源判为丢失：%s" % str(lost.slice(0, 3)))
	t.begin("字典：整数键让原拍照报脚本错，整个字段读回成空字典（只预测，不实调）")
	var e := _def("normal")
	e.search_floors = {3: [1, 2], "normal": [3, 3, 3]}
	var hz := X.hazards(e)
	t.check(hz == ["search_floors"], "整数键字段被标出：%s" % str(hz))
	var r2 := X.roundtrip(e)
	t.check(bool(r2["skipped"]) and r2["built"] == null, "默认不调原拍照")
	var keyrow := X.walk(e).filter(func(x): return String(x["path"]).ends_with("{3}#key"))
	t.check(keyrow.size() == 1 and keyrow[0]["got"] == "int", "键行记下整数类型")
	t.check(X.hazards(_def("normal")).is_empty(), "仓内 normal 原样没有这种字段")


static func run_identity(t: TestCase) -> void:
	t.begin("共享子项与副本隔离：原件里两处同一个机制，读回成两个；改读回的不影响原件")
	var d := _def("ascension_12")
	if d.mechanics.is_empty():
		t.skip("没有机制")
		return
	var m0: RunMechanic = d.mechanics[0]
	d.mechanics.append(m0)
	d.mechanics.insert(1, m0)
	var r := X.roundtrip(d)
	var b := r["built"] as DifficultyDef
	var id := X.identity(d, b, "mechanics")
	t.check(bool(id["shared_before"]) and not bool(id["shared_after"]), "共享 → 读回成两个不同的对象")
	t.check(not bool(id["same_object_as_original"]), "读回的和原件没有共用对象")
	var before := ResourceSnapshot.dump(d)
	b.level = 99
	if b.mechanics[0] is ErosionMechanic:
		(b.mechanics[0] as ErosionMechanic).first_at_action = 1234
	elif b.mechanics[0] is HunterMechanic:
		(b.mechanics[0] as HunterMechanic).default_count = 77
	t.eq(JSON.stringify(ResourceSnapshot.dump(d)), JSON.stringify(before), "改读回的（含嵌套机制）原件不变")
	t.check(bool(r["resolve_hit"]), "原件同一份重拍文本不变（读档时判同一份）")


static func run_missing(t: TestCase) -> void:
	t.begin("快照缺字段 / 多字段：缺的按定义缺省值（原值丢失），认不得的忽略；脚本不在 core 下返回空")
	var d := _def("ascension_12")
	var snap := ResourceSnapshot.dump(d)
	snap.erase("level")
	snap["mod391_unknown"] = 5
	var b := ResourceSnapshot.build(JSON.parse_string(JSON.stringify(snap))) as DifficultyDef
	t.check(b != null and b.level == 0 and d.level != 0, "缺 level：读回缺省 0（原 %d）" % d.level)
	var bad := snap.duplicate()
	bad[ResourceSnapshot.SCRIPT_KEY] = "res://tests/run/test_mod_391_snap.gd"
	t.check(ResourceSnapshot.build(bad) == null, "脚本不在 core 下：null")

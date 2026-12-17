## MOD-04 A1：16 项模块开关的有效清单（[RunModuleManifest]）。配置层：默认 / 关 / 坏值 / 未知键 / 注入依赖（缺、关、成环、
## 缺服务，不暗开）；运行层：开局按设置、开发面板暂停与恢复、单开、逐个关、全关；导出不改设置与这一局。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const M := preload("res://core/run/modules/module_manifest.gd")
const PREFIX := "mod_04_manifest"


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["loadouts", "events", "characters", "hunter_defs", "buffs", "faiths"])


static func _begin(c: TestSupport.Content, f: GameFlow) -> RunState:
	for seed_ in range(1, 60):
		if f.begin(c.chapter, null, seed_, [] as Array[int], null, []) != null:
			if f.run.phase == RunState.Phase.PICK_SPAWN:
				f.pick_spawn(f.run.map.entry_ids[0])
			return f.run
	return null


static func _row(list: Array, id: String) -> Dictionary:
	for r in list:
		if String(r["id"]) == id:
			return r
	return {}


static func run_config(t: TestCase) -> void:
	t.begin("MOD-04 A1 · 配置层：默认全开跟清单；false 关；不是布尔 = 关（bad）；未知键原样报告；16 项无硬依赖")
	var r := M.resolve({})
	t.eq((r["rows"] as Dictionary).size(), 16, "16 项")
	t.check(M.ids().all(func(id: StringName) -> bool: return bool(r["rows"][id]["on"]) and r["rows"][id]["reason"] == M.R_ON and r["rows"][id]["configured"] == null), "省略 = 开、原因空、配置值（省略）")
	t.check(M.ids().all(func(id: StringName) -> bool: return (r["rows"][id]["deps"] as Array).is_empty()), "现有 16 项都没有硬依赖")
	r = M.resolve({"hunters": false, "belt": "off", "food": 1, "future.x": {"a": 1}})
	t.eq([r["rows"][&"hunters"]["on"], r["rows"][&"hunters"]["reason"]], [false, M.R_OFF], "false = 关")
	t.eq([r["rows"][&"belt"]["on"], r["rows"][&"belt"]["reason"], r["rows"][&"belt"]["configured"]], [false, M.R_BAD, "off"], "字符串 = 坏值按关，原值照报")
	t.eq([r["rows"][&"food"]["on"], r["rows"][&"food"]["reason"]], [false, M.R_BAD], "数字 = 坏值按关")
	t.eq(r["unknown"], {"future.x": {"a": 1}}, "未知键原样报告")
	var st := GameSettings.from_dict({"version": GameSettings.SAVE_VERSION, "module_switches": {"belt": "off", "wear": false, "future.x": true}})
	t.eq([st.module_switches.get("belt"), st.module_switch_bad], [false, {"belt": "off"}], "读设置：坏值按关并记下原值")
	var rows := M.rows(st)
	t.eq([_row(rows, "belt")["config_reason"], _row(rows, "belt")["configured"], _row(rows, "wear")["config_reason"]], [M.R_BAD, "off", M.R_OFF], "清单里坏值与关分开写")
	t.eq([_row(rows, "future.x")["config_reason"], _row(rows, "future.x")["configured"]], ["unknown", true], "未知键进清单、不解释")
	t.eq(GameSettings.from_dict(st.to_dict()).module_switches.get("future.x"), true, "未知键存读保留")
	t.check(not st.to_dict().has("module_switch_bad"), "坏值记录不存盘")


static func run_deps(t: TestCase) -> void:
	t.begin("MOD-04 A1 · 依赖诊断（注入替身依赖表）：依赖关着 / 不存在 → 关，逐层传递；成环 → 环上都关；缺服务 → 关；不暗开依赖")
	var deps := {&"honor": [&"wear"], &"growth": [&"honor"], &"meal": [&"nowhere"]}
	var r := M.resolve({"wear": false}, {}, deps)
	t.eq([r["rows"][&"wear"]["on"], r["rows"][&"honor"]["reason"], r["rows"][&"growth"]["reason"]], [false, M.R_MISSING + "wear", M.R_MISSING + "honor"], "依赖关着：逐层关，依赖本身不被打开")
	t.eq(r["rows"][&"meal"]["reason"], M.R_MISSING + "nowhere", "依赖不在表里：关")
	t.check(bool(r["rows"][&"food"]["on"]), "不相干的照开")
	r = M.resolve({}, {}, {&"belt": [&"buff"], &"buff": [&"belt"], &"food": [&"belt"]})
	t.eq([r["rows"][&"belt"]["reason"], r["rows"][&"buff"]["reason"], r["rows"][&"food"]["reason"]], [M.R_CYCLE, M.R_CYCLE, M.R_MISSING + "belt"], "成环：环上都关，依赖环的也关")
	r = M.resolve({}, {}, M.DEPS, {"safe": false})
	t.eq([r["rows"][&"safe"]["on"], r["rows"][&"safe"]["reason"], r["rows"][&"crafting"]["on"]], [false, M.R_SERVICE, true], "宿主报告缺服务：只关那一项")
	r = M.resolve({}, {}, {&"x.new": [&"safe"]}, {}, [&"x.new"])
	t.eq([r["rows"][&"x.new"]["on"], r["rows"][&"x.new"]["deps"]], [true, [&"safe"]], "后续卡登记的新项按同一规则解析")


static func run_runtime(t: TestCase) -> void:
	t.begin("MOD-04 A1 · 运行层：开局按设置；单开、逐个关、全关；开发面板暂停 / 恢复；导出不改设置与这一局")
	var c := _content()
	var f := Support.flow(c, PREFIX)
	var s := _begin(c, f)
	if s == null:
		t.check(false, "开一局")
		return
	var rows := M.rows(f.settings, s)
	var on_ids: Array = rows.filter(func(r: Dictionary) -> bool: return bool(r["runtime"])).map(func(r: Dictionary) -> String: return String(r["id"]))
	t.check(on_ids.size() >= 10, "默认一局：大多数标准模块运行中（%d 项）" % on_ids.size())
	var hunters := _row(rows, "hunters")
	t.eq([hunters["config_on"], hunters["runtime"], hunters["runtime_reason"]], [true, false, M.R_NOT_INSTALLED], "普通难度没有猎手：配置开、本局未装（不暗装）")
	var before := JSON.stringify(s.to_dict())
	var conf := f.settings.module_switches.duplicate()
	var md := M.table(M.rows(f.settings, s))
	t.eq(md.split("\n").size(), 18, "表头 2 行 + 16 行")
	t.eq([JSON.stringify(s.to_dict()) == before, f.settings.module_switches], [true, conf], "导出不改这一局、不改设置")
	t.check(f.set_module_enabled(&"belt", false), "开发面板关腰带")
	var b := _row(M.rows(f.settings, s), "belt")
	t.eq([b["configured"], b["config_reason"], b["runtime"], b["runtime_reason"]], [false, M.R_OFF, false, M.R_PAUSED], "关：配置 false、本局暂停")
	t.check(f.set_module_enabled(&"belt", true), "再开")
	b = _row(M.rows(f.settings, s), "belt")
	t.eq([b["configured"], b["runtime"], b["runtime_reason"]], [true, true, ""], "恢复运行")
	Support.cleanup(PREFIX)
	var bad := []
	for id in M.STANDARD:     # 逐个关：只有那一项不运行
		var g := Support.flow(c, PREFIX)
		g.settings.module_switches = {String(id): false}
		var r := _begin(c, g)
		if r == null:
			bad.append([id, "start"])
			continue
		var list := M.rows(g.settings, r)
		var me := _row(list, String(id))
		var others_same := list.filter(func(x: Dictionary) -> bool: return String(x["id"]) != String(id) and x["id"] in on_ids and not bool(x["runtime"]))
		if bool(me["runtime"]) or me["runtime_reason"] != M.R_DISABLED or not others_same.is_empty():
			bad.append([id, me, others_same.size()])
		Support.cleanup(PREFIX)
	t.eq(bad, [], "逐个关 14 项标准模块：只停那一项，其余照旧")
	var all := Support.flow(c, PREFIX)
	for id in M.ids():
		all.settings.module_switches[String(id)] = false
	var ra := _begin(c, all)
	t.check(ra != null and M.rows(all.settings, ra).all(func(x: Dictionary) -> bool: return not bool(x["runtime"])), "全关：能开局，16 项都不运行")
	Support.cleanup(PREFIX)
	var one := Support.flow(c, PREFIX)
	for id in M.ids():
		one.settings.module_switches[String(id)] = String(id) == "safe"
	var ro := _begin(c, one)
	var run_ids: Array = M.rows(one.settings, ro).filter(func(x: Dictionary) -> bool: return bool(x["runtime"])).map(func(x: Dictionary) -> String: return String(x["id"])) if ro != null else []
	t.eq(run_ids, ["safe"], "单开保险箱：只有它运行")
	Support.cleanup(PREFIX)

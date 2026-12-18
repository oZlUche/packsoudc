## MOD-211：遭遇分项开关接入真实设置文件（GameSettings.module_switches）。
## 文件存读原样（未知键、坏值都留着），改别的设置不丢；GameFlow.encounter_raw 只读不回写：缺键跟大地试用总键，显式布尔独立，
## 坏值只停这一项；开发覆盖（encounter_switch）不进设置文件；写失败报失败、盘上仍是旧值；
## 隔离 settings.json → 重启（新 GameFlow 读文件）→ 新局冻结 → 改设置后两轮续玩仍按本趟；两种总键 × 三项八组合对照战前可见、扣次与掉落；
## 四秒预览开关不改战果
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const E := preload("res://tests/run/test_p07_encounter_actions.gd")
const T := preload("res://tests/run/test_p07_theft_settlement.gd")
const CS := preload("res://tests/run/test_character_skills.gd")
const K := preload("res://core/run/mod_12/mod12_keys.gd")
const PREFIX := "mod_211_settings"
const KEYS: Array[StringName] = [K.ESCAPE, K.THEFT, K.FOUR_SECOND]
const MISSING := "<missing>"


static func _path() -> String:
	return String(Support.paths(PREFIX)["settings"])


static func _sw(vals: Array) -> Dictionary:
	var out := {}
	for i in KEYS.size():
		if not (vals[i] is String and vals[i] == MISSING):
			out[String(KEYS[i])] = vals[i]
	return out


## 用设置文件里的开关出发（没有开发覆盖），站在第一个出生点
static func _begin(c: TestSupport.Content, sw: Dictionary, earth: bool, keep := false) -> GameFlow:
	var f := Support.flow(c, PREFIX, 0.0, null, keep)
	f.settings = GameSettings.new()
	f.settings.earth_trial = earth
	f.settings.module_switches = sw.duplicate(true)
	var ch := CS._character(c, &"andreus")
	for seed_ in range(1, 60):
		if f.begin(c.chapter, null, seed_, [] as Array[int], ch, []) != null:
			if f.run.phase == RunState.Phase.PICK_SPAWN:
				f.pick_spawn(f.run.map.entry_ids[0])
			f.run.hooks.register(&"player_spec", func() -> CombatantSpec: return BattleCompiler.compile_board(null))
			return f
	return null


static func _at(c: TestSupport.Content, sw: Dictionary, earth: bool) -> GameFlow:
	var f := _begin(c, sw, earth)
	if f == null:
		return null
	var node := E._point(f.run)
	if node == null:
		return null
	E._arrive(f, node)
	var content: Dictionary = f.run.events.pending_battle.get("content", {})
	content["items"] = []
	content["spoils"] = T.SPOILS.duplicate()
	content.erase("guaranteed_drops")
	return f


static func run_file_roundtrip(t: TestCase) -> void:
	t.begin("MOD-211 · 设置文件存读：分项开关原样往返（含坏值、未知键、别的模块键）；改别的设置不丢；文件里不是字典 = 空；旧文件没有 = 空")
	Support.cleanup(PREFIX)
	var p := _path()
	var s := GameSettings.new()
	var sw := {String(K.ESCAPE): false, String(K.THEFT): "maybe", "encounter.zzz": "x", "map.camp": false}
	s.module_switches = sw.duplicate(true)
	t.eq(s.save_to(p), OK, "写设置文件")
	var back := GameSettings.load_from(p)
	t.eq(back.module_switches, sw, "读回：原样")
	back.language = "en"
	back.battle_speed = 2.0
	t.eq(back.save_to(p), OK, "改语言、倍速再存")
	t.eq(GameSettings.load_from(p).module_switches, sw, "改别的设置不丢显式值")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(p))
	raw["module_switches"] = ["bad"]
	var fa := FileAccess.open(p, FileAccess.WRITE)
	fa.store_string(JSON.stringify(raw))
	fa.close()
	t.eq(GameSettings.load_from(p).module_switches, {}, "文件里不是字典：空（不崩）")
	raw.erase("module_switches")
	fa = FileAccess.open(p, FileAccess.WRITE)
	fa.store_string(JSON.stringify(raw))
	fa.close()
	var old := GameSettings.load_from(p)
	t.eq([old.module_switches, old.language], [{}, "en"], "旧文件没有这一键：空，其余照读")
	Support.cleanup(PREFIX)


static func run_raw_matrix(t: TestCase) -> void:
	t.begin("MOD-211 · 两种总键 × 三项（缺 / 开 / 关 / 坏值）全部组合：缺键跟总键，显式布尔独立，坏值只停这一项；读完不回写")
	var vals: Array = [MISSING, true, false, "bad"]
	for earth in [true, false]:
		var wrong: Array = []
		var n := 0
		for a in vals:
			for b in vals:
				for d in vals:
					var f := GameFlow.new()
					f.settings.earth_trial = earth
					var sw := _sw([a, b, d])
					f.settings.module_switches = sw.duplicate(true)
					var cfg := f.encounter_config_now()
					var want: Array = []
					var got: Array = []
					for v in [a, b, d]:
						want.append(earth if (v is String and v == MISSING) else (v if v is bool else false))
					for key in KEYS:
						got.append(cfg.on(key))
					if got != want or f.settings.module_switches != sw:
						wrong.append([a, b, d, got])
					n += 1
		t.eq([n, wrong], [64, []], "总键%s：64 组逐项对上，设置里的开关一个没改" % ("开" if earth else "关"))


static func run_no_writeback(t: TestCase) -> void:
	t.begin("MOD-211 · 不回写：缺键读过、开发覆盖开着，存设置后文件里仍只有原来写的键；写失败报失败，盘上仍是旧值")
	var c := E._content()
	var f := Support.flow(c, PREFIX, 0.0)
	f.settings.earth_trial = true
	f.settings.module_switches = {String(K.THEFT): false}
	f.encounter_switch = {String(K.ESCAPE): false}
	var cfg := f.encounter_config_now()
	t.eq([cfg.on(K.ESCAPE), cfg.on(K.THEFT), cfg.on(K.FOUR_SECOND)], [false, false, true], "开发覆盖关逃跑、文件关偷取、四秒缺键跟总键开")
	t.check(f.save_settings(), "存设置")
	var disk := GameSettings.load_from(f.settings_path)
	t.eq(disk.module_switches, {String(K.THEFT): false}, "文件里只有偷取：开发覆盖没写进去，缺键没补成永久值")
	f.encounter_switch = {}
	f.settings.module_switches[String(K.ESCAPE)] = false
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.settings_path))
	t.eq(DirAccess.make_dir_absolute(tmp), OK, "用同名目录挡住设置写入")
	t.eq(f.save_settings(), false, "写失败：报失败，不说已生效")
	t.eq(GameSettings.load_from(f.settings_path).module_switches, {String(K.THEFT): false}, "盘上仍是旧值")
	t.eq(DirAccess.remove_absolute(tmp), OK, "撤去故障")
	t.check(f.save_settings(), "重存成功")
	t.eq(GameSettings.load_from(f.settings_path).module_switches, {String(K.THEFT): false, String(K.ESCAPE): false}, "这回写进去了")
	Support.cleanup(PREFIX)


static func run_restart_resume(t: TestCase) -> void:
	t.begin("MOD-211 · 正式入口：隔离设置文件 → 重启（新 GameFlow 读文件）→ 新局冻结 → 改设置并存 → 两轮续玩仍按本趟；开发覆盖全程为空")
	var c := E._content()
	Support.cleanup(PREFIX)
	var s := GameSettings.new()
	s.earth_trial = false
	s.module_switches = {String(K.ESCAPE): true, String(K.THEFT): false, "encounter.zzz": "keep"}
	t.eq(s.save_to(_path()), OK, "写隔离设置文件")
	var f := Support.flow(c, PREFIX, 0.0, null, true)
	f.settings = GameSettings.load_from(f.settings_path)     # 重启：照启动时那样读文件
	t.eq([f.encounter_switch, f.settings.module_switches.get("encounter.zzz", "")], [{}, "keep"], "重启后：没有开发覆盖，未知键在")
	var ch := CS._character(c, &"andreus")
	var ok := false
	for seed_ in range(1, 60):
		if f.begin(c.chapter, null, seed_, [] as Array[int], ch, []) != null:
			ok = true
			break
	t.check(ok, "新局出发")
	if not ok:
		return
	var cfg := f.encounter_cfg()
	t.eq([cfg.on(K.ESCAPE), cfg.on(K.THEFT), cfg.on(K.FOUR_SECOND)], [true, false, false], "本趟：逃跑开（显式）、偷取关、四秒跟总键关")
	t.check(P07EncounterActions.on(f.run), "逃跑服务开着")
	var frozen := cfg.effective.duplicate()
	f.settings.module_switches = {String(K.ESCAPE): false, String(K.THEFT): true}
	f.settings.earth_trial = true
	t.check(f.save_settings(), "改设置并存")
	t.check(f.save_and_quit(), "存档退出")
	for round_ in 2:
		var g := Support.flow(c, PREFIX, 0.0, null, true)
		g.settings = GameSettings.load_from(g.settings_path)
		t.check(g.continue_run(), "第 %d 轮续玩" % (round_ + 1))
		if g.run == null:
			return
		t.eq([g.encounter_cfg().effective, g.encounter_switch], [frozen, {}], "第 %d 轮：仍按本趟冻结，开发覆盖为空" % (round_ + 1))
		t.eq(g.encounter_config_now().on(K.THEFT), true, "第 %d 轮：下一趟会读新设置（偷取开）" % (round_ + 1))
		t.check(g.save_and_quit(), "第 %d 轮存档退出" % (round_ + 1))
	Support.cleanup(PREFIX)


static func run_combos(t: TestCase) -> void:
	t.begin("MOD-211 · 设置文件里三项八组合 × 两种总键：战前逃跑、偷取、四秒的有无；偷取开时只扣一次；关偷取打赢掉落与开着没偷一样")
	var c := E._content()
	var bools := [true, false]
	var loot_ref: Variant = null
	for earth in bools:
		for a in bools:
			for b in bools:
				for d in bools:
					var tag := "总键%s 逃%s偷%s四%s" % ["开" if earth else "关", "开" if a else "关", "开" if b else "关", "开" if d else "关"]
					var f := _at(c, _sw([a, b, d]), earth)
					if f == null:
						t.check(false, "%s：到战点" % tag)
						continue
					var node := T._node(f)
					var four := f.encounter_four_second(node)
					t.eq([bool(f.escape_view().get("shown", false)), bool(f.steal_view().get("shown", false)), four == (d and P07FourSecond.shown(f.run, node))],
						[a, b, true], "%s：战前可见" % tag)
					if b:
						var left := P07EncounterActions.chances(f.run).x
						t.check(bool(f.steal(f.steal_view()).get("ok", false)), "%s：偷取" % tag)
						t.eq(P07EncounterActions.chances(f.run).x, left - 1, "%s：只扣一次" % tag)
					elif not earth and not a and not d:
						var loot := T._win(f)
						t.check(not loot.is_empty(), "%s：打赢有掉落" % tag)
						loot_ref = loot
					Support.cleanup(PREFIX)
	var g := _at(c, _sw([true, true, true]), true)
	if g != null and loot_ref != null:
		t.eq(T._win(g), loot_ref, "开着没偷的掉落 = 关偷取的掉落")
	Support.cleanup(PREFIX)


static func run_four_same_fight(t: TestCase) -> void:
	t.begin("MOD-211 · 四秒预览开关不改战果、不动随机流：同种子开 / 关各打一场，战利品、本趟随机状态一样")
	var c := E._content()
	var on := _at(c, _sw([true, true, true]), true)
	var on_rng: Variant = on.run.rng.to_dict() if on != null else {}
	if on != null:
		on.encounter_four_second(T._node(on))
	var on_after: Variant = on.run.rng.to_dict() if on != null else {}
	var loot_on := T._win(on) if on != null else []
	Support.cleanup(PREFIX)
	var off := _at(c, _sw([true, true, false]), true)
	if on == null or off == null:
		t.check(false, "到战点")
		return
	var off_rng := off.run.rng.to_dict()
	t.eq([on_after, off_rng], [on_rng, on_rng], "问四秒不动随机流；两边到战点时随机状态一样")
	t.eq(T._win(off), loot_on, "战利品一样")
	Support.cleanup(PREFIX)

extends RefCounted
## MOD-194：难度解锁的旧档补记与可选列表。真旧档（tests/fixtures/saves 的局外档，复制到临时路径）对照原版
## backfill_difficulty_unlocks / available_difficulties：仅 best_run 有据、重复撤离、战败、未知难度、同解锁键、只读、写失败后两轮重启、
## 开关、临时全解锁；预览不写、重复提交不再授予。

const S := preload("res://tests/run/flow_support.gd")
const K := preload("res://core/run/mod_194/mod194_keys.gd")
const B := preload("res://core/run/mod_194/mod194_backfill.gd")
const PREFIX := "mod194_"
const OLD := "res://tests/fixtures/saves/2026-12-13-p00-returned/meta.json"


static func _flow(tag: String) -> GameFlow:
	var c := TestSupport.load_content("free_mode", ["loadouts", "difficulties"])
	var f := S.flow(c, PREFIX + tag)
	f.difficulties = GameFlow.load_difficulties()
	f.settings = GameSettings.new()
	var tmp := "user://test_mod194_old_%s.json" % tag     # 复制到临时路径再读：读老档会在旁边留迁移备份，不能落进仓库
	var fa := FileAccess.open(tmp, FileAccess.WRITE)
	fa.store_string(FileAccess.get_file_as_string(OLD))
	fa.close()
	var m := MetaSave.read(c.items, tmp)
	f.meta = m if m != null else MetaState.new()
	return f


static func _ids(a: Array) -> Array:
	return a.map(func(x) -> String: return String(x))


static func _keys(plan: Array) -> Array:
	return plan.map(func(p: Dictionary) -> String: return String(p["key"]))


static func run_old_save_same_as_host(t: TestCase) -> void:
	t.begin("MOD-194 · 真旧档：读得出；仅 best_run 有据时补的键、可选顺序同原版；预览不写")
	var f := _flow("host")
	t.check(f.meta.runs > 0 or not f.meta.history.is_empty(), "真旧档读出来了（%d 局）" % f.meta.runs)
	t.eq(B.preview(f.meta, f.difficulties), [], "原样旧档：只有普通难度撤离，没有可补的")
	var h := _flow("host2")
	for x in [f, h]:
		x.meta.history = [] as Array[Dictionary]
		x.meta.best_run = {"outcome": "extracted", "difficulty": "ascension_3"}
	var before := _ids(f.meta.unlocks)
	var plan := B.preview(f.meta, f.difficulties)
	t.eq(_keys(plan), ["ascension_4"], "仅 best_run 有据：补下一档")
	t.eq(_ids(plan[0]["source"]), ["best_run"], "凭据出处：best_run")
	t.eq(_ids(f.meta.unlocks), before, "预览不写")
	var got := B.commit(f)
	t.eq(_ids(got["granted"]), _ids(h.backfill_difficulty_unlocks()), "授予同原版")
	t.eq(_ids(f.meta.unlocks), _ids(h.meta.unlocks), "授予后解锁表同原版")
	var perm := _ids(B.lists(f)["permanent"])
	t.eq(perm, h.available_difficulties().map(func(d: DifficultyDef) -> String: return String(d.id)), "可选顺序同原版（%s）" % [perm])
	t.check(perm.has("ascension_4"), "补上的那档出现在可选列表")
	t.eq(_ids(B.commit(f)["granted"]), [], "重复提交：不再授予")
	S.cleanup(PREFIX + "host")
	S.cleanup(PREFIX + "host2")


static func run_rules(t: TestCase) -> void:
	t.begin("MOD-194 · 重复撤离只补一次、战败不补、未知难度只列出、两档同一个键只补一次")
	var f := _flow("rules")
	f.meta.history = [{"outcome": "extracted", "difficulty": "ascension_2"}, {"outcome": "extracted", "difficulty": "ascension_2"},
		{"outcome": "defeated", "difficulty": "ascension_6"}, {"outcome": "extracted", "difficulty": "ascension_99"}] as Array[Dictionary]
	f.meta.best_run = {"outcome": "extracted", "difficulty": "ascension_2"}
	var ev := B.evidence(f.meta, f.difficulties)
	t.eq(_ids((ev["won"] as Dictionary).keys()), ["ascension_2"], "撤离凭据只有进阶二")
	t.eq(_ids((ev["won"] as Dictionary)["ascension_2"]), ["history", "best_run"], "出处：最近几局 + 最佳一局")
	t.eq(_ids(ev["unknown"]), ["ascension_99"], "未知难度：只列出")
	t.eq(_keys(B.preview(f.meta, f.difficulties)), ["ascension_3"], "重复撤离只补一个键，战败的进阶六不补")
	var twin := (f.difficulties[2] as DifficultyDef).duplicate() as DifficultyDef
	twin.id = &"mod194_twin"
	twin.grants_unlock = &"ascension_3"
	f.difficulties.append(twin)
	f.meta.history.append({"outcome": "extracted", "difficulty": "mod194_twin"})
	var plan := B.preview(f.meta, f.difficulties)
	t.eq(_keys(plan), ["ascension_3"], "两档同一个解锁键：只补一次")
	var mains := _ids(f.meta.unlocks).filter(func(k: String) -> bool: return k.begins_with("main:"))
	t.eq(_ids(B.commit(f)["granted"]), ["ascension_3"], "提交：授予一次")
	t.check(not f.meta.has_unlock(&"ascension_7"), "没碰战败那档的下一档")
	t.eq(_ids(f.meta.unlocks).filter(func(k: String) -> bool: return k.begins_with("main:")), mains, "没碰首胜地图（main: 键不变）")
	S.cleanup(PREFIX + "rules")


static func run_readonly_and_save_fail(t: TestCase) -> void:
	t.begin("MOD-194 · 只读档不授予（原版会在内存里授予）；写失败撤回；两轮重启后照规则补上一次，不重复")
	var f := _flow("ro")
	f.meta.best_run = {"outcome": "extracted", "difficulty": "ascension_5"}
	f.newer_slot = 9
	var ro := B.commit(f)
	t.check(String(ro["why"]) == "readonly" and not f.meta.has_unlock(&"ascension_6"), "只读：不授予")
	t.eq(_keys(ro["plan"]), ["ascension_6"], "只读：照给计划")
	var h := _flow("ro2")
	h.meta.best_run = {"outcome": "extracted", "difficulty": "ascension_5"}
	h.newer_slot = 9
	h.backfill_difficulty_unlocks()
	t.check(h.meta.has_unlock(&"ascension_6"), "（对照）原版只读档也在内存里授予（存不下去）")
	f.newer_slot = 0
	var bad := B.commit(f, {}, func() -> bool: return false)
	t.check(String(bad["why"]) == "save_failed" and not f.meta.has_unlock(&"ascension_6"), "写失败：撤回")
	var path := String(S.paths(PREFIX + "ro")["meta"])
	var cur := f.meta
	var total := 0
	for turn in 2:
		t.eq(MetaSave.write(cur, path), OK, "第 %d 轮：存盘" % (turn + 1))
		var g := _flow("ro_b%d" % turn)
		g.meta = MetaSave.read(g.items, path)
		t.not_null(g.meta, "第 %d 轮：读回" % (turn + 1))
		if g.meta == null:
			break
		var r := B.commit(g, {}, func() -> bool: return MetaSave.write(g.meta, path) == OK)
		total += (r["granted"] as Array).size()
		t.check(g.meta.has_unlock(&"ascension_6"), "第 %d 轮：有了" % (turn + 1))
		cur = g.meta
		S.cleanup(PREFIX + "ro_b%d" % turn)
	t.eq(total, 1, "两轮里只授予一次")
	for tag in ["ro", "ro2"]:
		S.cleanup(PREFIX + tag)


static func run_switch_and_temporary(t: TestCase) -> void:
	t.begin("MOD-194 · 关提示照补；坏值只停提示；临时全解锁只多出可选、不写永久资格，提交也不把它写进去")
	var f := _flow("sw")
	f.meta.best_run = {"outcome": "extracted", "difficulty": "ascension_1"}
	var off := B.commit(f, {K.KEY: false})
	t.check(_ids(off["granted"]) == ["ascension_2"] and (off["notice"] as Array).is_empty(), "关提示：照补、不提示")
	t.eq(String(off["why"]), "off", "原因 off")
	var g := _flow("sw2")
	g.meta.best_run = {"outcome": "extracted", "difficulty": "ascension_1"}
	var on := B.commit(g)
	t.eq(_ids(on["notice"]), ["ascension_2"], "开：提示清单")
	t.eq(String(B.commit(_flow("sw3"), {K.KEY: 2})["why"]), "bad_value", "坏值：只停提示")
	var before := _ids(f.meta.unlocks)
	var perm0 := _ids(B.lists(f)["permanent"])
	f.settings.unlock_all = true
	var l := B.lists(f)
	t.eq(_ids(l["permanent"]), perm0, "全解锁：永久那份不变")
	t.check(not (l["temporary"] as Array).is_empty(), "全解锁：多出临时可选 %d 档" % (l["temporary"] as Array).size())
	t.eq(_ids(f.meta.unlocks), before, "全解锁：不写局外")
	B.commit(f)
	t.eq(_ids(f.meta.unlocks), before, "全解锁时再提交：不把临时可见的写进去")
	f.settings.unlock_all = false
	t.check((B.lists(f)["temporary"] as Array).is_empty(), "关掉全解锁：临时那份没了")
	for tag in ["sw", "sw2", "sw3"]:
		S.cleanup(PREFIX + tag)

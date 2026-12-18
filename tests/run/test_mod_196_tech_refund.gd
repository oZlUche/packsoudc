extends RefCounted
## MOD-196：旧科技退还与现役科技推导分开。真旧档（tests/fixtures/saves 复制到临时路径、读出迁移到当前版本）里塞进旧科技，
## 对照原版 MetaState.from_dict（_refund_retired_techs）：level_reroll 多级、越界、零级、负数、混有现役与未知科技、余额不足、
## 只读新版本、旧版本、存盘失败、文件变了、两次重启；见识收支与其余各项逐项比对；旧档重读不累计、新档不退。

const K := preload("res://core/run/mod_196/mod196_keys.gd")
const R := preload("res://core/run/mod_196/mod196_refund.gd")
const OLD := "res://tests/fixtures/saves/2026-12-13-p00-returned/meta.json"


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["loadouts"])


## 真旧档迁移到当前版本后的字典（先复制，免得在仓库里留迁移备份）
static func _base(c: TestSupport.Content, tag: String) -> Dictionary:
	var tmp := "user://test_mod196_old_%s.json" % tag
	var fa := FileAccess.open(tmp, FileAccess.WRITE)
	fa.store_string(FileAccess.get_file_as_string(OLD))
	fa.close()
	var m := MetaSave.read(c.items, tmp)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("test_mod196_old_%s.json" % tag):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))
	return m.to_dict() if m != null else MetaState.new().to_dict()


static func _active_id() -> String:
	for t in GameFlow.load_techs():
		if not MetaState.RETIRED_TECHS.has(String((t as TechDef).id)):
			return String((t as TechDef).id)
	return ""


static func _text(c: TestSupport.Content, levels: Dictionary, insight: int, spent: int, deposits: Dictionary = {}) -> String:
	var d := _base(c, "t")
	var tl: Dictionary = d.get("tech_levels", {})
	for k in levels:
		tl[k] = levels[k]
	d["tech_levels"] = tl
	var td: Dictionary = d.get("tech_deposits", {})
	for k in deposits:
		td[k] = deposits[k]
	d["tech_deposits"] = td
	d["insight"] = insight
	d["insight_spent"] = spent
	return JSON.stringify(d)


static func _host(c: TestSupport.Content, text: String, defs: Array) -> MetaState:
	return MetaState.from_dict(JSON.parse_string(text), c.items, null, defs)


static func run_same_as_host(t: TestCase) -> void:
	t.begin("MOD-196 · 混有旧、现役、未知科技：计划分列，读出的局外与原版逐项一致")
	var c := _content()
	var defs := GameFlow.load_techs()
	var act := _active_id()
	t.check(act != "", "有现役科技可用（%s）" % act)
	var text := _text(c, {"level_reroll": 3, "elite_bounty": 1, "boss_bounty": 1, act: 1, "mod196_ghost": 2}, 5, 20,
		{"level_reroll": {"wood": 2}})
	var p := R.plan(text)
	t.check(bool(p["ok"]), "计划成立")
	t.eq(int(p["back"]), 6 + 2 + 3, "返还 11（重选 1+2+3、精英 2、首领 3）")
	t.eq([int(p["spent_before"]), int(p["spent_cut"]), int(p["spent_after"]), int(p["short"])], [20, 11, 9, 0], "已用 20 → 扣 11 → 9")
	t.eq([int(p["insight_before"]), int(p["insight_after"])], [5, 16], "见识 5 → 16")
	var lr: Dictionary = (p["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["id"] == "level_reroll")[0]
	t.eq(lr["deposits"], {"wood": 2}, "移除的旧投料单列")
	t.eq(p["active"], [act], "现役科技只列出")
	t.eq(p["unknown"], ["mod196_ghost"], "未知科技只列出")
	var got := R.read_meta(text, c.items, null, defs)
	var host := _host(c, text, defs)
	t.not_null(got["meta"], "候选读得出")
	t.eq(JSON.stringify((got["meta"] as MetaState).to_dict()), JSON.stringify(host.to_dict()), "读出的局外与原版逐项一致")
	t.eq(Array(got["notice"]["ids"]).size(), 3, "提示：退了 3 个旧科技")
	var quiet := R.read_meta(text, c.items, null, defs, {K.KEY: false, "tech.research": false, "tech.effects": false})
	t.check((quiet["notice"] as Dictionary).is_empty(), "关提示：不提示")
	t.eq((quiet["meta"] as MetaState).insight, 16, "关提示 / 关研究 / 关效果：退还照样（旧档权益）")
	t.eq((R.read_meta(text, c.items, null, defs, {K.KEY: 1})["meta"] as MetaState).insight, 16, "坏值：退还照样")


static func run_levels(t: TestCase) -> void:
	t.begin("MOD-196 · 越界压到表长、零级与负数退 0 但照删、余额不足扣到 0；都与原版一致")
	var c := _content()
	var defs := GameFlow.load_techs()
	var cases := [[{"level_reroll": 7}, 6, true], [{"level_reroll": 0}, 0, false], [{"level_reroll": -2}, 0, false]]
	for cs in cases:
		var text := _text(c, cs[0], 0, 100)
		var p := R.plan(text)
		t.eq(int(p["back"]), cs[1], "%s：退 %d" % [cs[0], cs[1]])
		t.eq(bool(p["rows"][0]["over"]), cs[2], "%s：越界标记 %s" % [cs[0], cs[2]])
		var m: MetaState = R.read_meta(text, c.items, null, defs)["meta"]
		t.check(not m.tech_levels.has("level_reroll"), "%s：照删" % [cs[0]])
		t.eq(JSON.stringify(m.to_dict()), JSON.stringify(_host(c, text, defs).to_dict()), "%s：同原版" % [cs[0]])
	var poor := _text(c, {"level_reroll": 3}, 1, 4)
	var pp := R.plan(poor)
	t.eq([int(pp["spent_after"]), int(pp["short"]), int(pp["insight_after"])], [0, 2, 7], "余额不足：已用扣到 0，差 2 单列，见识照加 6")
	t.eq(JSON.stringify(R.read_meta(poor, c.items, null, defs)["meta"].to_dict()), JSON.stringify(_host(c, poor, defs).to_dict()), "余额不足：同原版")


static func run_versions(t: TestCase) -> void:
	t.begin("MOD-196 · 新版本只读、旧版本、读不出：不出计划、不写")
	var c := _content()
	var d: Dictionary = JSON.parse_string(_text(c, {"level_reroll": 2}, 0, 10))
	d["version"] = MetaState.SAVE_VERSION + 1
	t.eq(String(R.plan(JSON.stringify(d))["why"]), "readonly", "新版本：readonly")
	d["version"] = MetaState.SAVE_VERSION - 1
	t.eq(String(R.plan(JSON.stringify(d))["why"]), "version", "旧版本（未迁移）：version")
	t.eq(String(R.plan("{oops")["why"]), "bad", "读不出：bad")
	var path := "user://test_mod196_ro.json"
	var fa := FileAccess.open(path, FileAccess.WRITE)
	d["version"] = MetaState.SAVE_VERSION + 1
	var ro := JSON.stringify(d)
	fa.store_string(ro)
	fa.close()
	var r := R.commit(path, R.plan(ro), c.items)
	t.eq(String(r["why"]), "readonly", "提交新版本档：readonly")
	t.eq(FileAccess.get_file_as_string(path), ro, "文件原样")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func run_commit_and_restart(t: TestCase) -> void:
	t.begin("MOD-196 · 提交：存盘失败原文件不动；文件变了 changed；成功后两次重启不累计；新档不退")
	var c := _content()
	var defs := GameFlow.load_techs()
	var path := "user://test_mod196_commit.json"
	var text := _text(c, {"level_reroll": 2, "boss_bounty": 1}, 3, 30)
	var fa := FileAccess.open(path, FileAccess.WRITE)
	fa.store_string(text)
	fa.close()
	var p := R.plan(text)
	var bad := R.commit(path, p, c.items, null, defs, func(_m: MetaState, _p: String) -> Error: return ERR_FILE_CANT_WRITE)
	t.eq(String(bad["why"]), "save_failed", "存盘失败")
	t.eq(FileAccess.get_file_as_string(path), text, "原文件不动")
	var ok := R.commit(path, p, c.items, null, defs)
	t.check(bool(ok["ok"]) and String(ok["why"]) == "", "提交成功")
	t.eq(String(R.commit(path, p, c.items, null, defs)["why"]), "changed", "拿旧计划再提交：文件变了 changed")
	var expect := _host(c, text, defs)
	for turn in 2:
		var now := FileAccess.get_file_as_string(path)
		var again := R.plan(now)
		t.check((again["rows"] as Array).is_empty() and int(again["back"]) == 0, "第 %d 次重启：没有可退的" % (turn + 1))
		var m := MetaSave.read(c.items, path, null, defs)
		t.eq([m.insight, m.insight_spent], [expect.insight, expect.insight_spent], "第 %d 次重启：见识收支同第一次（%d / %d），不累计" % [turn + 1, expect.insight, expect.insight_spent])
		t.eq(String(R.commit(path, again, c.items, null, defs)["why"]), "nothing", "第 %d 次重启：提交 nothing" % (turn + 1))
	var fresh := JSON.stringify(MetaState.new().to_dict())
	t.check((R.plan(fresh)["rows"] as Array).is_empty(), "新档：不退")
	AtomicFile.remove(path)

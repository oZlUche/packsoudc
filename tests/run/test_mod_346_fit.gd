extends RefCounted
## MOD-346：猎手实选档与校准参考档对照。实池小样本与固定汇总覆盖空档、缺胜率、两档等距、刚好一半、不同探索段和难度；
## 比样本量、胜率方向、并列处理、实际推荐与报告文本；核不改猎手配置或正式存档。

const K := preload("res://core/run/mod_346/mod346_keys.gd")
const F := preload("res://core/run/mod_346/mod346_fit.gd")


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["loadouts", "hunter_defs"])


static func _c(fights: int, wins: int) -> Dictionary:
	return {"fights": fights, "wins": wins, "draws": 0, "rate": float(wins) / fights if fights > 0 else 0.0, "duration": 0.0, "hp_left": 0.0}


static func _setup() -> Dictionary:
	var c := _content()
	var ids: Array = c.hunter_defs.keys()
	ids.sort()
	var hunter: HunterDef = c.hunter_defs[ids[0]]
	var pool: EnemyPool = load(ContentPaths.asset_file("enemy_pools", String(hunter.enemy_pool if hunter.enemy_pool != &"" else c.chapter.enemy_pool)))
	var node := MapNode.new()
	node.id = 0
	node.type = &"battle"
	return {"c": c, "hunter": hunter, "pool": pool, "node": node}


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-346 · 明细开关与空档：缺省开、布尔照用、非布尔只停这一项；没有候选档")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 1.0}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(F.fit({}, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	var e := F.fit({})
	t.eq([e["why"], e["ref"], e["original_pick"], e["tiers"]], ["no_rates", null, -1, []], "空档：没有参考档，原工具也给 -1")


static func run_fixed(t: TestCase) -> void:
	t.begin("MOD-346 · 固定样本：缺胜率、两档等距、刚好一半、胜率方向、样本量")
	var tie := F.fit({"1": _c(10, 4), "2": _c(10, 6), "3": _c(10, 9)})
	t.eq([tie["ties"], tie["ref"], tie["original_pick"]], [[1, 2], 1, 1], "0.4 与 0.6 等距：两档并列，取小的那档（原工具同）")
	t.eq(tie["tiers"].map(func(r: Dictionary) -> String: return r["side"]), ["below", "above", "above"], "胜率方向：低于、高于五成")
	var half := F.fit({"0": _c(4, 1), "1": _c(8, 4), "2": _c(2, 2)})
	t.eq([half["ref"], half["ref_gap"], half["tiers"][1]["side"], half["tiers"].map(func(r: Dictionary) -> int: return r["fights"])], [1, 0.0, "half", [4, 8, 2]], "刚好一半：参考档 1、差 0；各档样本量照列")
	var miss := F.fit({"0": _c(0, 0), "1": _c(6, 6)})
	t.eq([miss["missing"], miss["ref"], miss["original_pick"], miss["original_counts_missing"]], [[0], 1, 0, true], "缺胜率的档 0 与全胜的档 1 离五成一样远：原工具把没打的档 0 挑成参考")
	var all_miss := F.fit({"0": _c(0, 0), "2": _c(0, 0)})
	t.eq([all_miss["why"], all_miss["ref"], all_miss["missing"], all_miss["original_pick"]], ["no_rates", null, [0, 2], 0], "全缺胜率：不给参考档，原工具仍给第一档")
	var ints := F.fit({3: _c(10, 5), 1: _c(10, 2)})
	t.eq([ints["tiers"].map(func(r: Dictionary) -> int: return r["tier"]), ints["ref"]], [[1, 3], 3], "整数键也按档从小到大")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-346 · 实池小样本：逐段实选档、参考档与原 run 同；不同探索段；不改猎手配置")
	var s := _setup()
	var c: TestSupport.Content = s["c"]
	var hunter: HunterDef = s["hunter"]
	var pool: EnemyPool = s["pool"]
	var before := var_to_str(hunter.strength_by_bracket) + var_to_str(hunter.strength_rule) + var_to_str(pool.strengths())
	var user_before := DirAccess.get_files_at("user://").size()
	var snaps: Array[Dictionary] = []
	for steps in [0, 4, 6, 12, 30]:
		for snap in DummyBuilder.from_loadouts(c.loadouts, c.items, CombatantBaseline.with_hp(60.0)):
			var s2: Dictionary = snap.duplicate(true)
			s2["steps"] = steps
			snaps.append(s2)
	var thresholds: Array[int] = [0, 5, 10]
	var dummies := DummyBuilder.build_by_brackets(snaps, c.items, thresholds)
	var result := HunterBench.run(dummies, hunter, pool, c.enemies, c.items, 4, 3, 0, thresholds)
	var view := F.run_view(result)
	t.eq(view.size(), dummies.size(), "每段一行（%d 段）" % view.size())
	var same := true
	var wanted_ok := true
	var mids: Array = []
	for k in dummies:
		same = same and bool(view[k]["best_same"])
		var w := F.explain_wanted(dummies[k], hunter, pool, s["node"], 0, thresholds)
		wanted_ok = wanted_ok and bool(w["same_as_original"]) and int(w["wanted"]) == int(view[k]["wanted"])
		mids.append(w["mid"])
		t.eq(int(view[k]["samples"]), int(dummies[k]["samples"]), "第 %s 段：样本 %d 份照列" % [k, view[k]["samples"]])
	t.check(same, "每段原工具的 best 与按原口径重挑的一致")
	t.check(wanted_ok, "每段实选档的来历与原 wanted_of 同")
	mids.sort()
	t.eq(mids, [2, 7, 12], "三段步数中点 2 / 7 / 12（最后一段开区间按起点 + 5）")
	var text := HunterBench.report_text(result, hunter.id)
	for k in result:
		t.check(text.contains("wanted 档 %d　best 档 %d" % [int(result[k]["wanted"]), int(result[k]["best"])]), "第 %s 段：报告文本里的实选档与参考档就是结果里的" % k)
	t.eq(var_to_str(hunter.strength_by_bracket) + var_to_str(hunter.strength_rule) + var_to_str(pool.strengths()), before, "猎手段位表、强度规则、池档位不变")
	t.eq(DirAccess.get_files_at("user://").size(), user_before, "没写任何存档文件")


static func run_wanted(t: TestCase) -> void:
	t.begin("MOD-346 · 实选档来历：段位表优先，没有段位表走强度规则；不同探索段与难度")
	var s := _setup()
	var hunter: HunterDef = s["hunter"]
	var pool: EnemyPool = s["pool"]
	var node: MapNode = s["node"]
	var thresholds: Array[int] = [0, 5, 10]
	var rows: Array = []
	for steps in [[0, 4], [5, 9], [10, -1]]:
		var d := {"steps": steps}
		var w := F.explain_wanted(d, hunter, pool, node, 0, thresholds)
		t.check(bool(w["same_as_original"]), "步数 %s：与原 wanted_of 同（%s，档 %d）" % [str(steps), w["path"], w["wanted"]])
		rows.append(w)
	if not hunter.strength_by_bracket.is_empty():
		t.eq(rows.map(func(w: Dictionary) -> String: return w["path"]), ["bracket", "bracket", "bracket"], "猎手配了段位表：三段都按表")
		t.eq(rows.map(func(w: Dictionary) -> int: return w["bracket"]), [0, 1, 2], "三段落在段 0 / 1 / 2")
	for lv in [0, 3]:
		var w := F.explain_wanted({"steps": [10, 20]}, hunter, pool, node, lv)
		t.check(bool(w["same_as_original"]) and w["path"] != "bracket", "不给段位表、难度 %d：走强度规则（档 %d）" % [lv, w["wanted"]])
	var none := F.explain_wanted({"steps": [3, 7]}, null, null, node)
	t.eq([none["path"], none["wanted"], none["same_as_original"]], ["none", 0, true], "没有猎手也没有池：档 0（原工具同）")


static func run_decorate(t: TestCase) -> void:
	t.begin("MOD-346 · 固定汇总：照 decorate 同口径；缺胜率跳过；等距取先到者；输入不改")
	var summary := {
		"cells": {"a": {"win_rate": {"p": 0.3}}, "b": {"win_rate": {"p": 0.7}}, "c": {"win_rate": null}, "d": {"win_rate": {"p": 0.5}}, "e": {"win_rate": null}},
		"cell_meta": {"a": {"bracket": 0, "tier": 2}, "b": {"bracket": 0, "tier": 1}, "c": {"bracket": 1, "tier": 0}, "d": {"bracket": 1, "tier": 3}, "e": {"bracket": 2, "tier": 1}},
	}
	var wanted := {"0": 1, "1": 2, "2": 0}
	var keep := JSON.stringify(summary)
	var v := F.decorate_view(summary, wanted)
	t.eq(JSON.stringify(summary), keep, "明细不改汇总")
	t.eq([v["0"]["ties"], v["0"]["chosen"], v["0"]["original_chosen"]], [[2, 1], 2, 1], "段 0：0.3 与 0.7 等距并列；按先后该取档 2，原口径因浮点尾数（0.7 − 0.5 略小于 0.2）取了档 1")
	t.eq([v["1"]["skipped"], v["1"]["chosen"], v["1"]["gap"]], [["c"], 3, 0.0], "段 1：缺胜率的格跳过，刚好一半的档 3")
	t.eq([v["2"]["chosen"], v["2"]["skipped"], v["2"]["wanted"]], [null, ["e"], 0], "段 2：全缺胜率，不给参考档，实选档照列")
	var copy: Dictionary = summary.duplicate(true)
	HunterBench.decorate(copy, wanted)
	for k in ["0", "1", "2"]:
		t.eq([copy["hunter"][k]["best"], copy["hunter"][k]["wanted"]], [v[k]["original_chosen"], v[k]["wanted"]], "段 %s：与原 decorate 的 best、wanted 同" % k)

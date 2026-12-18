extends RefCounted
## MOD-342：地图可搜材料与配方格覆盖率。真实章节各用隔离物品库，同种子对照原 survey、hide 与 kind_share；普通搜索与材料点、
## 无命中格、重复命中、单件顶多格、开局失败；每图零值、成功图分母、总收获、被挤掉的东西、随机重放、原库锁定集合；宝箱商店不进。

const K := preload("res://core/run/mod_342/mod342_keys.gd")
const M := preload("res://core/run/mod_342/mod342_supply.gd")
const S := preload("res://core/run/calibration/material_supply_survey.gd")


static func _items() -> ItemDatabase:
	var items := ItemDatabase.new()
	items.load_dir()
	return items


static func _enemies() -> EnemyDatabase:
	var e := EnemyDatabase.new()
	e.load_all()
	return e


static func _chapter(id: String) -> ChapterDef:
	return ContentPaths.load_asset("chapters", id) as ChapterDef


static func _slots() -> Array:
	return S.slots(SmithRecipeDef.load_all())


static func _seeds(n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append(i + 1)
	return out


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-342 · 明细开关与空批次：缺省开、布尔照用、非布尔只停这一项；空批次零张图")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: []}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var items := _items()
	t.eq(M.survey(_chapter("free_mode"), items, _enemies(), [1], _slots(), {}, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	var e := M.survey(_chapter("free_mode"), items, _enemies(), [], _slots())
	t.eq([e["why"], e["maps"], e["found"], e["per_map"]], ["empty", 0, 0, []], "空批次：零张图")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-342 · 真实章节：与原 survey 同口径；逐图零值与分母；普通搜索与材料点；宝箱商店不进；随机重放")
	var enemies := _enemies()
	var slots := _slots()
	var seeds := _seeds(6)
	for ch_id in ["free_mode", "clockwork_hourglass"]:
		var ch := _chapter(ch_id)
		var r := M.survey(ch, _items(), enemies, seeds, slots)
		var o := S.survey(ch, _items(), enemies, seeds, slots)
		t.eq(JSON.stringify(M.survey_view(r)), JSON.stringify(o), "%s：成功图、失败、每格图数与每图件数、各道具件数、总收获、材料类与原 survey 同" % ch_id)
		t.eq([r["maps"], r["failed"]], [6, 0], "%s：6 张都开得出" % ch_id)
		var zero_ok := true
		var sum_ok := true
		for key in r["slots"]:
			var row: Dictionary = r["slots"][key]
			zero_ok = zero_ok and int(row["maps_with"]) + int(row["maps_without"]) == int(r["maps"]) and int(row["maps_without"]) == (row["counts"] as Array).count(0)
			var total := 0
			for m in r["per_map"]:
				total += int(m["counts"][key])
			sum_ok = sum_ok and total == (row["counts"] as Array).reduce(func(a: int, b: int) -> int: return a + b, 0)
		t.check(zero_ok, "%s：每格有件的图 + 零值图 = 成功图 6" % ch_id)
		t.check(sum_ok, "%s：每格逐图件数与格汇总同" % ch_id)
		var mp := 0
		var pp := 0
		var skipped := {}
		var rep_ok := true
		for m in r["per_map"]:
			mp += int(m["material_points"])
			pp += int(m["plain_points"])
			for k in m["skipped"]:
				skipped[k] = true
			var distinct := {}
			for n in m["nodes"]:
				for id in n["found"]:
					distinct[id] = true
			rep_ok = rep_ok and int(m["repeats"]) == int(m["found"]) - distinct.size()
		t.check(mp > 0 and pp >= 0, "%s：材料点 %d 个、普通搜索点 %d 个都按会话搜满" % [ch_id, mp, pp])
		t.check(not skipped.has("search"), "%s：只搜搜索点，跳过的类型 %s（宝箱、商店在内都不进）" % [ch_id, skipped.keys()])
		t.check(rep_ok, "%s：重复命中 = 每图件数 − 不同道具数" % ch_id)
		var again := M.survey(ch, _items(), enemies, seeds, slots)
		t.eq(JSON.stringify(again["per_map"]), JSON.stringify(r["per_map"]), "%s：同种子重放逐图逐点相同" % ch_id)
	var items := _items()
	var s := RunState.start(_chapter("free_mode"), 2, items, enemies)
	var h := M.haul(s)
	s.dispose()
	var s2 := RunState.start(_chapter("free_mode"), 2, items, enemies)
	var flat: Array = Array(S.haul_of(s2)).map(func(x: StringName) -> String: return String(x))
	s2.dispose()
	t.eq(h["found"], flat, "同种子另开一局：逐点清单拼起来与原 haul_of 同（同一套节点随机数，%d 件）" % flat.size())


static func run_locks(t: TestCase) -> void:
	t.begin("MOD-342 · 原库锁定集合：本明细用完照原样还回去；原 survey 用完一律清空")
	var enemies := _enemies()
	var ch := _chapter("free_mode")
	var items := _items()
	items.set_locked(["dense_basalt", "seasoned_timber"])
	var r := M.survey(ch, items, enemies, [1, 2], _slots(), {"hide": ["straight_ash_branch"]})
	t.eq([r["locked_before"], r["locked_after"]], [["dense_basalt", "seasoned_timber"], ["dense_basalt", "seasoned_timber"]], "前后锁定集合相同")
	t.check(items.is_locked(&"dense_basalt") and not items.is_locked(&"straight_ash_branch"), "hide 只在统计时生效")
	var items2 := _items()
	items2.set_locked(["dense_basalt"])
	S.survey(ch, items2, enemies, [1], _slots(), {"hide": ["straight_ash_branch"]})
	t.check(not items2.is_locked(&"dense_basalt"), "原 survey 用完清空了先前的锁（宿主发现）")


static func run_variants(t: TestCase) -> void:
	t.begin("MOD-342 · hide 与 kind_share：同种子对照原 survey；被挤掉的东西单列")
	var enemies := _enemies()
	var ch := _chapter("clockwork_hourglass")
	var slots := _slots()
	var seeds := _seeds(6)
	var base := M.survey(ch, _items(), enemies, seeds, slots)
	var hide := M.survey(ch, _items(), enemies, seeds, slots, {"hide": S.NEW_MATERIALS})
	t.eq(JSON.stringify(M.survey_view(hide)), JSON.stringify(S.survey(ch, _items(), enemies, seeds, slots, {"hide": S.NEW_MATERIALS})), "hide 与原 survey 同")
	var gone := true
	for id in S.NEW_MATERIALS:
		gone = gone and not (hide["items"] as Dictionary).has(String(id))
	t.check(gone, "hide 的三件新材料一件都搜不到")
	var more := M.survey(ch, _items(), enemies, seeds, slots, {"kind_share": 1.5})
	t.eq(JSON.stringify(M.survey_view(more)), JSON.stringify(S.survey(ch, _items(), enemies, seeds, slots, {"kind_share": 1.5})), "kind_share 1.5 与原 survey 同")
	var c := M.crowded(base, more)
	t.check(int(c["non_material"][1]) <= int(c["non_material"][0]), "份额 ×1.5：非材料 %d → %d" % c["non_material"])
	t.check(not (c["down"] as Dictionary).is_empty(), "份额 ×1.5：被挤掉的道具 %d 种" % (c["down"] as Dictionary).size())
	var share_ok := true
	for m in more["per_map"]:
		for n in m["nodes"]:
			if n["material_point"]:
				share_ok = share_ok and float(n["other_share"]) >= 0.0 and float(n["other_share"]) <= 1.0
	t.check(share_ok, "材料点的别类份额都在 0～1")


static func run_edges(t: TestCase) -> void:
	t.begin("MOD-342 · 无命中格、单件顶多格、开局失败")
	var enemies := _enemies()
	var ch := _chapter("free_mode")
	var mat := String(_slots()[0]["material"])
	var slots := [{"material": "no_such_material", "min": 1}, {"material": mat, "min": 1}, {"material": mat, "min": 0}]
	var r := M.survey(ch, _items(), enemies, [1, 2, 3], slots)
	var none: Dictionary = r["slots"]["no_such_material≥1"]
	t.eq([none["maps_with"], none["maps_without"], none["counts"]], [0, 3, [0, 0, 0]], "无命中格：三张图都是零")
	var hi: Array = r["slots"]["%s≥1" % mat]["counts"]
	var lo: Array = r["slots"]["%s≥0" % mat]["counts"]
	var each_ok := true
	for i in hi.size():
		each_ok = each_ok and int(lo[i]) >= int(hi[i])
	t.check(each_ok, "%s ≥0 每图件数不少于 ≥1（够 1 档的也够 0 档）" % mat)
	var hits := 0
	for k in hi:
		hits += int(k)
	t.eq(r["multi_fit"], hits, "同一件顶两格：%d 件都记一次多格，两格各算一件" % hits)
	var broken := ch.duplicate() as ChapterDef
	broken.map_source = null
	var f := M.survey(broken, _items(), enemies, [1, 2], slots)
	t.eq([f["maps"], f["failed"], f["failed_seeds"], f["found"], none["counts"].size()], [0, 2, [1, 2], 0, 3], "开局失败：成功 0、失败 2，不进分母")
	t.eq(JSON.stringify(M.survey_view(f)), JSON.stringify(S.survey(broken, _items(), enemies, [1, 2], slots)), "开局失败与原 survey 同")

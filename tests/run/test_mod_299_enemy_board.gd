## MOD-299：敌人持物记录与开战棋盘还原（只读核对）。真实开局图上的敌人：按原条目序号分列缺定义、照写落位、另找空位、没放下；
## 重摆和 board_of 预览逐件一样；原 unplaced_items 对得上；有包、无包旧档、先物品后包、冲突位置、同名不同朝向、缺定义逐一对照；
## 预览和实战（隔离）编译输入只差编号；反复预览、实战对照都不占正式物品编号
extends RefCounted

const M := preload("res://core/run/mod_299/mod299_enemy_board.gd")


static func _run() -> RunState:
	var c := TestSupport.content()
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	for s in range(1, 60):
		var run := RunState.start(chapter, s, c["items"], c["enemies"], c["sets"])
		if run != null:
			return run
	return null


## 图上带敌人的内容（只读拷贝）
static func _contents(run: RunState) -> Array:
	var out: Array = []
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if EnemyKit.has_enemy(n.content):
			out.append(n.content.duplicate(true))
	return out


static func _bag_index(content: Dictionary, items: ItemDatabase) -> int:
	var list: Array = content.get("items", [])
	for i in list.size():
		var def := items.get_def(StringName(String((list[i] as Dictionary).get("id", ""))))
		if def != null and def.is_bag:
			return i
	return -1


static func _with_bag(run: RunState) -> Dictionary:
	for c in _contents(run):
		var list: Array = c.get("items", [])
		if _bag_index(c, run.items) >= 0 and list.size() >= 3:
			return c
	return {}


## 每份都核的几样：重摆和 board_of 一样、unplaced 对得上、不占正式编号、实战只差编号；落下的件数 = 编译出来的件数
static func _common(t: TestCase, r: Dictionary, tag: String) -> void:
	t.eq([r["drift"], r["strict_drift"]], [{}, {}], "%s：重摆和 board_of 预览逐件一样（两种摆法）" % tag)
	t.check(r["unplaced_ok"], "%s：照写位置没放下的和原 unplaced_items 对得上（%s）" % [tag, r["kit_unplaced"]])
	t.check(r["uid_kept"], "%s：预览不占正式编号" % tag)
	t.eq(r["real_diff"], {}, "%s：预览和实战编译输入只差编号" % tag)
	var lists: Dictionary = r["lists"]
	var down: int = (lists[M.PLACED] as Array).size() + (lists[M.FOUND] as Array).size() + (lists[M.MOVED] as Array).size()
	if not (r["preview"] as Dictionary).is_empty():
		t.eq((r["preview"]["rows"] as Dictionary).size(), int(r["preview"]["items"]), "%s：编译出来的 %d 件都对得上条目（落下 %d 件，包和材料不编）" % [tag, int(r["preview"]["items"]), down])


static func run_real_map(t: TestCase) -> void:
	t.begin("MOD-299 · 真实开局图上全部敌人：按条目分列、重摆与 board_of 一样、预览与实战只差编号；反复预览不占正式编号")
	var run := _run()
	if run == null:
		t.check(false, "开局")
		return
	var all := _contents(run)
	t.check(all.size() >= 5, "图上有敌人（%d 个）" % all.size())
	var before := ItemInstance._next_uid
	var bad: Array[String] = []
	var uid_only := 0
	var loaded := 0
	for c in all:
		var r := M.check(c, run.enemies, run.pool, run.items)
		if not (r["drift"] as Dictionary).is_empty() or not (r["strict_drift"] as Dictionary).is_empty() or not r["unplaced_ok"] \
				or not r["uid_kept"] or not (r["real_diff"] as Dictionary).is_empty():
			bad.append("%s：%s" % [c.get("enemy"), JSON.stringify([r["drift"], r["real_diff"]]).left(120)])
		uid_only += 1 if not (r["uid_diff"] as Array).is_empty() else 0
		for row in (r["preview"].get("rows", {}) as Dictionary).values():
			loaded += 1 if int(row["loaded"]) > 0 else 0
		t.eq(r["rows"].size(), EnemyKit.entries_of(c).size(), "%s：每条一行（%d）" % [c.get("enemy"), r["rows"].size()])
	t.eq(bad, [] as Array[String], "全部敌人都对得上")
	t.check(uid_only > 0, "预览与实战差在编号上（%d 个敌人）" % uid_only)
	for _i in 3:
		for c in all:
			M.check(c, run.enemies, run.pool, run.items)
	t.eq(ItemInstance._next_uid, before, "反复预览、实战对照都不占正式编号")
	run.dispose()
	# 装载：再开两张图（种子 2、3 上有法师 / 射手），带装载的件也逐条对上
	var c := TestSupport.content()
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	for s in [2, 3]:
		var more := RunState.start(chapter, s, c["items"], c["enemies"], c["sets"])
		if more == null:
			continue
		for cc in _contents(more):
			var rr := M.check(cc, more.enemies, more.pool, more.items)
			for row in (rr["preview"].get("rows", {}) as Dictionary).values():
				if int(row["loaded"]) > 0:
					loaded += 1
					t.eq(rr["real_diff"], {}, "%s：带装载的件，预览和实战只差编号" % cc.get("enemy"))
		more.dispose()
	t.check(loaded > 0, "覆盖到装载件（%d 件）" % loaded)


static func run_variants(t: TestCase) -> void:
	t.begin("MOD-299 · 有包、无包旧档、先物品后包、冲突位置、同名不同朝向、缺定义：按条目核状态、位置、朝向")
	var run := _run()
	if run == null:
		t.check(false, "开局")
		return
	var base := _with_bag(run)
	if base.is_empty():
		t.check(false, "图上有带包的敌人")
		run.dispose()
		return
	var items := run.items
	var bi := _bag_index(base, items)
	# 有包
	var r := M.check(base, run.enemies, run.pool, items)
	_common(t, r, "有包")
	t.eq((r["lists"][M.PLACED] as Array).size(), (base["items"] as Array).size(), "有包：每件照写位置落下")
	for row in r["rows"]:
		if row["state"] == M.PLACED:
			t.eq([row["cell"], row["rot_now"]], [[int(row["at"][0]), int(row["at"][1])], row["rot"]], "有包：第 %d 条 %s 落在写的格、写的朝向" % [row["n"], row["id"]])
	# 先物品后包：条目顺序变了，包照样先摆，结果每条一样
	var late := base.duplicate(true)
	var list: Array = late["items"]
	var bag_entry: Dictionary = list[bi]
	list.remove_at(bi)
	list.append(bag_entry)
	var r2 := M.check(late, run.enemies, run.pool, items)
	_common(t, r2, "先物品后包")
	t.eq(r2["rows"][list.size() - 1]["id"], String(bag_entry["id"]), "先物品后包：包还是它自己的条目序号（最后一条）")
	t.eq((r2["lists"][M.PLACED] as Array).size(), list.size(), "先物品后包：照样全部照写落下")
	# 无包旧档：去掉包，棋盘不要包
	var old := base.duplicate(true)
	(old["items"] as Array).remove_at(bi)
	var r3 := M.check(old, run.enemies, run.pool, items)
	_common(t, r3, "无包旧档")
	t.eq((r3["lists"][M.UNPLACED] as Array).size() + (r3["lists"][M.PLACED] as Array).size() + (r3["lists"][M.MOVED] as Array).size(),
		(old["items"] as Array).size(), "无包旧档：每条都有结论（没放下 %d 条）" % (r3["lists"][M.UNPLACED] as Array).size())
	# 冲突位置：第二件写到第一件的格上
	var clash := base.duplicate(true)
	var cl: Array = clash["items"]
	var firsts: Array = []
	for i in cl.size():
		if i != bi:
			firsts.append(i)
	var a_i: int = firsts[0]
	var b_i: int = firsts[1]
	cl[b_i]["at"] = (cl[a_i]["at"] as Array).duplicate()
	var r4 := M.check(clash, run.enemies, run.pool, items)
	_common(t, r4, "冲突位置")
	t.eq(r4["strict"][b_i]["state"], M.UNPLACED, "冲突位置：照写位置时第 %d 条没放下" % b_i)
	t.check(r4["rows"][b_i]["state"] in [M.MOVED, M.UNPLACED], "冲突位置：允许另找空位时第 %d 条另找（%s）" % [b_i, r4["rows"][b_i]["state"]])
	t.eq(r4["rows"][a_i]["state"], M.PLACED, "冲突位置：先写的那条照样落位")
	# 同名不同朝向：复制一条，朝向不同，写到别处（放不下就另找）
	var twin := base.duplicate(true)
	var tl: Array = twin["items"]
	var copy: Dictionary = (tl[a_i] as Dictionary).duplicate(true)
	copy["rot"] = (int(copy.get("rot", 0)) + 1) % 4
	copy["at"] = [0, 0]
	tl.append(copy)
	var r5 := M.check(twin, run.enemies, run.pool, items)
	_common(t, r5, "同名不同朝向")
	var last: Dictionary = r5["rows"][tl.size() - 1]
	t.eq([last["id"], last["rot"]], [String(copy["id"]), copy["rot"]], "同名不同朝向：新条目记着自己的朝向")
	t.eq(r5["rows"][a_i]["state"], M.PLACED, "同名不同朝向：原来那条照写落位，没被新条目顶掉")
	if last["state"] == M.PLACED:
		t.eq(last["rot_now"], copy["rot"], "同名不同朝向：落下的朝向是它自己的")
	# 缺定义
	var miss := base.duplicate(true)
	(miss["items"] as Array).insert(1, {"id": "no_such_item_mod299", "at": [0, 0], "rot": 0})
	var r6 := M.check(miss, run.enemies, run.pool, items)
	_common(t, r6, "缺定义")
	t.eq(r6["lists"][M.MISSING], [1], "缺定义：第 1 条单列")
	t.eq(r6["rows"][1]["uid"], 0, "缺定义：不占编号")
	t.eq(int(r6["preview"]["items"]), int(r["preview"]["items"]), "缺定义：其余照常编译（件数和有包那份一样）")
	# 敌人定义找不到：不编
	var ghost := base.duplicate(true)
	ghost["enemy"] = "no_such_enemy_mod299"
	var r7 := M.check(ghost, run.enemies, run.pool, items)
	t.eq([r7["preview"], r7["real_diff"]], [{}, {}], "敌人定义找不到：只列棋盘，不编")
	t.eq(base, _with_bag(run), "核对不改原内容")
	run.dispose()


static func run_groups(t: TestCase) -> void:
	t.begin("MOD-299 · 还没摆过的预设组：组内条目不带位置，自己找空位（found），序号排在 items 后面")
	var run := _run()
	if run == null:
		t.check(false, "开局")
		return
	var base := _with_bag(run)
	if base.is_empty():
		t.check(false, "带包敌人")
		run.dispose()
		return
	var g := base.duplicate(true)
	var bi := _bag_index(g, run.items)
	var other: Dictionary = (g["items"] as Array)[1 if bi == 0 else 0]
	g["groups"] = [[{"id": other["id"], "at": [5, 5], "rot": 1}]]
	var r := M.check(g, run.enemies, run.pool, run.items)
	_common(t, r, "预设组")
	var last: Dictionary = r["rows"][r["rows"].size() - 1]
	t.eq([last["src"], last["at"]], ["group", null], "组内条目：来自组，组内相对位置不当棋盘格")
	t.check(last["state"] in [M.FOUND, M.UNPLACED], "组内条目自己找空位（%s）" % last["state"])
	run.dispose()


static func run_compare_inputs(t: TestCase) -> void:
	t.begin("MOD-299 · 编译输入比对：真实数值差异和编号差异分开报")
	var run := _run()
	if run == null:
		t.check(false, "开局")
		return
	var base := _with_bag(run)
	var pv := EnemyKit.spec_of(base, run.enemies, run.pool, run.items, true)
	var keep := ItemInstance._next_uid
	var formal := EnemyKit.spec_of(base.duplicate(true), run.enemies, run.pool, run.items, false)
	ItemInstance._next_uid = keep
	var cmp := M.compare_inputs(pv, formal)
	t.eq(cmp["real_diff"], {}, "原样：没有真实数值差异")
	t.check(not (cmp["uid_diff"] as Array).is_empty(), "原样：有编号差异（%s）" % [cmp["uid_diff"]])
	formal.max_hp += 1
	t.eq(M.compare_inputs(pv, formal)["real_diff"].get("field"), "max_hp", "生命不同：报 max_hp")
	formal.max_hp -= 1
	var hit := -1
	for i in formal.items.size():
		if formal.items[i].stats != null and formal.items[i].stats.keys().size() > 0:
			hit = i
			break
	if hit >= 0:
		var k: StringName = formal.items[hit].stats.keys()[0]
		formal.items[hit].stats.ensure(k).flat += 1
		var d: Dictionary = M.compare_inputs(pv, formal)["real_diff"]
		t.eq([d.get("item"), d.get("field")], [hit, "stats"], "属性不同：报第 %d 件 stats" % hit)
	run.dispose()

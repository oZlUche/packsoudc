## P07-L2-18 loan bags on a copy of the preparation board (nothing is saved, no preset, warehouse, rack or expedition
## is read or written):
##     godot --headless --path . --script res://tools/p07/p07_loan_layout.gd -- --table
##                                                             <- A1's tables for L1-19 (markdown) on stdout
## Exit 0 = the tables were written, every planned layout passed the hand check and the real board, every sample
## refusal gave its reason and left the copy as it was, and the item uid counter, the global random stream and every
## file under user:// (logs and caches left out) are as before.
extends CliTool

const L := preload("res://core/run/faith/p07_loan_layout.gd")

const SEED := 20261218

var _bad := 0


static func user_files(dir := "user://") -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		var path := dir.path_join(f)
		out[path] = FileAccess.get_md5(path)
	for sub in d.get_directories():
		if not sub in ["logs", "shader_cache", "vulkan", "objectdb_snapshots"] and not sub.begins_with("."):
			out.merge(user_files(dir.path_join(sub)))
	return out


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if not opts.has("table"):
		print("usage: -- --table")
		finish(2)
		return
	var files := user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	var db := ItemDatabase.new()
	db.load_dir()
	print(table(db))
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 不符 %d 处" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", _bad])
	finish(0 if same_rand and same_uid and same_files and _bad == 0 else 1)


static func ch(id: String) -> CharacterDef:
	return load("res://data/characters/%s.tres" % id) as CharacterDef


static func cell(v: Vector2i) -> String:
	return "(%d,%d)" % [v.x, v.y]


static func name_of(db: ItemDatabase, id: StringName, lang: String) -> String:
	var d := db.get_def(id)
	if d == null:
		return String(id)
	return String(d.display_names.get(lang, d.display_name)) if lang != "zh" else d.display_name


func table(db: ItemDatabase) -> String:
	var out := PackedStringArray()
	out.append("# P07-L2-18 借包初摆 · A1 表（给 L1-19）")
	out.append("")
	out.append("坐标从左上角 (0,0) 起算，锚点是包的左上格，全部不旋转。数字全部由 `P07LoanLayout` 在准备页副本上现算，逐格手核后再放到真实棋盘（`GridInventory`）上对照。")
	out.append("")
	out.append("## 三盘推荐摆法")
	out.append("|角色|棋盘（角色定义 / 推荐）|位|包|锚点|占格|格数|本趟标记|手核|真实棋盘|")
	out.append("|---|---|---|---|---|---|---:|---|---|---|")
	for id in L.ORDER:
		var c := ch(id)
		var s := L.fresh(c, 1)
		var a := L.audit(s, db)
		var plan := L.plan_of(id)
		if c.board_size != plan["size"] or not a["ok"] or not a["real_ok"]:
			_bad += 1
		for row in a["rows"]:
			var cells := PackedStringArray()
			for p in row["cells"]:
				cells.append(cell(p))
			out.append("|%s|%d×%d / %d×%d|%s|%s %s|%s|%s|%d|`%s`|%s|%s|" % [L.text(id), c.board_size.x, c.board_size.y,
				(plan["size"] as Vector2i).x, (plan["size"] as Vector2i).y, row["slot"], name_of(db, row["id"], "zh"),
				String(row["id"]), cell(row["at"]), " ".join(cells), (row["cells"] as Array).size(), row["loan"],
				"通过" if (row["problems"] as Array).is_empty() else "不通过", "通过" if a["real_ok"] else "不通过"])
	out.append("")
	out.append("## 容量（包内格，不是棋盘总格）")
	out.append("|角色|包内原始格|随身之物自带底板|起步空格|放样例起始物后（6 格）|真实棋盘空格|棋盘总格|")
	out.append("|---|---:|---:|---:|---:|---:|---:|")
	var cap := {"andreus": 17, "marcus": 17, "brutus": 22}
	for id in L.ORDER:
		var s := L.fresh(ch(id), 1)
		var r := L.room(s, db)
		var k := kit(s, db)
		var rk := L.room(k, db)
		if r["raw"] != cap[id] or r["free"] != cap[id] or rk["free"] != cap[id] - 6 or rk["real_free"] != rk["free"]:
			_bad += 1
		out.append("|%s|%d|%d|%d|%d|%d|%d|" % [L.text(id), r["raw"], r["base"], r["free"], rk["free"], rk["real_free"], r["board"]])
	var m: Dictionary = L.enter_run(L.fresh(ch("marcus"), 1))["state"]
	var pin_uid := int((m["items"] as Array)[0]["uid"])
	var moved := L.move_item(m, db, pin_uid, L.plan_of("marcus")["move_to"])
	var rm := L.room(moved["state"], db)
	if not moved["ok"] or rm["free"] != 16 or rm["real_free"] != 16:
		_bad += 1
	out.append("")
	out.append("样例起始物只为显示实际余量：制式短剑 (0,1) 竖放、伤药 (1,1)、纱布 (1,2)、口粮 (1,3)，共 6 格，都在皮革包里；不读补给或预设。")
	out.append("")
	out.append("马库斯：出发前军功牌钉在 (3,2) 不能挪（`fixed_now`）。入局后挪进皮革包中心 (1,2)：包内原始格 %d，空格 %d，真实棋盘空格 %d。军功牌原来那格变成无包空格。" % [rm["raw"], rm["free"], rm["real_free"]])
	out.append("")
	out.append("## 图")
	out.append("A/B/C 为包的位，小写为包里已放东西的格，M 为军功牌，点为没有包的格。")
	out.append("")
	out.append("```text")
	var grids: Array = []
	for id in L.ORDER:
		grids.append(L.diagram(L.fresh(ch(id), 1), db))
	grids.append(L.diagram(moved["state"], db))
	out.append("安德烈乌斯   马库斯      布鲁图斯     马库斯（入局挪牌后）")
	for y in 6:
		out.append("%s      %s    %s    %s" % [grids[0][y], grids[1][y], grids[2][y], grids[3][y]])
	out.append("```")
	out.append("")
	out.append("## 不可摆原因 · 布局（逐格手核）")
	out.append("|原因码|中文|英文|样例|手核|真实棋盘|")
	out.append("|---|---|---|---|---|---|")
	for row in layout_samples(db):
		out.append("|`%s`|%s|%s|%s|%s|%s|" % row)
	out.append("")
	out.append("## 不可摆原因 · 副本上的步骤（被拒后摆法与内容不变）")
	out.append("|原因码|中文|英文|样例|摆法与内容|")
	out.append("|---|---|---|---|---|")
	for row in step_samples(db):
		out.append("|`%s`|%s|%s|%s|%s|" % row)
	out.append("")
	out.append("## 可做的步骤")
	out.append("|样例|结果|包内原始格 / 空格|带走的借包|带走的自有包|留下不带的借包|")
	out.append("|---|---|---|---|---|---|")
	for row in step_rows(db):
		out.append("|%s|%s|%s|%s|%s|%s|" % row)
	return "\n".join(out)


static func kit(s: Dictionary, db: ItemDatabase) -> Dictionary:
	var k := s
	for row in [[&"shortsword", Vector2i(0, 1)], [&"salve", Vector2i(1, 1)], [&"bandage", Vector2i(1, 2)],
			[&"ration", Vector2i(1, 3)]]:
		k = L.add_kit(k, db, row[0], row[1])["state"]
	return k


static func with_bag(s: Dictionary, slot: String, key: String, value) -> Dictionary:
	var c := L.core_of(s)
	for e in c["bags"]:
		if String(e["slot"]) == slot:
			e[key] = value
	return c


func layout_samples(db: ItemDatabase) -> Array:
	var an := L.fresh(ch("andreus"), 1)
	var masked := L.core_of(an)
	masked["mask"] = [Vector2i(4, 1)]
	var dup := L.core_of(an)
	dup["bags"][1]["uid"] = dup["bags"][0]["uid"]
	var stray := with_bag(with_bag(an, "A", "kind", L.OWN), "A", "loan", "")
	var cases := [
		[L.WHY_OUT, "安德烈乌斯 C 放 (6,1)", with_bag(an, "C", "at", Vector2i(6, 1))],
		[L.WHY_BLOCKED, "安德烈乌斯假设 (4,1) 为缺格（副本里加的，角色定义无缺格）", masked],
		[L.WHY_OVERLAP, "布鲁图斯 B 放 (2,1)", with_bag(L.fresh(ch("brutus"), 1), "B", "at", Vector2i(2, 1))],
		[L.WHY_PINNED, "马库斯 C 放 (3,2)，压到军功牌", with_bag(L.fresh(ch("marcus"), 1), "C", "at", Vector2i(3, 2))],
		[L.WHY_NO_DEF, "B 位写成不存在的 no_such_bag", with_bag(an, "B", "id", &"no_such_bag")],
		[L.WHY_NOT_BAG, "B 位写成制式短剑", with_bag(an, "B", "id", &"shortsword")],
		[L.WHY_SHAPE, "A 位放小背包（推荐 3×3 九格）", with_bag(an, "A", "id", &"bag_small")],
		[L.WHY_DUP, "A、B 同一编号", dup],
		[L.WHY_IDENTITY, "第 1 趟的 A 带第 2 趟标记 t2:A", with_bag(an, "A", "loan", "t2:A")],
		[L.WHY_IDENTITY, "A 标成自有包，但不是包架给的那只", stray],
	]
	var out: Array = []
	for c in cases:
		var a := L.audit(c[2], db)
		var whys: Array = []
		for row in a["rows"]:
			for p in row["problems"]:
				if not whys.has(String(p["why"])):
					whys.append(String(p["why"]))
		if a["ok"] or whys != [c[0]]:
			_bad += 1
		out.append([c[0], L.text(c[0]), L.text(c[0], "en"), c[1], "不通过：" + "、".join(PackedStringArray(whys)),
			"不收" if not a["real_ok"] else "收（只有手核能发现）"])
	return out


func step_samples(db: ItemDatabase) -> Array:
	var owned := [{"uid": 501, "id": &"bag_leather"}, {"uid": 502, "id": &"bag_long"}]
	var an := L.fresh(ch("andreus"), 1)
	var full := an
	for at in [Vector2i(3, 1), Vector2i(3, 2), Vector2i(4, 1), Vector2i(4, 2), Vector2i(5, 1), Vector2i(5, 2),
			Vector2i(6, 1), Vector2i(6, 2)]:
		full = L.add_kit(full, db, &"salve", at)["state"]
	full = L.unload(full, db, "B")["state"]
	var m := L.fresh(ch("marcus"), 1, owned)
	var sw: Dictionary = L.swap_own(m, db, "A", 501)["state"]
	var started: Dictionary = L.enter_run(m)["state"]
	var pin := int((m["items"] as Array)[0]["uid"])
	var br := L.fresh(ch("brutus"), 1)
	var cases := [
		[L.WHY_NO_ROOM, "安德烈乌斯两只小包装满 8 件伤药，卸下 B 后 4 件挪进 A；再卸 A，A 里 4 件无处放", full, L.unload(full, db, "A")],
		[L.WHY_NO_SLOT, "卸下不存在的 D 位", br, L.unload(br, db, "D")],
		[L.WHY_NOT_OFF, "C 没卸下就放回", br, L.put_back(br, db, "C")],
		[L.WHY_NO_OWN, "换成包架上没有的 999 号", m, L.swap_own(m, db, "A", 999)],
		[L.WHY_OTHER_DEF, "马库斯 B（长条包）换自有皮革包", m, L.swap_own(m, db, "B", 501)],
		[L.WHY_NOT_LOAN, "A 已换成自有包，再换一次", sw, L.swap_own(sw, db, "A", 502)],
		[L.WHY_FIXED, "出发前挪军功牌", m, L.move_item(m, db, pin, Vector2i(1, 2))],
		[L.WHY_NOT_PREP, "入局后卸包", started, L.unload(started, db, "A")],
		[L.WHY_NO_ITEM, "挪不存在的物品", m, L.move_item(m, db, 12345, Vector2i(1, 2))],
		[L.WHY_CANT, "样例伤药放在没有包的 (0,0)", an, L.add_kit(an, db, &"salve", Vector2i(0, 0))],
		[L.WHY_OUT, "布鲁图斯 C 移到 (8,1)", br, L.move_bag(br, db, "C", Vector2i(8, 1))],
		[L.WHY_NOTHING, "新副本直接撤销", br, L.undo(br)],
	]
	var out: Array = []
	for c in cases:
		var r: Dictionary = c[3]
		var same := L.core_of(r["state"]) == L.core_of(c[2])
		if r["ok"] or String(r["why"]) != c[0] or not same:
			_bad += 1
		out.append([c[0], L.text(c[0]), L.text(c[0], "en"), c[1], "不变" if same else "有变"])
	return out


func step_rows(db: ItemDatabase) -> Array:
	var owned := [{"uid": 501, "id": &"bag_leather"}, {"uid": 502, "id": &"bag_long"}]
	var out: Array = []
	var m := L.fresh(ch("marcus"), 1, owned)
	var sw := L.swap_own(m, db, "A", 501)
	out.append(step_row("马库斯 A 换自有皮革包 501（同位同向，内容不动）", sw, db))
	var off := L.unload(sw["state"], db, "C")
	out.append(step_row("再卸下 C（空）", off, db))
	var back := L.restore(off["state"], db)
	out.append(step_row("恢复推荐：三只借包回位，501 回包架副本", back, db))
	out.append(step_row("撤销恢复", L.undo(back["state"]), db))
	var an := L.add_kit(L.fresh(ch("andreus"), 1), db, &"salve", Vector2i(5, 1))
	var un := L.unload(an["state"], db, "C")
	var mv: Dictionary = (un["note"]["moves"] as Array)[0] if un["ok"] else {}
	out.append(step_row("安德烈乌斯 C 里有伤药，卸下 C：伤药 %s → %s" % [cell(mv.get("from", Vector2i(-1, -1))),
		cell(mv.get("to", Vector2i(-1, -1)))], un, db))
	out.append(step_row("C 放回推荐位", L.put_back(un["state"], db, "C"), db))
	var sword := L.add_kit(L.fresh(ch("andreus"), 1), db, &"shortsword", Vector2i(0, 1))
	var across := L.unload(sword["state"], db, "A")
	var mv2: Dictionary = (across["note"]["moves"] as Array)[0] if across["ok"] else {}
	out.append(step_row("安德烈乌斯 A 里有竖放短剑，卸下 A：短剑横放到 %s，跨 B、C 两包" % cell(mv2.get("to", Vector2i(-1, -1))), across, db))
	out.append(step_row("布鲁图斯 C 移到 (6,3)", L.move_bag(L.fresh(ch("brutus"), 1), db, "C", Vector2i(6, 3)), db))
	for r in out:
		if r[1] != "可以":
			_bad += 1
	return out


static func step_row(label: String, r: Dictionary, db: ItemDatabase) -> Array:
	var s: Dictionary = r["state"]
	var rm := L.room(s, db)
	var c := L.carried(s)
	var loans := PackedStringArray()
	for e in c["loans"]:
		loans.append(String(e["loan"]))
	var owns := PackedStringArray()
	for e in c["owns"]:
		owns.append(str(e["uid"]))
	var left := PackedStringArray()
	for e in c["left"]:
		left.append(String(e["loan"]))
	return [label, "可以" if r["ok"] else "不行：" + L.text(String(r["why"])), "%d / %d" % [rm["raw"], rm["free"]],
		" ".join(loans), " ".join(owns) if not owns.is_empty() else "—", " ".join(left) if not left.is_empty() else "—"]

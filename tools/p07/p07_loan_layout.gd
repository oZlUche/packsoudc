## P07-L2-18 loan bags on a copy of the preparation board (nothing is saved, no preset, warehouse, rack or expedition
## is read or written):
##     godot --headless --path . --script res://tools/p07/p07_loan_layout.gd -- --table
##                                                             <- A1's tables for L1-19 (markdown) on stdout
##     godot --headless --path . --script res://tools/p07/p07_loan_layout.gd -- --a2
##                                                             <- A2's tables: five sample routes, each step, where
##                                                                everything went and the differences
##     godot --headless --path . --script res://tools/p07/p07_loan_layout.gd -- --replay [--lang=zh|en]
##                                                             <- auto replay through the window, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_loan_layout.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                             <- same replay, one screenshot per step
##     godot --path . --script res://tools/p07/p07_loan_layout.gd  <- the practice window by hand
## Exit 0 = the tables were written, every planned layout passed the hand check and the real board, every sample
## refusal gave its reason and left the copy as it was, every route step ended as expected with empty differences, and
## the item uid counter, the global random stream and every file under user:// (logs and caches left out) are as
## before.
extends CliTool

const L := preload("res://core/run/faith/p07_loan_layout.gd")
const T := preload("res://core/run/faith/p07_loan_layout_trip.gd")
const PR := preload("res://core/run/faith/p07_loan_layout_practice.gd")
const W := preload("res://ui/game/p07_loan_layout_window.gd")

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
	if not opts.has("table") and not opts.has("a2"):
		_window(opts)
		return
	var files := user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	var db := ItemDatabase.new()
	db.load_dir()
	print(table(db) if opts.has("table") else table_a2(db))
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


#region A2
const ROUTE_NOTE := {
	"marcus_new": "新存档首趟：开关准备页不借出；出发记一次；挪军功牌、路上拾物、跨图、存档读回都不增发；撤离先结算内容再收空借包；再结算与读回旧档被拒；下一趟重新借三只。",
	"marcus_old": "老存档：包架上已有首赠皮革包。A 位换成它（同种包）；出发后 A 是自有包，按原规则可以出售（模拟），B 借包拒绝出售；撤离时首赠回包架，两只借包收回。",
	"andreus_defeat": "老存档：带三件样例物品出发；借包拒绝出售、拆解、托付、保护；物品可以照常处理（模拟）；托付一件送回、保护一件；装着东西的 A 不能丢、空的 C 留在地图上；战败后受保护的那件回仓库、其余遗失，借包照常收回，C 不补发。",
	"brutus_prep": "新存档，包架上有一只自购皮革包。准备页里卸 C 再放回、卸 B、恢复推荐、撤销、关闭放弃，再打开重新借；B 换成自购皮革包（同种包）后出发，B 按原规则可以出售（模拟）；撤离时自购包回包架、两只借包收回、出发时卸下的借包当场归还；下一趟重新借三只。",
	"brutus_legacy": "接入前已在进行的旧远征：没有借包，首赠包照旧，撤离后回包架；之后的第一趟照常借三只。",
}


static func _route_steps(id: String, db: ItemDatabase) -> Array:
	var p := PR.open(id, db)
	var out: Array = []
	var i := 0
	while p.next_id() != "":
		var act := p.next_id()
		var label := p.label_of(act, "zh")
		var label_en := p.label_of(act, "en")
		var r := p.step_next()
		var d := p.diff_now()
		out.append({"i": i, "id": act, "label": label, "label_en": label_en, "ok": bool(r["ok"]), "why": String(r["why"]),
			"issues": (p.acc["issues"] as Array).size(), "phase": T.phase(p.acc), "settle": p.settle_rows.duplicate(true),
			"settled_now": (r["note"] as Dictionary).has("rows") and bool(r["ok"]), "diff": d, "practice": p,
			"lines_en": p.lines("en")})
		i += 1
	return out


func table_a2(db: ItemDatabase) -> String:
	var out := PackedStringArray()
	out.append("# P07-L2-18 每趟借包 · A2 表（五条样例路线）")
	out.append("")
	out.append("每条路线在一份独立的账号副本上走完（`P07LoanLayoutPractice` → `P07LoanLayoutTrip`）。仓库、包架、图鉴、托付与遗失包都是副本或模拟，标「模拟」；借包回收与留图不补发是本卡自己的规则。")
	out.append("")
	out.append("## 总览")
	out.append("|路线|步数|按预期拒绝|借出记录（结束时）|结算次数|每次结算的去向差集|")
	out.append("|---|---:|---|---:|---:|---|")
	var all := {}
	for id in PR.ROUTE_ORDER:
		var steps := _route_steps(id, db)
		all[id] = steps
		var want: Dictionary = PR.REFUSE[id]
		var refusals := PackedStringArray()
		var settles := 0
		var diffs := PackedStringArray()
		for st in steps:
			var wanted := String(want.get(int(st["i"]), ""))
			var got := "" if bool(st["ok"]) else String(st["why"])
			if wanted != got:
				_bad += 1
			if got != "":
				refusals.append("%d %s" % [int(st["i"]) + 1, got])
			if bool(st["settled_now"]):
				settles += 1
				var empty := T.diff_empty(st["diff"])
				if not empty:
					_bad += 1
				diffs.append("全空" if empty else "有差：" + str(st["diff"]))
		var p: P07LoanLayoutPractice = (steps.back() as Dictionary)["practice"]
		out.append("|%s|%d|%s|%d|%d|%s|" % [PR.tx(id, "zh"), steps.size(), "、".join(refusals) if not refusals.is_empty() else "—",
			(p.acc["issues"] as Array).size(), settles, "、".join(diffs) if not diffs.is_empty() else "—"])
	for id in PR.ROUTE_ORDER:
		var steps: Array = all[id]
		out.append("")
		out.append("## %s" % PR.tx(id, "zh"))
		out.append(String(ROUTE_NOTE[id]))
		out.append("")
		out.append("|#|步骤|英文|结果|阶段|借出记录|")
		out.append("|---:|---|---|---|---|---:|")
		for st in steps:
			var res := "做到" if bool(st["ok"]) else "拒绝：" + PR.why_text(String(st["why"]), "zh")
			out.append("|%d|%s|%s|%s|%s|%d|" % [int(st["i"]) + 1, st["label"], st["label_en"], res,
				String(st["phase"]) if String(st["phase"]) != "" else "—", int(st["issues"])])
			if String(st["label_en"]).contains("%") or String(st["label_en"]) == String(st["id"]):
				_bad += 1
			for line in st["lines_en"]:
				if String(line).contains("%s") or String(line).contains("%d"):
					_bad += 1
		for st in steps:
			if not bool(st["settled_now"]):
				continue
			out.append("")
			out.append("第 %d 步结算（%s）：" % [int(st["i"]) + 1, st["label"]])
			out.append("")
			out.append("|编号|物品|类别|来源|结算前位置|去向|模拟|")
			out.append("|---:|---|---|---|---|---|---|")
			for r in st["settle"]:
				var was := String(r["was"])
				out.append("|%d|%s|%s|%s|%s|%s|%s|" % [int(r["uid"]), name_of(db, StringName(r["id"]), "zh"),
					T.text("loan_k" if String(r["kind"]) == T.K_LOAN else String(r["kind"])), T.text(String(r["src"])) if not String(r["src"]).contains(":") else String(r["src"]),
					"自带底板" if was == "" else ("地图上" if was == "map" else ("出发时卸下" if was == "off" else was)),
					T.text(String(r["to"])), "是" if bool(r["sim"]) else "—"])
			var d: Dictionary = st["diff"]
			var keys := PackedStringArray()
			for k in d:
				keys.append("%s %d" % [k, (d[k] as Array).size()])
			out.append("")
			out.append("去向差集（每类件数）：" + " · ".join(keys))
	out.append("")
	out.append("差集各类：lent_not_back 借出未回、back_not_lent 回收未借、loan_kept 借包进了仓库 / 包架 / 图鉴 / 托付 / 遗失包、own_taken 自有包或物品被当借包收走、issued_twice 同趟借出两次、back_twice 同一借包回收两次、rows_off 结算去向与规则推算不符。")
	return "\n".join(out)
#endregion


#region window and replay
var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _w: P07LoanLayoutWindow = null
var _opened := false
var _host: Control = null
var _uid0 := 0
var _frames := 0
var _i := 0
var _rand0 := 0
var _files0 := {}
## [label, what]: route:<id> / step / restart / close_window
var _plan: Array = []


func _window(opts: Dictionary) -> void:
	_shot = String(opts.get("shot", ""))
	_replay = opts.has("replay") or _shot != ""
	_lang = String(opts.get("lang", "zh"))
	UiText.lang = _lang
	var tier := OS.get_environment("PACKSDC_TEXT_SIZE")
	if tier != "":
		_tier = tier
		UiTheme.pinned_text_size = StringName(tier)
		UiTheme.set_text_size(StringName(tier))
	UiTheme.install()
	root.size = Vector2i(1600, 900)
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)
	for id in PR.ROUTE_ORDER:
		_plan.append(["%s_route" % id, "route:" + id])
		var acts: Array = PR.ROUTES[id]["acts"]
		for k in acts.size():
			_plan.append(["%s_%02d_%s" % [id, k + 1, String(acts[k]).replace(":", "_")], "step"])
	_plan.append(["restart", "restart"])
	_plan.append(["close_window", "close_window"])


func _open() -> void:
	_uid0 = ItemInstance._next_uid
	_files0 = user_files()
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_w = P07LoanLayoutWindow.open(_host)
	if not _replay:
		_w.tree_exited.connect(func(): finish(0))


## Click sounds off / back on (they draw from the global random stream)
func _mute(quiet: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not quiet)


func tick(_delta: float) -> bool:
	if _host == null:
		return false
	if not _opened:
		_opened = true
		_open()
		return false
	if not _replay:
		return false
	_frames += 1
	var gap := 10 if _shot != "" else 2
	if _frames % gap == 1:
		if _i >= _plan.size():
			_end()
			return true
		_do(_i)
		if _shot == "" or String(_plan[_i][1]) == "close_window":
			_i += 1
	elif _shot != "" and _frames % gap == 8 and _i < _plan.size():
		var path := "%s/p07_l218_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, String(_plan[_i][0])]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _end() -> void:
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before, nothing written or added)" % _files0.size(), user_files() == _files0)
	_mute(false)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", _plan.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


func _do(i: int) -> void:
	var w := _w
	var step := String(_plan[i][0])
	var what := String(_plan[i][1])
	print("%02d %s" % [i + 1, step])
	if what == "close_window":
		w.close_window()
		_expect("closed", w.is_closed())
		return
	var lg := W.lang()
	var p := w.practice
	var at := p.at
	var nid := p.next_id()
	var issues0 := (p.acc["issues"] as Array).size()
	var acc0: Dictionary = p.acc.duplicate(true)
	if what.begins_with("route:"):
		(w.route_keys[what.trim_prefix("route:")] as Button).pressed.emit()
		_expect("the route is chosen and starts at its first step", w.practice.route == what.trim_prefix("route:") and w.practice.at == 0)
	elif what == "restart":
		w.restart_key.pressed.emit()
		_expect("start over: first step, no trip", w.practice.at == 0 and T.phase(w.practice.acc) == "")
	else:
		var b: Variant = w.act_keys.get(nid, null)
		_expect("the next step's key is shown and pressable", b != null and is_instance_valid(b) and not (b as Button).disabled)
		if b != null and is_instance_valid(b):
			(b as Button).pressed.emit()
		p = w.practice
		var want := String((PR.REFUSE[p.route] as Dictionary).get(at, ""))
		var got := "" if bool(p.last["ok"]) else String(p.last["why"])
		_expect("step %d %s: %s" % [at + 1, nid, "done" if want == "" else "refused " + want], got == want and p.at == at + 1)
		if want != "":
			_expect("a refusal changes nothing", p.acc == acc0)
			var hl := w.hist_lines()
			_expect("the history gives the reason", not hl.is_empty() and String(hl.back()).contains(PR.why_text(want, lg)))
		var issues := (p.acc["issues"] as Array).size()
		if nid == "depart":
			_expect("setting out writes one lending record", issues == issues0 + 1)
		else:
			_expect("no lending record besides setting out (%d)" % issues, issues == issues0)
		if nid in ["extract", "defeat"]:
			_expect("settled: differences empty", W.lang() != "" and w.report_text().contains(PR.tx("diff_ok", lg)))
	p = w.practice
	var rt := w.report_text()
	var shown := true
	for line in p.lines(lg):
		shown = shown and rt.contains(String(line))
	for line in p.settle_lines(lg):
		shown = shown and rt.contains(String(line))
	_expect("the report shows the trip's lines", shown)
	_expect("the board copy is drawn while preparing or under way", (w.grid != null) == (T.phase(p.acc) in [T.PREP, T.RUN]))
	_expect("keys: %d" % w.keys().size(), not w.list_text().is_empty())
#endregion

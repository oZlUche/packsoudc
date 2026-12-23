## P07-L2-19 A2 Marcus' Guard on an equipment copy ([P07MarcusGuardBoard], [P07MarcusGuardPractice]): the 17 lent cells
## rearranged as in #1636 hold four 2x2 round shields with one bottom-left cell left, every piece on a real board;
## the copy compiles through the real compiler and combat unit, and with the guard off it gives exactly today's block
## and source; four round shields give Marcus 11 and anyone else 5 whether square or apart, touching the phalera or
## not; moving shields in and out, a new main shield, switching character, independent sources, the deduced aegis,
## a failing main shield with a second taking over, same-name pieces, cancel and reopen all show the value the card
## asks for; refused steps leave the copy as it was; every route replays the same; nothing touches the global random
## stream, the uid counter or user://.
extends RefCounted

const G := preload("res://core/run/faith/p07_marcus_guard.gd")
const B := preload("res://core/run/faith/p07_marcus_guard_board.gd")
const PR := preload("res://core/run/faith/p07_marcus_guard_practice.gd")

const ONE := 10_000
const R := &"round_shield"

static var _db: ItemDatabase = null


static func _items() -> ItemDatabase:
	if _db == null:
		_db = ItemDatabase.new()
		_db.load_dir()
	return _db


static func _four(layout: String = B.LOAN) -> Dictionary:
	var spots: Array = B.LAYOUTS[layout]["four"]
	return B.fresh("marcus", layout, spots.map(func(c): return [R, c]))


static func _pts(v: float) -> int:
	return StatMath.from_float(v)


static func run_layout(t: TestCase) -> void:
	t.begin("P07-L2-19 A2 · 17 格重排：皮革包居中、长条包一竖一横、军功牌在左侧自带格，四面圆盾占 16 格，只剩左下一格")
	var db := _items()
	var s := _four()
	var real := B.board_of(s, db)
	t.eq(real["bad"], [], "三只借包、军功牌和四面圆盾都能真的放上棋盘")
	var cells := 0
	for e in s["bags"]:
		cells += db.get_def(StringName(e["id"])).cells_rotated(int(e["rot"])).size()
	t.eq(cells, 17, "借包共 17 格")
	t.eq((B.board_of(s, db)["board"] as GridInventory).items().size(), 8, "棋盘上 3 包 + 军功牌 + 4 盾")
	var rows := B.diagram(s, db)
	t.eq([rows[1].substr(0, 5), rows[2].substr(0, 5), rows[3].substr(0, 5), rows[4].substr(0, 5)],
		[".1122", "M1122", ".3344", "c3344"], "与 #1636 的示意图同形：左下只剩一格（c）")
	t.eq(B.adjacent(s, db), [int(s["shields"][0]["uid"])], "只有圆盾 1 贴着军功牌")
	var sc := _four(B.SCATTER)
	t.eq(B.board_of(sc, db)["bad"], [], "散放用的构造棋盘也是合法摆放")
	var touching := 0
	var on := B.on_board(sc)
	for a in on:
		for b in on:
			if int(a["uid"]) < int(b["uid"]):
				var ca: Array = db.get_def(R).cells_rotated(0).map(func(c): return (a["at"] as Vector2i) + c)
				for c in db.get_def(R).cells_rotated(0):
					var cb: Vector2i = (b["at"] as Vector2i) + c
					for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
						if ca.has(cb + d):
							touching += 1
	t.eq(touching, 0, "散放时任意两面盾都不相邻")


static func run_square_vs_apart(t: TestCase) -> void:
	t.begin("P07-L2-19 A2 · 四面圆盾：方阵与散放、贴牌与不贴牌，马库斯都是 5 + 3 × 2 = 11，其他角色 5；关闭协防与今天的格挡完全相同")
	var db := _items()
	for layout in [B.LOAN, B.SCATTER]:
		var s := _four(layout)
		var look := B.look(s, db)
		var g: Dictionary = look["guard"]
		t.eq([g["win"], g["win_from"], g["win_uid"], g["second_part"]], [_pts(11), G.WIN_GROUP, int(s["shields"][0]["uid"]), _pts(6)],
			"%s：马库斯 11，主盾圆盾 1" % layout)
		t.eq((g["seconds"] as Array).map(func(r): return int(r["part"])), [_pts(2), _pts(2), _pts(2)], "%s：副盾各 2" % layout)
		t.eq([look["off"]["win"], look["today"], look["same_today"], look["today_uid"]],
			[_pts(5), _pts(5), true, int(s["shields"][0]["uid"])], "%s：原规则 5，与真实战斗单位一致" % layout)
		for ch in ["andreus", "brutus"]:
			var r := B.switch_to(s, db, ch)
			t.eq([r["ok"], r["after"]["guard"]["win"]], [true, _pts(5)], "%s：换给%s是 5" % [layout, ch])
	var far := B.move_pin(_four(), db, Vector2i(7, 5))
	t.eq([far["ok"], far["after"]["adj"], far["after"]["guard"]["win"]], [true, [], _pts(11)], "军功牌挪远，没有盾贴牌，仍是 11")
	var lay := B.relayout(_four(B.SCATTER), db, B.LOAN)
	t.eq([lay["ok"], lay["before"]["guard"]["win"], lay["after"]["guard"]["win"]], [true, _pts(11), _pts(11)], "同四件从散放改成方阵：11 → 11")


static func run_steps(t: TestCase) -> void:
	t.begin("P07-L2-19 A2 · 副本步骤：移入、移出、挪动、换主盾、失效与恢复、独立来源、庇护推演；被拒的步骤副本不变")
	var db := _items()
	var s := B.fresh("marcus", B.LOAN, [[R, Vector2i(1, 1)], [R, null], [&"steel_round_shield", null], [&"kite_shield", null]])
	var r := B.put(s, db, 2, Vector2i(3, 1))
	t.eq([r["ok"], r["before"]["guard"]["win"], r["after"]["guard"]["win"]], [true, _pts(5), _pts(7)], "移入同名第二面：5 → 7")
	var s2: Dictionary = r["state"]
	var bad := B.put(s2, db, 3, Vector2i(1, 1))
	t.eq([bad["ok"], bad["why"], B.diff(bad["state"], s2)], [false, B.WHY_NO_ROOM, []], "压在别的盾上被拒，副本不变")
	t.eq(B.put(s2, db, 2)["why"], B.WHY_NOT_SPARE, "已在棋盘上的不能再移入")
	t.eq(B.take(s2, db, 3)["why"], B.WHY_NOT_ON, "备用盾不能移出")
	t.eq(B.put(s2, db, 9)["why"], B.WHY_NO_SHIELD, "没有这面盾")
	var steel := B.put(s2, db, 3, Vector2i(1, 3))
	var sg: Dictionary = steel["after"]["guard"]
	t.eq([steel["ok"], sg["win"], sg["main_id"]], [true, _pts(11), &"steel_round_shield"], "钢圆盾 7 顶上来当主盾：7 + (5 + 5) × 40% = 11")
	var auto := B.put(s2, db, 4)
	var kite := B.shield(auto["state"], 4)
	t.eq([auto["ok"], kite["at"], kite["rot"], auto["after"]["guard"]["win"]], [true, Vector2i(1, 3), 1, _pts(13)],
		"自动找位：鸢盾竖放不下，横放进下方六格；9 + (5 + 5) × 40% = 13")
	var back := B.take(steel["state"], db, 3)
	t.eq([back["after"]["guard"]["win"], B.diff(back["state"], s2)], [_pts(7), []], "移出钢圆盾回到 7，副本与之前逐项相同")
	var mv := B.move(s2, db, 2, Vector2i(1, 3))
	t.eq([mv["ok"], mv["after"]["guard"]["win"]], [true, _pts(7)], "挪动副盾不改变数值")
	t.eq(B.move(s2, db, 2, Vector2i(3, 1))["why"], B.WHY_SAME, "挪到原位 = 没有变化")
	var f := B.set_failed(s2, db, 1, true)
	t.eq([f["after"]["guard"]["win"], f["after"]["guard"]["main"], f["after"]["same_today"]],
		[_pts(5), int(s2["shields"][1]["uid"]), false], "主盾失效：同名第二面接替当主盾，只剩 5；真实单位不知道失效")
	t.eq(B.set_failed(f["state"], db, 1, true)["why"], B.WHY_FAILED, "重复失效被拒")
	var rs := B.set_failed(f["state"], db, 1, false)
	t.eq([rs["after"]["guard"]["win"], rs["after"]["guard"]["main"], B.diff(rs["state"], s2)], [_pts(7), int(s2["shields"][0]["uid"]), []],
		"恢复后主盾回到圆盾 1，副本与失效前相同")
	t.eq(B.set_failed(s2, db, 1, false)["why"], B.WHY_NOT_FAILED, "没失效的不能恢复")
	var inn := B.set_other(s2, db, "innate", 7.0)
	t.eq([inn["after"]["guard"]["win"], inn["after"]["guard"]["win_from"], inn["after"]["guard"]["other_kind"], inn["after"]["today_uid"]],
		[_pts(7), G.WIN_OTHER, G.SRC_INNATE, 0], "天生 7 对盾组 7：同值记天生（编号 0）")
	var fa := B.set_other(s2, db, "faith", 6.0)
	t.eq([fa["after"]["guard"]["win"], fa["after"]["off"]["win"], fa["after"]["off"]["other_kind"], fa["after"]["same_today"]],
		[_pts(7), _pts(6), G.SRC_FAITH, true], "信仰 6：马库斯盾组 7 胜出；原规则下信仰 6 胜出，与真实单位一致")
	var tp := B.set_other(s2, db, "temp", 8.0)
	t.eq([tp["after"]["guard"]["win"], tp["after"]["guard"]["other_kind"]], [_pts(8), G.SRC_TEMP], "临时 8 压过盾组 7")
	t.eq(B.set_other(s2, db, "temp", 0.0)["why"], B.WHY_SAME, "没有的来源去掉 = 没有变化")
	t.eq(B.set_other(s2, db, "luck", 3.0)["why"], B.WHY_BAD, "不认识的来源被拒")
	var ae := B.set_aegis(s2, db, 7.0)
	t.eq([ae["after"]["cut"]["use"], ae["after"]["cut"]["value"], ae["after"]["guard"]["win"]], ["block", _pts(7), _pts(7)],
		"庇护 7 对格挡 7：同值用格挡（推演），格挡本身不变")
	var ae2 := B.set_aegis(s2, db, 7.5)
	t.eq([ae2["after"]["cut"]["use"], ae2["after"]["cut"]["value"]], ["aegis", _pts(7.5)], "庇护 7.5 高于格挡 7：用庇护（推演）")
	t.eq(B.switch_to(s2, db, "marcus")["why"], B.WHY_SAME, "换给本人 = 没有变化")
	var two := B.fresh("marcus", B.LOAN, [[R, Vector2i(1, 1)], [R, Vector2i(3, 1)]])
	t.eq(B.relayout(two, db, B.SCATTER)["why"], B.WHY_FOUR, "不足四面盾不能改摆法")
	t.eq(B.move_pin(s2, db, Vector2i(1, 1))["why"], B.WHY_PIN, "军功牌不能压在盾上")


static func run_real_values(t: TestCase) -> void:
	t.begin("P07-L2-19 A2 · 真实盾牌定义编进战斗单位：反击小盾带小数、鸢盾当主盾、塔盾单独")
	var db := _items()
	var s := B.fresh("marcus", B.LOAN, [[R, Vector2i(1, 1)], [&"riposte_buckler", Vector2i(3, 1)]])
	var look := B.look(s, db)
	t.eq([look["guard"]["win"], look["off"]["win"], look["same_today"]], [_pts(6.6), _pts(5), true], "圆盾 5 + 反击小盾 4 → 6.6；原规则 5")
	var k := B.fresh("marcus", B.LOAN, [[&"kite_shield", Vector2i(1, 1)], [R, Vector2i(3, 1)], [R, Vector2i(3, 3)]])
	var kl := B.look(k, db)
	t.eq([kl["guard"]["win"], kl["guard"]["main_id"], kl["off"]["win"], kl["today_uid"]],
		[_pts(13), &"kite_shield", _pts(9), int(k["shields"][0]["uid"])], "鸢盾 9 + 两面圆盾 → 13；原规则 9，生效编号是鸢盾")


static func run_routes(t: TestCase) -> void:
	t.begin("P07-L2-19 A2 · 八条演练路线：开局值、每一步的格挡、故意被拒的步骤、庇护推演和贴牌对照")
	var db := _items()
	for id in PR.ROUTE_ORDER:
		var spec: Dictionary = PR.ROUTES[id]
		var steps := PR.walk(id, db)
		var wins: Array = []
		var refused := {}
		var cuts: Array = []
		for i in steps.size():
			var st: Dictionary = steps[i]
			wins.append(int(st["snap"]["win"]))
			cuts.append(int(st["snap"]["cut"]))
			if not bool(st["ok"]):
				refused[i - 1] = String(st["why"])
		var want: Array = [_pts(float(spec["start"]))]
		for v in spec["want"]:
			want.append(_pts(float(v)))
		t.eq(wins, want, "%s：每一步的格挡" % id)
		t.eq(refused, PR.REFUSE.get(id, {}), "%s：只有安排好的步骤被拒" % id)
		if spec.has("cut"):
			var wc: Array = (spec["cut"] as Array).map(func(v): return _pts(float(v)))
			t.eq(cuts.slice(1), wc, "%s：物理攻击按既有规则用格挡还是庇护（推演）" % id)
	var p := PR.open("pin", db)
	var adj: Array = []
	for _i in (PR.ROUTES["pin"]["acts"] as Array).size():
		p.step_next()
		adj.append(B.adjacent(p.state, db).map(func(uid): return int(uid) - B.UID0 - 100))
	t.eq(adj, PR.ROUTES["pin"]["adj"], "贴牌对照：挪远无人贴牌、压盾被拒、挪进左下空格贴着圆盾 3、挪回贴着圆盾 1")
	var c := PR.open("cancel_reopen", db)
	var first := B.copy(c.state)
	for _i in 3:
		c.step_next()
	t.eq(B.diff(c.state, first), [], "取消后与打开时逐项相同")
	c.step_next()
	c.step_next()
	t.eq([B.diff(c.state, first), c.last_lines("zh").back()], [[], PR.tx("opened", "zh")], "关闭后重开也与打开时相同")


static func run_replay(t: TestCase) -> void:
	t.begin("P07-L2-19 A2 · 每条路线重走一遍，每一步的值、来源、中英文行和棋盘都相同")
	var db := _items()
	for id in PR.ROUTE_ORDER:
		var a := PR.walk(id, db)
		var b := PR.walk(id, db)
		var bad := 0
		for i in a.size():
			if str(a[i]) != str(b[i]):
				bad += 1
		t.eq([a.size(), bad], [(PR.ROUTES[id]["acts"] as Array).size() + 1, 0], "%s：重放 0 处不同" % id)


static func run_texts(t: TestCase) -> void:
	t.begin("P07-L2-19 A2 · 中英文行齐全；其他来源胜出时说明为何加盾不涨；失效与庇护都标推演")
	var db := _items()
	var p := PR.open("other_wins", db)
	p.step_next()
	var zh: Array = p.lines("zh") + p.last_lines("zh")
	var en: Array = p.lines("en") + p.last_lines("en")
	t.eq(["\n".join(zh).contains("当前由其他来源提供格挡"), "\n".join(zh).contains("加盾没涨"),
		"\n".join(en).contains("another source")], [true, true, true], "天生 14 压过盾组 13：说明没涨的原因")
	var a := PR.open("aegis", db)
	a.step_next()
	t.eq("\n".join(a.lines("zh")).contains("推演（未接真实受击）"), true, "庇护行标推演")
	var f := PR.open("fail_restore", db)
	f.step_next()
	t.eq("\n".join(f.lines("zh")).contains("已失效（推演）"), true, "失效标推演")
	for id in PR.ROUTE_ORDER:
		var q := PR.open(id, db)
		while q.next_id() != "":
			for row in q.buttons("en") + q.buttons("zh"):
				t.check(String(row["label"]) != String(row["id"]) and String(row["label"]) != "", "%s：%s 有名字" % [id, row["id"]])
				if String(row["why"]) != "":
					t.check(PR.why_text(String(row["why"]), "en") != String(row["why"]), "%s：%s 的原因有英文" % [id, row["why"]])
			q.step_next()


static func _user_files(dir := "user://") -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		var path := dir.path_join(f)
		out[path] = FileAccess.get_md5(path)
	for sub in d.get_directories():
		if not sub in ["logs", "shader_cache", "vulkan", "objectdb_snapshots"] and not sub.begins_with("."):
			out.merge(_user_files(dir.path_join(sub)))
	return out


static func run_clean(t: TestCase) -> void:
	t.begin("P07-L2-19 A2 · 演练不取全局随机、不动物品编号、不写 user://")
	var db := _items()
	var files := _user_files()
	var uid0 := ItemInstance._next_uid
	seed(20261219)
	var want := randi()
	seed(20261219)
	for id in PR.ROUTE_ORDER:
		PR.walk(id, db)
	t.eq([randi() == want, ItemInstance._next_uid == uid0, _user_files() == files], [true, true, true], "随机流、编号、user:// 都没动")

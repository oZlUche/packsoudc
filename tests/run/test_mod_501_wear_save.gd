## MOD-501：背包免损概率与战后实际扣次（独立重放 _save_roll → 真实 battle_finished 前后余次、worn 次数与清单）
extends RefCounted

const W := preload("res://core/run/mod_501/mod501_wear_save.gd")
const CS := preload("res://tests/run/test_character_skills.gd")


static func _put(board: GridInventory, inst: ItemInstance, at: Vector2i) -> ItemInstance:
	board.place(inst, at, 0)
	return inst


static func _crystal(db: ItemDatabase) -> ItemInstance:
	return ItemInstance.create(db.get_def(&"fire_crystal"), 0)


## 一局 + 8×8 背包棋盘（只能放进包里）：四个刻符布袋各两颗火晶石；小包一颗；符文囊一颗
static func setup(p_seed: int = 0) -> Dictionary:
	var c := CS._content()
	var s := CS._start(c, null)
	if s == null:
		return {}
	if p_seed > 0:
		s.run_seed = p_seed
	var db: ItemDatabase = c.items
	var board := GridInventory.new(Vector2i(8, 8), 1, true)
	var etched: Array = []
	for at in [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 2), Vector2i(2, 2)]:
		_put(board, W.bag_with(db, &"etched_rune_bag"), at)
	for y in 4:
		for x in [0, 2]:
			etched.append(_put(board, _crystal(db), Vector2i(x, y)).uid)
	_put(board, W.bag_with(db, &"bag_small"), Vector2i(4, 0))
	var small := _put(board, _crystal(db), Vector2i(4, 0)).uid
	_put(board, W.bag_with(db, &"rune_pouch"), Vector2i(6, 0))
	var pouch := _put(board, _crystal(db), Vector2i(6, 0)).uid
	s.board = board
	return {"s": s, "db": db, "node": CS._battle_node(s), "etched": etched, "small": small, "pouch": pouch}


static func _all(e: Dictionary) -> Array:
	var out: Array = (e["etched"] as Array).duplicate()
	out.append_array([e["small"], e["pouch"]])
	return out


static func _whys(res: Dictionary) -> Array:
	var out: Array = []
	for r in res["rows"]:
		out.append(String(r["why"]))
	return out


static func run_replay(t: TestCase) -> void:
	t.begin("MOD-501 · 独立重放：刻符布袋按掷骰免 / 扣，小包扣，符文囊免；余次、worn 一次、清单都对；随机流不动")
	var e := setup()
	if e.is_empty():
		t.check(false, "开不了局")
		return
	var s: RunState = e["s"]
	var res := W.check(s, e["node"], _all(e), _all(e))
	t.eq(res["diffs"], [] as Array[String], "对上")
	var whys := _whys(res)
	t.check(whys.count("saved") > 0 and whys.count("spent") > 0, "有免有扣（%s）" % str(whys))
	t.eq([whys[8], whys[9]], ["spent", "free"], "小包扣、符文囊免")
	t.eq(res["emits"], 1, "worn 通知一次")
	var wm := WearModule.of(s)
	var last := {"node": (e["node"] as MapNode).id}
	for r in res["rows"]:
		if float(r["roll"]) >= 0.0:
			t.eq(wm._save_roll(last, int(r["uid"])), float(r["roll"]), "uid %d 的一掷与宿主相同" % r["uid"])


static func run_same_seed(t: TestCase) -> void:
	t.begin("MOD-501 · 同种同件重放：同一局同一场再掷一次结果相同；两局同种同节点同步数、按位置对应的判定一致")
	var a := setup(777)
	var b := setup(777)
	if a.is_empty() or b.is_empty():
		t.check(false, "开不了局")
		return
	var sa: RunState = a["s"]
	var node: MapNode = a["node"]
	for uid in a["etched"]:
		var r1 := W.roll(sa.run_seed, node.id, W.steps_of(sa), int(uid))
		t.eq(W.roll(sa.run_seed, node.id, W.steps_of(sa), int(uid)), r1, "uid %d 同参数同结果" % uid)
	var ra := W.check(sa, node, _all(a), _all(a))
	var rb := W.check(b["s"], b["node"], _all(b), _all(b))
	t.eq([ra["diffs"], rb["diffs"]], [[] as Array[String], [] as Array[String]], "两局都对上")
	t.eq(b["etched"], a["etched"], "开局重排实例号：两局同位置同 uid")
	t.eq(_whys(rb), _whys(ra), "两局判定逐件相同")
	t.eq(W.roll(777, node.id, W.steps_of(sa), int(a["etched"][0])), W.roll(777, node.id, W.steps_of(sa), int(a["etched"][0])), "同种同节点同步数同 uid 结果固定")


static func run_steps_and_uid(t: TestCase) -> void:
	t.begin("MOD-501 · 改步数或 UID：一掷随之改变；改步数后再打一场仍对上")
	var e := setup()
	if e.is_empty():
		t.check(false, "开不了局")
		return
	var s: RunState = e["s"]
	var node: MapNode = e["node"]
	var uid := int(e["etched"][0])
	var base := W.roll(s.run_seed, node.id, W.steps_of(s), uid)
	t.check(W.roll(s.run_seed, node.id, W.steps_of(s), uid + 1) != base, "uid + 1：不同")
	t.check(W.roll(s.run_seed, node.id, W.steps_of(s) + 1, uid) != base, "步数 + 1：不同")
	t.check(W.roll(s.run_seed, str(node.id) + "x", W.steps_of(s), uid) != base, "节点不同：不同")
	t.check(W.roll(s.run_seed + 1, node.id, W.steps_of(s), uid) != base, "局种 + 1：不同")
	var first := W.check(s, node, _all(e), _all(e))
	s.travel.clock.total += 3
	var second := W.check(s, node, _all(e), _all(e))
	t.eq([first["diffs"], second["diffs"]], [[] as Array[String], [] as Array[String]], "两场都对上")
	t.check(_whys(first) != _whys(second) or first["rows"][0]["roll"] != second["rows"][0]["roll"], "步数变了：掷骰变了")


## 一个包 + 一颗晶石，换包不换晶石（uid 不变、一掷不变）
static func _swap_bag(s: RunState, _db: ItemDatabase, crystal: ItemInstance, bag: ItemInstance) -> void:
	var board := s.board
	board.remove(crystal.uid)
	var uids: Array[int] = []
	for inst in board.items():
		uids.append((inst as ItemInstance).uid)
	for u in uids:
		board.remove(u)
	board.place(bag, Vector2i(0, 0), 0)
	board.place(crystal, Vector2i(0, 0), 0)


static func run_threshold(t: TestCase) -> void:
	t.begin("MOD-501 · 阈值相等两侧：概率 = 掷骰值 → 扣；概率略大于掷骰值 → 免；必免 1.0 / 0 概率 / 全免包")
	var e := setup()
	if e.is_empty():
		t.check(false, "开不了局")
		return
	var s: RunState = e["s"]
	var db: ItemDatabase = e["db"]
	var node: MapNode = e["node"]
	s.board = GridInventory.new(Vector2i(8, 8), 1, true)     # 空盘：只放一个包一颗晶石
	var crystal := ItemInstance.create(db.get_def(&"fire_crystal"), 0)
	_swap_bag(s, db, crystal, W.bag_with(db, &"etched_rune_bag"))
	t.check(s.board.get_item(crystal.uid) == crystal, "晶石按自己的 uid 在盘上")
	var r := W.roll(s.run_seed, node.id, W.steps_of(s), crystal.uid)
	var cases := [["概率 = 掷骰", r, null, "spent"], ["概率 = 掷骰 + 1e-9", r + 1e-9, null, "saved"], ["概率 = 掷骰 − 1e-9", r - 1e-9, null, "spent"],
		["必免 1.0", 1.0, null, "saved"], ["概率 0", 0.0, null, "spent"], ["全免包（概率 0）", 0.0, true, "free"]]
	for c in cases:
		_swap_bag(s, db, crystal, W.bag_with(db, &"etched_rune_bag", c[1], c[2]))
		t.check(s.board.has_item(crystal.uid) and s.board.bag_of(crystal.uid) != GridInventory.EMPTY_UID, "%s：晶石在包里" % c[0])
		var res := W.check(s, node, [crystal.uid], [crystal.uid])
		t.eq([res["diffs"], _whys(res)], [[] as Array[String], [c[3]]], "%s（掷 %.6f）" % [c[0], r])
	t.eq(db.get_def(&"etched_rune_bag").bag_wear_save_chance, 0.5, "共用定义没被改")


static func run_list_and_gone(t: TestCase) -> void:
	t.begin("MOD-501 · 不在供给名单：不掷不扣；战后已离盘：名单里有也不扣；名单全空：不通知")
	var e := setup()
	if e.is_empty():
		t.check(false, "开不了局")
		return
	var s: RunState = e["s"]
	var node: MapNode = e["node"]
	var fed: Array = [e["etched"][0], e["etched"][1], e["small"]]
	var gone := int(e["etched"][1])
	s.board.remove(gone)
	var res := W.check(s, node, fed, _all(e))
	t.eq(res["diffs"], [] as Array[String], "对上")
	var whys := _whys(res)
	t.eq([whys[1], whys[2], whys[8]], ["gone", "not_fed", "spent"], "离盘 / 不在名单 / 小包扣")
	t.eq(whys.count("not_fed"), 7, "不在名单的 7 件")
	t.check(not (res["list"] as Dictionary).has(gone), "清单里没有离盘的")
	var empty := W.check(s, node, [], _all(e))
	t.eq([empty["diffs"], empty["emits"]], [[] as Array[String], 0], "名单空：不扣、不通知")


static func run_paused_off_smite(t: TestCase) -> void:
	t.begin("MOD-501 · 暂停、关闭磨损、秒杀：都不扣、不通知、不掷")
	for mode in ["paused", "off", "smite"]:
		var e := setup()
		if e.is_empty():
			t.check(false, "开不了局")
			return
		var s: RunState = e["s"]
		if mode == "paused":
			WearModule.of(s).paused = true
		elif mode == "off":
			s.mod08 = Mod08ItemKeys.snapshot({Mod08ItemKeys.WEAR: false})
		var res := W.check(s, e["node"], _all(e), _all(e), mode == "smite")
		t.eq([res["diffs"], res["emits"]], [[] as Array[String], 0], mode + "：对上、不通知")
		var whys := _whys(res)
		t.eq(whys.count(mode), whys.size(), mode + "：每件都判 " + mode)

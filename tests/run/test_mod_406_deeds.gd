## MOD-406：战斗账出手种类与战斗类型的独立重建，对照 DistinctItemsFiredDeed / BattleDeed（真实战斗与构造载荷分开）
extends RefCounted

const X := preload("res://core/run/mod_406/mod406_deeds.gd")


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _ev(name: StringName, side: int, payload: Dictionary, time: int = 0) -> BattleEvent:
	return BattleEvent.make(name, time, side, payload)


static func _distinct(tag: StringName = &"", amount: int = 10, cap: int = 0) -> DistinctItemsFiredDeed:
	var d := DistinctItemsFiredDeed.new()
	d.tag = tag
	d.amount = amount
	d.cap = cap
	return d


static func _battle(won_only: bool = false, by_type: Dictionary = {}, amount: int = 3) -> BattleDeed:
	var d := BattleDeed.new()
	d.won_only = won_only
	d.by_type = by_type
	d.amount = amount
	return d


## 一块板：给的定义按顺序放成一行（每件放在下一列起），uid 从 base 起
static func _board(defs: Array, base: int = 900) -> GridInventory:
	var b := GridInventory.new(Vector2i(24, 6), 1, false)
	var x := 0
	for i in defs.size():
		var it := ItemInstance.create(defs[i])
		it.uid = base + i
		b.place(it, Vector2i(x, 0))
		x += (defs[i] as ItemDef).shape.size_rotated(0).x
	return b


static func _fires(uids: Array) -> BattleResult:
	var r := BattleResult.new()
	var evs: Array[BattleEvent] = []
	for u in uids:
		evs.append(_ev(BattleEvent.ITEM_FIRED, 0, {"uid": u}))
	r.log = evs
	return r


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细，原战斗账照出；未知键留；存读回")
	var r := _fires([])
	t.eq(String(X.look(r, null, true, "battle", [])["why"]), "", "缺省开")
	var off := X.look(r, null, true, "battle", [], {"faith.battle_deed_detail": false})
	t.check(off["why"] == "off" and off["summary"]["node_type"] == "battle" and not off.has("gains"), "关：原账照出")
	t.eq(String(X.look(r, null, true, "battle", [], {"faith.battle_deed_detail": 2})["why"]), "invalid", "非布尔")
	var c := Mod406Config.from({"faith.battle_deed_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod406Run.restore(JSON.parse_string(JSON.stringify(Mod406Run.save(c)))).why(), "off", "存读回")


static func run_kinds(t: TestCase) -> void:
	t.begin("构造载荷：同种多实例算一种、零次不算、超上限钳住、缺标签被标签筛掉、不在板上的出手没有 id")
	var db := _db()
	var bow: ItemDef = db.get_def(&"longbow")
	var dag: ItemDef = null
	for id in db.ids():
		var d: ItemDef = db.get_def(id)
		if d.tags.has(&"weapon") and d.id != &"longbow" and d.shape.size_rotated(0).x <= 3:
			dag = d
			break
	var board := _board([bow, bow, dag])
	var r := _fires([900, 901, 901, 902, 777])
	var deeds := [_distinct(), _distinct(&"weapon", 10, 15), _distinct(&"mod406_none"), _battle()]
	var c := X.compare(r, board, true, "battle", deeds)
	t.check(bool(c["same"]), "独立与原一致：%s" % str(c["gains"]))
	t.eq((c["mine"]["ids"] as Dictionary).get(String(bow.id)), 2, "长弓两件、两个 uid 各一行")
	t.eq(int(c["gains"][0]["host"]), 20, "不限标签：长弓 + %s 两种 = 20（两把长弓算一种）" % dag.id)
	t.eq(int(c["gains"][1]["host"]), 15, "带 weapon、上限 15：20 → 15")
	t.eq(int(c["gains"][2]["host"]), 0, "要求不存在的标签：0")
	var miss: Array = (c["mine"]["rows"] as Array).filter(func(x): return not bool(x["on_board"]))
	t.check(miss.size() == 1 and miss[0]["id"] == "" and int(miss[0]["uid"]) == 777, "uid 777 不在板上：没有 id，不算一种")
	var zero := _distinct().gain(&"battle", {"fired_items": [{"id": "a", "tags": [], "count": 0}, {"id": "b", "tags": [], "count": 1}]})
	t.eq(zero, 10, "零次的那行不算")
	t.eq(_distinct().gain(&"travel", c["host"]), 0, "非战斗事件：0")
	t.eq(_battle().gain(&"travel", c["host"]), 0, "战斗行为对非战斗事件：0")


static func run_names(t: TestCase) -> void:
	t.begin("同名不同 ID：按定义 id 去重，名字一样的两种也算两种（说明写的是「不同名字」）")
	var db := _db()
	var bow: ItemDef = db.get_def(&"longbow")
	var twin := bow.duplicate() as ItemDef
	twin.id = &"mod406_longbow_twin"
	t.eq(Names.of(twin), Names.of(bow), "两件显示名一样：%s" % Names.of(bow))
	var board := _board([bow, twin])
	var c := X.compare(_fires([900, 901]), board, true, "battle", [_distinct()])
	t.check(bool(c["same"]) and int(c["gains"][0]["host"]) == 20, "同名两种：20（按名字去重应是 10）")
	var sun: ItemDef = db.get_def(StringName(String(bow.id) + "_sun"))
	if sun != null:
		t.check(Names.of(sun) != Names.of(bow), "赐福版名字不同：%s / %s" % [Names.of(bow), Names.of(sun)])
	else:
		t.skip("长弓没有日神赐福版")


static func run_types(t: TestCase) -> void:
	t.begin("输赢与类型：只算打赢、按类型（普通 / 精英 / 猎手 / BOSS）、表里没有的类型给 0、空类型")
	var by := {"battle": 5, "elite": 20, "hunter": 30, "core": 50}
	var cases := [[true, "battle", 5], [true, "elite", 20], [true, "hunter", 30], [true, "core", 50], [true, "chest", 0], [true, "", 0], [false, "elite", 0]]
	for cs in cases:
		var d := _battle(true, by)
		var mine := X.battle(true, by, 3, bool(cs[0]), String(cs[1]))
		var host := d.gain(&"battle", {"won": cs[0], "node_type": cs[1]})
		t.check(int(mine["got"]) == host and host == int(cs[2]), "%s、%s：%d（%s）" % ["赢" if cs[0] else "输", cs[1], host, mine["why"]])
	t.eq(_battle(false, {}, 3).gain(&"battle", {"won": false}), 3, "不分输赢、不分类型：输了也 3")
	t.eq(_battle(false, by).gain(&"battle", {"won": true}), 0, "载荷缺 node_type：0")
	var n := MapNode.new()
	n.type = &"search"
	n.content = {"resolved_type": "elite"}
	t.eq(X.node_type("", n), "elite", "点上写了实际类型：按实际类型")
	t.eq(X.node_type("hunter", n), "hunter", "猎手战：按 hunter，不看脚下")
	t.eq(X.node_type("", null), "", "没有点：空")


static func run_real(t: TestCase) -> void:
	t.begin("真实战斗：板上的武器真打一场，原战斗账与独立重建一致；连打两场各算各的；记录乱序后种类一样")
	var db := _db()
	var picks: Array = []
	for id in ["longbow", "longbow"]:
		picks.append(db.get_def(StringName(id)))
	for id in db.ids():
		var d: ItemDef = db.get_def(id)
		if picks.size() >= 4:
			break
		if d.tags.has(&"weapon") and d.combat != null and d.shape.size_rotated(0).x <= 3 and d.shape.size_rotated(0).y <= 3 and not picks.has(d):
			picks.append(d)
	var board := _board(picks)
	var deeds := [_distinct(), _distinct(&"weapon", 10, 25), _battle(true, {"battle": 5})]
	var totals: Array = []
	for k in 2:
		var me := BattleCompiler.compile_board(board, CombatantBaseline.with_hp(4000.0))
		var foe_in := CompileInput.new()
		foe_in.baseline = CombatantBaseline.with_hp(4000.0)
		var foe := BattleCompiler.compile(null, foe_in)
		var rng := RandomNumberGenerator.new()
		rng.seed = 406 + k
		var res := BattleSim.run(me, foe, rng, 8.0)
		var c := X.compare(res, board, res.winner == 0, "battle", deeds)
		t.check(bool(c["same"]) and bool(c["rows_same"]), "第 %d 场：一致（出手 %d 次、%d 种）" % [k + 1, int(c["mine"]["total"]), (c["mine"]["ids"] as Dictionary).size()])
		t.check(int(c["mine"]["total"]) > 0, "第 %d 场有我方出手" % (k + 1))
		totals.append(int(c["gains"][0]["host"]))
		if k == 0:
			var shuffled := res.log.duplicate()
			shuffled.reverse()
			var r2 := BattleResult.new()
			r2.log = shuffled
			var c2 := X.compare(r2, board, true, "battle", deeds)
			t.check(bool(c2["same"]) and c2["gains"][0]["host"] == c["gains"][0]["host"], "记录倒序：种类与得分一样")
	t.check(totals[0] > 0 and totals[1] > 0, "两场各给一次（不跨场去重）：%s" % str(totals))

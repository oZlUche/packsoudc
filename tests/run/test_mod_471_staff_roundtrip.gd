extends RefCounted
## MOD-471：普通法杖带入标记与跨局次数。宿主真实入口（mark_run_in / close_run / to_dict / from_dict）对照独立账。

const K := preload("res://core/run/mod_471/mod471_keys.gd")
const T := preload("res://core/run/mod_471/mod471_trip.gd")
const L := preload("res://core/run/mod_471/mod471_ledger.gd")


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	var base: ItemDef = load("res://data/items/mage_staff.tres")
	var club: ItemDef = load("res://data/items/club.tres")
	db.register(base)
	db.register(club)
	var u := base.duplicate() as ItemDef
	u.id = &"m471_unique_staff"
	var tags: Array[StringName] = base.tags.duplicate()
	tags.append(ItemDef.UNIQUE)
	u.tags = tags
	db.register(u)
	return db


static func _inst(db: ItemDatabase, id: String, state: Dictionary = {}) -> ItemInstance:
	var i := ItemInstance.create(db.get_def(StringName(id)))
	i.state = state.duplicate(true)
	return i


static func _row(tr0: Mod471Trip, uid: int) -> Dictionary:
	for r in tr0.rows():
		if int((r as Dictionary).uid) == uid:
			return r
	return {}


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "yes"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")


## 同种两件仅带一件 + 途中获得 + 重复标入
static func run_carry_one(t: TestCase) -> void:
	var db := _db()
	var bt := T.new()
	var a := _inst(db, "mage_staff")
	var b := _inst(db, "mage_staff")
	bt.add(a)
	bt.add(b)
	bt.depart([a.uid])
	bt.depart([a.uid])     # 重复标入
	t.eq(a.state.get(ItemInstance.RUN_IN_KEY), true, "带入的一件有标记")
	t.check(not b.state.has(ItemInstance.RUN_IN_KEY), "同种没带的一件没有标记")
	var g := _inst(db, "mage_staff")
	bt.gain(g)
	t.check(not g.state.has(ItemInstance.RUN_IN_KEY), "途中获得不打标记")
	bt.close()
	t.eq([a.runs(), b.runs(), g.runs()], [1, 0, 0], "下一局次数：带入 1、没带 0、途中获得 0（重复标入不累计）")
	t.eq(a.state.keys(), [ItemInstance.RUNS_KEY], "带入件回营后只剩次数键")
	t.eq([b.state.keys(), g.state.keys()], [[], []], "没带与途中获得：0 不写键")
	t.eq(bt.first_diff(), {}, "宿主与独立账逐件一致")


## 途中存读：标记经 JSON 往返仍在
static func run_save_load(t: TestCase) -> void:
	var db := _db()
	var bt := T.new()
	var a := _inst(db, "mage_staff", {"runs": 3})
	bt.add(a)
	bt.depart([a.uid])
	var text := bt.save_load(db)
	t.check(text.contains("\"run_in\":true"), "存档文本带标记")
	var back: ItemInstance = bt.items[0]
	t.eq([back.uid, back.state.has(ItemInstance.RUN_IN_KEY), back.runs()], [a.uid, true, 3], "读回：同 uid、标记在、次数 3")
	bt.close()
	t.eq(back.runs(), 4, "存读后回营 → 4")
	t.eq(typeof(back.state[ItemInstance.RUNS_KEY]), TYPE_INT, "回营后次数写回整数")
	t.eq(bt.first_diff(), {}, "宿主与独立账一致")


## 连续两次关闭
static func run_close_twice(t: TestCase) -> void:
	var db := _db()
	var bt := T.new()
	var a := _inst(db, "mage_staff")
	bt.add(a)
	bt.depart([a.uid])
	bt.close()
	bt.close()
	t.eq(a.runs(), 1, "第二次关闭不再加")
	t.eq(bt.first_diff(), {}, "一致")


## 阈值上下各一次
static func run_threshold(t: TestCase) -> void:
	var db := _db()
	var bt := T.new()
	var lo := _inst(db, "mage_staff", {"runs": 48})
	var hi := _inst(db, "mage_staff", {"runs": 49})
	bt.add(lo)
	bt.add(hi)
	t.eq([lo.is_black_staff(), hi.is_black_staff()], [false, false], "开局 48 / 49 都不黑")
	bt.depart([lo.uid, hi.uid])
	bt.close()
	t.eq([lo.runs(), hi.runs()], [49, 50], "各加 1")
	t.eq([lo.is_black_staff(), hi.is_black_staff()], [false, true], "49 不黑、50 全黑")
	t.eq(bt.first_diff(), {}, "一致")


## 唯一品与普通非杖：不打标记、不加次数
static func run_untracked(t: TestCase) -> void:
	var db := _db()
	var bt := T.new()
	var u := _inst(db, "m471_unique_staff", {"runs": 60})
	var c := _inst(db, "club")
	bt.add(u)
	bt.add(c)
	bt.depart([u.uid, c.uid])
	t.eq([u.state.has(ItemInstance.RUN_IN_KEY), c.state.has(ItemInstance.RUN_IN_KEY)], [false, false], "唯一法杖、木棒都不打标记")
	bt.close()
	t.eq([u.runs(), c.runs()], [60, 0], "次数不变")
	t.eq([u.is_black_staff(), c.is_black_staff()], [false, false], "唯一法杖次数 60 也不算全黑")
	t.eq(bt.first_diff(), {}, "一致")


## 旧档：缺键、负数、显式假值；读入不重写
static func run_old_saves(t: TestCase) -> void:
	var db := _db()
	var src := [
		{"uid": 4711, "def": "mage_staff", "rot": 0, "origin": [0, 0], "seq": 0, "state": {}},
		{"uid": 4712, "def": "mage_staff", "rot": 0, "origin": [0, 0], "seq": 0, "state": {"runs": -3}},
		{"uid": 4713, "def": "mage_staff", "rot": 0, "origin": [0, 0], "seq": 0, "state": {"run_in": false, "runs": 5}},
		{"uid": 4714, "def": "club", "rot": 0, "origin": [0, 0], "seq": 0, "state": {"run_in": true}},
	]
	var text := JSON.stringify(src)
	var bt := T.new()
	for d in JSON.parse_string(text):
		bt.add(ItemInstance.from_dict(d, db))
	var again: Array = []
	for i in bt.items:
		again.append((i as ItemInstance).to_dict())
	var want := text.replace("\"runs\":-3", "\"runs\":-3.0").replace("\"runs\":5", "\"runs\":5.0")
	t.eq(JSON.stringify(again), want, "读入再写出：键与值不改，但次数没归整，整数写回成小数（宿主发现）")
	t.eq(bt.rows().map(func(r: Dictionary) -> Array: return [r.raw_runs, r.raw_in]),
		[["missing", "missing"], ["negative", "missing"], ["float", "false"], ["missing", "true"]], "分列：缺键、负数、浮点 + 显式假值、非杖带旧标记")
	t.eq(bt.items.map(func(i: ItemInstance) -> int: return i.runs()), [0, 0, 5, 0], "宿主次数：缺键 0、负数按 0")
	t.eq((bt.items[1] as ItemInstance).state.get("runs"), -3.0, "负数原值保留，不改写")
	bt.close()     # 没有开局，直接回营
	var hs: Array = bt.items.map(func(i: ItemInstance) -> int: return i.runs())
	var own: Array = bt.items.map(func(i: ItemInstance) -> int: return bt.ledger.next_runs(i.uid))
	t.eq(own, [0, 0, 5, 0], "独立账：没带入的都不加")
	t.eq(hs, [0, 0, 6, 1], "宿主：显式假值与非杖旧标记都按有键加 1（宿主发现）")
	t.eq(int(bt.first_diff().get("uid", 0)), 4713, "首个差异：显式假值那件")


## 明细关：宿主结果不变，不建对照
static func run_off_same(t: TestCase) -> void:
	var outs: Array = []
	for raw in [{}, {K.KEY: false}, {K.KEY: 1}]:
		ItemInstance.reset_uid_counter()
		var db := _db()
		var bt := T.new(raw)
		var a := _inst(db, "mage_staff", {"runs": 49})
		var b := _inst(db, "mage_staff")
		bt.add(a)
		bt.add(b)
		bt.depart([a.uid])
		bt.gain(_inst(db, "club"))
		bt.save_load(db)
		bt.close()
		outs.append(bt.host_states())
		if raw.is_empty():
			t.eq(bt.rows().size(), 3, "明细开：三行对照")
		else:
			t.eq([bt.rows(), bt.ledger], [[], null], "明细关 %s：无对照" % str(raw))
	t.eq([outs[1], outs[2]], [outs[0], outs[0]], "开、关、非布尔三次宿主状态一致")


## 两轮隔离重放
static func run_replay(t: TestCase) -> void:
	var outs: Array = []
	for _n in 2:
		ItemInstance.reset_uid_counter()
		var db := _db()
		var bt := T.new()
		var a := _inst(db, "mage_staff", {"runs": 9})
		bt.add(a)
		bt.add(_inst(db, "m471_unique_staff"))
		bt.depart([a.uid])
		bt.save_load(db)
		bt.close()
		outs.append(JSON.stringify(bt.rows()))
	t.eq(outs[0], outs[1], "两轮重放逐字一致")

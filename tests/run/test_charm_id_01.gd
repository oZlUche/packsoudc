## CHARM-ID-01（docs/plans/2026-12-24-unidentified-charms.md）：蒙尘的护符搜得到、用得出来、付钱开得出来；效果只管箭头指着的那边；存读不变
extends RefCounted

const U := preload("res://tests/run/test_transform_01.gd")
const AT := Vector2i(1, 1)


static func _give(it: ItemInstance, rolls: Array, shape: int = 0) -> void:
	it.state[OldCharm.KEY] = {"shape": shape, "rolls": rolls}


static func run_roll(t: TestCase) -> void:
	t.begin("开出来的：稀有度不降、条数照表、同一条不重复、第一条的类别由用法定；同一枚同一条路每次一样")
	var db := ItemDatabase.new()
	db.load_dir()
	var seen := {}
	for n in 400:
		var it := ItemInstance.create(db.get_def(OldCharm.DUSTY[n % 3]))
		OldCharm.seed_it(it, n * 7919, true)
		seen[it.def.cell_count()] = true
		var group: String = [OldCharm.ATTACK, OldCharm.GUARD][n % 2]
		var got := OldCharm.result(it, group, group)
		var rolls: Array = got["rolls"]
		var span: Array = OldCharm.COUNTS[got["rarity"]]
		var ids := {}
		for r: Dictionary in rolls:
			ids[r["id"]] = true
		if got["rarity"] < it.def.rarity or rolls.size() < span[0] or rolls.size() > span[1] or ids.size() != rolls.size() \
				or OldCharm.EFFECTS[rolls[0]["id"]]["group"] != group or got != OldCharm.result(it, group, group):
			t.check(false, "第 %d 枚不对：%s" % [n, got])
	t.eq(seen.size(), 3, "一格、两格、三格都出过")


static func run_use(t: TestCase) -> void:
	t.begin("用出来：挨着的武器命中满 40 次才开；没挨着的不算；形状、编号、位置不动；存读一样")
	var f := U._trial({"kind": "event"})
	var charm := U._hold(f, &"dusty_charm_2")
	var knife := U._put(f, &"knife", AT + Vector2i.RIGHT)
	var far := U._put(f, &"knife", Vector2i(5, 0))
	var lines: Array[BattleEvent] = [U._hit(1, far.uid)]
	for _i in 39:
		lines.append(U._hit(1, knife.uid))
	OldCharmRun.on_battle(f.run, _result(lines))
	t.eq([charm.def.id, OldCharm.count(charm, OldCharm.ATTACK)], [&"dusty_charm_2", 39], "差一次不开，隔着的那把不算")
	var back := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(charm.to_dict())), f.items)
	t.eq(back.state, charm.state, "没开的存读一样")
	OldCharmRun.on_battle(f.run, _result([U._hit(1, knife.uid)] as Array[BattleEvent]))
	t.check(OldCharm.is_found(charm.def) and charm.origin == AT and f.run.board.get_item(charm.uid) == charm, "第 40 次开了，还在原处")
	t.eq(OldCharm.EFFECTS[OldCharm.rolls(charm)[0]["id"]]["group"], OldCharm.ATTACK, "第一条是攻击的")
	t.eq(f.run.change_news.size(), 1, "等着弹一张")
	back = ItemInstance.from_dict(JSON.parse_string(JSON.stringify(charm.to_dict())), f.items)
	t.eq([back.def.id, back.state], [charm.def.id, charm.state], "开了的存读一样")
	U._done(f)


static func run_twin(t: TestCase) -> void:
	t.begin("守着【一样一件】：包里已经有同名的，数满了先不鉴定，也不丢；那件离开以后再鉴定")
	var f := U._trial({"kind": "event"})
	var charm := U._hold(f, &"dusty_charm_2")
	U._put(f, &"knife", AT + Vector2i.RIGHT)
	OldCharm.seed_it(charm, 12345, false)
	OldCharm.add(charm, OldCharm.GUARD, 1)
	var rarity: int = OldCharm.result(charm, OldCharm.ATTACK, OldCharm.ATTACK)["rarity"]
	var twin := U._put(f, OldCharm.FOUND[rarity - 1], Vector2i(4, 4))
	OldCharm.add(charm, OldCharm.ATTACK, 40)
	f.run.board.vow = BoardVow.new(BoardVow.EACH_ONCE)
	var none: Array[BattleEvent] = [U._hit(1, twin.uid)]
	OldCharmRun.on_battle(f.run, _result(none))
	t.eq([f.run.board.get_item(charm.uid), charm.def.id, charm.origin, f.run.change_news.size()], [charm, &"dusty_charm_2", AT, 0], "还在原处，不弹结果")
	t.check(OldCharm.tip_lines(charm, f.run.board).has(UiText.t("rule.stop_each_once") % Names.of(twin.def)), "说明上写着为什么")
	f.run.board.remove(twin.uid)
	OldCharmRun.on_battle(f.run, _result(none))
	t.eq([f.run.board.get_item(charm.uid), charm.def.id, f.run.change_news.size()], [charm, OldCharm.FOUND[rarity - 1], 1], "那件离开以后，打完下一场就鉴定")
	U._done(f)


static func run_battle(t: TestCase) -> void:
	t.begin("真打一场：匕首打中的几下算进去，打完就开了")
	var f := U._trial({"kind": "battle", "id": "raider", "items": "knife"})
	var charm := U._hold(f, &"dusty_charm_1")
	U._put(f, &"knife", AT + Vector2i.RIGHT)
	OldCharm.add(charm, OldCharm.ATTACK, 39)
	t.check(f.start_battle() and OldCharm.is_found(charm.def), "开了")
	t.check(f.run.change_news.any(func(row: Dictionary) -> bool: return row.get("inst") == charm), "回地图会弹一张")
	U._done(f)


static func _result(lines: Array[BattleEvent]) -> BattleResult:
	var r := BattleResult.new()
	r.log.assign(lines)
	r.winner = 0
	return r


static func run_sides(t: TestCase) -> void:
	t.begin("只管箭头指着的那边：右边的武器吃到，左边的没有；转了跟着转；挡和生命也生效")
	var f := U._trial({"kind": "event"})
	var b := f.run.board
	var charm := U._hold(f, &"old_charm_2", Vector2i(1, 1))
	var right := U._put(f, &"knife", Vector2i(2, 1))
	var left := U._put(f, &"knife", Vector2i(0, 1))
	_give(charm, [{"id": "damage", "step": 2, "side": 1}])
	t.eq(OldCharm.targets(b, charm, OldCharm.rolls(charm)[0]), [right.uid] as Array[int], "指着右边")
	charm.rotation = 2
	t.eq(OldCharm.targets(b, charm, OldCharm.rolls(charm)[0]), [left.uid] as Array[int], "转半圈，指着左边")
	charm.rotation = 0
	var stats := {}
	for it: ItemInstance in [charm, right, left]:
		stats[it.uid] = StatSet.new()
		(stats[it.uid] as StatSet).ensure(&"damage").base = 100 * StatMath.ONE
	_give(charm, [{"id": "damage", "step": 2, "side": 1}, {"id": "hp", "step": 1, "side": 0}])
	OldCharm.apply(b, [charm.uid, right.uid, left.uid] as Array[int], stats)
	t.eq([_val(stats[right.uid], &"damage"), _val(stats[left.uid], &"damage"), _val(stats[charm.uid], &"max_hp")], [109, 100, 18], "右边 +9%，左边不变，自身生命 +18")
	var with := BattleCompiler.compile(b).max_hp
	_give(charm, [])
	t.eq(StatMath.to_int(with - BattleCompiler.compile(b).max_hp), 18, "编译出来的生命也多 18")
	U._done(f)


static func _val(s: StatSet, key: StringName) -> int:
	return StatMath.to_int(s.total_of(key))


static func run_stall(t: TestCase) -> void:
	t.begin("鉴定摊：钱不够不开；付一次钱，两枚都定好了，重开还是那两枚；留一枚，仓库里换成它")
	var f := U._trial({"kind": "event"})
	for old: ItemInstance in f.meta.warehouse.items():
		ItemInstance.reserve_uid_above(old.uid)     # 局里的编号从 1 重数，别和仓库里的撞上
	var it := ItemInstance.create(f.items.get_def(&"dusty_charm_3"))
	OldCharm.seed_it(it, 77, true)
	f.meta.warehouse.admit(it)
	f.meta.funds = 100
	t.check(f.pay_charm(it.uid) != "" and f.meta.funds == 100, "一百金开不起")
	f.meta.funds = 200
	t.eq([f.pay_charm(it.uid), f.meta.funds], ["", 20], "付 180")
	t.check(f.pay_charm(it.uid) != "" and f.meta.funds == 20, "不会付两次")
	var want := OldCharm.offer(it, 1)
	t.eq(OldCharm.offer(ItemInstance.from_dict(JSON.parse_string(JSON.stringify(it.to_dict())), f.items), 1), want, "存读后还是那一枚")
	t.eq(f.keep_charm(it.uid, 1), "", "留第二枚")
	var now := f.meta.warehouse.get_item(it.uid)
	t.eq([now.def.id, OldCharm.rolls(now)], [OldCharm.FOUND[int(want["rarity"]) - 1], want["rolls"]], "仓库里就是它")
	t.check(f.keep_charm(it.uid, 0) != "" and f.dusty_charms().is_empty(), "挑过了就没有了")
	U._done(f)


static func run_worn(t: TestCase) -> void:
	t.begin("带着撤离、回到营地：护符还在身上的背包里，不用先放进仓库也能鉴定")
	var f := U._trial({"kind": "extract", "items": "dusty_charm_2", "coins": 300})
	f.choose_event(0)
	f.finish_result()
	var mine := f.dusty_charms()
	t.eq(mine.size(), 1, "鉴定摊列得出来")
	if mine.size() == 1:
		var uid := mine[0].uid
		var at := mine[0].origin
		t.eq([f.pay_charm(uid), f.keep_charm(uid, 0)], ["", ""], "付钱，留第一枚")
		var now := f.meta.board.get_item(uid)
		t.check(now != null and OldCharm.FOUND.has(now.def.id) and now.origin == at, "原地换成鉴定好的")
	U._done(f)


static func run_sources(t: TestCase) -> void:
	t.begin("普通搜索约八次多一枚，记了种子和来源；关掉就没有")
	var f := U._trial({"kind": "search"})
	f.run.chapter = f.run.chapter.duplicate()
	f.run.build_sample = true
	for share: float in [1.0, 0.0]:
		f.run.chapter.charm_share = share
		var n := 0
		for s in 400:
			f.run.run_seed = s + 1
			var session := SearchSession.new(null, SearchRules.new(), f.items, RandomNumberGenerator.new())
			session.haul_box = GridInventory.new(Vector2i(6, 4), 0, false)
			session.searches_done = 1
			session.last_new.assign([ItemInstance.create(f.items.get_def(&"knife"))])
			OldCharmRun.searched(f.run, session, 2)
			for it: ItemInstance in session.haul_box.items():
				n += 1
				t.check(OldCharm.data(it).has("seed") and session.last_new.has(it), "记了种子，算这次搜出来的")
		if share > 0.0:
			t.check(n > 24 and n < 80, "400 次搜索多 %d 枚" % n)
		else:
			t.eq(n, 0, "关掉就没有")
	U._done(f)


static func run_layout(t: TestCase) -> void:
	t.begin("出征带进来：蒙尘的、开了的都照原来占几格摆，箭头指着的那件没变")
	var db := ItemDatabase.new()
	db.load_dir()
	for id: StringName in [&"dusty_charm_2", &"old_charm_2"]:
		var from := GridInventory.new(Vector2i(6, 6), 1, false)
		var charm := ItemInstance.create(db.get_def(id))
		_give(charm, [] if OldCharm.is_dusty(charm.def) else [{"id": "damage", "step": 1, "side": 0}], 2)
		OldCharm.restore(charm)
		t.check(from.place(charm, AT, 0), "%s 摆上" % id)
		var to := GridInventory.new(Vector2i(6, 6), 1, false)
		RunState.place_layout(to, RunState.layout_of(from), db)
		var got := to.items()[0] as ItemInstance
		t.eq([got.def.id, got.origin, got.cells()], [id, charm.origin, charm.cells()], "%s 占的格一样" % id)
		t.check(got.cells().size() > 1, "不是缩成一格的")

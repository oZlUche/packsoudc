## STAR-LINES-02 六条五枚星轨（docs/plans/2026-12-24-star-lines-2.md）：专精、轮舞在战斗里；压舱、留白、淘金、拣货在走路和搜索时。
## 每条各测基础、多一枚、断开；每张图的次数、读档、停用；没摆成时逐种子不变
extends RefCounted

const Astro := preload("res://tests/run/test_astro_more_01.gd")
const Lines := preload("res://tests/run/test_star_lines_01.gd")
const Numbers := preload("res://core/inventory/star_numbers.gd")
const ONE := StatMath.ONE
const PIECE := {"A": &"whetstone", "B": &"bandage", "C": &"steam_vent", "D": &"swift_darts"}


#region 战斗
## [uid, 加了百分之几]，照没有星轨的那一场逐下比
static func _ups(plain: Array, got: Array) -> Array:
	var out := []
	for i in mini(plain.size(), got.size()):
		out.append([got[i][1], roundi(100.0 * got[i][2] / plain[i][2]) - 100])
	return out


static func run_focus(t: TestCase) -> void:
	t.begin("专精：同一件接连打中，每下 +12%，最多 3 层；多一枚火每层 +17%，多一枚地 4 层")
	var one: Array = [&"longsword"]
	var plain := Lines._hits(Lines._fight(Lines._me([], one), 30.0))
	t.check(plain.size() >= 6, "打中 %d 下" % plain.size())
	for row: Array in [[{}, 12, 3], [{"C": 1}, 17, 3], [{"A": 1}, 12, 4]]:
		var ups := _ups(plain, Lines._hits(Lines._fight(Lines._me([["CABDC", row[0]]], one), 30.0)))
		for i in ups.size():
			t.eq(ups[i][1], mini(i, row[2]) * row[1], "%s 第 %d 下" % [row[0], i + 1])
	var many := Lines._fight(Lines._me(), 20.0)
	var last := 0
	var layers := 0
	var res := Lines._fight(Lines._me([["CABDC", {}]]), 20.0)
	for up: Array in _ups(Lines._hits(many), Lines._hits(res)):
		layers = mini(3, layers + 1) if up[0] == last else 0
		t.eq(up[1], layers * 12, "换一件从头攒")
		last = up[0]
	t.check(Lines._lit(res, "CABDC").all(func(e: BattleEvent) -> bool: return e.get_int(&"amount") > 0), "有加伤才亮")

	t.begin("专精：多一枚风，头一次断了留 1 层；落空清层；多一枚水，满层命中回 2% 生命，每场 2 次")
	var who := CombatantRuntime.from_spec(Lines._me([["CABDC", {"D": 1}]]), 0)
	t.eq([_hit(who, 1, 1), _hit(who, 1, 2), _hit(who, 1, 3), _hit(who, 2, 4), _hit(who, 1, 5)], [0, 12, 24, 12, 0], "换两次，只留头一次")
	who = CombatantRuntime.from_spec(Lines._me([["CABDC", {}]]), 0)
	t.eq([_hit(who, 1, 1), _hit(who, 1, 2), _miss(who, 1, 3), _hit(who, 1, 4)], [0, 12, 0, 0], "落空")
	t.eq([_hit(who, 1, 5), _hit(who, 1, 5)], [12, 12], "同一下的几段一样多")
	who = CombatantRuntime.from_spec(Lines._me([["CABDC", {"B": 1}]]), 0)
	var foe := CombatantRuntime.from_spec(Lines._foe(), 1)
	var ctx := BattleContext.new()
	who.resources.change(BattleStats.RES_HP, -50 * ONE, &"fixture")
	var hp: Array[int] = []
	for n in 7:
		_hit(who, 1, n)
		who.stars.landed(ctx, who, _packet(1, n, foe))
		hp.append(roundi(who.resources.current(BattleStats.RES_HP) / float(ONE)))
	t.eq(hp, [50, 50, 50, 52, 54, 54, 54] as Array[int], "第 4、5 下各回 2")


static func _packet(uid: int, seq: int, foe: CombatantRuntime = null) -> DamagePacket:
	var p := DamagePacket.new()
	p.raw = 100 * ONE
	p.source_uid = uid
	p.source_side = 0
	p.fire_seq = seq
	p.auto_weapon = true
	p.victim = foe
	p.route = DamagePacket.Route.ATTACK
	return p


static func _hit(who: CombatantRuntime, uid: int, seq: int) -> int:
	var p := _packet(uid, seq)
	who.stars.confirm(null, who, p)
	return roundi(p.raw / float(ONE)) - 100


static func _miss(who: CombatantRuntime, uid: int, seq: int) -> int:
	who.stars.missed(who, _packet(uid, seq))
	return 0


static func run_dance(t: TestCase) -> void:
	t.begin("轮舞：换一件打中 +25%，接连换 3 次的那一下返一半耐力；同一件或落空从头数")
	for row: Array in [[{}, 25, 50], [{"C": 1}, 35, 50], [{"B": 1}, 25, 70]]:
		var who := CombatantRuntime.from_spec(Lines._me([["CDBAC", row[0]]]), 0)
		var most := who.resources.maximum(BattleStats.RES_STAMINA)
		var ups := []
		var back := []
		for uid: int in [1, 2, 3, 1, 1, 2, 3, 2]:
			who.resources.change(BattleStats.RES_STAMINA, -who.resources.current(BattleStats.RES_STAMINA) + floori(most / 2.0), &"fixture")
			who.stars._paid = 10 * ONE
			var had := who.resources.current(BattleStats.RES_STAMINA)
			ups.append(_hit(who, uid, ups.size()))
			back.append(roundi((who.resources.current(BattleStats.RES_STAMINA) - had) * 10.0 / ONE))
		var u: int = row[1]
		t.eq(ups, [0, u, u, u, 0, u, u, u], "%s 加伤" % row[0])
		t.eq(back, [0, 0, 0, row[2], 0, 0, 0, row[2]], "%s 第 3 次换返耐力" % row[0])
	var me := CombatantRuntime.from_spec(Lines._me([["CDBAC", {"A": 1}]]), 0)
	for uid: int in [1, 2, 3]:
		_hit(me, uid, uid)
	_miss(me, 1, 9)
	t.eq([_hit(me, 1, 10), me.resources.current(BattleStats.RES_ARMOR)], [25, 0], "落空：连着换的次数清掉，伤害照加")
	for uid: int in [2, 3]:
		_hit(me, uid, 10 + uid)
	t.eq(me.resources.current(BattleStats.RES_ARMOR), 4 * ONE, "多一枚地：生命上限 4% 的护甲")
	var res := Lines._fight(Lines._me([["CDBAC", {"D": 1}]]), 20.0)
	var slow := Lines._fight(Lines._me([["CDBAC", {}]]), 20.0)
	var when := func(b: BattleResult) -> int: return Lines._fires(b).slice(0, 12).reduce(func(sum: int, e: BattleEvent) -> int: return sum + e.time, 0)
	t.check(when.call(res) < when.call(slow), "多一枚风：别的武器来得更早 %d < %d" % [when.call(res), when.call(slow)])
#endregion


#region 走图
## 上排四枚，第五枚在拐弯那格；再多的一枚放盘外，靠【借星】读进来
static func _lay(t: TestCase, r: RunState, order: String) -> void:
	for it: ItemInstance in r.board.items():
		if not it.def.is_bag and it.origin.y < 3 and it.origin.x < 5:
			r.board.remove(it.uid)
	for i in order.length():
		var want: StringName = PIECE[order[i]]
		var at := Vector2i(i, 0) if i < 4 else Vector2i(3, 1) if i == 4 else Vector2i(4, 0)
		if order[i] == "A":
			want = &"boundary_stone"
		Astro._put(t, r, want, at)


static func _start(t: TestCase) -> RunState:
	var r := Astro._start(t, [StarColumns.BORROW])
	r.character = load("res://data/characters/astrologer.tres")
	return r


## 占着 [param weight] 重的一块铁矿石
static func _ore(t: TestCase, r: RunState, weight: int, at: Vector2i) -> int:
	var uid := Astro._put(t, r, &"iron_ore", at)
	var it := r.board.get_item(uid)
	it.state[ItemInstance.WEIGHT_ADD_KEY] = weight - ItemWeight.of(it.def)
	return uid


## 把总重调到刚好走路翻倍的那条线再多 [param over]
static func _fill(r: RunState, uid: int, over: int) -> void:
	var it := r.board.get_item(uid)
	var line := floori(r.carry_capacity() * r.encumbrance.levels[2].over)
	it.state[ItemInstance.WEIGHT_ADD_KEY] = int(it.state[ItemInstance.WEIGHT_ADD_KEY]) + line + over - r.carry_weight()
	r.refresh_encumbrance()


static func _next(r: RunState) -> MoveIntent:
	for id in r.map.neighbors(r.travel.current_id):
		var intent := MapNavigator.resolve_step(r.map, r.travel.current_id, id)
		if intent != null and intent.kind == MoveIntent.STEP and intent.action_cost > 0:
			return intent
	return null


static func run_ballast(t: TestCase) -> void:
	t.begin("压舱走路：寸步难行时不翻倍，每张图 4 次；用不上的不算")
	var r := _start(t)
	var big := _ore(t, r, 60, Vector2i(5, 3))
	_lay(t, r, "ABDCA")
	t.eq(StarRoad.active(r), {"ABDCA": {}}, "读得到")
	t.check(StarLinesFill.laid_out(r).has("ABDCA"), "背包里有开关")
	_fill(r, big, 5)
	t.eq([r.travel.action_cost_mult, r.encumbrance_level()], [2, 3], "走路翻倍，显示的还是寸步难行")
	var step := _next(r)
	var base := step.action_cost
	var stars := 0
	var costs := []
	for i in 6:
		var bill := r.travel.quote(step, 0, -1, {}, -1, 0, stars)
		stars = int(bill.stars)
		costs.append(int(bill.actions))
	t.eq(costs, [base, base, base, base, base * 2, base * 2], "连着预览 6 步，只有前 4 步")
	r.star_core.set_enabled("ABDCA", false)
	t.eq([r.travel.cost_of(step), r.battle_load_level()], [base * 2, 3], "停用")
	r.star_core.set_enabled("ABDCA", true)
	for n in 4:
		t.eq(StarRoad.left(r, "ABDCA", {}), 4 - n, "还剩")
		StarRoad.stepped(r, step, bool(r.travel.quote(step, 0).star_used))
	t.eq([r.travel.cost_of(step), StarRoad.left(r, "ABDCA", {}), StarRoad.left(r, "ABDCA", {}, "fights")], [base * 2, 0, 4], "走路的用完了，打仗的另算")
	var saved := MapGraph.from_dict(JSON.parse_string(JSON.stringify(r.map.to_dict())))
	t.eq(int(saved.layout_meta[StarRoad.USED]["ABDCA"]), 4, "跟着这张图存")

	t.begin("压舱打仗：负重低一档，每张图 4 场；减得一样多的、没超重的不算用掉")
	r.map.layout_meta.erase(StarRoad.USED)
	var want := {0: [0, 4], 1: [0, 3], 2: [1, 3], 3: [2, 4]}
	for level: int in want:
		r.map.layout_meta.erase(StarRoad.USED)
		_at_level(r, big, level)
		t.eq([r.encumbrance_level(), r.battle_load_level(), r.fight_load_level()], [level, want[level][0], want[level][0]], "第 %d 档" % level)
		var with := r.compile_player(true)
		r.star_core.set_enabled("ABDCA", false)
		var bare := r.compile_player(true)
		r.star_core.set_enabled("ABDCA", true)
		t.eq(_regen(with) > _regen(bare), want[level][1] == 3, "耐力回复多不多")
		var strip := StatsStrip.new()
		strip.use_inlay(true, StatsStrip.ORDER_PLAYER)
		t.eq(strip._load_words(r)["sub"], r.encumbrance.name_of(want[level][0]), "战前屏写实际算的那一档")
		strip.free()
		t.eq(with.passives.any(func(n: PassiveNote) -> bool: return n.id == &"star:ABDCA"), level > 0, "战前写不写")
		StarRoad.fought(r)
		t.eq(StarRoad.left(r, "ABDCA", {}, "fights"), want[level][1], "用掉没有")
	_at_level(r, big, 1)
	for n in 5:
		StarRoad.fought(r)
	t.eq([r.battle_load_level(), StarRoad.left(r, "ABDCA", {}, "fights"), StarRoad.left(r, "ABDCA", {})], [1, 0, 4], "4 场用完")

	t.begin("压舱：多一枚水各多 1 次，多一枚火再低一档，多一枚地负重上限 +10%，多一枚风走路多 1 次；少一枚就断开")
	r.map.layout_meta.erase(StarRoad.USED)
	var cap := r.carry_capacity()
	for row: Array in [["ABDCAB", 5, 5, 1, 0], ["ABDCAD", 5, 4, 1, 0], ["ABDCAC", 4, 4, 2, 0], ["ABDCAA", 4, 4, 1, 10]]:
		_lay(t, r, row[0])
		_at_level(r, big, 2)
		var extra: Dictionary = StarRoad.active(r)["ABDCA"]
		t.eq([StarRoad.left(r, "ABDCA", extra), StarRoad.left(r, "ABDCA", extra, "fights"), 2 - r.battle_load_level(), r.carry_capacity()],
			[row[1], row[2], row[3], cap + floori(cap * row[4] / 100.0)], row[0])
	_lay(t, r, "ABDC")
	t.eq([StarRoad.active(r), r.battle_load_level() == r.encumbrance_level()], [{}, true], "断开")
	Astro._end(r)


static func _regen(spec: CombatantSpec) -> int:
	return spec.baseline.total_of(BattleStats.REGEN_STAMINA)


## 把总重调到刚进第 [param level] 档；0 = 正好没超
static func _at_level(r: RunState, uid: int, level: int) -> void:
	var it := r.board.get_item(uid)
	var line := floori(r.carry_capacity() * r.encumbrance.levels[level - 1].over) + 1 if level > 0 else r.carry_capacity()
	it.state[ItemInstance.WEIGHT_ADD_KEY] = int(it.state[ItemInstance.WEIGHT_ADD_KEY]) + line - r.carry_weight()
	r.refresh_encumbrance()


static func run_walk(t: TestCase) -> void:
	t.begin("压舱：真的走一步，花的点数和预览一样，用掉一次")
	var r := _start(t)
	var big := _ore(t, r, 60, Vector2i(5, 3))
	_lay(t, r, "ABDCA")
	_fill(r, big, 5)
	var step := _next(r)
	var shown := ActionPreview.of(r, [step.to_id] as Array[int])
	t.eq([int(shown[ActionPreview.ACTIONS]), int(shown[ActionPreview.STARS])], [step.action_cost, step.action_cost], "预览写星轨少花的")
	t.check(ActionPreview.lines(shown).contains(UiText.t("preview.star_cut") % step.action_cost), "看得见")
	var had := r.travel.clock.total
	t.check(r.travel.apply(step), "走")
	t.eq([r.travel.last_cost, r.travel.clock.total - had >= step.action_cost, StarRoad.left(r, "ABDCA", {})], [step.action_cost, true, 3], "用掉一次")
	Astro._end(r)


## 开一次搜索，返回翻到的东西
static func _dig(r: RunState, node: MapNode) -> Array[StringName]:
	node.content.erase("searches")
	node.content.erase(SearchSession.RNG_KEY)
	var s := r.events._search_session(node)
	StarRoad.open(r, s)
	s.searched.connect(r._search_found.bind(node))
	r.events.current_search = s
	var got: Array[StringName] = []
	got.assign((s.search()["found"] as Array).filter(func(id: StringName) -> bool: return not OldCharm.DUSTY.has(id)))     # 蒙尘的护符另抽、排在最后，不算这一次翻的
	r.events.current_search = null
	return got


static func _spots(r: RunState) -> Array[MapNode]:
	var out: Array[MapNode] = []
	for id in r.map.node_ids():
		var n := r.map.get_node(id)
		if StarRoad.plain(n):
			n.content["search_curve"] = [0.0]
			out.append(n)
	return out


static func _forget(r: RunState, spots: Array[MapNode]) -> void:
	r.map.layout_meta.erase(StarRoad.USED)
	r.map.layout_meta.erase(StarRoad.LIGHT)
	for n in spots:
		n.content.erase(StarRoad.DONE)


static func run_search(t: TestCase) -> void:
	t.begin("留白、淘金、拣货：每张图 2 个搜索点；别的点、没摆成时翻到的和原来一件不差")
	var r := _start(t)
	var spots := _spots(r)
	t.check(spots.size() >= 6, "普通搜索点 %d 个" % spots.size())
	for n in spots:
		_dig(r, n)     # 藏着的碎块头一次就翻走，后面几遍才好比
	var plain := spots.map(func(n: MapNode) -> Array[StringName]: return _dig(r, n))
	for row: Array in [["ACDBA", 2], ["ACDBAB", 3], ["BACDB", 2], ["BACDBB", 3], ["BDCAB", 2], ["BDCABB", 3]]:
		var id: String = row[0].left(5)
		_lay(t, r, row[0])
		_forget(r, spots)
		for i in spots.size():
			var got := _dig(r, spots[i])
			var was: Array[StringName] = plain[i]
			if i >= row[1]:
				t.eq(got, was, "%s 次数用完，第 %d 个点照旧" % [row[0], i])
				continue
			if id == "ACDBA":
				t.eq([got.slice(0, was.size()), got.size()], [was, was.size() + 1], "多一件，前面的照旧")
				continue
			t.eq([got.size(), got.slice(1)], [was.size(), was.slice(1)], "只动头一件")
			if got[0] != was[0]:
				t.check(StarRoad.better(r, id, got[0], was[0]), "%s 换成更好的：%s → %s" % [id, was[0], got[0]])
		t.eq(StarRoad.left(r, id, StarRoad.active(r)[id]), 0, "%s 用完" % row[0])
	_lay(t, r, "ACDBA")
	_forget(r, spots)
	var first := _dig(r, spots[0])
	var again := _dig(r, spots[0])
	t.eq([first.size(), again.size()], [plain[0].size() + 1, plain[0].size()], "同一个点再搜，不再给")
	var node := MapNode.from_dict(JSON.parse_string(JSON.stringify(spots[0].to_dict())))
	t.eq(_dig(r, node), plain[0], "读档也不再给")
	_lay(t, r, "ACDB")
	_forget(r, spots)
	t.eq(_dig(r, spots[0]), plain[0], "少一枚就断开")
	Astro._end(r)


static func run_search_more(t: TestCase) -> void:
	t.begin("留白：背得重就不给，多一枚地放宽 5 个百分点，多一枚风搜索少花 1 点")
	var r := _start(t)
	var spots := _spots(r)
	var big := _ore(t, r, 6, Vector2i(5, 3))
	var cap := r.carry_capacity()
	for row: Array in [["ACDBA", 65], ["ACDBAA", 70]]:
		_lay(t, r, row[0])
		for over in 2:
			_forget(r, spots)
			var it := r.board.get_item(big)
			it.state[ItemInstance.WEIGHT_ADD_KEY] = int(it.state.get(ItemInstance.WEIGHT_ADD_KEY, 0)) + floori(cap * row[1] / 100.0) + over - r.carry_weight()
			_dig(r, spots[0])
			t.eq(StarRoad.left(r, "ACDBA", {}), 1 + over, "%s 背了上限的 %d%%%s" % [row[0], row[1], "多 1" if over else ""])
	r.board.remove(big)
	_forget(r, spots)
	t.eq(StarRoad.sooner(r, spots[0]), 0, "没有多出来的风")
	_lay(t, r, "ACDBAD")
	t.eq([StarRoad.sooner(r, spots[0]), r.events._sooner(spots[0], 3), r.events._sooner(spots[0], 1)], [1, 2, 1], "少花 1 点，最少 1 点")
	_dig(r, spots[0])
	t.eq(StarRoad.sooner(r, spots[0]), 0, "这个点用过了")

	t.begin("淘金：多一枚地，留下的那件走 2 步里轻 25%；多一枚风比两件；多一枚火多抽一件")
	_lay(t, r, "BACDBA")
	_forget(r, spots)
	_dig(r, spots[0])
	var rows: Array = r.map.layout_meta.get(StarRoad.LIGHT, [])
	t.eq([rows.size(), rows[0][1], rows[0][2]] if not rows.is_empty() else [], [1, 25, 2], "记着轻几步")
	var step := _next(r)
	StarRoad.stepped(r, step, false)
	t.eq(int(r.map.layout_meta[StarRoad.LIGHT][0][2]), 1, "走一步")
	StarRoad.stepped(r, step, false)
	t.check(not r.map.layout_meta.has(StarRoad.LIGHT), "走完两步")
	big = _ore(t, r, 60, Vector2i(5, 3))
	_lay(t, r, "BACD")
	_fill(r, big, 5)
	t.check(int(r.travel.quote(step, 0).star_cut) == 0, "没有轻着的")
	r.map.layout_meta[StarRoad.LIGHT] = [[big, 25, 1]]
	var one := r.travel.quote(step, 0)
	var two := r.travel.quote(step, 0, -1, {}, -1, 0, int(one.stars))
	t.eq([int(one.actions), int(two.actions), one.star_used], [step.action_cost, step.action_cost * 2, false], "轻着的这一步不翻倍，下一步照翻，不用掉压舱")
	t.eq([Numbers.more("BACDB", {"D": 1})["slots"], Numbers.main("BACDB", {"C": 1})], [2, 3], "数字")

	t.begin("停用、说明")
	_lay(t, r, "BDCAB")
	r.star_core.set_enabled("BDCAB", false)
	t.eq(StarRoad.active(r), {}, "停用")
	r.star_core.set_enabled("BDCAB", true)
	t.check(StarRoad.tip(r, "BDCAB").contains("2"), StarRoad.tip(r, "BDCAB"))
	Astro._end(r)


static func run_god(t: TestCase) -> void:
	t.begin("拿了【渎神】：火地水风火、火风水地火借的是神牌，不再另给专精、轮舞")
	var r := Astro._start(t, [StarGods.GOD])
	for order: String in ["CABDC", "CDBAC"]:
		_lay(t, r, order)
		var spec := r.compile_player(true)
		t.check(spec.stars == null, order)
		t.check(not StarLinesFill.laid_out(r).has(order), "开关只有神牌那一个")
	Astro._end(r)
#endregion

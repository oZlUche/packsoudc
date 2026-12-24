## ASTRO-GOD-01 渎神（docs/plans/2026-12-17-astrologer-mutations.md）：四条次序各走一次；负重 30/48 给 30 金、18 经验；死斗每战只撑一次；
## 同名全盘只生效一次；换名冷却 6 和 10 点；停用、换包、改信、读档不重置；没选时编译结果不变
extends RefCounted

const Astro := preload("res://tests/run/test_astro_more_01.gd")
const Support := preload("res://tests/run/flow_support.gd")
const ONE := StatMath.ONE
const OF := {"A": &"whetstone", "B": &"bandage", "C": &"steam_vent", "D": &"knife"}


static func run(t: TestCase) -> void:
	run_orders(t)
	run_walk(t)
	run_battle(t)
	run_same(t)
	run_cooldown(t)
	run_faith(t)
	run_text(t)


## 把 [param order] 从左到右摆进星轨仪，第五件放在线尾外面（借星读得到）
static func _lay(t: TestCase, r: RunState, order: String) -> void:
	for it: ItemInstance in r.board.items():
		if not it.def.is_bag and it.origin.y == 0 and it.origin.x < 5:
			r.board.remove(it.uid)
	for x in order.length():
		Astro._put(t, r, OF[order[x]], Vector2i(x, 0))


static func _begin(t: TestCase, borrow := true) -> RunState:
	var cards: Array[StringName] = [StarGods.GOD]
	if borrow:
		cards.append(StarColumns.BORROW)
	var r := Astro._start(t, cards)
	r.star_core.own = preload("res://core/inventory/star_distance.gd").new()
	return r


static func run_orders(t: TestCase) -> void:
	t.begin("四条次序各借到自己那张；反过来、断开都不算")
	var r := _begin(t)
	t.eq(StarGods.active(r), [] as Array[StringName], "空盘")
	for order: String in StarGods.ORDERS:
		_lay(t, r, order)
		t.eq(StarGods.active(r), [StarGods.ORDERS[order]] as Array[StringName], order)
	_lay(t, r, "BADB")
	t.eq(StarGods.active(r), [] as Array[StringName], "差一枚")
	LevelModule.of(r).taken.erase(String(StarColumns.BORROW))
	_lay(t, r, "CABDC")
	t.eq(StarGods.active(r), [] as Array[StringName], "没有借星，经尺只有四格，五枚接不满")
	Astro._end(r)


static func run_walk(t: TestCase) -> void:
	t.begin("负重 30/48：苦劳 30 金，修行 18 经验；按动身时的负重；走过的地方不给")
	var r := _begin(t, false)
	r.character = CharacterDef.new()
	r.character.weight_capacity = 48
	for order: String in ["BADA", "DACA"]:
		_lay(t, r, order)
		r.star_core.own = preload("res://core/inventory/star_distance.gd").new()
		_weigh(t, r)
		t.eq([r.carry_weight(), r.carry_capacity()], [30, 48], "负重")
		for first in [true, false]:
			var gold := r.wallet.balance
			var lv := LevelModule.of(r)
			var n := lv.history.size()
			StarGods.set_out(r)
			var stone := Astro._put(t, r, &"whetstone", Vector2i(4, 3)) if first else 0
			StarGods.arrived(r, first)
			if first:
				r.board.remove(stone)
			var xp: Array = lv.history.slice(n).map(func(h: Dictionary) -> float: return snappedf(float(h["gained"]) / lv.mult(), 0.1))
			t.eq([r.wallet.balance - gold, xp], ([30, []] if order == "BADA" else [0, [18.0]]) if first else [0, []], "%s，头一回：%s" % [order, first])
	Astro._end(r)

	t.begin("真的走一步：到了新地方就给")
	r = _begin(t, false)
	r.character = CharacterDef.new()
	r.character.weight_capacity = 48
	_lay(t, r, "DACA")
	var want := r.carry_capacity() - r.carry_weight()
	t.check(r.step_to(r.travel.available_moves()[0]), "走一步")
	var got := LevelModule.of(r).history.filter(func(h: Dictionary) -> bool: return String(h["source"]).ends_with("star_god"))
	t.eq(got.size(), 1 if want > 0 else 0, "修行给过一次")
	t.check(not r.map.layout_meta.has(StarGods.STEP), "用掉了")
	Astro._end(r)


## 右下的包里放一块石头，凑成 30/48
static func _weigh(t: TestCase, r: RunState) -> void:
	for it: ItemInstance in r.board.items():
		if it.def.id == &"ballast":
			r.board.remove(it.uid)
	var stone := r.items.get_def(&"whetstone").duplicate() as ItemDef
	stone.id = &"ballast"
	stone.weight = 1
	r.character.weight_capacity += 48 - r.carry_capacity()
	stone.weight = 30 - r.carry_weight()
	t.check(r.board.place(ItemInstance.create(stone), Vector2i(0, 3)), "压重")


static func run_battle(t: TestCase) -> void:
	t.begin("困兽：每失去 1% 生命，所有属性 +0.5%；死斗：归零后撑 3 秒，一场一次")
	var r := _begin(t)
	_lay(t, r, "CABDC")
	var spec := r.compile_player(true)
	var rage: Array = spec.set_rules.filter(func(x: AbilityRule) -> bool: return x.effects[0] is BruteRage)
	t.eq([rage.size(), (rage[0].effects[0] as BruteRage).cornered_per, (rage[0].effects[0] as BruteRage).hp_per_stack], [1, 0.5, 0.0], "只有困兽，没有怒气")
	var foe := BattleCompiler.compile(_armed(r), CompileInput.of(CombatantBaseline.with_hp(100000)))
	var seen := {}
	for e in BattleSim.run(spec, foe, _rng(), 30.0).log:
		if e.side == 0 and e.name in [BattleEvent.STATUS_APPLIED, BattleEvent.STATUS_STACKED]:
			seen[e.get_name(&"buff")] = true
	t.eq([seen.has(BruteRage.CORNERED_ID), seen.has(BruteRage.BUFF_ID)], [true, false], "战斗里挂上困兽，不挂怒气")
	_lay(t, r, "CDBAC")
	r.star_core.own = preload("res://core/inventory/star_distance.gd").new()
	spec = r.compile_player(true)
	t.eq(spec.undying_sec, 3.0, "撑 3 秒")
	var held := BattleSim.run(spec, foe, _rng(), 200.0).log.filter(func(e: BattleEvent) -> bool: return e.side == 0 and String(e.payload.get("effect", "")) == "undying")
	t.eq(held.size(), 1, "只撑一次")
	Astro._end(r)


static func _rng() -> RandomNumberGenerator:
	var out := RandomNumberGenerator.new()
	out.seed = 9
	return out


static func _armed(r: RunState) -> GridInventory:
	var g := GridInventory.new(Vector2i(4, 4), 9, false)
	for x in 3:
		g.place(ItemInstance.create(r.items.get_def(&"shortsword")), Vector2i(x, 0), 0)
	return g


## 星轨仪和借来的经尺摆同一条
static func run_same(t: TestCase) -> void:
	t.begin("同名全盘只生效一次；两条不同的可以同时借；普通星轨让位")
	var r := _begin(t, false)
	_loan(r)
	_lay(t, r, "BADA")
	for x in 4:
		Astro._put(t, r, OF["BADA"[x]], Vector2i(x, 5))
	t.eq(StarGods.active(r), [StarGods.TOIL] as Array[StringName], "两块盘都是苦劳：一次")
	StarGods.set_out(r)
	t.eq(r.map.layout_meta[StarGods.STEP], {"gold": r.carry_weight()}, "只给一份")
	r.star_core.own = preload("res://core/inventory/star_distance.gd").new()
	_lay(t, r, "DACA")
	t.eq(StarGods.active(r), [StarGods.PRACTICE, StarGods.TOIL] as Array[StringName], "各借各的")
	Astro._end(r)


## 底下加一块借来的经尺（不带牌时照旧读石座、负重前行）
static func _loan(r: RunState) -> ItemInstance:
	for it: ItemInstance in r.board.items().duplicate():
		if it.def.is_bag and not it.is_pinned():
			r.board.remove(it.uid)
	var loan := ItemInstance.create(r.items.get_def(&"bag_star_ruler"))
	loan.state["star_loan"] = true
	r.board.place(loan, Vector2i(0, 5))
	loan.set_pinned(true, true)
	r.star_core.borrow(loan.uid)
	return loan


static func run_cooldown(t: TestCase) -> void:
	t.begin("换名：头一次免费，四枚 6 点、五枚 10 点；等的时候旧的摆着还算旧的；停用、换包、读档不重置")
	var r := _begin(t)
	_lay(t, r, "BADA")
	StarGods.active(r, true)
	t.eq([r.star_core.own.remaining(0), StarGods.active(r)], [0, [StarGods.TOIL] as Array[StringName]], "头一次免费")
	_lay(t, r, "DACA")
	StarGods.active(r)
	t.eq(r.star_core.own.remaining(0), 0, "只是看看：不记")
	StarGods.active(r, true)
	t.eq([r.star_core.own.remaining(0), StarGods.active(r)], [6, [StarGods.PRACTICE] as Array[StringName]], "换四枚：6 点，当场生效")
	_lay(t, r, "CABDC")
	t.eq([StarGods.active(r, true), StarGods.laid_out(r)], [[] as Array[StringName], [["CABDC", 6]]], "还没到：不生效，写着差几点")
	r.star_core.set_enabled("DACA", false)
	r.star_core.set_enabled("DACA", true)
	Astro._clear(r)
	_lay(t, r, "CABDC")
	t.eq(StarGods.laid_out(r), [["CABDC", 6]], "停用再开、换一块星轨仪：没重置")
	var back := preload("res://core/run/star_core_state.gd").new()
	back.restore(JSON.parse_string(JSON.stringify(r.star_core.to_dict())))
	t.eq([back.own.remaining(0), back.own.locked_id(0)], [6, "DACA"], "读档：没重置")
	r.choose_starting_faith(&"earth")
	t.eq(StarGods.active(r, true), [] as Array[StringName], "信了神：停")
	r.star_core.travel(5)
	r.choose_starting_faith(&"")
	t.eq(StarGods.laid_out(r), [["CABDC", 1]], "回到无信：照旧等")
	r.star_core.travel(1)
	t.eq([StarGods.active(r, true), r.star_core.own.remaining(0)], [[StarGods.CORNERED] as Array[StringName], 10], "换五枚：10 点")
	r.star_core.set_enabled("CABDC", false)
	t.eq([StarGods.active(r), StarGods.laid_out(r).size()], [[] as Array[StringName], 1], "停用：不借，开关还看得见")
	t.check(r.star_core.to_dict()["disabled"].has("CABDC"), "停用进存档")
	Astro._end(r)

	t.begin("拿牌时线上已经是石座：换成神牌要算换名")
	r = _begin(t)
	_lay(t, r, "AA")
	RoleRun.of(r).card_taken(r, StarGods.GOD)
	_lay(t, r, "BADA")
	StarGods.active(r, true)
	t.eq(r.star_core.own.remaining(0), 6, "6 点")
	Astro._end(r)


static func run_faith(t: TestCase) -> void:
	t.begin("没选、别的角色：什么都不多")
	var r := _begin(t)
	_lay(t, r, "CDBAC")
	t.eq(r.compile_player(true).undying_sec, 3.0, "拿着")
	r.character_id = &"brutus"
	t.eq(r.compile_player(true).undying_sec, 0.0, "别的角色")
	r.character_id = &"astrologer"
	LevelModule.of(r).taken.erase(String(StarGods.GOD))
	var spec := r.compile_player(true)
	t.eq([spec.undying_sec, spec.set_rules.any(func(x: AbilityRule) -> bool: return x.effects[0] is BruteRage)], [0.0, false], "没选")
	StarGods.set_out(r)
	t.check(not r.map.layout_meta.has(StarGods.STEP) and not r.star_core.to_dict().has("own"), "不往存档里写")
	t.check(LevelModule.of(r).rules().is_qual(StarGods.GOD) and LevelModule.of(r).eligible(StarGods.GOD), "出在质变位")
	Astro._end(r)


static func run_text(t: TestCase) -> void:
	t.begin("牌面：四条次序都写着，摆出来的标明；战前增益栏写困兽、死斗")
	var r := _begin(t)
	_lay(t, r, "CDBAC")
	var said := LevelModule.of(r).card_text(StarGods.GOD)
	for order: String in StarGods.ORDERS:
		t.check(StarGods.god_name(r, order) in said, "写着 " + order)
	t.check(said.count(UiText.t("astro.god_on")) == 1 and not "{" in said, "只有一条标着已借到：%s" % said)
	t.eq(StarGods.notes(r).size(), 1, "增益栏一条")
	Astro._end(r)

## P05-3 白绿返修（Codex 1dedd42dc）：宝石化和提炼 / 破损的组合估价 —— 单价 =（基础 + 提炼加值）× 宝石化倍率，破损最后只结算一次。
## 先后顺序不同结果必须一样；存读档、基地实卖、局内卖与离店回购、合并、旧档都走一遍。期望值按配置在这里独立手算，不写死
extends RefCounted

const G := preload("res://tests/run/test_god_cards_388.gd")
const T := preload("res://tests/run/test_p05_shop_stack.gd")
const REFINE := &"god_earth_refine"


## 棋盘上只留 [param inst]（包留着，格子在包里）：宝石化只能挑到它
static func _solo(run: RunState, inst: ItemInstance) -> bool:
	for v in run.board.items():
		if not run.board.acts_as_bag((v as ItemInstance).def):
			run.board.remove((v as ItemInstance).uid)
	return run.board.try_add(inst)


## 碎：真路径把次数耗尽（魔晶石没有 broken_into，碎了还是它自己，WearModule.shatter 不换东西）
static func _break(inst: ItemInstance) -> void:
	inst.spend_charge(inst.charges())


static func _gem(run: RunState, inst: ItemInstance) -> void:
	EarthHeavenPerk._gem(LevelModule.of(run), run)
	assert(run.board.has_item(inst.uid))


## 提炼到一共 [param k] 张（真路径：拿牌 → 背包里的结晶重记）
static func _refine(run: RunState, k: int) -> void:
	var lv := LevelModule.of(run)
	lv.taken[String(REFINE)] = k
	EarthHeavenPerk.on_pick(lv, REFINE)


## 手算：基地估价（= 基地回收价，结晶是贵重品，全额）
static func _hand_base(def: ItemDef, unit: int, n: int, broken: bool) -> int:
	var full := unit * n
	return maxi(1, roundi(float(full) * def.wear.broken_value_ratio)) if broken else full


## 手算：卖给局内商人到手多少
static func _hand_shop(def: ItemDef, unit: int, n: int, broken: bool, r: EconomyRules) -> int:
	var p := float(T._unit_price(def, unit, r))
	if broken:
		p = maxf(1.0, roundf(p * def.wear.broken_value_ratio))
	return floori(p * float(n) * r.shop_sell_ratio)


static func _json_back(inst: ItemInstance, items: ItemDatabase) -> ItemInstance:
	return ItemInstance.from_dict(JSON.parse_string(JSON.stringify(inst.to_dict())), items)


## 一件在各处的价：基地估价、基地真卖、三套局内规则的卖价、存读档后的同一组数
static func _prices(inst: ItemInstance, items: ItemDatabase) -> Array:
	var out: Array = [ItemValue.of_instance(inst)]
	var m := MetaState.new(GameFlow.load_meta_rules())
	var copy := ItemInstance.from_dict(inst.to_dict(), items)
	copy.uid = m.allocate_uid()
	out.append(m.sell_item(copy.uid) if m.warehouse.try_add(copy, true) else -2)
	for rid in T.RULES:
		out.append(ShopSession.sell_price_for(inst.def, inst, T._rules(rid)))
	return out


static func _hand_prices(def: ItemDef, unit: int, n: int, broken: bool) -> Array:
	var out: Array = [_hand_base(def, unit, n, broken), _hand_base(def, unit, n, broken)]
	for rid in T.RULES:
		out.append(_hand_shop(def, unit, n, broken, T._rules(rid)))
	return out


static func run_fire_orders(t: TestCase) -> void:
	t.begin("P05-3 组合估价 · 魔晶石 破损 × 宝石化（含两次）各种先后：基地估价 / 基地实卖 / 三套局内卖价一样，等于手算；存读档后不变")
	var run: RunState = G._start(71, &"earth")
	if run == null or LevelModule.of(run) == null:
		t.check(false, "开局")
		return
	var def := run.items.get_def(&"fire_crystal")
	var v := ItemValue.of(def)
	var orders := {
		"只碎": ["break"], "碎→宝石化": ["break", "gem"], "宝石化→碎": ["gem", "break"],
		"宝石化×2→碎": ["gem", "gem", "break"], "碎→宝石化×2": ["break", "gem", "gem"], "宝石化→碎→宝石化": ["gem", "break", "gem"],
		"只宝石化": ["gem"],
	}
	var seen := {}
	for k in orders:
		var inst := ItemInstance.create(def)
		if not _solo(run, inst):
			t.check(false, "%s：棋盘放得下" % k)
			continue
		var gems := 0
		for step in orders[k]:
			if step == "gem":
				_gem(run, inst)
				gems += 1
			else:
				_break(inst)
		var unit := v * (1 << gems)
		var want := _hand_prices(def, unit, 1, inst.is_broken())
		t.eq(_prices(inst, run.items), want, "%s：基地 %d、实卖 %d、局内 %s（单价 %d = %d × %d）" % [k, want[0], want[1], str(want.slice(2)), unit, v, 1 << gems])
		var back := _json_back(inst, run.items)
		t.eq(_prices(back, run.items), want, "%s：存读档后不变" % k)
		var sig := "%d:%s" % [gems, str(inst.is_broken())]
		if seen.has(sig):
			t.eq(want, seen[sig], "%s：和同样组合的另一种先后一样" % k)
		seen[sig] = want
	var b1: Array = seen.get("1:true", [])
	t.check(b1.size() == 5 and int(b1[0]) == maxi(1, roundi(float(v * 2) * def.wear.broken_value_ratio)) and int(b1[0]) > int(seen["0:true"][0]), "碎了再宝石化 = 先宝石化再碎：基地 %s，比只碎（%s）多" % [str(b1.slice(0, 1)), str(seen["0:true"].slice(0, 1))])
	run.dispose()


static func run_earth_orders(t: TestCase) -> void:
	t.begin("P05-3 组合估价 · 5 枚大地结晶 提炼 × 宝石化 各种先后（含压缩时就带提炼）：价值、重量同一个形状，基地 / 局内卖价 = 手算；存读档后不变")
	var run: RunState = G._start(71, &"earth")
	var lv := LevelModule.of(run) if run != null else null
	if lv == null:
		t.check(false, "开局")
		return
	var def := run.items.get_def(&"earth_crystal")
	var per := roundi(lv.card_value(REFINE, "n"))
	t.check(per > 0, "【提炼】每张加 %d" % per)
	var v := ItemValue.of(def)
	var w := ItemWeight.of(def)
	var orders := {
		"提炼→宝石化": [["refine", 1], ["gem"]], "宝石化→提炼": [["gem"], ["refine", 1]],
		"宝石化→提炼→宝石化": [["gem"], ["refine", 1], ["gem"]], "提炼→宝石化→再提炼": [["refine", 1], ["gem"], ["refine", 2]],
		"压缩时带提炼→宝石化": [["compress", 1], ["gem"]], "只提炼": [["refine", 1]], "只宝石化": [["gem"]],
	}
	var seen := {}
	for k in orders:
		lv.taken.erase(String(REFINE))
		var inst: ItemInstance = null
		var steps: Array = orders[k]
		if steps[0][0] == "compress":
			lv.taken[String(REFINE)] = int(steps[0][1])
			lv.taken["god_earth_compress"] = 1
			var src := ItemInstance.create(run.items.get_def(&"dense_basalt"))
			var cnt := EarthHeavenPerk.crystals_for(src)
			inst = EarthHeavenPerk.compress(run, [src])
			if inst == null or inst.stack_count() != cnt:
				t.check(false, "%s：压出一摞" % k)
				continue
			if run.board.has_item(inst.uid):
				run.board.remove(inst.uid)
			else:
				run.storage.remove(inst.uid)
			steps = steps.slice(1)
		else:
			inst = T._crystal(run.items, 5)
		if not _solo(run, inst):
			t.check(false, "%s：棋盘放得下" % k)
			continue
		var gems := 0
		var refines := int(orders[k][0][1]) if orders[k][0][0] == "compress" else 0
		for step in steps:
			if step[0] == "gem":
				_gem(run, inst)
				gems += 1
			else:
				refines = int(step[1])
				_refine(run, refines)
		var n := inst.stack_count()
		var add := per * refines
		var unit := (v + add) * (1 << gems)
		var want := _hand_prices(def, unit, n, false)
		t.eq(_prices(inst, run.items), want, "%s：%d 枚，单价 (%d + %d) × %d = %d；基地 %d、局内 %s" % [k, n, v, add, 1 << gems, unit, want[0], str(want.slice(2))])
		t.eq(ItemWeight.of_in(inst, null), (w + add) * n * (1 << gems), "%s：重量 (%d + %d) × %d 枚 × %d，和价值同一个形状" % [k, w, add, n, 1 << gems])
		t.eq(_prices(_json_back(inst, run.items), run.items), want, "%s：存读档后不变" % k)
		var sig := "%d:%d:%d" % [n, add, gems]
		if seen.has(sig):
			t.eq(want, seen[sig], "%s：和同样组合的另一种先后一样" % k)
		seen[sig] = want
	t.check(seen.has("5:%d:1" % per) and int(seen["5:%d:1" % per][0]) == (v + per) * 2 * 5, "提炼一次 + 宝石化一次的 5 枚：两种先后都是基地 %d" % ((v + per) * 2 * 5))
	run.dispose()


static func run_shop_trades(t: TestCase) -> void:
	t.begin("P05-3 组合估价 · 宝石化过的碎魔晶石、提炼 + 宝石化的一摞结晶真去局内商人那里卖：报价、双方账 = 手算；离店再来按整摞要价，不能低价买回")
	var run: RunState = G._start(71, &"earth")
	if run == null or LevelModule.of(run) == null:
		t.check(false, "开局")
		return
	var fire := ItemInstance.create(run.items.get_def(&"fire_crystal"))
	_solo(run, fire)
	_break(fire)
	_gem(run, fire)
	var earth := T._crystal(run.items, 5)
	_solo(run, earth)
	_gem(run, earth)
	_refine(run, 1)
	var per := roundi(LevelModule.of(run).card_value(REFINE, "n"))
	var cases := {
		"碎魔晶石·宝石化": [fire, ItemValue.of(fire.def) * 2, 1, true],
		"5 枚结晶·宝石化后提炼": [earth, (ItemValue.of(earth.def) + per) * 2, 5, false],
	}
	for rid in T.RULES:
		var r := T._rules(rid)
		for k in cases:
			var row: Array = cases[k]
			var inst := ItemInstance.from_dict((row[0] as ItemInstance).to_dict(), run.items)
			var want := _hand_shop(inst.def, int(row[1]), int(row[2]), bool(row[3]), r)
			var node := MapNode.new()
			node.id = 5
			node.type = &"shop"
			node.content_seed = 21
			var s := T._shop(run.items, r, inst, 1000, node)
			s.home_board.try_add(inst, true)
			var me := s.wallet.balance
			var him := s.purse
			if not T._offer(s, inst):
				t.check(false, "%s · %s：放上桌" % [rid, k])
				continue
			t.eq(s.goods_right(), want, "%s · %s：报价 %d" % [rid, k, want])
			t.check(s.deal(), "%s · %s：成交" % [rid, k])
			t.eq([s.wallet.balance - me, him - s.purse], [want, want], "%s · %s：玩家 +%d、商人 −%d" % [rid, k, want, want])
			s.leave()
			var again := ShopSession.new(node, r, run.items, Wallet.new(500), 0.3, 1.0)
			again.home_board = GridInventory.new(Vector2i(10, 10), 1, false)
			again.home_ground = ItemStash.new(4, 0)
			var back := again.board.get_item(inst.uid)
			if back == null:
				t.check(false, "%s · %s：再来时还在他棋盘上" % [rid, k])
				continue
			var up := T._unit_price(back.def, int(row[1]), r)
			if bool(row[3]):
				up = maxi(1, roundi(float(up) * back.def.wear.broken_value_ratio))
			var ask := up * int(row[2])
			t.eq(again.tag_price(back), ask, "%s · %s：离店再来要价 %d（一件 %d × %d，碎了的折只打一次）" % [rid, k, ask, up, int(row[2])])
			t.check(ask > want, "%s · %s：买回 %d > 卖得 %d，绕一圈不赚" % [rid, k, ask, want])
	run.dispose()


static func run_merge(t: TestCase) -> void:
	t.begin("P05-3 组合估价 · 合并：宝石化次数 / 提炼次数不同的两摞不叠（不然倍率摊给别的）；一样的叠；旧档读回来认得出的和新记法能叠")
	var items := TestSupport.load_content("free_mode", ["faiths"]).items
	var a := T._crystal(items, 5)
	var b := T._crystal(items, 5)
	t.check(ItemStack.can_merge(a, b), "两摞普通结晶能叠")
	b.state[ItemValue.MULT_KEY] = 2.0
	b.state[ItemWeight.WEIGHT_MULT_KEY] = 2.0
	t.check(not ItemStack.can_merge(a, b), "一摞宝石化过、一摞没有：不叠")
	a.state[ItemValue.MULT_KEY] = 2.0
	a.state[ItemWeight.WEIGHT_MULT_KEY] = 2.0
	t.check(ItemStack.can_merge(a, b), "都宝石化一次：叠")
	b.state[ItemValue.MULT_KEY] = 4.0
	b.state[ItemWeight.WEIGHT_MULT_KEY] = 4.0
	t.check(not ItemStack.can_merge(a, b), "宝石化一次 vs 两次：不叠")
	var r1 := T._crystal(items, 3, 1)
	var r2 := T._crystal(items, 2, 2)
	t.check(not ItemStack.can_merge(r1, r2), "提炼 1 vs 2：不叠")
	var old := ItemInstance.create(items.get_def(&"earth_crystal"))
	old.set_stack(4)
	old.state[ItemValue.FIXED_KEY] = ItemValue.of(old.def) + 1
	old.state[ItemInstance.WEIGHT_ADD_KEY] = 1
	var loaded := _json_back(old, items)
	t.check(loaded != null and ItemStack.can_merge(loaded, T._crystal(items, 1, 1)), "旧档纯提炼（记死 %d）读回来 = 新记法的提炼 1：能叠" % (ItemValue.of(old.def) + 1))


static func run_legacy(t: TestCase) -> void:
	t.begin("P05-3 组合估价 · 旧档：认得出的读成三部分（不重复放大，有依据才变），认不出的原样保留；直接读和存读档读一样")
	var run: RunState = G._start(71, &"earth")
	if run == null:
		t.check(false, "开局")
		return
	var fire := run.items.get_def(&"fire_crystal")
	var earth := run.items.get_def(&"earth_crystal")
	var fv := ItemValue.of(fire)
	var ev := ItemValue.of(earth)
	var br := fire.wear.broken_value_ratio
	var broken_gem := maxi(1, roundi(float(fv) * br)) * 2     # 旧版：先碎、再宝石化写下的整数
	# [名, 定义, 件数, 旧 state, 旧读法的基地价（记的 × 件数），新读法的单价，碎没碎，认成什么]
	var cases := [
		["纯提炼 1 枚", earth, 1, {"value": ev + 1, "weight_add": 1}, ev + 1, ev + 1, false, "refine"],
		["纯提炼 5 枚", earth, 5, {"value": ev + 1, "weight_add": 1}, (ev + 1) * 5, ev + 1, false, "refine"],
		["提炼后宝石化 5 枚（1576bdcf8 记单价）", earth, 5, {"value": (ev + 1) * 2, "weight_add": 1, "weight_mult": 2.0}, (ev + 1) * 2 * 5, (ev + 1) * 2, false, "gem"],
		["旧版一摞宝石化（记成整摞 × 2）", earth, 5, {"value": (ev + 1) * 5 * 2, "weight_add": 1, "weight_mult": 2.0}, (ev + 1) * 10 * 5, (ev + 1) * 10, false, "frozen"],
		["魔晶石 先碎后宝石化", fire, 1, {"value": broken_gem, "charges": 0, "weight_mult": 2.0}, broken_gem, fv * 2, true, "gem_broken"],
		["魔晶石 先宝石化后碎", fire, 1, {"value": fv * 2, "charges": 0, "weight_mult": 2.0}, fv * 2, fv * 2, true, "gem"],
		["魔晶石 宝石化没碎", fire, 1, {"value": fv * 2, "weight_mult": 2.0}, fv * 2, fv * 2, false, "gem"],
		["记死的固定价（碎了也不打折，和以前一样）", fire, 1, {"value": 77, "charges": 0}, 77, 77, false, "frozen"],
	]
	for row in cases:
		var inst := ItemInstance.create(row[1])
		inst.set_stack(int(row[2]))
		for key in (row[3] as Dictionary):
			inst.state[key] = row[3][key]
		var kind: String = row[7]
		var lp := ItemValue.legacy_parts(inst)
		t.eq(String(lp.get("kind", "frozen")), kind, "%s：认成 %s" % [row[0], kind])
		var want := _hand_prices(row[1], int(row[5]), int(row[2]), bool(row[6]))
		t.eq(_prices(inst, run.items), want, "%s：直接读 基地 %d（旧读法 %d）、局内 %s" % [row[0], want[0], row[4], str(want.slice(2))])
		var back := _json_back(inst, run.items)
		t.eq(_prices(back, run.items), want, "%s：存读档读回来一样" % row[0])
		t.eq(back.state.has(ItemValue.FIXED_KEY), kind == "frozen", "%s：读回来%s" % [row[0], "原样保留记死的数" if kind == "frozen" else "改写成三部分"])
		if int(want[0]) != int(row[4]):
			t.check(kind == "gem" and bool(row[6]), "%s：只有「先宝石化后碎」旧读法不对（%d，没打碎了的折）才变成 %d" % [row[0], row[4], want[0]])
	var frozen := ItemInstance.create(earth)
	frozen.set_stack(5)
	frozen.state.merge({"value": (ev + 1) * 10, "weight_add": 1, "weight_mult": 2.0})
	if _solo(run, frozen):
		var before := ItemValue.unit_of(frozen)
		_refine(run, 2)
		t.eq(ItemValue.unit_of(frozen), before, "认不出的那摞再提炼：单价不再往上加（%d）" % before)
		_gem(run, frozen)
		t.eq(ItemValue.unit_of(frozen), before * 2, "再宝石化：在记死的数上 ×2（%d）" % (before * 2))
	else:
		t.check(false, "棋盘放得下")
	run.dispose()

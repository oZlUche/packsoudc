## P05-3 标准制作 · 白绿档（B4、B6 的自动部分）：清单与开关；空仓库、从未打造、没有发现，凭科技、钱和尘做出八张白绿；
## 未开科技、差一尘、差一钱、仓库满一律零改变；尘制不暗扣真料、不记真料首制、没有随机词条；全真料送一次初始词条（白装没有）；
## 混料只抵扣缺的、不算全真料；原有「仅补缺料」那条路不变；提交次数存档往返；每张走一圈不只增不减
extends RefCounted

const Ledger := preload("res://tests/run/p05_ledger.gd")
const S := preload("res://tests/run/flow_support.gd")
const P00 := preload("res://tests/run/test_p00_baseline.gd")
const SLOT := "p05_craft"
const PER_CELL: Array[int] = [5, 12, 30, 75, 200]
const WHITE_GREEN: Array[String] = ["smith_shortsword", "smith_cleaver", "smith_leather_armor", "smith_longsword", "smith_magic_staff",
	"smith_round_shield", "smith_shortbow", "smith_warhammer"]


static func _items() -> ItemDatabase:
	return TestSupport.load_content("free_mode", ["faiths"]).items


static func _recipe(id: String) -> SmithRecipeDef:
	for rec in SmithRecipeDef.load_all():
		if String(rec.id) == id:
			return rec
	return null


## 空仓库、铁匠铺 1 级（默认）、点了魔法杖要的科技、钱和尘都够
static func _meta(funds: int = 10000, dust: int = 10000) -> MetaState:
	var m := MetaState.new(GameFlow.load_meta_rules())
	m.tech_levels["staffcraft"] = 1
	m.funds = funds
	m.dust = dust
	return m


static func _hand_value(def: ItemDef) -> int:
	if def.value > 0:
		return def.value
	return PER_CELL[clampi(def.rarity, 0, 4)] * def.cell_count()


## 手算一张配方全用尘要几点：点名的按基础价，材料格按能顶这一格的最便宜那件
static func _hand_dust(rec: SmithRecipeDef, items: ItemDatabase) -> int:
	var total := 0
	for key in rec.inputs:
		total += _hand_value(items.get_def(StringName(String(key)))) * int(rec.inputs[key])
	for slot in rec.slots():
		var best := -1
		for id in items.ids(true):
			var d := items.get_def(id)
			if SmithRecipeDef.slot_fits(slot, d) and (best < 0 or _hand_value(d) < best):
				best = _hand_value(d)
		total += best * int(slot["count"])
	return total


static func _add(m: MetaState, items: ItemDatabase, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(items.get_def(id))
	inst.uid = m.allocate_uid()
	return inst if m.warehouse.try_add(inst, true) else null


## 一张配方的全部真料放进仓库（材料格放最便宜的那件）
static func _stock(m: MetaState, rec: SmithRecipeDef, items: ItemDatabase) -> void:
	for key in rec.inputs:
		for i in int(rec.inputs[key]):
			_add(m, items, StringName(String(key)))
	for slot in rec.slots():
		var best: ItemDef = null
		for id in items.ids(true):
			var d := items.get_def(id)
			if SmithRecipeDef.slot_fits(slot, d) and (best == null or _hand_value(d) < _hand_value(best)):
				best = d
		for i in int(slot["count"]):
			_add(m, items, best.id)


static func _state(m: MetaState) -> String:
	return JSON.stringify({"ledger": Ledger.snapshot(m), "ops": m.craft_ops, "forged": m.forged_recipes, "codex": m.codex})


static func run_rules(t: TestCase) -> void:
	t.begin("P05-3 · 清单与开关：白 1 张、绿 7 张显式列出；紫金先关（蓝档 P05-3 蓝档开 3 张，test_p05_blue）；产物稀有度等于所在档；其余配方不自动纳入")
	var items := _items()
	var listed: Array[String] = []
	for rec in SmithRecipeDef.load_all():
		if StandardCraft.listed(rec, items):
			listed.append(String(rec.id))
			t.eq(StandardCraft.tier_row(items.get_def(rec.output).rarity).get("recipes", []).has(String(rec.id)), true, "%s 在它产物那一档" % rec.id)
	listed.sort()
	var want := WHITE_GREEN.duplicate()
	want.sort()
	t.eq(listed.filter(func(id: String) -> bool: return items.get_def(_recipe(id).output).rarity <= 1), want, "白绿放行的正好是这 8 张（蓝档见 test_p05_blue）")
	t.eq(StandardCraft.tier_row(4).get("recipes", []), ["smith_grand_magus_staff"], "稀有度 4 只放大魔导杖（P05-3-gold；原「关着」迁到 test_p05_gold.run_off 关档场景）")
	for id in ["smith_copper_ingot", "smith_pendulum_blade", "forge_flame_composite_bow"]:
		var rec := _recipe(id)
		if rec != null:
			t.check(not StandardCraft.listed(rec, items), "%s 不自动纳入" % id)
	var off := StandardCraft.rules().duplicate(true)
	(off["tiers"]["1"] as Dictionary)["on"] = false
	StandardCraft.set_rules_for_test(off)
	t.eq(StandardCraft.why_closed(_meta(), _recipe("smith_cleaver"), items), UiText.t("craft.tier_off"), "关掉绿档：绿配方给「还没开」")
	t.eq(StandardCraft.why_closed(_meta(), _recipe("smith_shortsword"), items), "", "白档不受影响")
	StandardCraft.set_rules_for_test(StandardCraft.load_rules(StandardCraft.PATH))


static func run_empty_warehouse(t: TestCase) -> void:
	t.begin("P05-3 · B4 空仓库尘制：从未打造、没有发现，八张白绿都做得出；扣的钱和尘 = 手算，产物进仓库、新品质 0、没有词条，不记真料首制")
	var items := _items()
	var m := _meta()
	for id in WHITE_GREEN:
		var rec := _recipe(id)
		t.not_null(rec, "%s 在" % id)
		if rec == null:
			continue
		t.check(not m.has_forged(rec.id), "%s 从未打造过" % id)
		var p := StandardCraft.plan(m, rec, StandardCraft.MODE_DUST, items)
		t.eq(String(p["why"]), "", "%s 尘制报价可行" % id)
		t.eq(int(p["dust_cost"]), _hand_dust(rec, items), "%s 报价的尘 = 手算 %d" % [id, _hand_dust(rec, items)])
		var before := Ledger.snapshot(m)
		var ops := m.craft_ops
		var made := StandardCraft.craft(m, rec, StandardCraft.MODE_DUST, items)
		t.not_null(made, "%s 做出来了" % id)
		if made == null:
			continue
		var d := Ledger.diff(before, Ledger.snapshot(m))
		t.eq(int(d["funds"]), -rec.funds, "%s 扣工钱 %d" % [id, rec.funds])
		t.eq(int(d["dust"]), -_hand_dust(rec, items), "%s 扣尘 %d" % [id, _hand_dust(rec, items)])
		t.eq(d["items"], {String(rec.output): 1}, "%s 仓库只多这一件" % id)
		t.check(m.warehouse.has_item(made.uid), "%s 在仓库里" % id)
		t.eq(made.quality(), 0, "%s 标准版 0 档" % id)
		t.check(ItemAffixes.of(made).is_empty(), "%s 没有随机词条" % id)
		t.check(not m.has_forged(rec.id), "%s 不记真料首制" % id)
		t.eq(m.craft_ops, ops + 1, "%s 提交次数 +1" % id)


static func run_zero_change(t: TestCase) -> void:
	t.begin("P05-3 · B4 不能做就零改变：未开科技、差一尘、差一钱、仓库满")
	var items := _items()
	var staff := _recipe("smith_magic_staff")
	var cleaver := _recipe("smith_cleaver")
	var cases := {}
	var no_tech := _meta()
	no_tech.tech_levels.erase("staffcraft")
	cases["未开科技（魔法杖）"] = [no_tech, staff]
	cases["差一尘"] = [_meta(10000, _hand_dust(cleaver, items) - 1), cleaver]
	cases["差一钱"] = [_meta(cleaver.funds - 1, 10000), cleaver]
	var full := _meta()
	while _add(full, items, &"iron_ore") != null:
		pass
	cases["仓库满"] = [full, cleaver]
	for k in cases:
		var m := cases[k][0] as MetaState
		var rec := cases[k][1] as SmithRecipeDef
		var was := _state(m)
		var p := StandardCraft.plan(m, rec, StandardCraft.MODE_DUST, items)
		t.check(String(p["why"]) != "", "%s：报价给理由（%s）" % [k, p["why"]])
		t.check(StandardCraft.craft(m, rec, StandardCraft.MODE_DUST, items) == null, "%s：提交被拒" % k)
		t.eq(_state(m), was, "%s：钱、尘、仓库、提交次数、首制、图鉴都没变" % k)


static func run_dust_no_hidden(t: TestCase) -> void:
	t.begin("P05-3 · 尘制不暗扣真料：仓库里有真料，选尘制照样一件不动")
	var items := _items()
	var m := _meta()
	var rec := _recipe("smith_round_shield")
	_stock(m, rec, items)
	var mats := m.warehouse.items().size()
	var made := StandardCraft.craft(m, rec, StandardCraft.MODE_DUST, items)
	t.not_null(made, "做出来了")
	t.eq(m.warehouse.items().size(), mats + 1, "真料一件没少，多了成品")


static func run_real(t: TestCase) -> void:
	t.begin("P05-3 · B6 全真料：扣真料，记真料首制，新品质；绿装从普通池送一次初始词条（1 条、来源 real、合法）；白装没有槽也不送，并说明")
	var items := _items()
	for id in WHITE_GREEN:
		var rec := _recipe(id)
		var m := _meta()
		_stock(m, rec, items)
		var p := StandardCraft.plan(m, rec, StandardCraft.MODE_REAL, items)
		t.eq(String(p["why"]), "", "%s 全真料可行" % id)
		t.check(bool(p["full_real"]), "%s 算全真料" % id)
		var before := Ledger.snapshot(m)
		var made := StandardCraft.craft(m, rec, StandardCraft.MODE_REAL, items)
		t.not_null(made, "%s 做出来了" % id)
		if made == null:
			continue
		var d := Ledger.diff(before, Ledger.snapshot(m))
		t.eq(int(d["dust"]), 0, "%s 不扣尘" % id)
		t.eq(int((d["items"] as Dictionary).get(String(rec.output), 0)), 1, "%s 多一件成品" % id)
		t.check(m.has_forged(rec.id), "%s 记真料首制" % id)
		t.check(not made.legacy_quality(), "%s 不是旧品质" % id)
		var aff := ItemAffixes.of(made)
		if items.get_def(rec.output).rarity == 0:
			t.check(aff.is_empty(), "白装没有词条")
			t.eq(String(p["notice"]), UiText.t("craft.no_slot"), "白装说明：没有槽")
		else:
			t.check(bool(p["roll"]), "%s 报价写明送词条" % id)
			t.eq(String(aff.get("src", "")), ItemAffixes.SRC_REAL, "%s 词条来源 real" % id)
			t.eq((aff.get("rolls", []) as Array).size(), 1, "%s 正好 1 条" % id)
			t.eq(ItemAffixes.problems(made.def, aff, items), [], "%s 词条合法" % id)


static func run_seed(t: TestCase) -> void:
	t.begin("P05-3 · 随机只看提交次数：预览不推进；同一次提交号出同一条；不同提交号可以不同")
	var items := _items()
	var rec := _recipe("smith_cleaver")
	var got: Array[String] = []
	for k in 2:
		var m := _meta()
		_stock(m, rec, items)
		for i in 5:
			StandardCraft.plan(m, rec, StandardCraft.MODE_REAL, items)
		t.eq(m.craft_ops, 0, "预览 5 次，提交次数还是 0")
		var made := StandardCraft.craft(m, rec, StandardCraft.MODE_REAL, items)
		got.append(JSON.stringify(ItemAffixes.of(made)))
	t.eq(got[0], got[1], "两份一样的档，第 1 次提交出同一条")
	var seen := {}
	for op in range(1, 41):
		seen[JSON.stringify(ItemAffixes.roll(items.get_def(&"cleaver"), StandardCraft.seed_of(op), ItemAffixes.SRC_REAL, items))] = true
	t.check(seen.size() > 1, "40 个提交号出了 %d 种结果" % seen.size())


static func run_mixed(t: TestCase) -> void:
	t.begin("P05-3 · B6 混料：真料有几件扣几件，缺的用尘只抵扣缺的；不算全真料、不送词条、不记真料首制")
	var items := _items()
	var rec := _recipe("smith_warhammer")     # 铁矿 ×2 + 橡木 ×1
	var m := _meta()
	_add(m, items, &"iron_ore")
	var p := StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)
	t.eq(String(p["why"]), "", "混料可行")
	t.eq(p["dust"], {"iron_ore": 1, "oak_log": 1}, "尘补缺的：铁矿 1、橡木 1")
	t.check(not bool(p["full_real"]) and not bool(p["roll"]), "不算全真料、不送词条")
	t.eq(String(p["notice"]), UiText.t("craft.mixed"), "说明：混料")
	var hand := _hand_value(items.get_def(&"iron_ore")) + _hand_value(items.get_def(&"oak_log"))
	t.eq(int(p["dust_cost"]), hand, "尘 = 手算 %d" % hand)
	var before := Ledger.snapshot(m)
	var made := StandardCraft.craft(m, rec, StandardCraft.MODE_MIXED, items)
	t.not_null(made, "做出来了")
	var d := Ledger.diff(before, Ledger.snapshot(m))
	t.eq(d["items"], {"iron_ore": -1, "warhammer": 1}, "扣了那 1 件铁矿，多了战锤")
	t.eq(int(d["dust"]), -hand, "扣尘 %d" % hand)
	t.check(ItemAffixes.of(made).is_empty(), "没有词条")
	t.check(not m.has_forged(rec.id), "不记真料首制")
	var real := _meta()
	_stock(real, rec, items)
	var p2 := StandardCraft.plan(real, rec, StandardCraft.MODE_MIXED, items)
	t.check(bool(p2["full_real"]) and (p2["dust"] as Dictionary).is_empty(), "料全时选混料 = 全真料（不用尘）")


static func run_old_path(t: TestCase) -> void:
	t.begin("P05-3 · 原有「仅补缺料」不变：没真料打过的配方，旧路用尘照旧被拒；旧路产物照品质开关")
	var items := _items()
	var m := _meta()
	var rec := _recipe("smith_cleaver")
	var was := _state(m)
	t.eq(Smithy.can_forge(m, rec, items, {"copper_ingot": 1, "iron_ore": 1}), UiText.t("smithy.dust_not_forged"), "旧路：没打过不能用尘")
	t.check(Smithy.forge(m, rec, items, {"copper_ingot": 1, "iron_ore": 1}) == null, "旧路提交被拒")
	t.eq(_state(m), was, "什么也没动")
	t.check(Smithy.forge(m, rec, items, {}, {}, true) == null, "标准制作的旗子不带挑料表：拒")


static func run_save(t: TestCase) -> void:
	t.begin("P05-3 · 提交次数存档：0 不写键（老档逐字节不变），做过以后往返相同")
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var m := _meta()
	t.check(not MetaSave.to_text(m).contains("craft_ops"), "0 次不写键")
	StandardCraft.craft(m, _recipe("smith_cleaver"), StandardCraft.MODE_DUST, c.items)
	var back := MetaSave.from_text(MetaSave.to_text(m), c.items, c.meta_rules, [])
	t.eq(back.craft_ops, 1, "读回 1 次")
	var text := MetaSave.to_text(back)     # 新建的局外档第一次读回会补齐默认字段，从读回的那份起比
	var again := MetaSave.from_text(text, c.items, c.meta_rules, [])
	t.eq(MetaSave.to_text(again), text, "往返逐字节相同")
	t.eq(again.craft_ops, 1, "再读回还是 1 次")


static func run_loops(t: TestCase) -> void:
	t.begin("P05-3 · 闭环账：八张各走「尘制→卖」「尘制→炼」「全真料→卖」「全真料→炼」，没有一圈只增不减")
	var items := _items()
	var ar := Alchemy.load_rules()
	for id in WHITE_GREEN:
		var rec := _recipe(id)
		for mode in [StandardCraft.MODE_DUST, StandardCraft.MODE_REAL]:
			for exit in ["sell", "dissolve"]:
				var m := _meta()
				if mode == StandardCraft.MODE_REAL:
					_stock(m, rec, items)
				var before := Ledger.snapshot(m)
				var made := StandardCraft.craft(m, rec, mode, items)
				if made == null:
					t.check(false, "%s %s 做得出" % [id, mode])
					continue
				if exit == "sell":
					m.sell_item(made.uid)
				else:
					Alchemy.dissolve(m, [made.uid], ar, items)
				var d := Ledger.diff(before, Ledger.snapshot(m))
				t.check(Ledger.verdict(d) != Ledger.GROW, "%s %s→%s 不只增不减（%s）" % [id, mode, exit, Ledger.describe(d)])


static func run_depart(t: TestCase) -> void:
	t.begin("P05-3 · B4 再出发：尘制的成品能带进新的一局（按来源编号承接），定义和字段不变")
	var c := P00._route_content()
	var f := S.flow(c, SLOT, 0.0)
	f.chapters = GameFlow.load_chapters()
	f.meta.tech_levels["staffcraft"] = 1
	f.meta.funds = 10000
	f.meta.dust = 10000
	f.skip_prologue()
	var made := StandardCraft.craft(f.meta, _recipe("smith_cleaver"), StandardCraft.MODE_DUST, c.items)
	t.not_null(made, "做出切肉刀")
	if made == null:
		S.cleanup(SLOT)
		return
	var picks: Array[int] = [made.uid]
	var s := f.begin(c.chapter, null, 1405, picks)
	t.not_null(s, "出征")
	if s == null:
		S.cleanup(SLOT)
		return
	var found := false
	for inst in s._owned_now():
		var row: Dictionary = s.item_sources.get(str((inst as ItemInstance).uid), {})
		if row.get("source") == "warehouse" and int(row.get("source_uid", -1)) == made.uid:
			found = (inst as ItemInstance).def.id == &"cleaver"
	t.check(found, "局里有这把切肉刀，来源记着仓库里的编号")
	s.dispose()
	S.cleanup(SLOT)


static func run_affix_live(t: TestCase) -> void:
	t.begin("P05-3 · 清单外的绿装（长剑、战锤、短弓、魔法杖）真料词条按品类主属性生效，不休眠；说明面板写对属性")
	var items := _items()
	var r := ItemAffixes.rules()
	for id in [&"longsword", &"warhammer", &"shortbow", &"magic_staff"]:
		var def := items.get_def(id)
		t.eq(ItemAffixes.stat_of(def, r), &"", "%s 不在 P04 清单里" % id)
		var flat := ItemAffixes.value_of(ItemAffixes.FLAT, def, r, ItemAffixes.stat_for(def, ItemAffixes.SRC_REAL, r))
		t.check(flat > 0, "%s 固定值按伤害取 %d" % [id, flat])
		var nums := []
		for with_affix in [false, true]:
			var board := GridInventory.new(Vector2i(6, 6), 0, false)
			var inst := ItemInstance.create(def)
			if with_affix:
				inst.state[ItemAffixes.KEY] = {"v": ItemAffixes.RULES_VERSION, "src": ItemAffixes.SRC_REAL, "slots": 1, "rolls": [{"id": "flat", "value": flat}]}
				t.eq(ItemAffixes.problems(def, ItemAffixes.of(inst), items), [], "%s 这条合法" % id)
			board.place(inst, Vector2i.ZERO, 0)
			nums.append(BattleCompiler.compile_board(board).item_of(inst.uid).stats.total_of(BattleStats.DAMAGE))
		t.eq(int(nums[1]) - int(nums[0]), StatMath.ONE * flat, "%s 伤害多了 %d（生效）" % [id, flat])
	var sword := ItemInstance.create(items.get_def(&"longsword"))
	sword.state[ItemAffixes.KEY] = {"v": ItemAffixes.RULES_VERSION, "src": ItemAffixes.SRC_REAL, "slots": 1, "rolls": [{"id": "flat", "value": 1}]}
	var rows: Array[Dictionary] = []
	BuildTip._affix_rows(sword, null, rows)
	t.check(not rows.is_empty() and String(rows[0].get("text", "")).contains(Glossary.stat_name(BattleStats.DAMAGE)), "说明行写「%s」" % Glossary.stat_name(BattleStats.DAMAGE))


## 一张配方全都能用尘补的「纯尘」请求：挑料表每行一个空数组（非空字典），尘补满每一行
static func _all_dust(rec: SmithRecipeDef, items: ItemDatabase) -> Dictionary:
	var picks := {}
	var dust := {}
	for key in Smithy.line_keys(rec):
		if Alchemy.line_cost(rec, key, items) < 0:
			return {}
		picks[key] = []
		dust[key] = Smithy.line_need(rec, key)
	return {"picks": picks, "dust": dust}


## 科技、铁匠铺等级、资金、尘、空间都给够
static func _ready_for(rec: SmithRecipeDef) -> MetaState:
	var m := _meta(100000, 100000)
	if rec.tech != &"":
		m.tech_levels[String(rec.tech)] = rec.tech_level
	m.facility_levels[Smithy.ID] = maxi(rec.level, 1)
	return m


static func run_entry_gate(t: TestCase) -> void:
	t.begin("P05-3a 静查反馈（Codex #1319）· 制作入口：非空挑料表（每行空数组）+ 足额尘补，档关着 / 名单外 / 蓝及以上都提交不了，直接调铁匠铺也不行，资金、尘、库存、次数、首制记录都不变；开放的白绿照常能做")
	var items := _items()
	var cases := {}
	var off := StandardCraft.rules().duplicate(true)
	(off["tiers"]["1"] as Dictionary)["on"] = false
	cases["绿档关着：%s" % WHITE_GREEN[1]] = {"rec": _recipe(WHITE_GREEN[1]), "rules": off}
	for rec in SmithRecipeDef.load_all():
		var out := items.get_def(rec.output)
		if out == null or StandardCraft.listed(rec, items) or _all_dust(rec, items).is_empty():
			continue
		var kind := "名单外白绿" if out.rarity <= 1 else "蓝及以上"
		if not cases.keys().any(func(k: String) -> bool: return k.begins_with(kind)):
			cases["%s：%s" % [kind, rec.id]] = {"rec": rec, "rules": {}}
	t.check(cases.size() == 3, "三种不合规的都找到了配方（%s）" % ", ".join(cases.keys()))
	for k in cases:
		var rec: SmithRecipeDef = cases[k]["rec"]
		if not (cases[k]["rules"] as Dictionary).is_empty():
			StandardCraft.set_rules_for_test(cases[k]["rules"])
		var req := _all_dust(rec, items)
		var m := _ready_for(rec)
		t.eq(Smithy.can_forge(m, rec, items, req["dust"], false) == "" or Alchemy.dust_open(m, rec), false, "%s：旧路没首制过也不让全尘补（对照）" % k)
		var before := _state(m)
		t.check(String(StandardCraft.plan(m, rec, StandardCraft.MODE_DUST, items, req["picks"])["why"]) != "", "%s：标准入口报价不让做" % k)
		t.check(StandardCraft.craft(m, rec, StandardCraft.MODE_DUST, items, req["picks"]) == null, "%s：标准入口提交不了" % k)
		t.check(Smithy.can_forge(m, rec, items, req["dust"], true) != "", "%s：铁匠铺带 standard 也报不能做" % k)
		t.check(Smithy.forge(m, rec, items, req["dust"], req["picks"], true) == null, "%s：直接调铁匠铺（standard）提交不了" % k)
		t.eq(_state(m), before, "%s：资金、尘、库存、制作次数、首制记录、图鉴都没动" % k)
		StandardCraft.set_rules_for_test(StandardCraft.load_rules(StandardCraft.PATH))
	for id in WHITE_GREEN:
		var rec := _recipe(id)
		var req := _all_dust(rec, items)
		var m := _ready_for(rec)
		var made := Smithy.forge(m, rec, items, req["dust"], req["picks"], true)
		t.check(made != null and made.def.id == rec.output, "%s：开放的白绿用同样的请求能做（正对照）" % id)


static func run_auto_pick_holds(t: TestCase) -> void:
	t.begin("P05-3c U2 · 自动配料：按价值最低、同价按 uid 稳定；锁住、收藏、旧品质（D3）、带词条的不自动吃，报价里列出没用的件数；手挑另说")
	var items := _items()
	var rec := _recipe("smith_shortsword")
	var m := _meta()
	var legacy := _add(m, items, &"iron_ore")
	legacy.set_quality(1)
	var affixed := _add(m, items, &"iron_ore")
	affixed.state[ItemAffixes.KEY] = {"v": 1, "src": "real", "slots": 1, "rolls": []}
	var locked := _add(m, items, &"iron_ore")
	locked.state[ItemInstance.LOCKED_KEY] = true
	var a := _add(m, items, &"iron_ore")
	var b := _add(m, items, &"iron_ore")
	var c := _add(m, items, &"iron_ore")
	var plank := _add(m, items, &"hardwood_plank")
	t.check(legacy.legacy_quality(), "（旧品质件：有品质、没有新体系标记）")
	var p := StandardCraft.plan(m, rec, StandardCraft.MODE_REAL, items)
	t.eq(p["why"], "", "全真料能做")
	t.eq(p["picks"]["iron_ore"], [a.uid, b.uid], "铁矿挑同价里 uid 最小的两块（稳定）")
	t.eq(p["picks"]["hardwood_plank"], [plank.uid], "木板挑那一块")
	t.eq(p["held"], {StandardCraft.HOLD_LOCKED: 1, StandardCraft.HOLD_LEGACY: 1, StandardCraft.HOLD_AFFIXED: 1}, "没用：锁住 1、旧品质 1、带词条 1")
	t.check(StandardCraft.held_text(p["held"]) != "", "报价说明写出没用的（%s）" % StandardCraft.held_text(p["held"]))
	var key := StandardCraft.quote_key(p)
	for i in 3:
		t.eq(StandardCraft.quote_key(StandardCraft.plan(m, rec, StandardCraft.MODE_REAL, items)), key, "第 %d 次报价一样（预览不改东西、排序稳定）" % (i + 2))
	var made := StandardCraft.craft(m, rec, StandardCraft.MODE_REAL, items)
	t.not_null(made, "造了")
	var left := m.warehouse.items().map(func(i: ItemInstance) -> int: return i.uid)
	for keep in [legacy, affixed, locked, c]:
		t.check(left.has(keep.uid), "uid %d 还在（%s）" % [keep.uid, "旧品质" if keep == legacy else ("带词条" if keep == affixed else ("锁住" if keep == locked else "多出来的那块"))])
	t.check(not left.has(a.uid) and not left.has(b.uid) and not left.has(plank.uid), "扣的正是报价里那三件")
	# 只剩不自动吃的：全真料不能做，混料用尘补缺的，照样不碰它们
	m.warehouse.remove(c.uid)
	_add(m, items, &"hardwood_plank")
	var pr := StandardCraft.plan(m, rec, StandardCraft.MODE_REAL, items)
	t.eq(pr["why"], UiText.t("smithy.missing"), "只剩锁住 / 旧品质 / 带词条的铁矿：全真料不够")
	var pm := StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)
	t.eq([pm["why"], pm["picks"]["iron_ore"], pm["dust"].get("iron_ore", 0)], ["", [], 2], "混料：铁矿两块都用尘补，一块不碰")
	# 收藏（按定义）
	m.toggle_favorite(&"hardwood_plank")
	var pf := StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)
	t.eq([pf["picks"]["hardwood_plank"], int(pf["held"].get(StandardCraft.HOLD_FAVORITE, 0))], [[], 1], "收藏的木板不自动吃，记 1 件")
	# 手挑（后置的入口）：玩家点名旧品质那块也能用
	var picked := StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items, {"iron_ore": [legacy.uid]})
	t.eq([picked["why"], picked["picks"]["iron_ore"]], ["", [legacy.uid]], "玩家点名的旧品质件照用（不是自动吃掉）")


static func run_quote_key(t: TestCase) -> void:
	t.begin("P05-3c U2/U3 · 报价指纹：要扣的实物、件数、工钱、尘、做法、送不送词条任一变了，指纹就变；顺序无关")
	var base := {"mode": "real", "why": "", "funds": 40, "dust_cost": 0, "roll": true, "picks": {"iron_ore": [3, 2], "hardwood_plank": [7]}, "dust": {}}
	var k := StandardCraft.quote_key(base)
	var same := base.duplicate(true)
	same["picks"] = {"hardwood_plank": [7], "iron_ore": [2, 3]}
	t.eq(StandardCraft.quote_key(same), k, "uid 顺序、键顺序不同：同一份报价")
	var changes := {
		"换了一件实物": func(q: Dictionary) -> void: q["picks"]["iron_ore"] = [2, 9],
		"少扣一件": func(q: Dictionary) -> void: q["picks"]["iron_ore"] = [2],
		"工钱变了": func(q: Dictionary) -> void: q["funds"] = 41,
		"尘变了": func(q: Dictionary) -> void: q["dust_cost"] = 5,
		"尘补件数变了": func(q: Dictionary) -> void: q["dust"] = {"iron_ore": 1},
		"做法变了": func(q: Dictionary) -> void: q["mode"] = "mixed",
		"不送词条了": func(q: Dictionary) -> void: q["roll"] = false,
		"变得做不了": func(q: Dictionary) -> void: q["why"] = "x",
	}
	for name in changes:
		var q := base.duplicate(true)
		(changes[name] as Callable).call(q)
		t.check(StandardCraft.quote_key(q) != k, "%s：指纹变" % name)

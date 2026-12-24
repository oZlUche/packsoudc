## P05-3 蓝档（Codex 执行单 docs/collaboration/P05-3-blue.md、B5）：探索发现才解锁 —— 局内只记普通搜索真翻出来的、正常战利品新提交的那一份；
## 撤离、战败都并进局外；商店、制作、仓库带入、读档重挂都不算；图鉴、lore 点亮不算。长弓实走：发现 → 战败结算 → 重载 → 尘制 / 真料 / 混料 → 入仓 → 再出发
extends RefCounted

const C := preload("res://tests/run/test_p05_craft.gd")
const F := preload("res://tests/run/test_p04_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const P00 := preload("res://tests/run/test_p00_baseline.gd")
const SLOT := "p05_blue"
const BLUE: Array[String] = ["smith_bloodletter", "smith_longbow", "smith_mage_staff", "smith_plate_cuirass"]
const CLOSED := {"smith_pendulum_blade": "专属工艺", "smith_silver_ingot": "材料锭"}
const ROUTE_SEED := 3     # 普通搜索第一个点搜三次就翻出长弓（scan 1..400：3、35、108）


static func _ready_blue(rec: SmithRecipeDef) -> MetaState:
	var m := C._ready_for(rec)
	m.facility_levels[Smithy.ID] = 2
	return m


static func run_rules(t: TestCase) -> void:
	t.begin("P05-3 蓝档 · 清单：开 4 张（长弓、板甲、放血刀、法师杖），门槛是先发现；钟摆刃、银锭不进名单；紫金关着；产物稀有度 2、主属性和词条池有效；法师杖宝石格必须实物")
	var items := C._items()
	var row := StandardCraft.tier_row(2)
	t.eq([bool(row.get("on", false)), String(row.get("gate", ""))], [true, StandardCraft.GATE_DISCOVERED], "蓝档开着，门槛 discovered")
	var listed: Array[String] = []
	for rec in SmithRecipeDef.load_all():
		var out := items.get_def(rec.output)
		if out != null and out.rarity == 2 and StandardCraft.listed(rec, items):
			listed.append(String(rec.id))
	listed.sort()
	t.eq(listed, BLUE, "蓝档放行的正好是这 4 张")
	for id in BLUE:
		var out := items.get_def(C._recipe(id).output)
		t.eq(out.rarity, 2, "%s 产物是蓝色" % id)
		t.eq(ItemAffixes.exclusion_for(out, ItemAffixes.SRC_REAL), "", "%s 推得出主属性、能有词条" % id)
		t.check(ItemAffixes.initial_span(out, ItemAffixes.SRC_REAL).y > 0, "%s 全真料有初始词条槽" % id)
	for id in CLOSED:
		t.check(not StandardCraft.listed(C._recipe(id), items), "%s 不进名单（%s）" % [id, CLOSED[id]])
	t.eq(StandardCraft.tier_row(4).get("recipes", []), ["smith_grand_magus_staff"], "稀有度 4 只放大魔导杖（原「关着」迁到 test_p05_gold.run_off）")
	var mage := C._recipe("smith_mage_staff")
	t.check(Alchemy.line_cost(mage, "slot:0", items) >= 0, "对照：全局炼金规则没改，法师杖宝石格在补缺路线上照旧能用尘补")
	t.eq(StandardCraft.real_keys(mage), ["slot:0"] as Array[String], "蓝档（二）：标准制作里法师杖宝石格必须实物（test_p05_blue_gem）")
	for id in BLUE:
		if id != "smith_mage_staff":
			t.eq(StandardCraft.real_keys(C._recipe(id)), [] as Array[String], "%s 没有必须实物的行" % id)


static func run_found_sources(t: TestCase) -> void:
	t.begin("P05-3 蓝档 · 局内发现记录：普通搜索、正常战利品记；读档重挂收获、商店成交、仓库带入、对账都不记；存读往返，没有不写键")
	var c := P00._route_content()
	var s := F._start(c, ROUTE_SEED, true)
	if s == null:
		t.check(false, "开局")
		return
	t.check(not s.to_dict().has("found_ids"), "开局还没发现：不写键")
	t.check(s.found_ids.is_empty(), "身上带的不算发现")
	var got := F._dig(s)
	t.check(not got.is_empty(), "普通搜索翻出 %d 件" % got.size())
	for inst in got:
		t.check(s.found_ids.has(String((inst as ItemInstance).def.id)), "%s 记为发现" % (inst as ItemInstance).def.id)
	t.check(s.found_ids.has("longbow"), "种子 %d 第一个搜索点翻出长弓" % ROUTE_SEED)
	var corpse := GridInventory.new(Vector2i(6, 4), 0, false)
	var plate := ItemInstance.create(c.items.get_def(&"plate_cuirass"))
	t.check(corpse.try_add(plate, true), "尸体上一件板甲")
	s._offer_loot(corpse)
	t.check(s.found_ids.has("plate_cuirass"), "正常战利品记为发现")
	var re := GridInventory.new(Vector2i(6, 4), 0, false)
	var blood := ItemInstance.create(c.items.get_def(&"bloodletter"))
	re.try_add(blood, true)
	s._offer_loot(re, false)
	t.check(not s.found_ids.has("bloodletter"), "读档重挂的收获（fresh = false）不记")
	var bought := ItemInstance.create(c.items.get_def(&"mage_staff"))
	s._trade_committed([bought], [], 10, 0, -1)
	t.check(not s.found_ids.has("mage_staff"), "商店买的不记")
	var carried := ItemInstance.create(c.items.get_def(&"pendulum_blade"))
	s.record_source(carried, "warehouse")
	s.storage.insert(carried)
	s.reconcile_owned()
	t.check(not s.found_ids.has("pendulum_blade"), "仓库带入、对账不记")
	var keys := s.found_ids.keys()
	keys.sort()
	s.events.current_search.leave()
	var back := RunSave.from_text(RunSave.to_text(s), s.items, s.enemies, s.sets)
	t.not_null(back, "读回")
	if back != null:
		var bk := back.found_ids.keys()
		bk.sort()
		t.eq(bk, keys, "局中存读：发现记录一条不少")
		t.check(not back.found_ids.has("bloodletter"), "读档时把收获重挂成待拾取也不补记")
		back.dispose()
	s.dispose()


static func _result(found: Array[String], extracted: bool, run_id: String, carried: Array[ItemInstance] = []) -> RunResult:
	var r := RunResult.new()
	r.outcome = &"extracted" if extracted else &"defeated"
	r.run_id = run_id
	r.found = found
	r.carried = carried
	r.lore = Lore.new()
	return r


static func run_absorb(t: TestCase) -> void:
	t.begin("P05-3 蓝档 · 结算：撤离、战败都并进局外；同一局重复结算不再记；局外存读往返；没有不写键，老档读出来是空")
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var m := C._meta()
	t.check(not MetaSave.to_text(m).contains("found_defs"), "没发现过：不写键")
	m.absorb(_result(["longbow"] as Array[String], false, "r1"))
	t.check(m.found_defs.has("longbow"), "战败：没带出也记上")
	m.absorb(_result(["plate_cuirass"] as Array[String], true, "r2"))
	t.check(m.found_defs.has("plate_cuirass"), "撤离：记上")
	var dup := m.absorb(_result(["bloodletter"] as Array[String], false, "r1"))
	t.check(bool(dup.get("duplicate", false)) and not m.found_defs.has("bloodletter"), "同一局重复结算：什么也不记")
	t.eq(m.found_list(), ["longbow", "plate_cuirass"] as Array[String], "排好序")
	var text := MetaSave.to_text(MetaSave.from_text(MetaSave.to_text(m), c.items, c.meta_rules, []))
	var again := MetaSave.from_text(text, c.items, c.meta_rules, [])
	t.eq(again.found_list(), ["longbow", "plate_cuirass"] as Array[String], "读回一样")
	t.eq(MetaSave.to_text(again), text, "往返逐字节相同")
	var d := again.to_dict()
	d.erase("found_defs")
	t.check(MetaState.from_dict(d, c.items, c.meta_rules).found_defs.is_empty(), "老档没有这一项：按没发现过算，不猜")


## 资金、尘、仓库（逐件）、制作次数、首制记录、图鉴
static func _state(m: MetaState) -> String:
	return C._state(m)


static func run_b5_states(t: TestCase) -> void:
	t.begin("P05-3 蓝档 · B5 五种状态（长弓）：未发现 / 仅制造点亮 → 报价、提交、铁匠铺都拒，零变化；仅探索没带出、探索且带出 → 能做；旧档已有首制权益 → 原路照旧能用")
	var items := C._items()
	var rec := C._recipe("smith_longbow")
	var req := C._all_dust(rec, items)
	var cases := {"未发现": "none", "仅制造点亮（图鉴、lore、首制）": "lit", "仅探索没带出（战败结算）": "found", "探索且带出": "carried"}
	for k in cases:
		var m := _ready_blue(rec)
		match String(cases[k]):
			"lit":
				m.codex["longbow"] = 1
				m.lore.meet(&"longbow")
				m.lore.learn_recipe(rec.id)
				m.forged_recipes.append(rec.id)
			"found":
				m.absorb(_result(["longbow"] as Array[String], false, "b5-%s" % k))
			"carried":
				var bow := ItemInstance.create(items.get_def(&"longbow"))
				m.absorb(_result(["longbow"] as Array[String], true, "b5-%s" % k, [bow] as Array[ItemInstance]))
		var open := String(cases[k]) in ["found", "carried"]
		for mode in StandardCraft.MODES:
			if mode == StandardCraft.MODE_REAL:
				continue
			var why := String(StandardCraft.plan(m, rec, mode, items)["why"])
			t.eq(why, "" if open else UiText.t("craft.not_found"), "%s · %s：报价%s" % [k, mode, "能做" if open else "给「还没发现」"])
		if not open:
			var before := _state(m)
			t.check(StandardCraft.craft(m, rec, StandardCraft.MODE_DUST, items) == null, "%s：提交不了" % k)
			t.check(Smithy.forge(m, rec, items, req["dust"], req["picks"], true) == null, "%s：直接调铁匠铺（standard）也不行" % k)
			t.eq(_state(m), before, "%s：资金、尘、仓库、次数、首制、图鉴都没动" % k)
		else:
			var funds := m.funds
			var made := StandardCraft.craft(m, rec, StandardCraft.MODE_DUST, items)
			t.check(made != null and made.def.id == &"longbow" and m.warehouse.has_item(made.uid), "%s：尘制出长弓、进仓库" % k)
			t.eq(funds - m.funds, rec.funds, "%s：扣工钱 %d" % [k, rec.funds])
	# 旧档已有权益：真料打过一次（forged_recipes 里有）—— 原有「仅补缺料」路照旧能用尘补缺的；标准制作照样要先发现
	var old := _ready_blue(rec)
	C._stock(old, rec, items)
	var first := Smithy.forge(old, rec, items)
	t.check(first != null, "旧路：全真料打一次（首制）")
	t.check(old.forged_recipes.has(rec.id), "记下真料首制")
	var keep := ItemInstance.create(items.get_def(&"ironwood_branch"))
	keep.uid = old.allocate_uid()
	old.warehouse.try_add(keep, true)
	t.eq(Smithy.can_forge(old, rec, items, {"fine_fur": 1, "rope_coil": 1, "ironwood_branch": 1}), "", "旧档权益：原路用尘补缺的照旧能做")
	t.eq(String(StandardCraft.plan(old, rec, StandardCraft.MODE_DUST, items)["why"]), UiText.t("craft.not_found"), "旧档权益不顶替发现：标准制作照样要先发现")


static func run_guards(t: TestCase) -> void:
	t.begin("P05-3 蓝档 · 争用、锁定、旧报价、差钱：板甲 2 钢锭只有 1 块 / 锁住的不自动用 / 仓库变了旧报价提交不了 / 差一块钱 —— 都零变化")
	var c := P00._route_content()
	var items := c.items
	var rec := C._recipe("smith_plate_cuirass")
	var m := _ready_blue(rec)
	m.found_defs["plate_cuirass"] = true
	var ingot := C._add(m, items, &"steel_ingot")
	C._add(m, items, &"rivet_box")
	C._add(m, items, &"tanned_leather")
	t.eq(String(StandardCraft.plan(m, rec, StandardCraft.MODE_REAL, items)["why"]), UiText.t("smithy.missing"), "全真料：钢锭只有 1 块，不能一块当两块")
	var mixed := StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)
	t.eq([String(mixed["why"]), int((mixed["dust"] as Dictionary).get("steel_ingot", 0)), (mixed["picks"]["steel_ingot"] as Array).size()], ["", 1, 1], "混料：用这 1 块，尘补 1 块")
	ingot.set_locked(true)
	var locked := StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)
	t.eq([int((locked["dust"] as Dictionary).get("steel_ingot", 0)), (locked["picks"]["steel_ingot"] as Array).has(ingot.uid)], [2, false], "锁住的那块不自动用：尘补 2 块")
	ingot.set_locked(false)
	var f := S.flow(c, SLOT, 0.0)
	f.smith_recipes = SmithRecipeDef.load_all()
	f.meta = m
	var quote := StandardCraft.quote_key(StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items))
	C._add(m, items, &"steel_ingot")
	var before := _state(m)
	t.eq(f.standard_craft(&"smith_plate_cuirass", StandardCraft.MODE_MIXED, quote), UiText.t("craft.quote_changed"), "仓库多了一块钢锭：旧报价提交不了")
	t.eq(_state(m), before, "旧报价：零变化")
	m.funds = rec.funds - 1
	before = _state(m)
	t.eq(f.standard_craft(&"smith_plate_cuirass", StandardCraft.MODE_REAL), UiText.t("smithy.no_funds"), "差一块钱：做不了")
	t.eq(_state(m), before, "差钱：零变化")
	S.cleanup(SLOT)


static func run_longbow_route(t: TestCase) -> void:
	t.begin("P05-3 蓝档 · 长弓实走：铁匠铺 2 级未发现给原因 → 种子 3 普通搜索翻出长弓 → 没带出就战败 → 结算解锁 → 重载 → 尘制入仓 → 带着再出发；另走真料、混料")
	var c := P00._route_content()
	var f := S.flow(c, SLOT, 0.0)
	f.smith_recipes = SmithRecipeDef.load_all()
	f.chapters = GameFlow.load_chapters()
	f.meta.facility_levels[Smithy.ID] = 2
	f.meta.funds = 10000
	f.meta.dust = 10000
	f.skip_prologue()
	var before := _state(f.meta)
	t.eq(f.standard_craft(&"smith_longbow", StandardCraft.MODE_DUST), UiText.t("craft.not_found"), "没探索过：铁匠铺 2 级也给「还没发现」")
	t.eq(_state(f.meta), before, "零变化")
	var s := F._start(c, ROUTE_SEED, true)
	if s == null:
		t.check(false, "开局")
		S.cleanup(SLOT)
		return
	var got := F._dig(s)
	var bow: ItemInstance = null
	for inst in got:
		if (inst as ItemInstance).def.id == &"longbow":
			bow = inst
	t.not_null(bow, "种子 %d：普通搜索翻出长弓" % ROUTE_SEED)
	t.eq(String((s.item_sources.get(str(bow.uid) if bow != null else "", {}) as Dictionary).get("source", "")), "search", "来源记为普通搜索")
	s.events.current_search.leave()
	t.check(s.fail(&"test"), "没带出：这一局战败")
	var r := RunResult.settle(s)
	t.check(r != null and not r.is_extracted() and r.found.has("longbow"), "战败结算里有这次发现")
	t.check(not r.carried.any(func(i: ItemInstance) -> bool: return i.def.id == &"longbow"), "长弓没带出来")
	f.meta.absorb(r)
	t.check(f.save_meta(), "局外存盘")
	s.dispose()
	var g := S.flow(c, SLOT, 0.0, null, true)
	g.smith_recipes = SmithRecipeDef.load_all()
	g.chapters = GameFlow.load_chapters()
	g.meta.facility_levels[Smithy.ID] = 2     # 读档不带科技表时设施等级不读（测试替身），照原样补回
	t.check(g.meta.found_defs.has("longbow"), "重载后还记得发现过长弓")
	t.eq(int(g.meta.codex.get("longbow", 0)), 0, "图鉴没点亮（没带出）")
	var rec := C._recipe("smith_longbow")
	var p := StandardCraft.plan(g.meta, rec, StandardCraft.MODE_DUST, g.items)
	t.eq(String(p["why"]), "", "尘制能做")
	var funds := g.meta.funds
	var dust := g.meta.dust
	t.eq(g.standard_craft(&"smith_longbow", StandardCraft.MODE_DUST, StandardCraft.quote_key(p)), "", "尘制长弓（带报价指纹提交）")
	var made: ItemInstance = null
	for inst in g.meta.warehouse.items():
		if (inst as ItemInstance).def.id == &"longbow":
			made = inst
	t.not_null(made, "长弓进了仓库")
	t.eq([funds - g.meta.funds, dust - g.meta.dust], [rec.funds, int(p["dust_cost"])], "扣工钱 %d、尘 %d" % [rec.funds, int(p["dust_cost"])])
	t.check(made != null and not made.state.has(ItemAffixes.KEY), "尘制是标准版：没有随机词条")
	C._stock(g.meta, rec, g.items)
	var real := StandardCraft.plan(g.meta, rec, StandardCraft.MODE_REAL, g.items)
	t.eq([String(real["why"]), bool(real["roll"])], ["", true], "真料齐了：全真料能做、送一次初始词条")
	t.eq(g.standard_craft(&"smith_longbow", StandardCraft.MODE_REAL, StandardCraft.quote_key(real)), "", "全真料长弓")
	C._add(g.meta, g.items, &"ironwood_branch")
	var mixed := StandardCraft.plan(g.meta, rec, StandardCraft.MODE_MIXED, g.items)
	t.eq([String(mixed["why"]), (mixed["dust"] as Dictionary).size() > 0, bool(mixed["full_real"])], ["", true, false], "只有 1 根铁木：混料，缺的用尘补")
	t.eq(g.standard_craft(&"smith_longbow", StandardCraft.MODE_MIXED, StandardCraft.quote_key(mixed)), "", "混料长弓")
	var bows := g.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"longbow")
	t.eq(bows.size(), 3, "仓库里 3 把长弓（尘、真料、混料）")
	g.skip_prologue()
	var picks: Array[int] = []
	if made != null:
		picks.append(made.uid)
	var s2 := g.begin(c.chapter, null, 1405, picks)
	t.not_null(s2, "带着尘制长弓再出发")
	if s2 != null:
		var carried := false
		for inst in s2._owned_now():
			var row: Dictionary = s2.item_sources.get(str((inst as ItemInstance).uid), {})
			if row.get("source") == "warehouse" and int(row.get("source_uid", -1)) == made.uid:
				carried = (inst as ItemInstance).def.id == &"longbow"
		t.check(carried, "局里有这把长弓，来源记着仓库编号")
		t.check(not s2.found_ids.has("longbow"), "仓库带进来的不算新发现")
		s2.dispose()
	S.cleanup(SLOT)

## P05-3 紫档第一批（Codex docs/collaboration/推进/P05-3-purple.md，成功带出裁决 acceptance.md「P05-3 紫档准备裁决」）：溃烂之刃 ——
## 局里普通搜索翻出 / 正常战利品新提交的那一刻按件记发现（[member RunState.found_marks]），卖出成交作废；撤离结算只认同一件随身带出（[method RunResult.certify]），
## 局外并进 [member MetaState.extracted_defs]；紫档门槛 extracted 查它。估算、重复结算、托付、商店、制作、仓库带入、读档重挂都不给资格
extends RefCounted

const C := preload("res://tests/run/test_p05_craft.gd")
const F := preload("res://tests/run/test_p04_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const P00 := preload("res://tests/run/test_p00_baseline.gd")
const SLOT := "p05_purple"
const RECIPE := "smith_festering_blade"
const DEF := &"festering_blade"
const ROUTE_SEED := 472     # 受控搜索（RunState.start 直接开局）：构筑小样、首个普通搜索点、关遇敌搜三次翻出溃烂之刃（tools/p05/purple_sources.gd：472、563）
const FLOW_SEED := 271     # 同样的受控搜索，但走 GameFlow.begin 开局（开局多一段随机，种子不同；scan：139、271、325、513）；
## 带标准套装（data/loadouts/standard.tres）走到撤离点：139 路上力竭倒下，271 / 325 / 513 走得到，取 271
const KIT := "res://data/loadouts/standard.tres"


static func _ready_meta() -> MetaState:
	return C._ready_for(C._recipe(RECIPE))


static func _state(m: MetaState) -> String:
	return C._state(m)


static func run_rules(t: TestCase) -> void:
	t.begin("紫档第一批 · 清单：紫档开、门槛 extracted、三张（溃烂之刃、魔导杖、秘银长剑）；金档关着；铺 3 级、不要科技；没带出给「还没带出过」，带出过能做；关档回退不抹记录")
	var items := C._items()
	var row := StandardCraft.tier_row(3)
	t.eq([bool(row.get("on", false)), String(row.get("gate", "")), row.get("recipes", [])], [true, StandardCraft.GATE_EXTRACTED, [RECIPE, "smith_magus_staff", "smith_mithril_sword"]], "紫档：开、extracted、三张同批")
	t.check(not bool(StandardCraft.tier_row(4).get("on", true)), "金档关着")
	var rec := C._recipe(RECIPE)
	t.eq([rec.level, String(rec.tech)], [3, ""], "铺 3 级、不要配方科技")
	t.eq(StandardCraft.real_keys(rec), [] as Array[String], "没有必须实物的行：三样点名材料照原补缺规则")
	for id in ["smith_magus_staff", "smith_mithril_sword"]:
		t.check(StandardCraft.listed(C._recipe(id), items), "%s 同批进名单" % id)
	for id in ["smith_mithril_ingot", "smith_pendulum_blade"]:
		t.check(not StandardCraft.listed(C._recipe(id), items), "%s 不进名单" % id)
	var m := _ready_meta()
	m.facility_levels[Smithy.ID] = 2
	t.eq(StandardCraft.why_closed(m, rec, items), UiText.t("smithy.need_level") % 3, "铺 2 级：给「要 3 级」")
	m.facility_levels[Smithy.ID] = 3
	t.eq(StandardCraft.why_closed(m, rec, items), UiText.t("craft.not_extracted"), "铺 3 级、没带出过：给「还没带出过」")
	m.found_defs[String(DEF)] = true
	m.codex[String(DEF)] = 1
	m.forged_recipes.append(rec.id)
	t.eq(StandardCraft.why_closed(m, rec, items), UiText.t("craft.not_extracted"), "发现过、图鉴亮、旧首制都不顶替带出")
	m.extracted_defs[String(DEF)] = true
	t.eq(StandardCraft.why_closed(m, rec, items), "", "带出过：能做")
	var off := StandardCraft.rules().duplicate(true)
	(off["tiers"]["3"] as Dictionary)["on"] = false
	StandardCraft.set_rules_for_test(off)
	t.eq(StandardCraft.why_closed(m, rec, items), UiText.t("craft.tier_off"), "关掉紫档：回到「还没开」")
	t.check(m.extracted_defs.has(String(DEF)), "关档不抹带出记录")
	StandardCraft.set_rules_for_test(StandardCraft.load_rules(StandardCraft.PATH))
	t.eq(StandardCraft.why_closed(m, rec, items), "", "重新打开：照旧能做")


static func run_marks(t: TestCase) -> void:
	t.begin("紫档第一批 · 按件发现：普通搜索、新战利品记（编号 → 当时定义）；读档重挂、商店、仓库带入、对账不记；卖出成交作废、回购不恢复；局中存读往返，没有不写键")
	var c := P00._content()
	var s := F._start(c, ROUTE_SEED, true)
	if s == null:
		t.check(false, "开局")
		return
	t.check(not s.to_dict().has("found_marks"), "开局没有：不写键")
	var blade: ItemInstance = null
	for inst in F._dig(s):
		t.eq(String(s.found_marks.get(str((inst as ItemInstance).uid), "")), String((inst as ItemInstance).def.id), "搜索翻出 %s：按件记" % (inst as ItemInstance).def.id)
		if (inst as ItemInstance).def.id == DEF:
			blade = inst
	t.not_null(blade, "种子 %d：普通搜索翻出溃烂之刃" % ROUTE_SEED)
	s.events.current_search.leave()
	var corpse := GridInventory.new(Vector2i(6, 4), 0, false)
	var loot := ItemInstance.create(c.items.get_def(DEF))
	corpse.try_add(loot, true)
	s._offer_loot(corpse)
	t.eq(String(s.found_marks.get(str(loot.uid), "")), String(DEF), "正常战利品新提交：按件记")
	var re := GridInventory.new(Vector2i(6, 4), 0, false)
	var rehang := ItemInstance.create(c.items.get_def(DEF))
	re.try_add(rehang, true)
	s._offer_loot(re, false)
	t.check(not s.found_marks.has(str(rehang.uid)), "读档重挂（fresh = false）：不补记")
	var bought := ItemInstance.create(c.items.get_def(DEF))
	s._trade_committed([bought], [], 10, 0, -1)
	t.check(not s.found_marks.has(str(bought.uid)), "商店买的：不记")
	var carried := ItemInstance.create(c.items.get_def(DEF))
	s.record_source(carried, "warehouse")
	s.storage.insert(carried)
	s.reconcile_owned()
	t.check(not s.found_marks.has(str(carried.uid)), "仓库带入、对账：不记")
	var marks := s.found_marks.duplicate()
	var back := RunSave.from_text(RunSave.to_text(s), s.items, s.enemies, s.sets)
	t.not_null(back, "局中读回")
	if back != null:
		t.eq(back.found_marks, marks, "局中存读：按件记录一条不少、定义不变")
		back._offer_loot(re, false)
		t.eq(back.found_marks, marks, "读回后重挂：不补记也不抹")
		back.dispose()
	s._trade_committed([], [loot], 0, 0, -1)
	t.check(not s.found_marks.has(str(loot.uid)), "卖给商人成交：这一件作废")
	s._trade_committed([loot], [], 10, 0, -1)
	t.check(not s.found_marks.has(str(loot.uid)), "回购：不恢复")
	t.check(s.found_ids.has(String(DEF)), "按定义的发现（蓝档）不受卖出影响")
	s.dispose()


## 种子 [constant ROUTE_SEED] 开一局，受控搜索翻出溃烂之刃并放进背包（构筑小样开局棋盘是空的：先摆一个能放下的包）。返回 [局, 那一件]
static func _found_in_bag(c: TestSupport.Content) -> Array:
	var s := F._start(c, ROUTE_SEED, true)
	if s == null:
		return [null, null]
	var blade: ItemInstance = null
	for inst in F._dig(s):
		if (inst as ItemInstance).def.id == DEF:
			blade = inst
	s.events.current_search.leave()
	if blade != null:
		_take(s, blade)
		if not _put(s, blade):
			blade = null
	return [s, blade]


static func _take(s: RunState, inst: ItemInstance) -> void:
	if s.storage != null and s.storage.has_item(inst.uid):
		s.storage.remove(inst.uid)
	if s.pending_loot != null and s.pending_loot.has_item(inst.uid):
		s.pending_loot.remove(inst.uid)


static func _put(s: RunState, inst: ItemInstance) -> bool:
	if s.board.try_add(inst, true):
		return true
	var bags: Array[ItemDef] = []
	for id in s.items.ids():
		var d := s.items.get_def(id)
		if d != null and d.is_bag and d.rarity <= 2:
			bags.append(d)
	bags.sort_custom(func(a: ItemDef, b: ItemDef) -> bool: return a.cell_count() > b.cell_count() if a.cell_count() != b.cell_count() else String(a.id) < String(b.id))
	for d in bags:
		var bag := ItemInstance.create(d)
		if s.board.try_add(bag, true):
			s.record_source(bag, "departure")
			if s.board.try_add(inst, true):
				return true
	return false


## 直接置结局（对照用，真实撤离见 [method run_route]）后结算
static func _end(s: RunState, extracted: bool) -> RunResult:
	s.reconcile_owned()
	if extracted:
		s._set_phase(RunState.Phase.EXTRACTED, &"extract")
	else:
		s.fail(&"test")
	return RunResult.settle(s)


static func run_certify(t: TestCase) -> void:
	t.begin("紫档第一批 · 结算认证（对照，直接置结局）：同一件随身撤离 → 认；仅发现、战败、托付后撤离、商店、仓库带入、局内合成、卖出回购、读档重挂、寄存未取回 → 不认；寄存后取回 → 认；同定义甲发现乙带出 → 不认；估算不认")
	var c := P00._content()
	var cases := {
		"同一件随身撤离": ["carry", true, true],
		"仅发现（留在地上）": ["ground", true, false],
		"战败": ["carry", false, false],
		"托付后撤离": ["safe", true, false],
		"卖出回购": ["resold", true, false],
		"寄存未取回": ["stored", true, false],
		"寄存后取回": ["retrieved", true, true],
		"甲发现、只带出同定义乙（商店）": ["swap_shop", true, false],
		"甲发现、只带出同定义乙（读档重挂）": ["swap_rehang", true, false],
		"仓库带入同定义": ["swap_warehouse", true, false],
		"局内合成产物同定义": ["swap_craft", true, false],
		"定义变化（记下时的定义和现在不一致）": ["redef", true, false],
		"来源记录歧义（来源不是搜索或战利品）": ["resource", true, false],
	}
	for k in cases:
		var spec: Array = cases[k]
		var got := _found_in_bag(c)
		var s: RunState = got[0]
		var blade: ItemInstance = got[1]
		if s == null or blade == null:
			t.check(false, "%s：开局并把溃烂之刃放进背包" % k)
			continue
		match String(spec[0]):
			"ground":
				s.board.remove(blade.uid)
				s.storage.insert(blade)
			"safe":
				var safe := SafeModule.of(s)
				if safe == null or not InventoryService.transfer_auto(s.board, blade.uid, safe.inventory):
					t.check(false, "%s：放进保险箱" % k)
					s.dispose()
					continue
				t.check(safe.lock() and safe.is_sealed(blade.uid), "%s：确认托付" % k)
			"redef":
				s.found_marks[str(blade.uid)] = "bloodletter"
			"resource":
				(s.item_sources[str(blade.uid)] as Dictionary)["source"] = "found"
			"resold":
				s._trade_committed([], [blade], 0, 0, -1)
				s._trade_committed([blade], [], 10, 0, -1)
			"stored", "retrieved":
				var store := NodeStorageModule.of(s)
				if store == null:
					t.check(false, "%s：节点寄存模块" % k)
					s.dispose()
					continue
				s.board.remove(blade.uid)
				(store.nodes.get_or_add(s.travel.current_id, []) as Array).append(blade)
				if String(spec[0]) == "retrieved":
					(store.nodes[s.travel.current_id] as Array).erase(blade)
					_put(s, blade)
			"swap_shop", "swap_rehang", "swap_warehouse", "swap_craft":
				s.board.remove(blade.uid)
				s.storage.insert(blade)
				var other := ItemInstance.create(c.items.get_def(DEF))
				match String(spec[0]):
					"swap_shop":
						s._trade_committed([other], [], 10, 0, -1)
					"swap_rehang":
						var re := GridInventory.new(Vector2i(6, 4), 0, false)
						re.try_add(other, true)
						s._offer_loot(re, false)
						re.remove(other.uid)
					"swap_warehouse":
						s.record_source(other, "warehouse", [], 4242)
					"swap_craft":
						s.record_source(other, "craft", [1, 2])
				_put(s, other)
		if String(spec[0]) == "carry" and bool(spec[1]):
			var est := RunResult.estimate(s, true)
			t.eq(est.extracted_found, [] as Array[String], "估算（要是现在撤离）：不发资格")
		var r := _end(s, bool(spec[1]))
		var want: Array[String] = []
		if bool(spec[2]):
			want.append(String(DEF))
		t.eq(r.extracted_found if r != null else ["结算失败"], want, "%s：%s" % [k, "认证带出" if bool(spec[2]) else "不认"])
		s.dispose()


static func run_absorb(t: TestCase) -> void:
	t.begin("紫档第一批 · 局外：撤离并进 extracted_defs，战败不并；同一局重复结算不再记；存读往返逐字节，没有不写键，老档读出来是空")
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var m := C._meta()
	t.check(not MetaSave.to_text(m).contains("extracted_defs"), "没带出过：不写键")
	var lost := RunResult.new()
	lost.outcome = &"defeated"
	lost.run_id = "p1"
	lost.extracted_found = [String(DEF)] as Array[String]     # 战败不该有；就算有也不收
	lost.lore = Lore.new()
	m.absorb(lost)
	t.check(m.extracted_defs.is_empty(), "战败：不收")
	var ok := RunResult.new()
	ok.outcome = &"extracted"
	ok.run_id = "p2"
	ok.extracted_found = [String(DEF)] as Array[String]
	ok.lore = Lore.new()
	m.absorb(ok)
	t.eq(m.extracted_list(), [String(DEF)] as Array[String], "撤离：收")
	var dup := RunResult.new()
	dup.outcome = &"extracted"
	dup.run_id = "p2"
	dup.extracted_found = ["bloodletter"] as Array[String]
	dup.lore = Lore.new()
	t.check(bool(m.absorb(dup).get("duplicate", false)) and not m.extracted_defs.has("bloodletter"), "同一局重复结算：不再记")
	var text := MetaSave.to_text(MetaSave.from_text(MetaSave.to_text(m), c.items, c.meta_rules, []))
	var again := MetaSave.from_text(text, c.items, c.meta_rules, [])
	t.eq(again.extracted_list(), [String(DEF)] as Array[String], "读回一样")
	t.eq(MetaSave.to_text(again), text, "往返逐字节相同")
	var d := again.to_dict()
	d.erase("extracted_defs")
	t.check(MetaState.from_dict(d, c.items, c.meta_rules).extracted_defs.is_empty(), "老档没有这一项：按没带出过算，不猜")


static func run_route(t: TestCase) -> void:
	t.begin("紫档第一批 · 溃烂之刃实走：铺 3 级给「还没带出过」→ 种子 271（GameFlow 开局、标准套装）受控搜索翻出 → 放进背包 → 走到撤离点真实撤离 → 结算认证、存盘 → 重载 → 尘制、全真料、混料各一次 → 带着再出发")
	var c := P00._content()
	var f := S.flow(c, SLOT, 0.0)
	f.smith_recipes = SmithRecipeDef.load_all()
	f.chapters = GameFlow.load_chapters()
	f.meta.facility_levels[Smithy.ID] = 3
	f.meta.funds = 10000
	f.meta.dust = 10000
	f.skip_prologue()
	var before := _state(f.meta)
	t.eq(f.standard_craft(StringName(RECIPE), StandardCraft.MODE_DUST), UiText.t("craft.not_extracted"), "没带出过：铁匠铺 3 级也给「还没带出过」")
	t.eq(_state(f.meta), before, "零变化")
	var ch := c.chapter.duplicate() as ChapterDef
	ch.build_sample = true
	var s := f.begin(ch, load(KIT) as LoadoutDef, FLOW_SEED)
	if s == null:
		t.check(false, "开局")
		S.cleanup(SLOT)
		return
	if s.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(s.map.entry_ids[0])
	var blade: ItemInstance = null
	for inst in F._dig(s):
		if (inst as ItemInstance).def.id == DEF:
			blade = inst
	t.not_null(blade, "种子 %d：首个普通搜索点翻出溃烂之刃（受控：构筑小样、直接开搜索点、关遇敌搜三次）" % FLOW_SEED)
	s.events.current_search.leave()
	S.settle(f)
	if blade == null:
		S.cleanup(SLOT)
		return
	_take(s, blade)
	t.check(_put(s, blade), "放进背包（开局棋盘是空的：先摆一个包）")
	t.eq(String((s.item_sources.get(str(blade.uid), {}) as Dictionary).get("source", "")), "search", "来源：普通搜索")
	var target := _reachable_extract(s)
	t.check(target >= 0, "找到付得起、没关的最近撤离点（%d）" % target)
	var walked := S.walk_to(f, target, GameFlow.Screen.EVENT)
	t.check(walked and not s.is_over(), "走到撤离点（路上遇到的照常结算）")
	var at := s.current_node()
	t.check(at != null and not (CountdownModule.of(s) != null and CountdownModule.of(s).extract_closed(at)), "撤离点开着")
	t.check(at != null and s.events.extract_fee(at) <= (s.wallet.balance if s.wallet != null else 0), "撤离费付得起（%d / 余额 %d）" % [s.events.extract_fee(at) if at != null else -1, s.wallet.balance if s.wallet != null else 0])
	t.check(s.board.has_item(blade.uid), "溃烂之刃还在背包里")
	t.check(f.extract(), "真实撤离")
	var r: RunResult = f.result
	t.check(r != null and r.is_extracted(), "结算：撤离")
	t.eq(r.extracted_found if r != null else [], [String(DEF)] as Array[String], "认证：同一件随身带出")
	t.check(f.meta.extracted_defs.has(String(DEF)), "局外记上（GameFlow 结算时并入）")
	t.check(f.save_meta(), "局外存盘")
	var g := S.flow(c, SLOT, 0.0, null, true)
	g.smith_recipes = SmithRecipeDef.load_all()
	g.chapters = GameFlow.load_chapters()
	g.meta.facility_levels[Smithy.ID] = 3     # 读档不带科技表时设施等级不读（测试替身），照原样补回
	g.meta.funds = 10000
	g.meta.dust = 10000
	t.check(g.meta.extracted_defs.has(String(DEF)), "重载后还记得带出过")
	var rec := C._recipe(RECIPE)
	var p := StandardCraft.plan(g.meta, rec, StandardCraft.MODE_DUST, g.items)
	t.eq(String(p["why"]), "", "尘制能做")
	var funds := g.meta.funds
	var dust := g.meta.dust
	t.eq(g.standard_craft(StringName(RECIPE), StandardCraft.MODE_DUST, StandardCraft.quote_key(p)), "", "尘制溃烂之刃")
	t.eq([funds - g.meta.funds, dust - g.meta.dust], [rec.funds, int(p["dust_cost"])], "扣工钱 %d、尘 %d（= 报价）" % [rec.funds, int(p["dust_cost"])])
	var made: ItemInstance = null
	for inst in g.meta.warehouse.items():
		if (inst as ItemInstance).def.id == DEF and not (inst as ItemInstance).state.has(ItemAffixes.KEY):
			made = inst
	t.not_null(made, "尘制的进仓库、没有词条")
	C._stock(g.meta, rec, g.items)
	var real := StandardCraft.plan(g.meta, rec, StandardCraft.MODE_REAL, g.items)
	t.eq([String(real["why"]), bool(real["roll"]), int(real["dust_cost"])], ["", true, 0], "全真料：不扣尘、送一次初始词条")
	t.eq(g.standard_craft(StringName(RECIPE), StandardCraft.MODE_REAL, StandardCraft.quote_key(real)), "", "全真料溃烂之刃")
	C._add(g.meta, g.items, &"steel_ingot")
	var mixed := StandardCraft.plan(g.meta, rec, StandardCraft.MODE_MIXED, g.items)
	t.eq([String(mixed["why"]), bool(mixed["full_real"]), bool(mixed["roll"])], ["", false, false], "只有钢锭：混料，缺的用尘补，不送词条")
	t.eq(g.standard_craft(StringName(RECIPE), StandardCraft.MODE_MIXED, StandardCraft.quote_key(mixed)), "", "混料溃烂之刃")
	var blades := g.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == DEF)
	t.eq(blades.size(), 3, "仓库 3 把：尘、真料、混料")
	var home := g.meta.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == DEF) if g.meta.board != null else []
	t.eq(home.size(), 1, "带出的原件在带回来的背包里（还没清进仓库）")
	t.eq(blades.filter(func(i: ItemInstance) -> bool: return i.state.has(ItemAffixes.KEY) and int(i.uid) != blade.uid).size() >= 1, true, "全真料那把带初始词条")
	t.check(g.save_meta(), "存盘")
	g.meta.store_all()     # 清空带回来的背包才能开下一局
	g.skip_prologue()
	var picks: Array[int] = []
	if made != null:
		picks.append(made.uid)
	var s2 := g.begin(c.chapter, null, 1407, picks)
	t.not_null(s2, "带着尘制那把再出发")
	if s2 != null:
		var ok := false
		for inst in s2._owned_now():
			var row: Dictionary = s2.item_sources.get(str((inst as ItemInstance).uid), {})
			if row.get("source") == "warehouse" and made != null and int(row.get("source_uid", -1)) == made.uid:
				ok = (inst as ItemInstance).def.id == DEF
		t.check(ok, "局里有这把，来源记着仓库编号")
		t.check(not s2.found_marks.values().has(String(DEF)), "仓库带进来的不按件记发现")
		s2.dispose()
	S.cleanup(SLOT)


## 付得起（撤离费 ≤ 余额）、没被倒计时关掉的撤离点里离现在最近的一个；没有给 -1
static func _reachable_extract(s: RunState) -> int:
	var best := -1
	var best_d := 1 << 30
	var cd := CountdownModule.of(s)
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if NodeEvents.effective_type(n) != &"extract" or (cd != null and cd.extract_closed(n)):
			continue
		if s.events.extract_fee(n) > (s.wallet.balance if s.wallet != null else 0):
			continue
		var dist := MapNavigator.distance_map(s.map, id)
		if dist.has(s.travel.current_id) and int(dist[s.travel.current_id]) < best_d:
			best_d = int(dist[s.travel.current_id])
			best = id
	return best


static func run_guards(t: TestCase) -> void:
	t.begin("紫档第一批 · 争用、锁定、旧报价、差钱：钢锭只有 1 块被锁 / 仓库变了旧报价提交不了 / 差一块钱 —— 都零变化；直接调铁匠铺（standard）没带出过也不行")
	var c := P00._content()
	var items := c.items
	var rec := C._recipe(RECIPE)
	var m := _ready_meta()
	var before := _state(m)
	var req := C._all_dust(rec, items)
	t.check(Smithy.forge(m, rec, items, req["dust"], req["picks"], true) == null, "没带出过：直接调铁匠铺（standard）做不出")
	t.eq(_state(m), before, "零变化")
	m.extracted_defs[String(DEF)] = true
	var ingot := C._add(m, items, &"steel_ingot")
	ingot.set_locked(true)
	var p := StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items)
	t.eq([int((p["dust"] as Dictionary).get("steel_ingot", 0)), int((p["held"] as Dictionary).get(StandardCraft.HOLD_LOCKED, 0))], [1, 1], "锁住的钢锭不自动用、报价写「锁住的 1 件」，尘补")
	t.eq(String(StandardCraft.plan(m, rec, StandardCraft.MODE_REAL, items)["why"]), UiText.t("smithy.missing"), "全真料：锁住的不算")
	ingot.set_locked(false)
	var f := S.flow(c, SLOT, 0.0)
	f.smith_recipes = SmithRecipeDef.load_all()
	f.meta = m
	var q := StandardCraft.quote_key(StandardCraft.plan(m, rec, StandardCraft.MODE_MIXED, items))
	C._add(m, items, &"viper_gland")
	before = _state(m)
	t.eq(f.standard_craft(StringName(RECIPE), StandardCraft.MODE_MIXED, q), UiText.t("craft.quote_changed"), "仓库多了一个蝰蛇腺：旧报价提交不了")
	t.eq(_state(m), before, "旧报价：零变化")
	m.funds = rec.funds - 1
	before = _state(m)
	t.eq(f.standard_craft(StringName(RECIPE), StandardCraft.MODE_MIXED), UiText.t("smithy.no_funds"), "差一块钱：做不了")
	t.eq(_state(m), before, "差钱：零变化")
	S.cleanup(SLOT)

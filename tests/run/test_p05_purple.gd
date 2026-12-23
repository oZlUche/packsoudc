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
	t.begin("紫档第一批 · 清单：紫档开、门槛 extracted、三张（溃烂之刃、魔导杖、秘银长剑）；金档只放大魔导杖；铺 3 级、不要科技；没带出给「还没带出过」，带出过能做；关档回退不抹记录")
	var items := C._items()
	var row := StandardCraft.tier_row(3)
	t.eq([bool(row.get("on", false)), String(row.get("gate", "")), row.get("recipes", [])], [true, StandardCraft.GATE_EXTRACTED, [RECIPE, "smith_magus_staff", "smith_mithril_sword"]], "紫档：开、extracted、三张同批")
	t.eq(StandardCraft.tier_row(4).get("recipes", []), ["smith_grand_magus_staff"], "金档只放大魔导杖（原「金档关着」迁到 test_p05_gold.run_off）")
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
	var c := P00._route_content()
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
	var c := P00._route_content()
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
	var c := P00._route_content()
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
	var orig := _home_original(g.meta)
	t.not_null(orig, "局外按定义找到唯一原件（局内编号 %d，局外重编号为 %s）" % [blade.uid, str(orig.uid) if orig != null else "?"])
	var orig_text := JSON.stringify(orig.to_dict()) if orig != null else ""
	var p := StandardCraft.plan(g.meta, rec, StandardCraft.MODE_DUST, g.items)
	t.eq(String(p["why"]), "", "尘制能做")
	var funds := g.meta.funds
	var dust := g.meta.dust
	var made := _submit(t, g, rec, p, "尘制")
	t.eq([funds - g.meta.funds, dust - g.meta.dust], [rec.funds, int(p["dust_cost"])], "扣工钱 %d、尘 %d（= 报价）" % [rec.funds, int(p["dust_cost"])])
	t.check(made != null and not made.state.has(ItemAffixes.KEY), "尘制的进仓库、没有词条")
	C._stock(g.meta, rec, g.items)
	var real := StandardCraft.plan(g.meta, rec, StandardCraft.MODE_REAL, g.items)
	t.eq([String(real["why"]), bool(real["roll"]), int(real["dust_cost"])], ["", true, 0], "全真料：不扣尘、送一次初始词条")
	var real_made := _submit(t, g, rec, real, "全真料")
	t.check(real_made != null, "全真料溃烂之刃")
	C._add(g.meta, g.items, &"steel_ingot")
	var mixed := StandardCraft.plan(g.meta, rec, StandardCraft.MODE_MIXED, g.items)
	t.eq([String(mixed["why"]), bool(mixed["full_real"]), bool(mixed["roll"])], ["", false, false], "只有钢锭：混料，缺的用尘补，不送词条")
	var mixed_made := _submit(t, g, rec, mixed, "混料")
	t.check(mixed_made != null, "混料溃烂之刃")
	var now := _home_original(g.meta)
	t.check(now != null and orig != null and now.uid == orig.uid and JSON.stringify(now.to_dict()) == orig_text, "三次制作后原件（局外 %s）整件不变" % [str(orig.uid) if orig != null else "?"])
	var blades := g.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == DEF)
	t.eq(blades.size(), 3, "仓库 3 把：尘、真料、混料")
	var home := g.meta.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == DEF) if g.meta.board != null else []
	t.eq(home.size(), 1, "带出的原件在带回来的背包里（还没清进仓库）")
	t.eq(blades.filter(func(i: ItemInstance) -> bool: return i.state.has(ItemAffixes.KEY) and int(i.uid) != blade.uid).size() >= 1, true, "全真料那把带初始词条")
	t.check(g.save_meta(), "存盘")
	var back := MetaSave.read(g.items, g.meta_path, g.meta_rules)
	var again := _home_original(back) if back != null else null
	t.check(again != null and orig != null and again.uid == orig.uid and JSON.stringify(again.to_dict()) == orig_text, "重载后原件整件不变")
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


## QA-Purple-Coverage：真实商店会话（[ShopSession]，和商店屏 offer / withdraw / take / deal 同一条路，不直接调成交回调）。
## 种子 [constant FLOW_SEED] 同一份档分三路：挂卖后撤回、挂卖时存档（存档自动撤单）、卖出成交再原价买回 —— 都离店存盘、读档、真实撤离
static func run_shop(t: TestCase) -> void:
	t.begin("紫档第一批 · 真实商店（QA-Purple-Coverage）：种子 271 同一份档 → 新发现的溃烂之刃挂卖：成交前撤回、挂着存档 → 认证；卖出成交再原价买回 → 不认。逐路核对订单、双方钱、同件标记、去向和局外")
	var c := P00._route_content()
	var f := _flow(c, false)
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
	t.not_null(blade, "种子 %d：首个普通搜索点翻出溃烂之刃" % FLOW_SEED)
	s.events.current_search.leave()
	S.settle(f)
	if blade == null:
		S.cleanup(SLOT)
		return
	_take(s, blade)
	t.check(_put(s, blade), "放进背包")
	var uid := blade.uid
	t.eq(String(s.found_marks.get(str(uid), "")), String(DEF), "按件记了发现（编号 %d）" % uid)
	s.wallet.balance = 1000
	var shop_id := _nearest(s, &"shop")
	t.check(shop_id >= 0 and S.walk_to(f, shop_id, GameFlow.Screen.SHOP) and not s.is_over(), "走到商店（%d）" % shop_id)
	if s.events.current_shop != null:
		s.events.current_shop.leave()
	S.settle(f)
	t.check(f.save() and f.save_meta(), "存盘（分支起点）")
	var p := S.paths(SLOT)
	var base := {}
	for k in ["run", "meta"]:
		base[k] = FileAccess.get_file_as_bytes(String(p[k]))
	t.check(not (base["run"] as PackedByteArray).is_empty() and not (base["meta"] as PackedByteArray).is_empty(), "分支起点的局内、局外档都在")
	# [分支, 撤离后该不该认证]
	for spec in [["withdraw", true], ["autosave", true], ["buyback", false]]:
		_shop_branch(t, c, base, String(spec[0]), bool(spec[1]), uid, shop_id)
	S.cleanup(SLOT)


static func _flow(c: TestSupport.Content, keep: bool) -> GameFlow:
	var f := S.flow(c, SLOT, 0.0, null, keep)
	f.smith_recipes = SmithRecipeDef.load_all()
	f.chapters = GameFlow.load_chapters()
	return f


static func _restore(base: Dictionary) -> void:
	var p := S.paths(SLOT)
	for k in base:
		var fa := FileAccess.open(String(p[k]), FileAccess.WRITE)
		fa.store_buffer(base[k])
		fa.close()


## 读档接着走，回到当前这家店（读档回来店不自动开：照「回到走过的商店」重开）
static func _resume_shop(t: TestCase, c: TestSupport.Content, k: String, shop_id: int) -> GameFlow:
	var g := _flow(c, true)
	if not g.continue_run():
		t.check(false, "%s：读档继续" % k)
		return null
	S.settle(g)
	t.eq(g.run.travel.current_id, shop_id, "%s：读回来站在商店上" % k)
	if g.run.events.current_shop == null:
		g.run.events.reopen_shop(g.run.current_node())
	t.not_null(g.run.events.current_shop, "%s：商店开着" % k)
	return g


static func _shop_branch(t: TestCase, c: TestSupport.Content, base: Dictionary, k: String, certify: bool, uid: int, shop_id: int) -> void:
	_restore(base)
	var g := _resume_shop(t, c, k, shop_id)
	if g == null or g.run.events.current_shop == null:
		return
	var s := g.run
	var shop := s.events.current_shop
	var trades := s.trades.size()
	var purse := shop.purse
	var inst := s.board.get_item(uid)
	t.check(inst != null and inst.def.id == DEF, "%s：读回来原件 %d 在背包里" % [k, uid])
	t.eq(String(s.found_marks.get(str(uid), "")), String(DEF), "%s：读回来同件标记还在" % k)
	var price := shop.sell_price_of(inst.def, inst)
	# 挂卖（商店屏 offer）
	t.check(InventoryService.transfer_auto(s.board, uid, shop.board), "%s：挂上商人的桌" % k)
	shop.sync()
	t.eq([shop.given.get(uid, -1), shop.taken.size()], [price, 0], "%s：桌上你给的这一件 %d 金" % [k, price])
	t.eq([s.wallet.balance, shop.purse], [1000, purse], "%s：挂着没成交，钱没动" % k)
	match k:
		"withdraw":     # 商店屏 withdraw：你给的回自己的包
			t.check(InventoryService.transfer_auto(shop.board, uid, s.board), "撤回：回到背包")
			shop.sync()
		"autosave":     # GameFlow.save 先撤单再存
			t.check(g.save(), "挂着存档")
		"buyback":
			t.check(shop.deal(), "卖出成交")
			t.eq([s.wallet.balance, shop.purse], [1000 + price, purse - price], "卖出：你 +%d、商人 -%d" % [price, price])
			t.eq(s.trades.size(), trades + 1, "卖出：订单 +1")
			t.eq((s.trades.back() as Dictionary).get("sold", []), [uid], "订单里卖的是这一件")
			t.check(not s.found_marks.has(str(uid)), "卖出成交：同件标记作废")
			t.check(shop.is_merchants(uid), "成交后归商人")
			t.check(InventoryService.transfer_auto(shop.board, uid, s.board), "原价买回：拿回背包")
			shop.sync()
			t.eq(shop.taken.get(uid, -1), price, "买回价 = 卖出价 %d" % price)
			t.check(shop.deal(), "买回成交")
			t.eq((s.trades.back() as Dictionary).get("bought", []), [uid], "第二张订单买的是这一件")
	var want_trades := trades + (2 if k == "buyback" else 0)
	t.eq(s.trades.size(), want_trades, "%s：订单共 %d 张" % [k, want_trades - trades])
	t.check(shop.table_empty() and shop.given.is_empty() and shop.taken.is_empty(), "%s：桌上空了" % k)
	t.eq([s.wallet.balance, shop.purse], [1000, purse], "%s：你 1000 / 商人 %d（回到原样）" % [k, purse])
	t.check(s.board.has_item(uid) and not shop.board.has_item(uid) and not shop.is_merchants(uid), "%s：原件在自己背包，不在货架" % k)
	t.eq(s.found_marks.has(str(uid)), certify, "%s：撤离前同件标记%s" % [k, "保留" if certify else "没有（卖出作废、买回不恢复）"])
	shop.leave()
	S.settle(g)
	t.check(g.save(), "%s：离店存盘" % k)
	var h := _flow(c, true)
	t.check(h.continue_run(), "%s：读档继续" % k)
	S.settle(h)
	var r := h.run
	t.check(r != null and r.board.has_item(uid), "%s：读回来原件还在背包" % k)
	if r == null:
		return
	t.eq(r.found_marks.has(str(uid)), certify, "%s：读回来标记%s" % [k, "还在" if certify else "仍没有"])
	var target := _reachable_extract(r)
	t.check(target >= 0 and S.walk_to(h, target, GameFlow.Screen.EVENT) and not r.is_over(), "%s：走到撤离点（%d）" % [k, target])
	t.check(r.board.has_item(uid), "%s：原件随身" % k)
	t.check(h.extract(), "%s：真实撤离" % k)
	var res: RunResult = h.result
	t.check(res != null and res.is_extracted(), "%s：结算撤离" % k)
	var src: Dictionary = res.destinations.get(uid, {}) if res != null else {}
	t.eq([String(src.get("source", "")), String(src.get("target", ""))], ["search", "carried"], "%s：结算记录来源 search、去向 carried" % k)
	var want: Array[String] = []
	if certify:
		want.append(String(DEF))
	t.eq(res.extracted_found if res != null else ["结算失败"], want, "%s：%s" % [k, "认证带出" if certify else "不认"])
	t.eq(h.meta.extracted_defs.has(String(DEF)), certify, "%s：局外%s" % [k, "记上" if certify else "没记"])
	var home := h.meta.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == DEF) if h.meta.board != null else []
	t.eq(home.size(), 1, "%s：局外按定义只有这一件原件（局内编号 %d，局外重编号为 %s）" % [k, uid, str((home[0] as ItemInstance).uid) if home.size() == 1 else "?"])


## 离当前最近的某类点（[method NodeEvents.effective_type]）；没有给 -1
static func _nearest(s: RunState, type: StringName) -> int:
	var best := -1
	var best_d := 1 << 30
	for id in s.map.node_ids():
		if id == s.travel.current_id or NodeEvents.effective_type(s.map.get_node(id)) != type:
			continue
		var dist := MapNavigator.distance_map(s.map, id)
		if dist.has(s.travel.current_id) and int(dist[s.travel.current_id]) < best_d:
			best_d = int(dist[s.travel.current_id])
			best = id
	return best


## 局外带回来的背包里按定义找原件（重编号后不能用局内编号）；不是恰好一件给 null
static func _home_original(m: MetaState) -> ItemInstance:
	var home := m.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == DEF) if m.board != null else []
	return home[0] if home.size() == 1 else null


## 仓库账本：{"funds", "dust", "items": {uid: [定义, 数量, 有没有初始词条]}}
static func _book(m: MetaState) -> Dictionary:
	var rows := {}
	for v in m.warehouse.items():
		var i := v as ItemInstance
		rows[i.uid] = [String(i.def.id), i.stack_count(), i.state.has(ItemAffixes.KEY)]
	return {"funds": m.funds, "dust": m.dust, "items": rows}


## 按报价提交一次，逐笔核对：消失的 UID = 报价点名的真料（一个不多一个不少）、其他件数量不变、新增恰好一把溃烂之刃（词条有无 = 报价 roll）、
## 金扣工钱、尘扣报价的尘。返回新成品
static func _submit(t: TestCase, g: GameFlow, rec: SmithRecipeDef, p: Dictionary, k: String) -> ItemInstance:
	var before := _book(g.meta)
	t.eq(g.standard_craft(StringName(RECIPE), String(p["mode"]), StandardCraft.quote_key(p)), "", "%s：提交" % k)
	var after := _book(g.meta)
	var picked: Array = []
	for key in p["picks"]:
		picked.append_array(p["picks"][key])
	picked.sort()
	var gone: Array = []
	var kept_same := true
	for uid in before["items"]:
		if not (after["items"] as Dictionary).has(uid):
			gone.append(uid)
		elif before["items"][uid] != after["items"][uid]:
			kept_same = false
	gone.sort()
	var added: Array = []
	for uid in after["items"]:
		if not (before["items"] as Dictionary).has(uid):
			added.append(uid)
	t.eq(gone, picked, "%s：消失的材料 UID = 报价点名的 %s" % [k, str(picked)])
	t.check(kept_same, "%s：其余仓库件定义、数量、词条都没变" % k)
	t.eq(added.size(), 1, "%s：新增恰好一件" % k)
	if added.size() != 1:
		return null
	var row: Array = after["items"][added[0]]
	t.eq([row[0], row[1], row[2]], [String(DEF), 1, bool(p["roll"])], "%s：新成品 %d 是溃烂之刃、%s初始词条" % [k, int(added[0]), "带" if bool(p["roll"]) else "不带"])
	t.eq([int(before["funds"]) - int(after["funds"]), int(before["dust"]) - int(after["dust"])], [rec.funds, int(p["dust_cost"])], "%s：金 -%d、尘 -%d（= 报价）" % [k, rec.funds, int(p["dust_cost"])])
	return g.meta.warehouse.get_item(int(added[0]))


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
	var c := P00._route_content()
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

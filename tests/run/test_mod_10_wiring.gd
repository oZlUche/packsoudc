extends RefCounted
## MOD-10 A2：08 物品构筑与 09 进度接进真实宿主（编译、投放、生长军功磨损、经验写点、进度键），
## 普通局与缺键旧档两次读档，四项重点对照。

const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const K := preload("res://core/inventory/mod_08/mod08_item_keys.gd")
const A2 := preload("res://tests/run/test_mod_08_items_a2.gd")
const M := preload("res://core/run/mod_10/mod10_settle.gd")
const PREFIX := "mod10w_"


static func _run(c: TestSupport.Content, switches: Dictionary = {}, p_seed: int = 5) -> RunState:
	for seed_ in range(p_seed, p_seed + 40):
		var s := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [&"bag_leather", &"bag_leather"] as Array[StringName], {},
			[] as Array[StringName], null, [], null, {}, &"", {RunState.SWITCH_INPUT: switches})
		if s != null:
			return s
	return null


static func _add(s: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(s.items.get_def(id))
	inst.uid = 900 + s.board.items().size()
	return inst if s.board.try_add(inst) else null


static func _dmg(spec: CombatantSpec, uid: int) -> int:
	for it in spec.items:
		if it.source_uid == uid:
			return it.stats.total_of(BattleStats.DAMAGE)
	return -1


static func run_compile(t: TestCase) -> void:
	t.begin("MOD-10 · 真实编译：词条效果、阶段加成关时编克隆棋盘，原实例不动；新词条关不动已有词条")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var s := _run(c)
	t.not_null(s, "开局")
	if s == null:
		return
	var dagger := _add(s, A2._affix_def(c.items).id)
	t.not_null(dagger, "放下一件可打词条的武器")
	if dagger == null:
		return
	ItemAffixes.stamp(dagger, A2._affix_seed(c.items), "search", c.items)
	var plate := _add(s, &"legion_phalera")
	if plate != null:
		GrowthProfile.add_honor(plate, 3)
	var before := Mod08ItemHost.audit_rows(s.board)
	var on := s.compile_player(true)
	s.mod08 = K.snapshot({K.AFFIX_NEW: false})
	t.eq(A2._digest(s.compile_player(true)), A2._digest(on), "新词条关：已有词条照样生效")
	s.mod08 = K.snapshot({K.AFFIX_EFFECTS: false})
	var off := s.compile_player(true)
	t.ne(A2._digest(off), A2._digest(on), "词条效果关：编译结果变了")
	t.eq(Mod08ItemHost.audit_rows(s.board), before, "原实例词条、阶段、耐久一个不动")
	t.check(not ItemAffixes.of(s.board.get_item(dagger.uid)).is_empty(), "实物上的词条还在")
	if plate != null:
		s.mod08 = K.snapshot({K.GROWTH_EFFECTS: false})
		var view := A2._digest(s.compile_player(true))
		var kept: Dictionary = plate.state.duplicate(true)
		s.mod08 = K.snapshot()
		GrowthProfile.reset(plate)
		var fresh := A2._digest(s.compile_player(true))
		plate.state = kept
		t.eq(view, fresh, "阶段加成关 = 军功牌按初阶编")
		t.eq(GrowthProfile.stage_of(plate), 1, "军功牌实物仍是原阶")
	s.mod08 = K.snapshot()
	t.eq(A2._digest(s.compile_player(true)), A2._digest(on), "全开回到原编译")
	s.dispose()


static func run_accumulate(t: TestCase) -> void:
	t.begin("MOD-10 · 生长、军功、磨损按键停累计：关军功仍长自然件，关磨损仍供能不扣，关生长离板不清零")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var s := _run(c, {K.HONOR: false})
	if s == null:
		t.check(false, "开局")
		return
	S.follow(s, &"nature")     # 种子是自然之神的件：奉神才不休眠
	var seed_item := _add(s, &"thorn_seed")
	var plate := _add(s, &"legion_phalera")
	t.check(seed_item != null and plate != null, "种子与军功牌上棋盘")
	if seed_item == null or plate == null:
		return
	t.check(not s.item_on(K.HONOR) and s.item_on(K.GROWTH), "本趟：军功关、生长开")
	var seed_state: Dictionary = seed_item.state.duplicate(true)
	GrowthModule.of(s)._on_advanced(0, 4)
	t.ne(seed_item.state, seed_state, "关军功：自然件照样长")
	s.events.last_battle = {"type": "elite"}
	HonorModule.of(s)._on_battle_finished(null, null, true)
	t.eq(GrowthProfile.honor_of(plate), 0, "关军功：胜利不加点")
	s.mod08 = K.snapshot()
	HonorModule.of(s)._on_battle_finished(null, null, true)
	t.check(GrowthProfile.honor_of(plate) > 0, "开着：照加")
	# 磨损：给晶石记一次供能
	var crystal := _add(s, &"fire_crystal_low")
	if crystal != null:
		var spec := CombatantSpec.new()
		spec.fed_uids = [crystal.uid]
		s.events.last_battle = {"type": "battle", "player": spec}
		var charges := crystal.charges()
		s.mod08 = K.snapshot({K.WEAR: false})
		WearModule.of(s)._on_battle_finished(null, null, true)
		t.eq(crystal.charges(), charges, "关磨损：不扣耐久")
		s.mod08 = K.snapshot()
		WearModule.of(s)._on_battle_finished(null, null, true)
		t.eq(crystal.charges(), charges - 1, "开着：扣一次")
	# 生长关：离板不清零
	s.mod08 = K.snapshot({K.GROWTH: false})
	var grown: Dictionary = seed_item.state.duplicate(true)
	GrowthModule.of(s)._on_advanced(0, 4)
	t.eq(seed_item.state, grown, "关生长：不累计")
	s.board.remove(seed_item.uid)
	s.board.changed.emit()
	t.check(s.board.try_add(seed_item), "拿下再放回")
	s.board.changed.emit()
	t.eq(seed_item.state, grown, "关生长：离板不补算清零")
	s.dispose()


static func run_xp(t: TestCase) -> void:
	t.begin("MOD-10 · 普通经验关：战斗、走深、祷告、事件都不加，信仰经验照加，已有等级不丢；祷告不出")
	var c := TestSupport.load_content("free_mode")
	var s := _run(c, {"progress.xp": false})
	if s == null:
		t.check(false, "开局")
		return
	var lv := LevelModule.of(s)
	t.not_null(lv, "成长模块在")
	if lv == null:
		return
	lv.xp = 40.0
	for src in [LevelModule.SRC_BATTLE, LevelModule.SRC_DEPTH, LevelModule.SRC_PRAYER, LevelModule.SRC_EVENT]:
		t.eq(lv.gain(10.0, src), 0.0, "不加：" + String(src))
	t.eq(lv.xp, 40.0, "已有经验不丢")
	t.check(lv.gain(10.0, LevelModule.SRC_FAITH) > 0.0, "信仰经验照加")
	var node := s.map.get_node(s.map.entry_ids[0])
	t.eq(lv.prayers_left(node), 0, "祷告选项不出（不扣时）")
	s.mod09 = Mod09Config.from({})
	t.check(lv.gain(10.0, LevelModule.SRC_BATTLE) > 0.0, "开着：战斗照加")
	s.dispose()


static func run_food_countdown(t: TestCase) -> void:
	t.begin("MOD-10 · 关倒计时仍计食物时长")
	var c := TestSupport.load_content("free_mode")
	var f := S.flow(c, PREFIX + "food")
	S.pass_tutorials(f)
	f.module_switches = {"countdown": false}
	var s := f.begin_direct(c.chapter, 5)
	if s == null:
		t.check(false, "开局")
		return
	var cd := CountdownModule.of(s)
	t.check(cd == null or cd.paused, "倒计时不在")
	var food := FoodModule.of(s)
	t.not_null(food, "进食模块在")
	if food == null:
		return
	food.entries.append({"id": "dried_fruit", "left": 5, "steps": 5, "mult": 1.0, "fruit": true})
	f.pick_spawn(s.map.entry_ids[0])
	f.step_to(s.map.neighbors(s.map.entry_ids[0])[0])
	t.eq(int(food.entries[0]["left"]) if not food.entries.is_empty() else -1, 4, "走一步：食物少一步")
	S.cleanup(PREFIX + "food")


static func run_market_preset(t: TestCase) -> void:
	t.begin("MOD-10 · 关集市仍结收费预设：出发按清单价扣钱，开局照常")
	var c := TestSupport.load_content("free_mode", ["loadouts"])
	var f := S.flow(c, PREFIX + "preset")
	S.pass_tutorials(f)
	f.meta.funds = 100000
	f.module_switches = {"camp.market": false}
	var paid: LoadoutDef = null
	for l in c.loadouts:
		if l.is_paid():
			paid = l
			break
	t.not_null(paid, "有收费预设")
	if paid == null:
		return
	var price := f.preset_price(paid)
	t.check(price > 0, "清单价 %d" % price)
	var s := f.begin(c.chapter, paid, 5, [] as Array[int], null, [], null, &"", 0, -1, 0, price, &"", paid)
	t.not_null(s, "关集市照样出发")
	t.eq(f.meta.funds, 100000 - price, "按清单价结一次")
	S.cleanup(PREFIX + "preset")


static func run_unlock_without_log(t: TestCase) -> void:
	t.begin("MOD-10 · 关日志、回放、成就仍完成章节解锁")
	var c := TestSupport.load_content("free_mode")
	var ch: ChapterDef = c.chapter.duplicate()
	ch.grants_unlock = &"mod10_probe"
	var f := S.flow(c, PREFIX + "unlock")
	S.pass_tutorials(f)
	f.chapters = [ch] as Array[ChapterDef]
	f.module_switches = {"progress.stats": false, "progress.replay": false, "progress.achievements": false}
	var s := f.begin_direct(ch, 5)
	if s == null:
		t.check(false, "开局")
		return
	s.force_extract()
	f._settle_run()
	t.check(f.meta.unlocks.has(&"mod10_probe"), "章节许诺的解锁照给")
	t.check(not f.settle_runs(M.RUN_RECORD) and not f.settle_runs(M.REPLAY), "日志与回放这趟是关的")
	S.cleanup(PREFIX + "unlock")


static func run_two_logins(t: TestCase) -> void:
	t.begin("MOD-10 · 普通局从出征到二次登录：开关快照、经验门、事件账随档；缺键旧档按原基线全开")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var keys := {K.HONOR: false, K.GROWTH: false, "progress.replay": false, "progress.xp": false}
	var f := S.flow(c, PREFIX + "login")
	S.pass_tutorials(f)
	f.module_switches = keys
	var s := f.begin_direct(c.chapter, 5)
	if s == null:
		t.check(false, "开局")
		return
	s.mod09_ledger.claim("battle:x:1")
	t.check(f.save(), "存档")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(f.save_path)) if FileAccess.file_exists(f.save_path) else {}
	for i in 2:
		var g := S.flow(c, PREFIX + "login", 10000.0, null, true)
		g.module_switches = keys
		t.check(g.continue_run(), "第 %d 次读档" % (i + 1))
		t.check(not g.run.item_on(K.HONOR) and not g.run.progress_on(&"progress.replay") and not g.run.xp_allowed(LevelModule.SRC_BATTLE), "开关照旧 %d" % (i + 1))
		t.check(g.run.mod09_ledger.has("battle:x:1"), "事件账随档 %d" % (i + 1))
		t.check(g.save(), "再存 %d" % (i + 1))
		f = g
	var h := S.flow(c, PREFIX + "login", 10000.0, null, true)
	h.module_switches = {}
	t.check(h.continue_run() and h.run.mod08_resuming.has(K.GROWTH) and h.run.item_on(K.GROWTH), "正式续玩按当前设置：生长重开，按当前位置重建追踪")
	h.run.dispose()
	f.run.force_extract()
	f._settle_run()
	t.eq(f.meta.settled_runs.count(s.run_id), 1, "结算一次")
	var back := MetaSave.read(c.items, f.meta_path, f.meta_rules)
	t.check(back != null and back.settled_runs.count(s.run_id) == 1, "二次登录：仍一次")
	# 缺键旧档：去掉本卡三个键，按原快照读回 = 全开
	var d := s.to_dict()
	for k in ["mod08", "mod09", "mod09_ledger"]:
		d.erase(k)
	d["module_switches"] = {}
	var old := RunState.from_dict(JSON.parse_string(JSON.stringify(d)), c.chapter, c.items, c.enemies, c.sets)
	t.not_null(old, "缺键旧档读得回")
	if old != null:
		var all_on := true
		for k in K.keys():
			all_on = all_on and old.item_on(k)
		t.check(all_on, "物品键全开")
		t.check(old.progress_on(&"progress.xp") and old.progress_on(&"progress.replay"), "进度键全开")
		t.eq(old.mod09_ledger.seen.size(), 0, "事件账从空开始")
		old.dispose()
	t.check(saved.is_empty() or saved.has("mod08"), "新档写了快照")
	S.cleanup(PREFIX + "login")

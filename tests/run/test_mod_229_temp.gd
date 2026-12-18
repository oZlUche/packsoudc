## MOD-229 临时守护层授予、休眠与清除（[Mod229Temp] [Mod229Run]），真实 free_mode 构筑小样开局、真实奉大地编译：
## 同件反复进出包、短暂断联（不奉神）恢复、改信再回、售出回购、读回续玩；核层数、已发记录与真实编译格挡，
## 休眠不清记录、清除不退次数、不改永久层（旧派生定义）。原 select_faith(&"") 会清（对照）。
extends RefCounted

const Flow := preload("res://tests/run/test_p04_flow.gd")
const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")
const Baseline := preload("res://tests/run/test_p04_baseline.gd")


## 开局：两只皮包，奉大地，一面搜到的护板放在大地格（格挡 2 + 2）
static func _setup(t: TestCase, c: TestSupport.Content, on: bool = true) -> Array:
	var s := Flow._start(c, 5, on)
	if s == null:
		t.check(false, "开局")
		return []
	s.board.clear()
	Bags._put(s.board, c.items, &"bag_leather", Vector2i.ZERO)
	Bags._put(s.board, c.items, &"bag_leather", Vector2i(3, 0))
	s.choose_starting_faith(&"earth")
	var guard := ItemInstance.create(c.items.get_def(&"brass_plating"))
	s.record_source(guard, "search")
	return [s, guard]


static func _issued_uid(s: RunState) -> int:
	var rec: Variant = s.temp_issued.get("earth_guard")
	return int((rec as Dictionary).get("uid", -1)) if rec is Dictionary else -1


static func _find(s: RunState, uid: int) -> ItemInstance:
	for raw in s._owned_now():
		if (raw as ItemInstance).uid == uid:
			return raw
	return null


static func run_grant(t: TestCase) -> void:
	t.begin("MOD-229 · 授予：只在构筑小样、在包里、不是商人的货、原条件成立时调原入口；一局一次")
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var off := _setup(t, c, false)
	if off.is_empty():
		return
	var s0: RunState = off[0]
	var g0: ItemInstance = off[1]
	t.check(s0.board.place(g0, Vector2i.ZERO), "小样关：入包")
	t.check(not TempLayers.held(g0), "小样关：原规则不发")
	t.eq(Mod229Temp.grant(s0, g0)["why"], "mod229:no_sample", "小样关：拒")
	t.eq(Mod229Temp.state_of(s0, g0), Mod229Temp.S_NONE, "无状态")
	s0.dispose()
	var on := _setup(t, c)
	if on.is_empty():
		return
	var s: RunState = on[0]
	var guard: ItemInstance = on[1]
	t.check(s.storage.admit(guard), "先放地面")
	t.eq(Mod229Temp.grant(s, guard)["why"], "mod229:not_in_bag", "地面：拒")
	t.check(s.temp_issued.is_empty(), "拒时不记次数")
	t.check(s.storage.remove(guard.uid) != null, "拿起")
	# 直接放进包、绕开 placed：用 Mod229Temp.grant 授予
	var calls := [0]
	s.board.placed.connect(func(_i: ItemInstance) -> void: calls[0] += 1)
	t.check(s.board.place(guard, Vector2i.ZERO), "入包（原 _placed 照常发）")
	t.check(TempLayers.held(guard), "原路径已发")
	var again := Mod229Temp.grant(s, guard)
	t.eq(again["why"], "mod229:refused", "已发：拒")
	t.eq(String(again.get("detail", "")), "这次远征已经发过", "理由取原 refusal")
	t.eq(_issued_uid(s), guard.uid, "记录指向这件")
	var second := ItemInstance.create(c.items.get_def(&"brass_plating"))
	s.record_source(second, "loot")
	t.check(s.board.place(second, Vector2i(3, 0)), "第二面入包")
	t.check(not TempLayers.held(second), "一局一次")
	t.eq(Mod229Temp.grant(s, second)["why"], "mod229:refused", "第二面：拒")
	t.eq(Mod229Temp.look(s, second)["state"], Mod229Temp.S_NONE, "第二面无状态")
	s.dispose()
	# 记录清空、标记摘掉后（模拟原 _placed 没触发的路径），grant 调原入口一次并核记录
	var fresh := _setup(t, c)
	if fresh.is_empty():
		return
	var s2: RunState = fresh[0]
	var g2: ItemInstance = fresh[1]
	t.check(s2.board.place(g2, Vector2i.ZERO), "入包")
	TempLayers.clear(g2)
	s2.temp_issued.clear()
	var r := Mod229Temp.grant(s2, g2)
	t.eq(r["why"], "", "条件成立：发")
	t.eq(int(r.get("granted", -1)), g2.uid, "发给这件")
	t.check(TempLayers.held(g2) and _issued_uid(s2) == g2.uid, "标记与记录都在")
	t.eq(Flow._blk(s2, g2.uid), 4, "真实编译 2 + 2")
	s2.dispose()


static func run_in_out(t: TestCase) -> void:
	t.begin("MOD-229 · 同件反复进出包：地面 = 收着（编译不算、不清），回包恢复；记录不变")
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var a := _setup(t, c)
	if a.is_empty():
		return
	var s: RunState = a[0]
	var guard: ItemInstance = a[1]
	t.check(s.board.place(guard, Vector2i.ZERO), "入包")
	var rec: Dictionary = (s.temp_issued.duplicate(true))
	for i in 3:
		t.eq(Mod229Temp.state_of(s, guard), Mod229Temp.S_ACTIVE, "第 %d 轮：生效" % i)
		t.eq(Flow._blk(s, guard.uid), 4, "第 %d 轮：编译 4" % i)
		s.board.remove(guard.uid)
		t.check(s.storage.admit(guard), "第 %d 轮：放地面" % i)
		t.eq(Mod229Temp.state_of(s, guard), Mod229Temp.S_STOWED, "第 %d 轮：收着" % i)
		t.check(TempLayers.held(guard), "第 %d 轮：地面不清" % i)
		t.eq(Mod229Temp.split(s)["effective"], [], "第 %d 轮：生效清单空" % i)
		t.check(s.storage.remove(guard.uid) != null and s.board.place(guard, Vector2i.ZERO), "第 %d 轮：回包" % i)
	t.eq(s.temp_issued, rec, "记录逐字不变")
	t.eq(Mod229Temp.split(s)["effective"], [guard.uid], "生效清单")
	s.dispose()


static func run_pause(t: TestCase) -> void:
	t.begin("MOD-229 · 短暂断联：大地 → 不奉神 = 休眠（挂回、编译不算），→ 大地恢复；原 select_faith 会清（对照）")
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var a := _setup(t, c)
	if a.is_empty():
		return
	var s: RunState = a[0]
	var guard: ItemInstance = a[1]
	t.check(s.board.place(guard, Vector2i.ZERO), "入包")
	var rec := s.temp_issued.duplicate(true)
	var def_before := guard.def
	for i in 2:
		var p := Mod229Temp.select(s, &"")
		t.eq(p["why"], "", "第 %d 轮：断开" % i)
		t.eq(p["kind"], Mod229Temp.K_PAUSE, "第 %d 轮：暂断" % i)
		t.eq(p["kept"], [guard.uid], "第 %d 轮：挂回" % i)
		t.eq(p["cleared"], [], "第 %d 轮：没清" % i)
		t.check(TempLayers.held(guard), "第 %d 轮：标记在" % i)
		t.eq(Mod229Temp.state_of(s, guard), Mod229Temp.S_DORMANT, "第 %d 轮：休眠" % i)
		t.eq(Flow._blk(s, guard.uid), 2, "第 %d 轮：编译不算（2）" % i)
		t.eq(Mod229Temp.split(s)["effective"], [], "第 %d 轮：生效清单空" % i)
		var r := Mod229Temp.select(s, &"earth")
		t.eq(r["kind"], Mod229Temp.K_RESUME, "第 %d 轮：恢复" % i)
		t.eq(Mod229Temp.state_of(s, guard), Mod229Temp.S_ACTIVE, "第 %d 轮：生效" % i)
		t.eq(Flow._blk(s, guard.uid), 4, "第 %d 轮：编译 4" % i)
	t.eq(s.temp_issued, rec, "记录不变")
	t.check(guard.def == def_before and not guard.def.is_blessed(), "定义没换（不走永久层）")
	# 暂断时在包里挪动：原 _check_faith_changed 看信仰没变，不再清
	Mod229Temp.select(s, &"")
	s.board.remove(guard.uid)
	t.check(s.board.place(guard, Vector2i(3, 0)), "暂断时挪包")
	t.check(TempLayers.held(guard), "挪包不清")
	Mod229Temp.select(s, &"earth")
	t.eq(Mod229Temp.state_of(s, guard), Mod229Temp.S_ACTIVE, "恢复")
	s.dispose()
	# 对照：原 select_faith(&"") 把暂断当改信全清
	var b := _setup(t, c)
	if b.is_empty():
		return
	var s2: RunState = b[0]
	var g2: ItemInstance = b[1]
	t.check(s2.board.place(g2, Vector2i.ZERO), "入包")
	t.eq(s2.select_faith(&""), "", "原入口断开")
	t.check(not TempLayers.held(g2), "对照：原规则清掉")
	t.eq(s2.select_faith(&"earth"), "", "原入口回大地")
	t.check(not TempLayers.held(g2), "对照：回来也没有（次数已用）")
	t.eq(Mod229Temp.state_of(s2, g2), Mod229Temp.S_CLEARED, "对照：状态 = 已摘")
	s2.dispose()


static func run_convert(t: TestCase) -> void:
	t.begin("MOD-229 · 正式改信：大地 → 太阳清除，次数不退；改回大地不重发；暂断后改奉别的神也是改信")
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var a := _setup(t, c)
	if a.is_empty():
		return
	var s: RunState = a[0]
	var guard: ItemInstance = a[1]
	t.check(s.board.place(guard, Vector2i.ZERO), "入包")
	var rec := s.temp_issued.duplicate(true)
	var r := Mod229Temp.select(s, &"sun")
	t.eq(r["kind"], Mod229Temp.K_CONVERT, "改信")
	t.eq(r["cleared"], [guard.uid], "摘掉")
	t.eq(Mod229Temp.state_of(s, guard), Mod229Temp.S_CLEARED, "已摘")
	t.eq(Flow._blk(s, guard.uid), 2, "编译 2")
	var back := Mod229Temp.select(s, &"earth")
	t.eq(back["kind"], Mod229Temp.K_OTHER, "改回大地")
	t.check(not TempLayers.held(guard), "不重发")
	s.board.remove(guard.uid)
	t.check(s.board.place(guard, Vector2i.ZERO), "重新入包")
	t.check(not TempLayers.held(guard), "重新入包也不发")
	t.eq(Mod229Temp.grant(s, guard)["why"], "mod229:refused", "grant 拒")
	t.eq(s.temp_issued, rec, "次数不退、记录不变")
	t.eq(Flow._blk(s, guard.uid), 2, "编译 2")
	s.dispose()
	var b := _setup(t, c)
	if b.is_empty():
		return
	var s2: RunState = b[0]
	var g2: ItemInstance = b[1]
	t.check(s2.board.place(g2, Vector2i.ZERO), "入包")
	Mod229Temp.select(s2, &"")
	t.check(TempLayers.held(g2), "暂断挂着")
	var cv := Mod229Temp.select(s2, &"sun")
	t.eq(cv["kind"], Mod229Temp.K_CONVERT, "暂断 → 太阳 = 改信")
	t.eq(cv["cleared"], [g2.uid], "清")
	t.check(not TempLayers.held(g2), "标记没了")
	s2.dispose()


static func run_trade(t: TestCase) -> void:
	t.begin("MOD-229 · 售出回购：成交清除、回购不重发；暂断时售出同样清；记录不变")
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var a := _setup(t, c)
	if a.is_empty():
		return
	var s: RunState = a[0]
	var guard: ItemInstance = a[1]
	t.check(s.board.place(guard, Vector2i.ZERO), "入包")
	Mod229Temp.select(s, &"")
	t.eq(Mod229Temp.state_of(s, guard), Mod229Temp.S_DORMANT, "暂断中")
	s.wallet.earn(100000, &"test")
	s.events._open_shop(s.current_node())
	var shop := s.events.current_shop
	t.not_null(shop, "开店")
	if shop == null:
		s.dispose()
		return
	var rec := s.temp_issued.duplicate(true)
	s.board.remove(guard.uid)
	t.check(shop.board.try_add(guard, true), "拖给商人")
	shop.sync()
	t.check(shop.deal(), "卖出成交")
	t.check(not TempLayers.held(guard), "出售清除")
	shop.board.remove(guard.uid)
	t.check(s.storage.admit(guard), "拿回")
	shop.sync()
	t.check(shop.deal(), "回购成交")
	shop.leave()
	t.check(s.storage.remove(guard.uid) != null and s.board.place(guard, Vector2i.ZERO), "回购放回包")
	Mod229Temp.select(s, &"earth")
	t.check(not TempLayers.held(guard), "回购不重发")
	t.eq(Mod229Temp.state_of(s, guard), Mod229Temp.S_CLEARED, "已摘")
	t.eq(Mod229Temp.grant(s, guard)["why"], "mod229:refused", "grant 拒")
	t.eq(s.temp_issued, rec, "次数不退")
	var sp := Mod229Temp.split(s)
	t.eq(sp["effective"], [], "生效清单空")
	t.eq((sp["rows"] as Array).size(), 1, "分账仍列这件")
	t.eq(Flow._blk(s, guard.uid), 2, "编译 2")
	s.dispose()


static func run_reload(t: TestCase) -> void:
	t.begin("MOD-229 · 读回续玩：生效读回仍生效；暂断读回原规则会清，Mod229Run 挂回后可恢复；改信后读回不挂回")
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var a := _setup(t, c)
	if a.is_empty():
		return
	var s: RunState = a[0]
	var guard: ItemInstance = a[1]
	t.check(s.board.place(guard, Vector2i.ZERO), "入包")
	t.eq(Mod229Run.save(s), {}, "奉着大地：不多存")
	var back := RunSave.from_text(RunSave.to_text(s), s.items, s.enemies, s.sets)
	t.not_null(back, "读回")
	if back != null:
		var g := _find(back, guard.uid)
		t.check(g != null and Mod229Temp.state_of(back, g) == Mod229Temp.S_ACTIVE, "读回生效")
		t.eq(Flow._blk(back, guard.uid), 4, "读回编译 4")
		t.eq(_issued_uid(back), _issued_uid(s), "读回记录一致（JSON 数字读回为浮点，按 uid 比）")
		back.dispose()
	Mod229Temp.select(s, &"")
	var extra := Mod229Run.save(s)
	t.eq(((extra.get("mod229", {}) as Dictionary).get("dormant", {}) as Dictionary).keys(), [str(guard.uid)], "暂断：存挂着的标记")
	var text := RunSave.to_text(s)
	var plain := RunSave.from_text(text, s.items, s.enemies, s.sets)
	if plain != null:
		var g := _find(plain, guard.uid)
		# 原读档：_bind_faith_watch 首次对账时 temp_issued 还没读进来（空表直接返回），所以暂断标记碰巧留着
		t.check(g != null and TempLayers.held(g), "原读档：暂断标记留着（靠读档顺序）")
		t.eq(Mod229Run.restore(plain, extra), [], "已挂着：不重挂")
		TempLayers.clear(g)     # 模拟读档顺序变了、首次对账清掉的情形
		t.eq(Mod229Run.restore(plain, extra), [guard.uid], "缺了就按存档块挂回")
		t.eq(Mod229Temp.state_of(plain, g), Mod229Temp.S_DORMANT, "读回休眠")
		t.eq(Flow._blk(plain, guard.uid), 2, "读回暂断编译 2")
		t.eq(Mod229Temp.select(plain, &"earth")["kind"], Mod229Temp.K_RESUME, "续玩：回大地")
		t.eq(Mod229Temp.state_of(plain, g), Mod229Temp.S_ACTIVE, "续玩：生效")
		t.eq(Flow._blk(plain, guard.uid), 4, "续玩：编译 4")
		t.eq(Mod229Run.restore(plain, extra), [], "生效后：不重挂")
		plain.dispose()
	var conv := RunSave.from_text(text, s.items, s.enemies, s.sets)
	if conv != null:
		t.eq(conv.select_faith(&"sun"), "", "读回后改信")
		t.eq(Mod229Run.restore(conv, extra), [], "改信：不挂回")
		conv.dispose()
	t.eq(Mod229Run.restore(s, {"mod229": "bad"}), [], "坏块：不动")
	t.eq(Mod229Run.restore(s, {}), [], "旧档：不动")
	s.dispose()


static func run_permanent(t: TestCase) -> void:
	t.begin("MOD-229 · 永久层不动：旧赐福派生盾暂断、改信、读回都不换定义、不挂临时层")
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var a := _setup(t, c)
	if a.is_empty():
		return
	var s: RunState = a[0]
	var guard: ItemInstance = a[1]
	var base_id := &""
	for id in Baseline.AFFIX_ITEMS["block"]:
		var d := c.items.get_def(id)
		if d.tags.has(&"shield") and Blessings.variant_of(c.items, id, &"earth") != null \
				and (base_id == &"" or d.cell_count() < c.items.get_def(base_id).cell_count()):
			base_id = id
	t.check(base_id != &"", "找得到有大地派生的小盾")
	if base_id == &"":
		s.dispose()
		return
	var blessed := ItemInstance.create(Blessings.variant_of(c.items, base_id, &"earth"))
	s.record_source(blessed, "search")
	t.check(s.board.place(blessed, Vector2i(3, 0)), "派生盾入包")
	t.check(s.board.place(guard, Vector2i.ZERO), "护板入包")
	var def_b := blessed.def
	var blk_b := Flow._blk(s, blessed.uid)
	t.check(not TempLayers.held(blessed), "派生盾不挂临时层")
	t.eq(Mod229Temp.look(s, blessed)["state"], Mod229Temp.S_NONE, "派生盾无状态")
	Mod229Temp.select(s, &"")
	t.check(blessed.def == def_b and blessed.def.is_blessed(), "暂断：定义不换")
	Mod229Temp.select(s, &"earth")
	t.eq(Flow._blk(s, blessed.uid), blk_b, "恢复：派生盾编译不变")
	var extra := Mod229Run.save(s)
	t.eq(extra, {}, "奉大地时无额外块")
	Mod229Temp.select(s, &"")
	extra = Mod229Run.save(s)
	t.check(not ((extra["mod229"] as Dictionary)["dormant"] as Dictionary).has(str(blessed.uid)), "派生盾不进暂断块")
	Mod229Temp.select(s, &"sun")
	t.check(blessed.def == def_b, "改信：派生定义不换")
	s.dispose()

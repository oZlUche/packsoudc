extends RefCounted

const Base := preload("res://tests/run/test_p00_baseline.gd")
const Preview := preload("res://tests/run/test_action_preview.gd")
const Trial := preload("res://core/run/layout_trial.gd")
const Sets := preload("res://tests/battle/test_sets.gd")
const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")


static func run_replace(t: TestCase) -> void:
	t.begin("P03 · 同型替换不碰实物，确认才换手，战斗编译一致")
	var c := Base._content()
	var s := Preview._run(c, 5)
	t.check(s.pick_spawn(s.map.entry_ids[0]), "出生")
	s.board.clear()
	Bags._put(s.board, c.items, &"studded_satchel", Vector2i.ZERO)
	var old := Bags._put(s.board, c.items, &"riposte_buckler", Vector2i.ZERO)
	var fresh := ItemInstance.create(old.def)
	fresh.set_quality(2)
	t.check(s.storage.admit(fresh), "候选在地面")
	var before := RunSave.to_text(s)
	var trial := Trial.new(s)
	t.check(trial.move(fresh.uid, Vector2i.ZERO, 0), "同型替换")
	t.eq(trial.outgoing(), [old.uid], "仅替换一件")
	t.eq(RunSave.to_text(s), before, "预览不写入")
	t.check(trial.undo(), "撤销")
	t.eq(trial.board.to_dict(), s.board.to_dict(), "布局还原")
	t.check(trial.move(fresh.uid, Vector2i.ZERO, 0), "再试")
	var predicted := trial.measure()
	t.check(trial.confirm(), "确认")
	t.check(not trial.confirm(), "不能二次提交")
	t.eq(s.board.get_item(fresh.uid), fresh, "原实例")
	t.eq(s.storage.get_item(old.uid), old, "原件到地面")
	t.eq(predicted, Trial.new(s).measure(), "逐项一致")
	s.dispose()


static func run_cross(t: TestCase) -> void:
	t.begin("P03 · 旋转跨包丢失挎包格挡，非法落点与旧预览")
	var c := Base._content()
	var s := Preview._run(c, 5)
	s.board.clear()
	var bag := Bags._put(s.board, c.items, &"studded_satchel", Vector2i.ZERO)
	Bags._put(s.board, c.items, &"bag_small", Vector2i(2, 0))
	var armor := Bags._put(s.board, c.items, &"brass_plating", Vector2i.ZERO)
	var before := s.compile_player().item_of(armor.uid).stats.total_of(BattleStats.BLOCK)
	var trial := Trial.new(s)
	var old := RunSave.to_text(s)
	t.check(not trial.move(armor.uid, Vector2i(-1, 0), 1), "越界")
	t.eq(trial.reason, "trial.invalid", "拒绝有原因")
	t.check(not trial.undo(), "非法操作不入历史")
	t.check(trial.move(armor.uid, Vector2i(1, 1), 1), "旋转后横跨两包")
	var bill := trial.measure()
	t.check(trial.original.links.has(["bag", armor.uid, bag.uid]), "原包内")
	t.check(not bill.links.has(["bag", armor.uid, bag.uid]), "不再整件属于挎包")
	t.eq(bill.values[armor.uid][BattleStats.BLOCK], before - 2 * StatMath.ONE, "少两点格挡")
	t.eq(RunSave.to_text(s), old, "试摆未改变正式局")
	t.check(trial.confirm(), "确认跨包")
	t.eq(s.compile_player().item_of(armor.uid).stats.total_of(BattleStats.BLOCK), bill.values[armor.uid][BattleStats.BLOCK], "真实格挡")
	t.eq(armor.rotation, 1, "原物旋转")
	var stale := Trial.new(s)
	t.check(stale.move(armor.uid, Vector2i.ZERO, 0), "另一个方案")
	s.travel.wait(1)
	var checkpoint := RunSave.to_text(s)
	t.check(not stale.confirm(), "过期不能覆盖现状")
	t.eq(RunSave.to_text(s), checkpoint, "确认失败不写入")
	s.dispose()


static func run_group(t: TestCase) -> void:
	t.begin("P03 · 整组平移、锁定、两件挤出、邻接与套装失效")
	var c := Base._content()
	var s := Preview._run(c, 7)
	s.board.clear()
	s.sets = SetDatabase.new()
	s.sets.register(Sets._set_def("pair", [Sets._tier(2, [Sets._dmg_mod(20)])]))
	s._bind_tracker()
	var bag := ItemInstance.create(Sets._bag("wide"))
	t.check(s.board.place(bag, Vector2i.ZERO), "宽包")
	var one := ItemInstance.create(Sets._item("a", "pair"))
	var two := ItemInstance.create(Sets._item("b", "pair"))
	var third := ItemInstance.create(Sets._item("c"))
	two.def.adjacency = AdjacencyProfile.new()
	two.def.adjacency.grant_cells = [Vector2i.RIGHT]
	two.def.adjacency.grant_mods = [Sets._dmg_mod(30)]
	for inst in [one, two, third]:
		t.check(s.board.place(inst, Vector2i([one, two, third].find(inst), 0)), "摆入")
	var fresh := ItemInstance.create(Sets._item("replacement"))
	fresh.def.shape = ItemShape.from_ascii(["11"])
	t.check(s.storage.admit(fresh), "候选")
	var members: Array[int] = [one.uid, two.uid]
	var trial := Trial.new(s)
	var seq := ItemInstance._next_uid
	var old := s.board.to_dict()
	t.check(not trial.move(one.uid, Vector2i.RIGHT, 0, members), "整组遇到第三件不能挤占")
	t.eq(trial.reason, "trial.group", "解释组冲突")
	t.check(trial.move(one.uid, Vector2i.DOWN, 0, members), "整组平移")
	t.eq(trial.board.get_item(two.uid).origin, Vector2i.ONE, "保持相对位置")
	t.check(trial.move(one.uid, Vector2i.ZERO, 0, members, true), "两件暂存")
	t.eq(trial.outgoing(), members, "两件均暂存")
	t.check(trial.undo() and trial.undo(), "倒退两步")
	t.eq(trial.board.to_dict(), old, "还原位置与序号")
	t.check(trial.move(fresh.uid, Vector2i.ZERO, 0), "挤出两件")
	t.eq(trial.outgoing(), members, "挤出列表齐全")
	var bill := trial.measure()
	for link in [["adj", two.uid, third.uid], ["set", &"pair", 2]]:
		t.check(trial.original.links.has(link), "先激活")
		t.check(not bill.links.has(link), "后失效")
	t.check(bill.values[third.uid].damage < trial.original.values[third.uid].damage, "未挪的第三件也受影响")
	t.eq(ItemInstance._next_uid, seq, "不消耗物品编号")
	t.check(trial.confirm(), "提交")
	t.eq(s.compile_player().item_of(third.uid).stats.total_of(BattleStats.DAMAGE), bill.values[third.uid].damage, "独立核对真实编译")
	t.eq(s.storage.get_item(one.uid), one, "原物一")
	t.eq(s.storage.get_item(two.uid), two, "原物二")
	third.set_stone(true)
	trial = Trial.new(s)
	t.check(not trial.move(third.uid, Vector2i.DOWN, 0), "固定物品不能拖走")
	t.check(not trial.move(fresh.uid, Vector2i.RIGHT, 0), "固定物品不能被顶出")
	t.eq(trial.reason, "trial.locked", "说明原因")
	s.dispose()


static func run_bag(t: TestCase) -> void:
	t.begin("P03 · 整包带物平移，换包与容量，取消无置入副作用")
	var c := Base._content()
	var s := Preview._run(c, 5)
	s.board.clear()
	var bag := Bags._put(s.board, c.items, &"bag_small", Vector2i.ZERO)
	var bandage := Bags._put(s.board, c.items, &"bandage", Vector2i.ZERO)
	var replacement := ItemInstance.create(bag.def)
	t.check(s.storage.admit(replacement), "备用包")
	s.storage.capacity = s.storage.item_count()
	var trial := Trial.new(s)
	var old := RunSave.to_text(s)
	t.check(not trial.move(bag.uid, Vector2i.ZERO, 0, [], true), "地面已满不能再放")
	t.eq(trial.reason, "trial.full", "容量提示")
	t.check(trial.move(bag.uid, Vector2i(2, 0), 0), "整包平移")
	t.eq(trial.board.get_item(bandage.uid).origin, Vector2i(2, 0), "内容物跟随")
	t.check(trial.move(replacement.uid, Vector2i(2, 0), 0), "新包替换旧包")
	t.eq(trial.outgoing(), [bag.uid], "只挤出空包")
	t.eq(trial.board.bag_of(bandage.uid), replacement.uid, "物品原地转入新包")
	t.eq(RunSave.to_text(s), old, "试摆不影响地面和实物")
	var entered := []
	s.board.placed.connect(func(inst): entered.append(inst.uid))
	t.check(trial.confirm(), "提交")
	t.eq(entered, [replacement.uid], "只记新入包物品")
	t.eq(s.board.get_item(bandage.uid), bandage, "原物留下")
	t.eq(s.storage.get_item(bag.uid), bag, "旧包落地")
	s.dispose()


static func frame_window(t: TestCase, root: Window) -> void:
	t.begin("P03 · 中英文窗口试摆，预览、确认、撤销及明细")
	var c := Base._content()
	var lang := UiText.lang
	for code in ["zh", "en"]:
		UiText.lang = code
		var s := Preview._run(c, 7)
		s.board.clear()
		Bags._put(s.board, c.items, &"bag_small", Vector2i.ZERO)
		var a := Bags._put(s.board, c.items, &"bandage", Vector2i.ZERO)
		var b := Bags._put(s.board, c.items, &"bandage", Vector2i.RIGHT)
		var fresh := ItemInstance.create(c.items.get_def(&"brass_plating"))
		t.check(s.storage.admit(fresh), "两格候选")
		var win := preload("res://ui/game/layout_trial_window.gd").new()
		root.add_child(win)
		win.start(s)
		t.check(BoardFrame.framed(win.grid), "试摆使用标准棋盘外框")
		var frame_rect := (win.grid.get_parent() as Control).get_global_rect()
		t.check(frame_rect.end.y <= win._tray.global_position.y and frame_rect.end.x <= win._report.get_parent().global_position.x, "外框未挤入暂存和比较区")
		var old := RunSave.to_text(s)
		var point := win.grid.global_position + Vector2.ONE * win.grid.cell_px * 0.5
		win._pick(fresh.uid)
		win._rotation = 1
		win._hover(point)
		t.check(win.grid.inventory.has_item(fresh.uid), "指向合法落点")
		win._grab(win.grid, fresh.uid, Vector2.ZERO)
		t.eq(win._uid, fresh.uid, "候选不可二次抓取")
		var summary := win._report.text
		t.check(summary.contains(win._name(a.uid)) and summary.contains(win._name(b.uid)), "两件同名物品分别列出")
		t.check(summary.contains("↑") and summary.contains("="), "箭头和不变项")
		win._drop(point)
		t.eq(win._report.text, summary, "预览和落点相同")
		win._toggle()
		t.check(win._report.text.contains(UiText.t("trial.source")), "详细来源")
		win._undo()
		t.eq(win.grid.inventory.to_dict(), s.board.to_dict(), "撤销")
		t.eq(RunSave.to_text(s), old, "界面试摆无副作用")
		win._close()
		s.dispose()
	UiText.lang = lang


static func run_virtual(t: TestCase) -> void:
	t.begin("P03 · 徒手大师反复比较也不消耗实物编号")
	var s := preload("res://tests/run/test_god_cards_388.gd")._start(5, &"skill")
	var level := LevelModule.of(s)
	level.taken["god_skill_fist"] = 1
	for inst: ItemInstance in s.board.items():
		if inst.def.has_tag(&"weapon"):
			s.board.remove(inst.uid)
	var next := ItemInstance._next_uid
	var trial := Trial.new(s)
	t.eq(trial.original, trial.measure(), "两次预览一致")
	t.eq(ItemInstance._next_uid, next, "没有消耗实物编号")
	var actual := s.compile_player()
	t.check(actual.items.any(func(it): return it.def_id == SkillMomentumPerk.FIST_ID), "徒手生效")
	t.eq(trial.original.totals.cost, StaminaEstimate.of(actual).cost, "同样计入耐力")
	s.dispose()


static func run_legacy(t: TestCase) -> void:
	t.begin("P03 · 旧局封存、试摆恢复、重载与原结算分")
	var c := Base._content()
	var f := Base._load(t, c, "sealed", "sealed")
	t.check(f.continue_game(), "恢复 P00 已托付样本")
	var s := f.run
	if s == null:
		Base.S.cleanup(Base.SLOT)
		return
	var before := RunSave.to_text(s)
	var score := RunResult.estimate(s).score
	var sealed := SafeModule.of(s).inventory.items()[0] as ItemInstance
	var trial := Trial.new(s)
	t.check(not trial.move(sealed.uid, Vector2i.ZERO, 0), "不从托付格复制实物")
	var actual := s.compile_player()
	for it in actual.items:
		var row: Dictionary = trial.original.values.get(it.source_uid, {})
		for stat in it.stats.keys():
			t.eq(row.get(stat), it.stats.total_of(stat), "正式编译 " + String(it.def_id) + " " + String(stat))
	t.eq(trial.original.totals.weight, s.carry_weight(), "原局重量")
	t.eq(trial.original.totals.hp, StatMath.to_float(actual.max_hp), "原局生命")
	var candidates := s.board.items().filter(func(inst): return not s.board.keeps(inst.uid) and not inst.def.is_bag)
	t.check(not candidates.is_empty(), "有可暂存的物品")
	if not candidates.is_empty():
		var inst := candidates[0] as ItemInstance
		t.check(trial.move(inst.uid, Vector2i.ZERO, 0, [], true), "暂存")
		t.check(trial.undo() and trial.confirm(), "撤销再确认")
		t.eq(RunSave.to_text(s), before, "原布局不写入")
		t.eq(RunResult.estimate(s).score, score, "不影响原结算")
		trial = Trial.new(s)
		t.check(trial.move(inst.uid, Vector2i.ZERO, 0, [], true) and trial.confirm(), "再次暂存并提交")
		var back := RunSave.from_text(RunSave.to_text(s), c.items, c.enemies, c.sets)
		t.check(back.storage.has_item(inst.uid) and not back.board.has_item(inst.uid), "重载后仅在地面")
		t.check(SafeModule.of(back).is_sealed(sealed.uid), "封存仍有效")
		t.eq(back.run_id, s.run_id, "远征不变")
		back.dispose()
	s.dispose()
	Base.S.cleanup(Base.SLOT)

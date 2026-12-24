## JOINT-03（docs/plans/2026-12-15-joint-rewards.md 第一节）：晶石献仪、灯下施食。
## 三档各走一遍；没有候选不收晶石；同一座神坛和行愿袋、抄经夹、巡礼只用一种；隔热餐套只取长的；读档不重复收；没选时神坛不变
extends RefCounted

const F := preload("res://tests/ui/test_faction_specialty.gd")
const T4 := preload("res://tests/ui/test_faction_04.gd")
const J := preload("res://core/meta/joint_services.gd")
const Formal := preload("res://tests/run/p04_formal.gd")


static func _reps(n: int) -> Dictionary:
	return {"society": n, "pantheon": n, "greylamp": n}


## 奉蛮神出征，带上这种服务（空 = 不带）。晶石献仪在万神院 75 以下时赐福还没开，协会停在 [param rep]、万神院至少 75
static func _go(t: TestCase, root: Window, rep: int, service: StringName) -> Array:
	var reps := _reps(rep)
	reps["pantheon"] = maxi(75, rep)
	var game = F._game(root, reps)
	var setup = F._setup(game)
	Formal.open_temple(setup.flow, &"brute")
	Pantheon.choose(setup.flow.meta, &"brute")
	t.check(setup.choose_joint(service), "选上 %s" % service)
	var run: RunState = F._depart(t, game, setup)
	return [game, run]


static func _put(run: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(run.items.get_def(id))
	return inst if run.board.try_add(inst, true) else null


static func _drop(run: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(run.items.get_def(id))
	run.storage.admit(inst)
	return inst


static func _visit(run: RunState, id: int) -> void:
	run.travel.current_id = id
	run.map.get_node(id).state = MapNode.State.VISITED
	run.events.altar_opened.emit(run.map.get_node(id))


static func _clear(run: RunState) -> void:
	for inst: ItemInstance in run.board.items().duplicate():
		if not inst.def.is_bag:
			run.board.remove(inst.uid)
	for inst: ItemInstance in run.storage.items().duplicate():
		run.storage.remove(inst.uid)


static func _again(flow: GameFlow, run: RunState) -> RunState:
	return RunSave.from_text(RunSave.to_text(run), flow.items, flow.enemies, flow.sets)


static func frame_setup(t: TestCase, root: Window) -> void:
	t.begin("JOINT-03 · 出征页：无信者选不了；赐福没开选不了晶石献仪；不赐福的神也选不了")
	var game = F._game(root, _reps(50))
	var setup = F._setup(game)
	t.eq(setup.joint_why(J.LAMP), UiText.t("spec.no_faith"), "没奉神")
	Formal.open_temple(setup.flow, &"brute")
	Pantheon.choose(setup.flow.meta, &"brute")
	t.eq(setup.joint_why(J.RITE), UiText.t("field.prayer_locked"), "万神院 50：神坛还不能赐福")
	t.check(not setup.choose_joint(J.RITE) and setup.choose_joint(J.LAMP), "灯下施食照样能选")
	setup.flow.meta.commissions.rep["pantheon"] = 75
	t.check(setup.choose_joint(J.RITE), "75：能选")
	var skill: FaithDef = setup.flow.faith_defs[&"skill"]
	t.check(skill.blessings.is_empty() and J.why(J.RITE, null, skill, true) == UiText.t("joint.god_no_bless"), "技巧之神不赐福")
	F._close(game)


static func frame_rite(t: TestCase, root: Window) -> void:
	for rep in [50, 75, 100]:
		t.begin("JOINT-03 · 晶石献仪走一趟（%d）" % rep)
		var got := _go(t, root, rep, J.RITE)
		var game = got[0]
		var run: RunState = got[1]
		var mod := JointModule.of(run)
		_clear(run)
		var best := _put(run, &"flame_fang")     # 【构造】神坛原本会赐福的：最值钱的一件
		var crystal := _put(run, &"fire_crystal_low")
		t.eq(mod.why_not(), UiText.t("field.prayer_no_altar"), "不在神坛旁")
		_visit(run, T4._rests(run)[0])
		t.eq(Blessings.best_candidate(run.board, run.items, &"brute").uid, best.uid, "原本赐福它")
		t.eq(mod.why_not(), UiText.t("joint.no_match"), "没有另一件带火焰的：写原因")
		t.eq(mod.rite(crystal.uid, best.uid), "", "硬献不收")
		t.check(run.board.has_item(crystal.uid) and AltarModule.of(run).is_open(), "晶石还在，神坛还开着")
		var ice := _drop(run, &"frost_fang")
		t.eq(mod.why_not() == "", rep == 100, "只有带冰霜的：三档才行")
		var pool: Array[int] = []
		for id: StringName in [&"flame_execution_blade", &"flame_bonesteel_broadsword", &"flame_composite_bow"]:
			pool.append(_drop(run, id).uid)     # 地上的也算
		t.eq(mod.why_not(), "", "能用")
		var options := JointAltar.rite_options(run, crystal, mod.tier)
		var fires: Array = options[&"fire"].map(func(i: ItemInstance) -> int: return i.uid)
		t.eq(fires.size(), 1 if rep == 50 else 2, "一档一件，二档两件")
		t.check(fires.all(func(u: int) -> bool: return pool.has(u)) and not fires.has(best.uid), "都带火焰，原本那件不算")
		t.eq(options.has(&"ice"), rep == 100, "三档才能改挑别的元素")
		t.eq(JSON.stringify(JointAltar.rite_options(run, crystal, mod.tier)[&"fire"].map(func(i: ItemInstance) -> int: return i.uid)), JSON.stringify(fires), "再看一遍还是这几件")
		var other: int = pool.filter(func(u: int) -> bool: return not fires.has(u))[0]
		t.eq(mod.rite(crystal.uid, other), "", "没抽中的不能挑")
		var target: int = ice.uid if rep == 100 else fires[-1]
		var home := run.holder_of(target)
		var second := _put(run, &"fire_crystal_low")
		t.check(mod.rite(crystal.uid, target) != "", "献上")
		t.check(home.get_item(target).def.is_blessed() and not best.def.is_blessed(), "只赐福挑的那一件")
		t.check(not run.board.has_item(crystal.uid) and run.board.has_item(second.uid), "晶石只收一枚")
		t.check(not AltarModule.of(run).is_open() and mod.used, "神坛的机会和这一局的次数都用掉")
		var back := _again(game.flow, run)
		_visit(back, T4._rests(back)[1])
		t.eq(JointModule.of(back).rite(second.uid, fires[0]), "", "读档到下一座也不能再献")
		t.eq(back.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"fire_crystal_low").size(), 1, "不重复收")
		back.dispose()
		F._close(game)


static func frame_rite_staff(t: TestCase, root: Window) -> void:
	t.begin("JOINT-03 · 元素认得全：施加的、标签写着的、附魔盖印的；没有元素的不算")
	var got := _go(t, root, 75, J.RITE)
	var run: RunState = got[1]
	_clear(run)
	var plain := _put(run, run.items.ids().filter(func(i: StringName) -> bool: return run.items.get_def(i).has_tag(&"weapon") and run.items.get_def(i).cell_count() <= 2 and Blessings.eligible(run.items.get_def(i)))[0])
	t.check(plain != null, "一把素的武器")
	var none := JointAltar.elements_in(plain)
	t.check(not JointAltar.CRYSTALS.values().any(func(e: StringName) -> bool: return none.has(e)), "%s 没有元素" % plain.def.id)
	plain.state[Forge.KEY] = {"element": "lightning"}     # 【构造】盖过闪电印
	t.check(JointAltar.elements_in(plain).has(&"lightning"), "盖印的算")
	t.check(JointAltar.elements_in(_drop(run, &"frost_fang")).has(&"ice"), "霜牙算冰霜")
	F._close(got[0])


static func frame_one_aid(t: TestCase, root: Window) -> void:
	t.begin("JOINT-03 · 同一座神坛只用一种：行愿袋、抄经夹、巡礼、晶石献仪；下一座照常")
	var got := _go(t, root, 75, J.RITE)
	var run: RunState = got[1]
	var mod := JointModule.of(run)
	var altar := AltarModule.of(run)
	_clear(run)
	_put(run, &"flame_fang")
	_put(run, &"fire_crystal_low")
	_drop(run, &"flame_bonesteel_broadsword")
	var rests := T4._rests(run)
	_visit(run, rests[0])
	t.eq(mod.why_not(), "", "能用")
	for what: String in [FieldBags.PRAYER, KitTools.FOLDER, String(load("res://core/run/specialties/pantheon.gd").BOOK)]:
		altar.aided.clear()
		altar.aid(StringName(what))
		t.eq(mod.why_not(), UiText.t("altar.aided"), "%s 用过：献不了" % what)
		t.check(not altar.aided_by_other(StringName(what)), "它自己不挡自己")
	var back := _again(got[0].flow, run)
	t.eq(JSON.stringify(AltarModule.of(back).to_dict()), JSON.stringify(altar.to_dict()), "读档还记着")
	back.dispose()
	_visit(run, rests[1])
	t.eq(mod.why_not(), "", "下一座照常")
	altar.aid(J.RITE)
	t.check(altar.aided_by_other(FieldBags.PRAYER) and altar.aided_by_other(KitTools.FOLDER), "反过来也挡")
	F._close(got[0])


static func frame_lamp(t: TestCase, root: Window) -> void:
	for rep in [50, 75, 100]:
		t.begin("JOINT-03 · 灯下施食走一趟（%d）" % rep)
		var got := _go(t, root, rep, J.LAMP)
		var game = got[0]
		var run: RunState = got[1]
		var mod := JointModule.of(run)
		var food := FoodModule.of(run)
		_clear(run)
		t.eq(mod.why_not(), UiText.t("joint.at_altar"), "不在神坛旁")
		_visit(run, T4._rests(run)[0])
		t.eq(mod.why_not(), UiText.t("joint.need_meal"), "没有食物")
		var give := _put(run, &"ration")
		t.eq(mod.why_not(), UiText.t("joint.no_meal_on"), "没有生效的饱食")
		food.serve(run.items.get_def(&"ration"))
		food.serve(run.items.get_def(&"vegetable_soup"))
		food.entries.append({"id": "ration", "left": 3, "steps": 3, "mult": -1.0, "fruit": false})     # 【构造】带坏处的
		food.serve(run.items.get_def(&"ration"))
		t.eq(mod.why_not(), "", "能用")
		var was := food.entries.map(func(e: Dictionary) -> int: return int(e["left"]))
		t.eq(mod.lamp(give.uid, [2] as Array[int]), "", "带坏处的不能延长")
		t.eq(mod.lamp(give.uid, [0, 1, 3] as Array[int]), "", "三份不行")
		var want := [1, 0, 0, 0] if rep == 50 else [2, 0, 0, 0]
		if rep == 100:
			want = [1, 1, 0, 0]
			t.check(mod.lamp(give.uid, [0, 1] as Array[int]) != "", "两份各多 1 步")
		else:
			t.eq(mod.lamp(give.uid, [0, 1] as Array[int]), "", "三档才能两份")
			t.check(mod.lamp(give.uid, [0] as Array[int]) != "", "延长一份")
		for i in was.size():
			t.eq(int(food.entries[i]["left"]) - was[i], want[i], "第 %d 份多 %d 步" % [i, want[i]])
		t.check(not run.board.has_item(give.uid) and mod.used, "收了一份食物")
		t.check(AltarModule.of(run).is_open(), "不占神坛的机会")
		var more := _put(run, &"ration")
		var back := _again(game.flow, run)
		_visit(back, T4._rests(back)[1])
		t.eq(JointModule.of(back).lamp(more.uid, [0] as Array[int]), "", "读档到下一座也不能再供")
		t.eq(JSON.stringify(FoodModule.of(back).to_dict()), JSON.stringify(food.to_dict()), "步数一样")
		back.dispose()
		F._close(game)


static func frame_lamp_limits(t: TestCase, root: Window) -> void:
	t.begin("JOINT-03 · 灯下施食：三档也能一份 2 步；过期的续不了；隔热餐套只取长的，读档后也认得")
	var got := _go(t, root, 100, J.LAMP)
	var run: RunState = got[1]
	var food := FoodModule.of(run)
	_clear(run)
	_visit(run, T4._rests(run)[0])
	var give := _put(run, &"ration")
	food.serve(run.items.get_def(&"ration"))
	while not food.entries.is_empty():
		food.tick()
	t.eq(JointModule.of(run).why_not(), UiText.t("joint.no_meal_on"), "过期了就没了")
	food.serve(run.items.get_def(&"ration"))
	food.serve(run.items.get_def(&"vegetable_soup"))
	food.entries[0]["sleeve"] = 1     # 【构造】隔热餐套多给过 1 步
	food.entries[1]["sleeve"] = 2
	var back := _again(got[0].flow, run)
	t.eq(FoodModule.of(back).entries.map(func(e: Dictionary) -> int: return int(e.get("sleeve", 0))), [1, 2], "读档记得")
	back.dispose()
	t.eq(JointAltar.lamp_targets(run, 1), [] as Array[int], "各多 1 步：两份都等于没给")
	t.eq(JointAltar.lamp_targets(run, 2), [0] as Array[int], "2 步：只剩多给过 1 步的那份")
	var was := int(food.entries[0]["left"])
	t.check(JointModule.of(run).lamp(give.uid, [0] as Array[int]) != "", "延长")
	t.eq(int(food.entries[0]["left"]), was + 1, "一共只多 2 步")
	F._close(got[0])


static func frame_screen(t: TestCase, root: Window) -> void:
	t.begin("JOINT-03 · 神坛屏：献祭旁边一颗，翻开小纸片挑，Esc 先收纸片；没带服务时没有")
	for service: StringName in [J.RITE, J.LAMP, &""]:
		var got := _go(t, root, 100, service)
		var game = got[0]
		var run: RunState = got[1]
		_clear(run)
		for id: StringName in [&"flame_fang", &"fire_crystal_low", &"ration"]:
			_put(run, id)
		_drop(run, &"flame_bonesteel_broadsword")
		_drop(run, &"frost_fang")
		FoodModule.of(run).serve(run.items.get_def(&"ration"))
		_visit(run, T4._rests(run)[0])
		game.flow._flush()
		var screen = game.overlay()
		t.check(screen != null, "神坛屏开了")
		t.check(screen.has_method("use_joint") and screen.has_method("put_on_table"), "在神坛屏上")
		if service == &"":
			t.check(screen._joint_key == null, "没有这颗")
			F._close(game)
			continue
		t.check(screen._joint_key.visible and not screen._joint_key.disabled, "能点")
		screen.use_joint()
		t.check(screen.joint_panel() != null and screen.escape() and screen.joint_panel() == null, "Esc 只收纸片")
		screen.use_joint()
		var panel: JointPanel = screen.joint_panel()
		if service == J.RITE:
			panel.pick_offering(JointAltar.crystals(run)[0].uid)
			t.eq(panel.element, &"fire", "先摆晶石自己的元素")
			panel.pick_element(&"ice")
			var pick: ItemInstance = JointAltar.rite_options(run, JointAltar.crystals(run)[0], 3)[&"ice"][0]
			panel.pick_target(pick.uid)
			panel._give()
			t.check(pick.def.is_blessed() and game.flow.screen == GameFlow.Screen.MAP, "赐福完回地图")
		else:
			panel.pick_offering(JointAltar.foods(run)[0].uid)
			panel.toggle(0)
			panel._give()
			t.check(JointModule.of(run).used and screen.joint_panel() == null and not screen._joint_key.visible, "延长完还在神坛屏，那颗收起来")
		F._close(game)

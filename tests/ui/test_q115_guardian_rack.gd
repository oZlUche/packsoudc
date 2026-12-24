extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Q := preload("res://tests/run/test_q31_core.gd")
const Intel := preload("res://ui/game/core_intel_preview.gd")


static func frame_guardian_rack(t: TestCase, root: Window) -> void:
	t.begin("Q115 · 正式入口核心守卫预留与铆钉架")
	_formal_positive(t, root)
	_passing_rejected(t, root)
	_no_clear_negative(t, root)
	_advanced_negative(t, root)


static func _prepare(t: TestCase, root: Window, seed_: int, difficulty_index: int, clear: bool) -> Dictionary:
	var game = Setup._game(root, "q115_guardian")
	var f: GameFlow = game.flow as GameFlow
	preload("res://tests/run/p04_formal.gd").hold_later(f.items)     # 固定种子：后来才进随机池的道具先拿掉
	preload("res://tests/run/p04_formal.gd").hold_later_enemies(f.enemies)     # RUINS-BOSS-03
	if clear:
		f.meta.core_clears.append(&"free_mode")
	if difficulty_index > 0:
		f.settings.unlock_all = true
	var setup = game.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	setup.next_page()
	setup.next_page()
	setup.choose_difficulty(difficulty_index)
	setup.set_run_seed(seed_)
	if setup.needs_spawn():
		setup.pick_spawn(setup.preview().entry_ids()[0])
	if not S.depart(setup):
		t.check(false, "正式准备页出发")
		game.free()
		S.cleanup("q115_guardian")
		return {}
	var r: RunState = f.run
	S.skip_opening_pick(game.base(), r)
	return {"game": game, "flow": f, "run": r}


static func _finish_map(game) -> void:
	var m = game.base()
	if m.revealing():
		m.finish_reveal()
	if m.rules_open():
		m.close_rules()
	m._view.finish_hop()
	m._view.finish_land()
	S.skip_opening_pick(m,game.flow.run)
	m.notice_layer().clear()
	m.notice_layer().step(10)
	m._process(0.1)


static func _formal_positive(t: TestCase, root: Window) -> void:
	var env: Dictionary = _prepare(t, root, 6, 0, true)
	if env.is_empty():
		return
	var game = env["game"]
	var f: GameFlow = env["flow"] as GameFlow
	var r: RunState = env["run"] as RunState
	var n: MapNode = Q._core(r)
	t.eq(n.content.enemy, "core_guardian", "种子 43 首胜普通档抽中核心守卫")
	t.check(GuardianReserve.has_plan(n.content), "核心守卫带出预留计划")
	t.eq(GuardianReserve.armor_points(n.content), 140, "记录护甲 140")
	t.eq(GuardianReserve.reserved_points(n.content), 35, "记录预留 35")
	var spec: CombatantSpec = EnemyKit.spec_of(n.content, f.enemies, r.pool, f.items, true)
	t.eq(GuardianReserve.opening_armor_points(spec), 140, "最终编译实际护甲 140")
	t.check(r.guardian_rack_node >= 0 and r.guardian_rack_reason == "", "存在合法主路卸扣点")
	if r.guardian_rack_node < 0:
		print("guardian rack unavailable ", r.guardian_rack_reason)
		game.free()
		S.cleanup("q115_guardian")
		return
	t.check(not GuardianRack.visible_to_player(r), "身份公开前不标卸扣点")
	r.player_baseline = CombatantBaseline.with_hp(10000.0)
	for weapon in [&"chana", &"shortsword"]:
		var inst: ItemInstance = ItemInstance.create(f.items.get_def(weapon))
		t.check(r.storage.admit(inst) and r.equip(inst.uid), "辅助配装")
	preload("res://tests/ui/test_q31_core_signs.gd")._notice(t,game,1)
	var station: int = r.guardian_rack_node
	if not S.walk_to(f, station):
		t.check(false, "走到卸扣点")
		game.free()
		S.cleanup("q115_guardian")
		return
	S.settle(f)
	_finish_map(game)
	var m = game.base()
	m._show_sign()
	m._sync_station()
	m._process(0.1)
	t.check(GuardianRack.visible_to_player(r), "公开身份后标出卸扣点")
	t.check(r.rack_destination and GuardianRack.can_activate(r), "到站并结清原事件后可操作")
	var marker: Dictionary = m._view.guardian_rack
	t.check(not marker.is_empty() and int(marker.get("id", -1)) == station, "地图显示实际卸扣点")
	t.check(GuardianReserve.due_sec(n.content) == 6, "未卸扣保持第 6 秒")
	var preview_text: String = Intel.describe(r, n)
	t.check(preview_text.contains("开场格挡"), "原身份格挡仍显示")
	t.check(preview_text.contains("护甲 140：开场 105，预留 35"), "显示实际护甲、预留和时点")
	var btn: Button = m._rack_button
	if btn == null or not btn.is_visible_in_tree() or btn.disabled:
		t.check(false, "卸扣入口可用")
		game.free()
		S.cleanup("q115_guardian")
		return
	t.check(f.save_and_quit() and f.continue_run(), "卸扣前存退")
	r = f.run
	n = Q._core(r)
	_finish_map(game)
	m = game.base()
	m._show_sign()
	m._sync_station()
	t.check(r.rack_destination and GuardianRack.can_activate(r), "读档回到站点仍可用")
	btn = m._rack_button
	t.check(btn != null and btn.is_visible_in_tree() and not btn.disabled, "读档后卸扣入口可用")
	if btn == null or not btn.is_visible_in_tree() or btn.disabled:
		game.free()
		S.cleanup("q115_guardian")
		return
	var clock_before: int = r.travel.clock.total
	btn.pressed.emit()
	t.check(r.guardian_rack_used, "点下卸扣生效")
	t.eq(GuardianReserve.due_sec(n.content), 10, "补甲改为第 10 秒")
	t.eq(GuardianReserve.reserved_points(n.content), 35, "卸扣不改预留量")
	t.eq(r.travel.clock.total, clock_before, "卸扣不另收费")
	t.check(not f.use_guardian_rack() and not m.use_guardian_rack(), "重复卸扣拒绝")
	t.check(f.save_and_quit() and f.continue_run(), "卸扣后存退")
	r = f.run
	n = Q._core(r)
	t.check(r.guardian_rack_used, "使用事实读回")
	t.eq(GuardianReserve.due_sec(n.content), 10, "延迟读回")
	t.eq(GuardianReserve.reserved_points(n.content), 35, "预留量读回")
	t.check(not GuardianRack.can_activate(r), "读回后仍拒绝重复")
	var held := n.content.duplicate(true)
	n.content[GuardianReserve.CONTENT_KEY][GuardianReserve.DUE_KEY] = 10.5
	GuardianRack.sanitize(r)
	GuardianRack.sync_held_content(r, n.id, held)
	t.check(not r.guardian_rack_used and GuardianReserve.due_sec(held) == 6, "伪造小数时点不可延迟待战")
	n.content.erase(GuardianReserve.CONTENT_KEY)
	GuardianRack.sanitize(r)
	t.check(not GuardianReserve.has_plan(n.content) and r.guardian_rack_node == -1, "无计划旧局不补建")
	game.free()
	S.cleanup("q115_guardian")


static func _passing_rejected(t: TestCase, root: Window) -> void:
	var env: Dictionary = _prepare(t, root, 6, 0, true)
	if env.is_empty():
		return
	var game = env["game"]
	var f: GameFlow = env["flow"] as GameFlow
	var r: RunState = env["run"] as RunState
	preload("res://tests/ui/test_q31_core_signs.gd")._notice(t,game,1)
	var station: int = r.guardian_rack_node
	t.check(station >= 0, "经过用例有站点")
	if station >= 0:
		t.check(f.step_to(station, true), "连走经过站点")
		S.settle(f)
		t.check(not r.rack_destination, "经过不记到站")
		t.check(not GuardianRack.can_activate(r), "经过不能取得卸扣资格")
	game.free()
	S.cleanup("q115_guardian")


static func _no_clear_negative(t: TestCase, root: Window) -> void:
	var env: Dictionary = _prepare(t, root, 6, 0, false)
	if env.is_empty():
		return
	var game = env["game"]
	var r: RunState = env["run"] as RunState
	var n: MapNode = Q._core(r)
	t.check(not GuardianReserve.has_plan(n.content), "未首胜不建立预留")
	t.eq(r.guardian_rack_node, -1, "未首胜不设置卸扣点")
	game.free()
	S.cleanup("q115_guardian")


static func _advanced_negative(t: TestCase, root: Window) -> void:
	var env: Dictionary = _prepare(t, root, 6, 1, true)
	if env.is_empty():
		return
	var game = env["game"]
	var f: GameFlow = env["flow"] as GameFlow
	var r: RunState = env["run"] as RunState
	t.check(f.difficulties.size() > 1 and r.difficulty_id == &"ascension_1", "正式进阶入口")
	var n: MapNode = Q._core(r)
	t.check(not GuardianReserve.has_plan(n.content), "进阶不触发预留计划")
	t.eq(r.guardian_rack_node, -1, "进阶不设置卸扣点")
	game.free()
	S.cleanup("q115_guardian")
